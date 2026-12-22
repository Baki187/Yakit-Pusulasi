// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../../notification/widgets/notification_bell.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/providers/user_vehicles_provider.dart';
import '../models/fuel_log.dart';
import '../models/fuel_stats.dart';
import '../providers/fuel_log_providers.dart';
import '../widgets/fuel_log_tile.dart';
import '../widgets/monthly_spend_chart.dart';
import '../widgets/real_consumption_card.dart';
import 'fuel_log_form_screen.dart';

/// S14 Yakıt defteri.
class FuelLogScreen extends ConsumerWidget {
  /// Aracı olmayan kullanıcıyı Araçlarım sekmesine götürür.
  final VoidCallback onOpenVehicles;

  const FuelLogScreen({super.key, required this.onOpenVehicles});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(fuelLogVehicleProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.fuelLogTitle),
        actions: const [NotificationBell()],
      ),
      floatingActionButton: selected == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(context, selected),
              icon: const Icon(Icons.add),
              label: Text(l10n.fuelLogAdd),
            ),
      body: SafeArea(
        child: AsyncStateView(
          value: ref.watch(userVehiclesProvider),
          onRetry: () => ref.invalidate(userVehiclesProvider),
          isEmpty: (vehicles) => vehicles.isEmpty,
          empty: EmptyView(
            message: l10n.vehiclesNeeded,
            actionLabel: l10n.tabVehicles,
            onAction: onOpenVehicles,
          ),
          data: (vehicles) {
            final vehicle = selected ?? vehicles.first;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: _VehicleSelector(vehicles: vehicles, value: vehicle),
                ),
                Expanded(
                  child: _VehicleLogs(key: ValueKey(vehicle.id), vehicle: vehicle),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

void _openForm(BuildContext context, UserVehicle vehicle, [FuelLog? log]) =>
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => FuelLogFormScreen(vehicle: vehicle, log: log),
      ),
    );

class _VehicleSelector extends ConsumerWidget {
  final List<UserVehicle> vehicles;
  final UserVehicle value;

  const _VehicleSelector({required this.vehicles, required this.value});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DropdownButtonFormField<int>(
      // Alan başlangıç değerini saklar; araç silinince yeniden oluşturulur.
      key: ValueKey(value.id),
      initialValue: value.id,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context).resultVehicle,
        prefixIcon: const Icon(Icons.directions_car_outlined),
      ),
      items: [
        for (final vehicle in vehicles)
          DropdownMenuItem(
            value: vehicle.id,
            child: Text(vehicle.displayName, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) =>
          ref.read(fuelLogVehicleIdProvider.notifier).state = id,
    );
  }
}

/// Seçili aracın istatistikleri ve kayıtları.
class _VehicleLogs extends ConsumerStatefulWidget {
  final UserVehicle vehicle;

  const _VehicleLogs({super.key, required this.vehicle});

  @override
  ConsumerState<_VehicleLogs> createState() => _VehicleLogsState();
}

class _VehicleLogsState extends ConsumerState<_VehicleLogs> {
  /// Listenin son satırı "Kayıt ekle" düğmesinin altında kalmasın.
  static const double _fabSpace = 88;

  bool _applying = false;

  int get _vehicleId => widget.vehicle.id;

  void _reload() {
    ref.invalidate(fuelLogsProvider(_vehicleId));
    ref.invalidate(fuelStatsProvider(_vehicleId));
  }

  Future<void> _refresh() async {
    _reload();
    try {
      await Future.wait([
        ref.read(fuelLogsProvider(_vehicleId).future),
        ref.read(fuelStatsProvider(_vehicleId).future),
      ]);
    } catch (_) {
      // Hata ekranda şerit olarak gösterilir.
    }
  }

  Future<void> _loadMore() async {
    try {
      await ref.read(fuelLogsProvider(_vehicleId).notifier).loadMore();
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _apply(FuelStats stats) async {
    final real = stats.realConsumption;
    final effective = stats.effectiveCombinedConsumption;
    if (_applying || real == null || effective == null) return;
    final l10n = AppLocalizations.of(context);
    String text(double value) =>
        formatConsumption(l10n, value, stats.activeFuelType);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.realConsumptionApply,
      message: l10n.realConsumptionApplyMessage(text(effective), text(real)),
    );
    if (!confirmed || !mounted) return;
    setState(() => _applying = true);
    try {
      await ref.read(fuelLogActionsProvider).applyRealConsumption(_vehicleId);
      if (mounted) _showMessage(l10n.realConsumptionApplied);
    } catch (e) {
      if (!mounted) return;
      // Gövdesiz istekte bu kod, yüzdenin sınır dışında kaldığını bildirir.
      ApiException.from(e).code == 'INVALID_REQUEST'
          ? _showMessage(l10n.realConsumptionOutOfRange)
          : showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // İki istek birlikte başlar.
    final stats = ref.watch(fuelStatsProvider(_vehicleId));
    return AsyncStateView(
      value: ref.watch(fuelLogsProvider(_vehicleId)),
      onRetry: _reload,
      data: (logs) => RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, _fabSpace),
          children: [
            ..._statsSection(l10n, stats),
            const SizedBox(height: 16),
            if (logs.items.isEmpty) EmptyView(message: l10n.fuelLogEmpty),
            for (final log in logs.items)
              FuelLogTile(
                key: ValueKey(log.id),
                log: log,
                onTap: () => _openForm(context, widget.vehicle, log),
              ),
            if (logs.hasMore)
              OutlinedButton(
                onPressed: logs.loadingMore ? null : _loadMore,
                child: Text(logs.loadingMore ? l10n.loading : l10n.loadMore),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _statsSection(
    AppLocalizations l10n,
    AsyncValue<FuelStats> value,
  ) {
    final error = value.error;
    final stats = value.valueOrNull;
    final canApply = hasPermission(ref, AppPermission.vehicleOwnManage);
    return [
      if (error != null && !value.isLoading) ...[
        StatusBanner(
          message: apiErrorText(l10n, error),
          kind: StatusBannerKind.error,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(fuelStatsProvider(_vehicleId)),
        ),
        if (stats != null) const SizedBox(height: 12),
      ],
      if (stats != null) ...[
        RealConsumptionCard(
          vehicle: widget.vehicle,
          stats: stats,
          onApply: canApply ? () => _apply(stats) : null,
          applying: _applying,
        ),
        const SizedBox(height: 12),
        MonthlySpendChart(months: stats.monthly),
      ] else if (value.isLoading)
        const _StatsPlaceholder(),
    ];
  }
}

class _StatsPlaceholder extends StatelessWidget {
  const _StatsPlaceholder();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: colors.surfaceAlt,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}
