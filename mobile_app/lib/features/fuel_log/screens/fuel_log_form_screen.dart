// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../calculation/utils/trip_format.dart';
import '../../calculation/widgets/value_row.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/providers/user_vehicles_provider.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/fuel_log.dart';
import '../providers/fuel_log_providers.dart';
import '../utils/fuel_log_format.dart';

/// S15 Yakıt kaydı ekle/düzenle.
class FuelLogFormScreen extends ConsumerStatefulWidget {
  final UserVehicle vehicle;

  /// `null` ise yeni kayıt.
  final FuelLog? log;

  const FuelLogFormScreen({super.key, required this.vehicle, this.log});

  @override
  ConsumerState<FuelLogFormScreen> createState() => _FuelLogFormScreenState();
}

class _FuelLogFormScreenState extends ConsumerState<FuelLogFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _cost = TextEditingController();
  final _odometer = TextEditingController();

  late UserVehicle _vehicle = widget.vehicle;
  late String _fuelType;
  late DateTime _date;
  late bool _isFullTank = widget.log?.data.isFullTank ?? false;
  late Object _saved;
  bool _initialized = false;
  bool _busy = false;
  Set<String> _invalidFields = const {};

  static DateTime _today() => DateUtils.dateOnly(DateTime.now());

  /// Sayılar dile göre biçimlendiği için `initState` yerine burada doldurulur.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final l10n = AppLocalizations.of(context);
    final data = widget.log?.data;
    _date = data?.fueledAt ?? _today();
    _fuelType = data?.fuelType ?? _vehicle.activeFuelType;
    _amount.text = decimalText(l10n, data?.liters);
    _cost.text = decimalText(l10n, data?.totalCostTl);
    _odometer.text = data == null ? '' : '${data.odometerKm}';
    _saved = _snapshot();
    for (final controller in [_amount, _cost, _odometer]) {
      controller.addListener(_onEdited);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _cost.dispose();
    _odometer.dispose();
    super.dispose();
  }

  Object _snapshot() => (
        _vehicle.id,
        _date,
        _fuelType,
        _amount.text.trim(),
        _cost.text.trim(),
        _odometer.text.trim(),
        _isFullTank,
      );

  bool get _isDirty => _snapshot() != _saved;

  void _onEdited() => _change(() {});

  /// Km hatası tarihe veya araca da bağlıdır; her değişiklik sunucu hatasını
  /// siler.
  void _change(VoidCallback change) => setState(() {
        change();
        _invalidFields = const {};
      });

  void _setVehicle(UserVehicle vehicle) => _change(() {
        _vehicle = vehicle;
        if (!allowedActiveFuels(vehicle.trim.engineFuelType)
            .contains(_fuelType)) {
          _fuelType = vehicle.activeFuelType;
        }
      });

  Future<void> _pickDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: FuelLogValidators.minDate,
      lastDate: today,
    );
    if (picked != null && mounted) _change(() => _date = picked);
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

  /// İstek sürerken ekranı kilitler, bitince [message] ile kapatır. Alan
  /// hatası alanın altında, diğerleri snackbar'da gösterilir.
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
      if (!mounted) return;
      final fields = ApiException.from(e).fields.toSet();
      setState(() => _invalidFields = fields);
      if (fields.isEmpty) {
        showApiErrorSnackBar(context, e);
      } else {
        // Hatalı alan ekran dışındaysa görünür yapılır; formda karşılığı yoksa
        // (ör. tarih) mesaj ayrıca gösterilir.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && validateForm(_formKey)) {
            showApiErrorSnackBar(context, e);
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!validateForm(_formKey)) return;
    final draft = FuelLogDraft(
      userVehicleId: _vehicle.id,
      fueledAt: _date,
      fuelType: _fuelType,
      liters: parseDecimal(_amount.text)!,
      totalCostTl: parseDecimal(_cost.text)!,
      odometerKm: int.parse(_odometer.text.trim()),
      isFullTank: _isFullTank,
    );
    await _submit(
      () => ref.read(fuelLogActionsProvider).save(widget.log?.id, draft),
      AppLocalizations.of(context).saved,
    );
  }

  Future<void> _delete(FuelLog log) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.fuelLogDelete,
      message: l10n.fuelLogDeleteConfirm,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _submit(
      () => ref.read(fuelLogActionsProvider).delete(log.id),
      l10n.fuelLogDeleted,
    );
  }

  /// Aracın en yeni kaydının km değeri; düzenlenen kaydın kendisi sayılmaz.
  String? _odometerHint(AppLocalizations l10n) {
    final latest = ref
        .watch(fuelLogsProvider(_vehicle.id))
        .valueOrNull
        ?.items
        .where((log) => log.id != widget.log?.id)
        .firstOrNull;
    return latest == null
        ? null
        : l10n.fuelLogLastOdometer(
            formatOdometer(l10n, latest.data.odometerKm));
  }

  /// Miktar ve tutar geçerliyse birim fiyat, değilse "–".
  String _unitPrice(AppLocalizations l10n) {
    final valid = FuelLogValidators.amount(l10n, _amount.text) == null &&
        FuelLogValidators.cost(l10n, _cost.text) == null;
    if (!valid) return '–';
    return formatUnitPrice(
      l10n,
      parseDecimal(_cost.text)! / parseDecimal(_amount.text)!,
      fuelUnit(_fuelType),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final log = widget.log;
    final loaded = ref.watch(userVehiclesProvider).valueOrNull ?? const [];
    final vehicles = [
      if (!loaded.any((v) => v.id == _vehicle.id)) _vehicle,
      ...loaded,
    ];
    return PopScope(
      canPop: !_isDirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(log == null ? l10n.fuelLogAdd : l10n.fuelLogEdit),
          actions: [
            if (log != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                color: Theme.of(context).colorScheme.error,
                tooltip: l10n.fuelLogDelete,
                onPressed: _busy ? null : () => _delete(log),
              ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: _busy,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUnfocus,
            child: AuthFormBody(children: _fields(l10n, vehicles)),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields(AppLocalizations l10n, List<UserVehicle> vehicles) {
    final unit = fuelUnit(_fuelType);
    final fuels = allowedActiveFuels(_vehicle.trim.engineFuelType);
    String? serverError(String name) =>
        serverFieldError(l10n, _invalidFields, name);
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DropdownButtonFormField<int>(
          initialValue: _vehicle.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.resultVehicle),
          items: [
            for (final vehicle in vehicles)
              DropdownMenuItem(
                value: vehicle.id,
                child:
                    Text(vehicle.displayName, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) =>
              _setVehicle(vehicles.firstWhere((v) => v.id == id)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: _DateField(
          label: l10n.fuelLogDate,
          text: formatDate(l10n, _date),
          error: serverError('fueledAt'),
          onTap: _pickDate,
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: DropdownButtonFormField<String>(
          // Araç değişince seçenekler ve değer de değişir.
          key: ValueKey((_vehicle.id, _fuelType)),
          initialValue: _fuelType,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.vehicleFuelType),
          forceErrorText: serverError('fuelType'),
          items: [
            for (final fuel in {...fuels, _fuelType})
              DropdownMenuItem(
                  value: fuel, child: Text(fuelTypeLabel(l10n, fuel))),
          ],
          onChanged: (fuel) => _change(() => _fuelType = fuel!),
        ),
      ),
      VehicleFormField(
        controller: _amount,
        label: l10n.fuelLogAmount,
        suffix: unit,
        kind: VehicleFieldKind.decimal,
        validator: (v) => FuelLogValidators.amount(l10n, v),
        serverError: serverError('liters'),
      ),
      VehicleFormField(
        controller: _cost,
        label: l10n.fuelLogCost,
        suffix: '₺',
        kind: VehicleFieldKind.decimal,
        validator: (v) => FuelLogValidators.cost(l10n, v),
        serverError: serverError('totalCostTl'),
      ),
      ValueRow(label: l10n.fuelLogUnitPrice, value: _unitPrice(l10n)),
      const SizedBox(height: 16),
      VehicleFormField(
        controller: _odometer,
        label: l10n.fuelLogOdometer,
        suffix: 'km',
        helper: _odometerHint(l10n),
        kind: VehicleFieldKind.integer,
        validator: (v) => FuelLogValidators.odometer(l10n, v),
        serverError: _invalidFields.contains('odometerKm')
            ? l10n.fuelLogOdometerConflict
            : null,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.fuelLogFullTank),
        subtitle: Text(l10n.fuelLogFullTankHint),
        value: _isFullTank,
        onChanged: (value) => _change(() => _isFullTank = value),
      ),
      const SizedBox(height: 16),
      SubmitButton(label: l10n.save, busy: _busy, onPressed: _save),
    ];
  }
}

/// Dokununca tarih seçici açan, yazılamayan alan.
class _DateField extends StatelessWidget {
  final String label;
  final String text;
  final String? error;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.text,
    required this.error,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              errorText: error,
              suffixIcon: const Icon(Icons.calendar_today_outlined),
            ),
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
      );
}
