import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/date_field.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../calculation/utils/trip_format.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/toll_tariff.dart';
import '../providers/toll_providers.dart';
import '../utils/toll_format.dart';
import 'toll_mapping_section.dart';

/// Geçiş ve otoyol formlarının ortak davranışı: ad, ücret, tarife tarihi,
/// aktiflik, kaydetme, pasif yapma ve çıkış onayı.
abstract class TollFormState<T extends ConsumerStatefulWidget>
    extends ConsumerState<T> {
  static const String _nameField = 'name';
  static final DateTime _minDate = DateTime(2000);

  final _formKey = GlobalKey<FormState>();
  final _sectionKey = GlobalKey<TollMappingSectionState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  late DateTime _tariffDate;
  bool _datePicked = false;
  late bool _active = tariff?.active ?? true;
  List<Object?>? _saved;
  bool _busy = false;
  Set<String> _invalidFields = const {};
  bool _nameExists = false;

  /// Düzenlenen kayıt; yeni kayıtta `null`.
  TollTariff? get tariff;
  String title(AppLocalizations l10n);
  String priceLabel(AppLocalizations l10n);

  /// Ücret alanının sunucudaki adı.
  String get priceField;

  /// Eşleme alanlarının denetleyicileri; kapatılmaları bu sınıftadır.
  List<TextEditingController> get mappingControllers;

  /// Sayılar dile göre biçimlendiği için ilk `didChangeDependencies`'te.
  void fillMapping(AppLocalizations l10n);

  /// Adın altında gösterilen, türe özgü alanlar.
  List<Widget> typeFields(AppLocalizations l10n) => const [];

  /// [typeFields] değerleri; değişiklik denetiminde kullanılır.
  Object? get typeValue => null;
  List<Widget> mappingFields(AppLocalizations l10n);

  /// Yalnızca form geçerliyken çağrılır.
  TollTariff read({
    required String name,
    required double priceTl,
    required DateTime tariffDate,
    required bool active,
  });

  static DateTime _today() => DateUtils.dateOnly(DateTime.now());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_saved != null) return;
    final l10n = AppLocalizations.of(context);
    _name.text = tariff?.name ?? '';
    _price.text =
        tollNumberText(l10n, tariff?.priceTl, TollValidators.priceDecimals);
    _tariffDate = tariff?.tariffDate ?? _today();
    fillMapping(l10n);
    _saved = _snapshot();
    _price.addListener(_onPriceEdited);
    for (final controller in [_name, _price, ...mappingControllers]) {
      controller.addListener(_onEdited);
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _price, ...mappingControllers]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Object?> _snapshot() => [
        for (final controller in [_name, _price, ...mappingControllers])
          controller.text.trim(),
        _tariffDate,
        _active,
        typeValue,
      ];

  bool get _isDirty => !listEquals(_snapshot(), _saved);

  void _onEdited() => change(() {});

  /// Her değişiklik sunucu hatasını siler.
  @protected
  void change(VoidCallback update) => setState(() {
        update();
        _invalidFields = const {};
        _nameExists = false;
      });

  /// Ücret değişince tarife bugünden geçerli sayılır, eski değerine dönünce
  /// eski tarih de döner. Kullanıcının seçtiği tarihe dokunulmaz.
  void _onPriceEdited() {
    final saved = tariff;
    if (_datePicked || saved == null) return;
    _tariffDate = parseDecimal(_price.text) == saved.priceTl
        ? saved.tariffDate
        : _today();
  }

  Future<void> _pickDate() async {
    final maxDate = DateTime(_today().year + 1, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: _tariffDate.isBefore(_minDate)
          ? _minDate
          : _tariffDate.isAfter(maxDate)
              ? maxDate
              : _tariffDate,
      firstDate: _minDate,
      lastDate: maxDate,
    );
    if (picked == null || !mounted) return;
    change(() {
      _tariffDate = picked;
      _datePicked = true;
    });
  }

  Future<void> _onBack() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final leave = await showConfirmDialog(
      context,
      title: l10n.unsavedChangesTitle,
      message: l10n.unsavedChangesMessage,
      confirmLabel: l10n.leave,
      destructive: true,
    );
    if (leave && mounted) Navigator.pop(context);
  }

  /// Hata kapalı bölümdeyse bölümü açar, ilk hatalı alanı görünür yapar.
  bool _validate() {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isEmpty) return true;
    final section = _sectionKey.currentState;
    if (section != null && invalid.any(section.contains)) section.open();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = invalid.first;
      if (!field.mounted) return;
      Scrollable.ensureVisible(
        field.context,
        alignment: 0.1,
        duration: const Duration(milliseconds: 200),
      );
    });
    return false;
  }

  /// İstek sürerken ekranı kilitler, bitince [message] ile kapatır.
  Future<void> _submit(Future<void> Function() action, String message) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) _showError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Alan hatası alanın altında, diğerleri snackbar'da gösterilir.
  void _showError(Object e) {
    final error = ApiException.from(e);
    final nameExists = error.code == 'TOLL_NAME_EXISTS';
    if (!nameExists && error.fields.isEmpty) {
      showApiErrorSnackBar(context, e);
      return;
    }
    setState(() {
      _nameExists = nameExists;
      _invalidFields = error.fields.toSet();
    });
    // Alanlar sunucu hatasını bir sonraki çizimde alır. Formda karşılığı
    // olmayan hata ayrıca gösterilir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _validate()) showApiErrorSnackBar(context, e);
    });
  }

  Future<void> _save() async {
    if (!_validate()) return;
    final edited = read(
      name: _name.text.trim(),
      priceTl: parseDecimal(_price.text)!,
      tariffDate: _tariffDate,
      active: _active,
    );
    await _submit(
      () => ref.read(tollActionsProvider).save(edited),
      AppLocalizations.of(context).saved,
    );
  }

  Future<void> _deactivate(TollTariff tariff) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.tollDeactivate,
      message: [
        l10n.tollDeactivateMessage(tariff.name),
        if (_isDirty) l10n.tollDeactivateUnsaved,
      ].join('\n\n'),
      confirmLabel: l10n.tollDeactivate,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _submit(
      () => ref.read(tollActionsProvider).deactivate(tariff),
      l10n.tollDeactivated,
    );
  }

  @protected
  String? serverError(AppLocalizations l10n, String field) =>
      serverFieldError(l10n, _invalidFields, field);

  /// Enlem, boylam ve sınır alanı.
  @protected
  Widget coordinateField(
    AppLocalizations l10n, {
    required TextEditingController controller,
    required String label,
    required String field,
    required FormFieldValidator<String> validator,
  }) =>
      VehicleFormField(
        controller: controller,
        label: label,
        suffix: '°',
        kind: VehicleFieldKind.signedDecimal,
        // Eksi işareti, üç basamak, ayırıcı ve altı ondalık.
        maxLength: 11,
        validator: validator,
        serverError: serverError(l10n, field),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_isDirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(title(l10n))),
        body: AbsorbPointer(
          absorbing: _busy,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUnfocus,
            child: AuthFormBody(children: _fields(l10n)),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields(AppLocalizations l10n) {
    final tariff = this.tariff;
    final updatedAt = tariff?.updatedAt;
    return [
      VehicleFormField(
        controller: _name,
        label: l10n.tollName,
        maxLength: TollValidators.maxNameLength,
        validator: (v) => VehicleValidators.requiredText(l10n, v),
        serverError: _nameExists
            ? l10n.errorTollNameExists
            : serverError(l10n, _nameField),
      ),
      ...typeFields(l10n),
      VehicleFormField(
        controller: _price,
        label: priceLabel(l10n),
        suffix: '₺',
        kind: VehicleFieldKind.decimal,
        validator: (v) => TollValidators.price(l10n, v),
        serverError: serverError(l10n, priceField),
      ),
      DateField(
        label: l10n.tollTariffDate,
        text: formatTariffDate(l10n, _tariffDate),
        error: serverError(l10n, 'tariffDate'),
        onTap: _pickDate,
      ),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.tollActive),
        subtitle: Text(l10n.tollActiveHint),
        value: _active,
        onChanged: (value) => change(() => _active = value),
      ),
      TollMappingSection(
        key: _sectionKey,
        initiallyOpen: tariff == null,
        children: mappingFields(l10n),
      ),
      const SizedBox(height: 8),
      if (tariff != null && updatedAt != null) ...[
        Text(
          '${l10n.fuelPriceUpdated(formatDate(l10n, updatedAt))}\n'
          '${l10n.fuelPriceUpdatedBy(tariff.updatedBy ?? l10n.notSpecified)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
      ],
      SubmitButton(label: l10n.save, busy: _busy, onPressed: _save),
      if (tariff != null && tariff.active) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: _busy ? null : () => _deactivate(tariff),
          child: Text(l10n.tollDeactivate),
        ),
      ],
    ];
  }
}
