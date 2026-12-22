import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/home_tab.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../calculation/models/geo_point.dart';
import '../../calculation/providers/calculation_provider.dart';
import '../../calculation/providers/trip_form_provider.dart';
import '../../calculation/screens/result_screen.dart';
import '../../calculation/widgets/route_map.dart';
import '../../calculation/widgets/value_row.dart';
import '../../vehicle/providers/selected_vehicle_provider.dart';
import '../../vehicle/providers/user_vehicles_provider.dart';
import '../models/saved_route.dart';
import '../providers/saved_routes_provider.dart';
import '../widgets/days_per_week_selector.dart';
import '../widgets/monthly_cost_card.dart';
import '../widgets/save_route_sheet.dart';
import '../widgets/vehicle_picker_sheet.dart';

/// S13 Rota detayı.
class RouteDetailScreen extends ConsumerStatefulWidget {
  final int routeId;

  const RouteDetailScreen({super.key, required this.routeId});

  @override
  ConsumerState<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends ConsumerState<RouteDetailScreen> {
  static const double _maxContentWidth = 840;

  bool _busy = false;
  bool _calculating = false;
  bool _serverWaking = false;

  SavedRouteNotifier get _notifier =>
      ref.read(savedRouteProvider(widget.routeId).notifier);

  /// İstek sürerken ekranı kilitler; hatayı snackbar'da gösterir.
  Future<void> _guard(
    Future<void> Function() action, {
    VoidCallback? onRetry,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      showApiErrorSnackBar(context, e, onRetry: onRetry);
      if (ApiException.from(e).code == 'ROUTE_VEHICLE_MISSING') {
        // Araç bu ekran açıkken silinmiş; uyarı ve araç seçimi görünsün.
        ref.invalidate(savedRouteProvider(widget.routeId));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickVehicle(SavedRoute route) async {
    final vehicle = await showVehiclePickerSheet(
      context,
      selectedId: route.data.userVehicleId,
    );
    if (vehicle == null ||
        vehicle.id == route.data.userVehicleId ||
        !mounted) {
      return;
    }
    await _guard(() => _notifier.save(
          route.data.withVehicle(vehicle.id),
          vehicleName: vehicle.displayName,
        ));
  }

  Future<void> _calculate() => _guard(() async {
        final timer = Timer(CalculationNotifier.wakingDelay, () {
          if (mounted) setState(() => _serverWaking = true);
        });
        setState(() => _calculating = true);
        try {
          final result = await _notifier.calculate();
          if (!mounted) return;
          final trip =
              ref.read(savedRouteProvider(widget.routeId)).requireValue.toTrip();
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ResultScreen(trip: trip, result: result),
            ),
          );
        } finally {
          timer.cancel();
          if (mounted) {
            setState(() {
              _calculating = false;
              _serverWaking = false;
            });
          }
        }
      }, onRetry: _retryCalculate);

  void _retryCalculate() {
    if (mounted) _calculate();
  }

  void _openInCalculate(SavedRoute route) {
    final vehicle = ref
        .read(userVehiclesProvider)
        .valueOrNull
        ?.where((v) => v.id == route.data.userVehicleId)
        .firstOrNull;
    // Önce araç: araç değişince formdaki özel fiyat silinir.
    if (vehicle != null) {
      ref.read(selectedVehicleProvider.notifier).select(vehicle);
    }
    ref.read(tripFormProvider.notifier).load(route.toTrip());
    ref.read(homeTabProvider.notifier).state = HomeTab.calculate;
    Navigator.popUntil(context, (r) => r.isFirst);
  }

  Future<void> _delete(SavedRoute route) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.routeDelete,
      message: l10n.deleteConfirm(route.data.name),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _guard(() async {
      await ref.read(savedRouteActionsProvider).delete(route.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.routeDeleted)));
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = savedRouteProvider(widget.routeId);
    final value = ref.watch(provider);
    final route = value.valueOrNull;
    final enabled = route != null && !_busy;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.routeDetailTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.routeRename,
            onPressed: enabled
                ? () => showRenameRouteSheet(
                      context,
                      name: route.data.name,
                      onSubmit: (name) =>
                          _notifier.save(route.data.withName(name)),
                    )
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: Theme.of(context).colorScheme.error,
            tooltip: l10n.routeDelete,
            onPressed: enabled ? () => _delete(route) : null,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_serverWaking)
              StatusBanner(
                message: l10n.serverWaking,
                kind: StatusBannerKind.info,
              ),
            Expanded(
              child: AsyncStateView(
                value: value,
                onRetry: () => ref.invalidate(provider),
                data: (route) => AbsorbPointer(
                  absorbing: _busy,
                  child: _content(l10n, route),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(AppLocalizations l10n, SavedRoute route) {
    final data = route.data;
    final hasVehicle = data.userVehicleId != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(data.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _PointsCard(data: data),
              const SizedBox(height: 12),
              if (!hasVehicle) ...[
                StatusBanner(
                  message: l10n.routeVehicleMissing,
                  actionLabel: l10n.vehicleChoose,
                  onAction: () => _pickVehicle(route),
                ),
                const SizedBox(height: 12),
              ],
              _Section(children: [
                if (hasVehicle)
                  ValueRow(
                    label: l10n.resultVehicle,
                    value: route.vehicleName ?? '',
                    onTap: () => _pickVehicle(route),
                  ),
                ValueRow(
                  label: l10n.tripRoundTrip,
                  value: data.roundTrip ? l10n.yes : l10n.no,
                ),
                ValueRow(
                  label: l10n.tripPassengers,
                  value: '${data.passengerCount}',
                ),
                const Divider(),
                DaysPerWeekSelector(
                  label: l10n.routeDays,
                  value: data.daysPerWeek,
                  onChanged: (days) =>
                      _guard(() => _notifier.save(data.withDaysPerWeek(days))),
                ),
              ]),
              const SizedBox(height: 12),
              MonthlyCostCard(
                daysPerWeek: data.daysPerWeek,
                calculation: ref.watch(
                    routeCalculationsProvider.select((all) => all[route.id])),
              ),
              const SizedBox(height: 16),
              SubmitButton(
                label: l10n.routeRecalculate,
                busy: _calculating,
                onPressed: hasVehicle ? _calculate : null,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openInCalculate(route),
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.routeOpenInCalculate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final List<Widget> children;

  const _Section({required this.children});

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );
}

/// Başlangıç, sırayla duraklar ve varış.
class _PointsCard extends StatelessWidget {
  final RouteDraft data;

  const _PointsCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    Widget tile(String mark, String role, GeoPoint point, {bool end = true}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              PointMark(mark: mark, end: end),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(role,
                        style: theme.labelMedium
                            ?.copyWith(color: colors.mutedText)),
                    Text(point.displayName, style: theme.bodyLarge),
                  ],
                ),
              ),
            ],
          ),
        );

    return _Section(children: [
      tile(l10n.tripOriginMark, l10n.tripOrigin, data.origin),
      for (final (i, stop) in data.stops.indexed)
        tile('${i + 1}', l10n.tripStop('${i + 1}'), stop, end: false),
      tile(l10n.tripDestinationMark, l10n.tripDestination, data.destination),
    ]);
  }
}
