// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../calculation/models/route_cost_result.dart';
import '../../calculation/models/trip_form.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/saved_route.dart';
import '../providers/saved_routes_provider.dart';
import 'days_per_week_selector.dart';

/// "Başlangıç → Varış"; ad sınırını aşarsa kısaltılır.
String defaultRouteName(TripForm trip) {
  final name =
      '${trip.origin!.displayName} → ${trip.destination!.displayName}';
  if (name.length <= RouteDraft.maxNameLength) return name;
  var end = RouteDraft.maxNameLength - 1;
  // İki birimlik karakter (ör. emoji) ortadan bölünmez.
  if (name.codeUnitAt(end - 1) & 0xFC00 == 0xD800) end--;
  return '${name.substring(0, end)}…';
}

/// S06'daki hesaplamayı kaydeder; vazgeçilirse veya kaydedilemezse `null`.
Future<SavedRoute?> showSaveRouteSheet(
  BuildContext context,
  WidgetRef ref, {
  required TripForm trip,
  required RouteCostResult result,
}) {
  final l10n = AppLocalizations.of(context);
  final vehicleId = result.vehicle.userVehicleId;
  final actions = ref.read(savedRouteActionsProvider);
  return _showSheet(
    context,
    _RouteSheet<SavedRoute>(
      title: l10n.routeSaveTitle,
      initialName: defaultRouteName(trip),
      showDays: true,
      note: vehicleId == null ? l10n.routeVehicleNotSaved : null,
      onSubmit: (name, days) => actions.create(
        RouteDraft.fromTrip(
          trip,
          name: name,
          userVehicleId: vehicleId,
          daysPerWeek: days,
        ),
        totalCostTl: result.totalCostTl,
      ),
    ),
  );
}

/// [onSubmit] yeni adı kaydeder; hatası sayfada gösterilir.
Future<void> showRenameRouteSheet(
  BuildContext context, {
  required String name,
  required Future<void> Function(String name) onSubmit,
}) =>
    _showSheet<void>(
      context,
      _RouteSheet<void>(
        title: AppLocalizations.of(context).routeRename,
        initialName: name,
        onSubmit: (name, _) => onSubmit(name),
      ),
    );

/// Kayıt sürerken kapanmaması için sürükleyerek kapatma kapalıdır.
Future<T?> _showSheet<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      builder: (_) => sheet,
    );

class _RouteSheet<T> extends StatefulWidget {
  final String title;
  final String initialName;
  final bool showDays;
  final String? note;
  final Future<T> Function(String name, int? daysPerWeek) onSubmit;

  const _RouteSheet({
    required this.title,
    required this.initialName,
    this.showDays = false,
    this.note,
    required this.onSubmit,
  });

  @override
  State<_RouteSheet<T>> createState() => _RouteSheetState<T>();
}

class _RouteSheetState<T> extends State<_RouteSheet<T>> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);
  int? _days;
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  static bool _isNameError(Object error) {
    final exception = ApiException.from(error);
    return exception.code == 'ROUTE_NAME_EXISTS' ||
        exception.fields.contains('name');
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onSubmit(_name.text.trim(), _days);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      if (ApiException.from(e).code == 'ROUTE_LIMIT_REACHED') {
        // Yeniden denemek işe yaramaz; mesaj sayfanın altında kalmasın.
        showApiErrorSnackBar(context, e);
        Navigator.pop(context);
        return;
      }
      setState(() {
        _busy = false;
        _error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    final nameError = error != null && _isNameError(error);
    final note = widget.note;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              16, 24, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.title,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                if (error != null && !nameError) ...[
                  StatusBanner(
                    message: apiErrorText(l10n, error),
                    kind: StatusBannerKind.error,
                  ),
                  const SizedBox(height: 16),
                ],
                VehicleFormField(
                  controller: _name,
                  label: l10n.routeName,
                  maxLength: RouteDraft.maxNameLength,
                  validator: (v) => VehicleValidators.requiredText(l10n, v),
                  serverError: nameError ? apiErrorText(l10n, error) : null,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                ),
                if (widget.showDays) ...[
                  DaysPerWeekSelector(
                    label: l10n.optional(l10n.routeDays),
                    value: _days,
                    onChanged: (days) => setState(() => _days = days),
                  ),
                  const SizedBox(height: 16),
                ],
                if (note != null) ...[
                  StatusBanner(message: note, kind: StatusBannerKind.info),
                  const SizedBox(height: 16),
                ],
                SubmitButton(label: l10n.save, busy: _busy, onPressed: _submit),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
