// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../models/user_vehicle.dart';
import '../providers/user_vehicles_provider.dart';
import '../utils/fuel_type_rules.dart';
import '../utils/vehicle_format.dart';
import '../widgets/consumption_editor.dart';
import '../widgets/vehicle_form_field.dart';

/// S09 Araç düzenle.
class VehicleEditScreen extends ConsumerStatefulWidget {
  final UserVehicle vehicle;

  const VehicleEditScreen({super.key, required this.vehicle});

  @override
  ConsumerState<VehicleEditScreen> createState() => _VehicleEditScreenState();
}

class _VehicleEditScreenState extends ConsumerState<VehicleEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nickname = TextEditingController();
  final _price = TextEditingController();
  final _percent = TextEditingController();
  final _city = TextEditingController();
  final _highway = TextEditingController();

  late String _fuelType = widget.vehicle.activeFuelType;
  late bool _isPrimary = widget.vehicle.isPrimary;
  late ConsumptionMode _mode;
  late Object _saved;
  bool _initialized = false;
  bool _busy = false;
  Set<String> _invalidFields = const {};

  List<TextEditingController> get _controllers =>
      [_nickname, _price, _percent, _city, _highway];

  /// Sayılar dile göre biçimlendiği için `initState` yerine burada doldurulur.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final l10n = AppLocalizations.of(context);
    final vehicle = widget.vehicle;
    _nickname.text = vehicle.nickname ?? '';
    _price.text = decimalText(l10n, vehicle.customFuelPrice);
    _percent.text = decimalText(l10n, vehicle.consumptionAdjustmentPercent);
    _city.text = decimalText(l10n, vehicle.customConsumptionCityL100km);
    _highway.text = decimalText(l10n, vehicle.customConsumptionHighwayL100km);
    _mode = vehicle.consumptionAdjustmentPercent != null
        ? ConsumptionMode.percent
        : vehicle.customConsumptionCityL100km != null ||
                vehicle.customConsumptionHighwayL100km != null
            ? ConsumptionMode.custom
            : ConsumptionMode.factory;
    _saved = _snapshot();
    for (final controller in _controllers) {
      controller.addListener(_onEdited);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Kaydedilecek içerik; seçili olmayan tüketim modunun metni sayılmaz.
  Object _snapshot() => (
        _nickname.text.trim(),
        _fuelType,
        _price.text.trim(),
        _mode,
        _mode == ConsumptionMode.percent ? _percent.text.trim() : '',
        _mode == ConsumptionMode.custom ? _city.text.trim() : '',
        _mode == ConsumptionMode.custom ? _highway.text.trim() : '',
      );

  bool get _isDirty => _snapshot() != _saved;

  void _onEdited() => setState(() => _invalidFields = const {});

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

  /// İstek sürerken ekranı kilitler; hatayı snackbar'da gösterir.
  Future<void> _guard(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      setState(() => _invalidFields = ApiException.from(e).fields.toSet());
      showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _closeWithMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    Navigator.pop(context);
  }

  Future<void> _save() async {
    if (!validateForm(_formKey)) return;
    await _guard(() async {
      double? when(ConsumptionMode mode, TextEditingController controller) =>
          _mode == mode ? parseDecimal(controller.text) : null;
      await ref.read(userVehiclesProvider.notifier).updateVehicle(
            widget.vehicle.id,
            nickname: textOrNull(_nickname.text),
            activeFuelType: _fuelType,
            customFuelPrice: parseDecimal(_price.text),
            consumptionAdjustmentPercent:
                when(ConsumptionMode.percent, _percent),
            customConsumptionCityL100km: when(ConsumptionMode.custom, _city),
            customConsumptionHighwayL100km:
                when(ConsumptionMode.custom, _highway),
          );
      if (mounted) _closeWithMessage(AppLocalizations.of(context).saved);
    });
  }

  Future<void> _makePrimary() => _guard(() async {
        await ref
            .read(userVehiclesProvider.notifier)
            .setPrimary(widget.vehicle.id);
        if (mounted) setState(() => _isPrimary = true);
      });

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.vehicleDelete,
      message: l10n.deleteConfirm(widget.vehicle.displayName),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _guard(() async {
      await ref.read(userVehiclesProvider.notifier).delete(widget.vehicle.id);
      if (mounted) _closeWithMessage(l10n.vehicleDeleted);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final trim = widget.vehicle.trim;
    final fuels = allowedActiveFuels(trim.engineFuelType);

    return PopScope(
      canPop: !_isDirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.vehicleEditTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete_outline),
              color: theme.colorScheme.error,
              tooltip: l10n.vehicleDelete,
              onPressed: _busy ? null : _delete,
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUnfocus,
          child: AuthFormBody(
            children: [
              Text(widget.vehicle.catalogName,
                  style: theme.textTheme.titleLarge),
              Text(trim.displayName),
              const SizedBox(height: 16),
              VehicleFormField(
                controller: _nickname,
                label: l10n.vehicleNickname,
                maxLength: 100,
                serverError: serverFieldError(l10n, _invalidFields, 'nickname'),
              ),
              Text(l10n.vehicleActiveFuel, style: theme.textTheme.titleMedium),
              RadioGroup<String>(
                groupValue: _fuelType,
                onChanged: (v) {
                  if (v != null) setState(() => _fuelType = v);
                },
                child: Column(
                  children: [
                    for (final fuel in fuels)
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: fuel,
                        title: Text(fuelTypeLabel(l10n, fuel)),
                        secondary: Icon(fuelTypeIcon(fuel)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              VehicleFormField(
                controller: _price,
                label: l10n.vehicleCustomPrice,
                helper: l10n.vehicleCustomPriceHint,
                suffix: _fuelType == 'electric' ? '₺/kWh' : '₺/L',
                kind: VehicleFieldKind.decimal,
                serverError:
                    serverFieldError(l10n, _invalidFields, 'customFuelPrice'),
                validator: (v) => VehicleValidators.positive(l10n, v,
                    max: VehicleValidators.maxFuelPrice),
              ),
              Text(l10n.consumptionTitle, style: theme.textTheme.titleMedium),
              ConsumptionEditor(
                trim: trim,
                mode: _mode,
                onModeChanged: (mode) => setState(() => _mode = mode),
                percent: _percent,
                city: _city,
                highway: _highway,
                invalidFields: _invalidFields,
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.vehiclePrimary),
                subtitle: Text(_isPrimary
                    ? l10n.vehiclePrimaryLocked
                    : l10n.vehiclePrimaryHint),
                value: _isPrimary,
                onChanged: _isPrimary || _busy ? null : (_) => _makePrimary(),
              ),
              const SizedBox(height: 16),
              SubmitButton(label: l10n.save, busy: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
