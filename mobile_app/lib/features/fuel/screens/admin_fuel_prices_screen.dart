// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/admin_fuel_prices.dart';
import '../providers/fuel_price_providers.dart';
import '../services/fuel_api.dart';
import '../widgets/fuel_price_card.dart';

/// S27 Yakıt fiyatı güncelle (`FUEL_PRICE_UPDATE`).
class AdminFuelPricesScreen extends StatelessWidget {
  const AdminFuelPricesScreen({super.key});

  @override
  Widget build(BuildContext context) => const PermissionGate(
        permission: AppPermission.fuelPriceUpdate,
        child: _LoadingGate(),
      );
}

class _LoadingGate extends ConsumerWidget {
  const _LoadingGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prices = ref.watch(adminFuelPricesProvider);
    if (prices.hasValue) return _PriceForm(initial: prices.requireValue);
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).adminFuelTitle)),
      body: AsyncStateView<AdminFuelPrices>(
        value: prices,
        onRetry: () => ref.invalidate(adminFuelPricesProvider),
        data: (_) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Bir yakıt türünün alanı.
class _PriceEntry {
  final AdminFuelPrice saved;
  final String savedText;
  final TextEditingController controller;

  /// Fiyat aynı ama güncel; yalnızca tarihi yenilenir.
  bool confirmed = false;

  _PriceEntry(this.saved, this.savedText)
      : controller = TextEditingController(text: savedText);

  String get fuelType => saved.price.fuelType;

  bool get isChanged =>
      controller.text.trim() != savedText &&
      parseDecimal(controller.text) != saved.price.priceTl;

  bool get isIncluded => isChanged || confirmed;
}

class _PriceForm extends ConsumerStatefulWidget {
  final AdminFuelPrices initial;

  const _PriceForm({required this.initial});

  @override
  ConsumerState<_PriceForm> createState() => _PriceFormState();
}

class _PriceFormState extends ConsumerState<_PriceForm> {
  static const int _maxDecimals = 3;
  static final RegExp _invalidItem = RegExp(r'^items\[(\d+)\]');

  final _formKey = GlobalKey<FormState>();
  late AdminFuelPrices _data = widget.initial;
  List<_PriceEntry> _entries = const [];
  bool _busy = false;

  /// Sunucunun hatalı bildirdiği yakıt türleri.
  Set<String> _invalidTypes = const {};

  bool get _isDirty => _entries.any((entry) => entry.isIncluded);

  /// Sayılar dile göre biçimlendiği için `initState` yerine burada doldurulur.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entries.isEmpty) _load(widget.initial);
  }

  @override
  void dispose() {
    _disposeEntries(_entries);
    super.dispose();
  }

  static void _disposeEntries(List<_PriceEntry> entries) {
    for (final entry in entries) {
      entry.controller.dispose();
    }
  }

  void _load(AdminFuelPrices data) {
    final format =
        NumberFormat('0.###', AppLocalizations.of(context).localeName);
    _data = data;
    _invalidTypes = const {};
    _entries = [
      for (final item in data.prices)
        _PriceEntry(item, format.format(item.price.priceTl)),
    ];
  }

  String? _validate(AppLocalizations l10n, String? value) {
    final error = VehicleValidators.requiredText(l10n, value);
    if (error != null) return error;
    final number = parseDecimal(value!);
    if (number == null ||
        number <= 0 ||
        number > VehicleValidators.maxFuelPrice) {
      return l10n.validationPositiveMax(
          formatDecimal(l10n, VehicleValidators.maxFuelPrice));
    }
    final parts = value.trim().split(RegExp('[.,]'));
    return parts.length > 1 && parts.last.length > _maxDecimals
        ? l10n.validationDecimals('$_maxDecimals')
        : null;
  }

  Future<bool> _confirmDiscard() {
    final l10n = AppLocalizations.of(context);
    return showConfirmDialog(
      context,
      title: l10n.unsavedChangesTitle,
      message: l10n.unsavedChangesMessage,
      confirmLabel: l10n.leave,
      destructive: true,
    );
  }

  Future<void> _onBack() async {
    if (_busy) return;
    if (await _confirmDiscard() && mounted) Navigator.pop(context);
  }

  /// İstek sürerken formu kilitler; başarıda formu yeni değerlerle doldurur.
  Future<void> _submit(
    Future<AdminFuelPrices> Function() request, {
    List<FuelPriceUpdate> items = const [],
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _invalidTypes = const {};
    });
    try {
      final data = await request();
      if (!mounted) return;
      ref.invalidate(fuelPricesProvider);
      final old = _entries;
      setState(() => _load(data));
      // Alanlar yeni denetleyicilere geçtikten sonra kapatılır.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _disposeEntries(old));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).saved)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _invalidTypes = _typesOf(ApiException.from(e), items));
      showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// `items[1].priceTl` gibi alan adını gönderilen yakıt türüne çevirir.
  static Set<String> _typesOf(ApiException e, List<FuelPriceUpdate> items) {
    final types = <String>{};
    for (final field in e.fields) {
      final index = int.tryParse(_invalidItem.firstMatch(field)?[1] ?? '');
      if (index != null && index < items.length) {
        types.add(items[index].fuelType);
      }
    }
    return types;
  }

  Future<void> _save() async {
    if (!validateForm(_formKey)) return;
    final items = <FuelPriceUpdate>[
      for (final entry in _entries)
        if (entry.isIncluded)
          (
            fuelType: entry.fuelType,
            priceTl: parseDecimal(entry.controller.text)!,
          ),
    ];
    await _submit(() => ref.read(fuelApiProvider).update(items), items: items);
  }

  /// Alanlar kaynağın fiyatlarıyla değişir; girilenler kaybolacaksa sorulur.
  Future<void> _sync() async {
    if (_isDirty && !await _confirmDiscard()) return;
    if (!mounted) return;
    await _submit(() => ref.read(fuelApiProvider).sync());
  }

  Widget _field(AppLocalizations l10n, _PriceEntry entry) {
    final price = entry.saved.price;
    final updated = fuelPriceUpdatedText(l10n, price.updatedAt);
    final updatedBy =
        l10n.fuelPriceUpdatedBy(entry.saved.updatedBy ?? l10n.notSpecified);
    return Column(
      key: ObjectKey(entry),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VehicleFormField(
          controller: entry.controller,
          label: fuelTypeLabel(l10n, entry.fuelType),
          suffix: '₺/${price.unit}',
          helper: '$updated\n$updatedBy',
          kind: VehicleFieldKind.decimal,
          serverError: _invalidTypes.contains(entry.fuelType)
              ? l10n.errorInvalidRequest
              : null,
          validator: (value) => _validate(l10n, value),
          onChanged: (_) => setState(() => _invalidTypes = const {}),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(l10n.fuelPriceConfirm),
          value: entry.isIncluded,
          // Değişen fiyat zaten gönderilir.
          onChanged: _busy || entry.isChanged
              ? null
              : (value) => setState(() => entry.confirmed = value ?? false),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_isDirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.adminFuelTitle)),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUnfocus,
          child: AuthFormBody(
            children: [
              Text(l10n.adminFuelNotifyInfo),
              const SizedBox(height: 8),
              Text(l10n.adminFuelIntro('${_data.maxAgeDays}')),
              const SizedBox(height: 16),
              for (final entry in _entries) _field(l10n, entry),
              SubmitButton(
                label: l10n.save,
                busy: _busy,
                onPressed: _isDirty ? _save : null,
              ),
              if (_data.autoSyncEnabled) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _sync,
                  icon: const Icon(Icons.sync),
                  label: Text(l10n.adminFuelSync),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
