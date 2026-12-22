// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/auth_controller.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/login_required_sheet.dart';
import '../../fuel/screens/fuel_prices_screen.dart';
import '../../route/screens/route_detail_screen.dart';
import '../../route/widgets/save_route_sheet.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../models/route_cost_result.dart';
import '../models/trip_form.dart';
import '../services/share_service.dart';
import '../utils/trip_format.dart';
import '../widgets/cost_breakdown_card.dart';
import '../widgets/route_map.dart';
import '../widgets/value_row.dart';

/// S06 Sonuç.
class ResultScreen extends ConsumerWidget {
  static const double _maxContentWidth = 840;

  final TripForm trip;
  final RouteCostResult result;

  /// Kayıtlı rotadan açılan sonuçta `false`: rota zaten kayıtlıdır.
  final bool canSave;

  const ResultScreen({
    super.key,
    required this.trip,
    required this.result,
    this.canSave = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resultTitle)),
      body: SafeArea(
        child: Column(
          children: [
            if (result.fuel.priceStale)
              StatusBanner(message: l10n.resultPriceStale),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: _maxContentWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Total(result: result),
                        const SizedBox(height: 16),
                        CostBreakdownCard(result: result),
                        const SizedBox(height: 12),
                        _DistanceCard(result: result),
                        const SizedBox(height: 12),
                        _FuelCard(result: result),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 240,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: RouteMap(trip: trip, legs: result.legs),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (canSave) _SaveButton(trip: trip, result: result),
                        _Actions(trip: trip, result: result),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  final RouteCostResult result;

  const _Total({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final muted = colors.mutedText;
    return Column(
      children: [
        Text(l10n.resultTotal,
            style: theme.textTheme.titleMedium?.copyWith(color: muted)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatMoney(l10n, result.totalCostTl),
            style: theme.textTheme.displayMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (result.passengerCount > 1)
          ValueRow(
            label: l10n.resultPerPerson('${result.passengerCount}'),
            value: formatMoney(l10n, result.perPersonTl),
          ),
      ],
    );
  }
}

class _DistanceCard extends StatelessWidget {
  final RouteCostResult result;

  const _DistanceCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final city = Theme.of(context).colorScheme.primary;
    final colors = context.appColors;
    final highway = colors.chart2;
    final sum = result.cityKm + result.highwayKm;
    final cityPercent = sum == 0 ? 0 : (result.cityKm / sum * 100).round();
    final hasReturn = result.legs.length > 1;
    return _ResultCard(children: [
      ValueRow(
        label: l10n.resultDistance,
        value: formatKm(l10n, result.totalDistanceKm),
      ),
      if (sum > 0) ...[
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: (result.cityKm * 1000).round(),
                  child: ColoredBox(color: city),
                ),
                Expanded(
                  flex: (result.highwayKm * 1000).round(),
                  child: ColoredBox(color: highway),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            _Legend(
              color: city,
              text: l10n.resultRoadShare(l10n.consumptionCity,
                  formatKm(l10n, result.cityKm), '$cityPercent'),
            ),
            _Legend(
              color: highway,
              text: l10n.resultRoadShare(l10n.consumptionHighway,
                  formatKm(l10n, result.highwayKm), '${100 - cityPercent}'),
            ),
          ],
        ),
        const SizedBox(height: 4),
      ],
      ValueRow(
        label: l10n.resultDuration,
        value: formatDuration(l10n, result.durationMin),
      ),
      if (hasReturn) ...[
        const Divider(),
        for (final leg in result.legs)
          ValueRow(
            label: leg.isReturn ? l10n.resultReturn : l10n.resultOutbound,
            detail: '${formatKm(l10n, leg.distanceKm)} · '
                '${formatDuration(l10n, leg.durationMin)}',
            value: formatMoney(l10n, leg.fuelCostTl),
          ),
      ],
    ]);
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;

  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      );
}

class _FuelCard extends StatelessWidget {
  final RouteCostResult result;

  const _FuelCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fuel = result.fuel;
    final vehicle = result.vehicle;
    final petrolPrice = fuel.petrolPriceUsed;
    final updatedAt = fuel.priceUpdatedAt;
    final national = updatedAt == null
        ? l10n.resultPriceNational
        : l10n.resultPriceNationalDate(formatDate(l10n, updatedAt));
    return _ResultCard(children: [
      ValueRow(
        label: l10n.resultVehicle,
        value: vehicle.displayName,
        // Şehir içi ve otoyol değerleri PHEV'de benzine aittir.
        detail: consumptionText(
          l10n,
          city: vehicle.consumptionCity,
          highway: vehicle.consumptionHighway,
          electric: vehicle.engineFuelType == 'electric',
        ),
      ),
      for (final used in fuelAmounts(l10n, fuel))
        ValueRow(
          label: fuelTypeLabel(l10n, used.fuelType),
          value: used.amount,
        ),
      ValueRow(
        label: l10n.resultPrice,
        detail: fuel.isCustomPrice ? l10n.resultPriceCustom : national,
        value: formatUnitPrice(l10n, fuel.priceUsed, fuel.unit),
        onTap: () => FuelPricesScreen.open(context),
      ),
      if (petrolPrice != null)
        ValueRow(
          label: l10n.resultPrice,
          detail: l10n.fuelPetrol,
          value: formatUnitPrice(l10n, petrolPrice, 'L'),
          onTap: () => FuelPricesScreen.open(context),
        ),
      if (result.hasNoTailpipeEmission)
        ValueRow(label: l10n.resultCo2, value: l10n.resultNoEmission)
      else
        ValueRow(
          label: l10n.resultCo2,
          value: formatCo2(l10n, result.co2Kg),
          estimated: true,
        ),
    ]);
  }
}

class _ResultCard extends StatelessWidget {
  final List<Widget> children;

  const _ResultCard({required this.children});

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

/// Misafirde de görünür; dokununca önce giriş istenir.
class _SaveButton extends ConsumerStatefulWidget {
  final TripForm trip;
  final RouteCostResult result;

  const _SaveButton({required this.trip, required this.result});

  @override
  ConsumerState<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends ConsumerState<_SaveButton> {
  bool _saved = false;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final signedIn =
        await requireSignIn(context, ref, message: l10n.routeLoginMessage);
    if (!signedIn || !mounted) return;
    if (!ref.read(permissionProvider).contains(AppPermission.routeOwnManage)) {
      return;
    }
    final route = await showSaveRouteSheet(
      context,
      ref,
      trip: widget.trip,
      result: widget.result,
    );
    if (route == null || !mounted) return;
    setState(() => _saved = true);
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.saved),
        persist: false,
        action: SnackBarAction(
          label: l10n.view,
          onPressed: () => navigator.push(MaterialPageRoute<void>(
            builder: (_) => RouteDetailScreen(routeId: route.id),
          )),
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isGuest =
        ref.watch(authControllerProvider.select((s) => s is AuthGuest));
    if (!isGuest && !hasPermission(ref, AppPermission.routeOwnManage)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FilledButton.icon(
        onPressed: _saved ? null : _save,
        icon: Icon(_saved ? Icons.check : Icons.bookmark_add_outlined),
        label: Text(_saved ? l10n.saved : l10n.save),
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  final TripForm trip;
  final RouteCostResult result;

  const _Actions({required this.trip, required this.result});

  static void _showMessage(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final service = ref.read(shareServiceProvider);

    Future<void> share() async {
      try {
        await service.shareTrip(l10n, trip, result);
      } catch (_) {
        if (context.mounted) _showMessage(context, l10n.shareFailed);
      }
    }

    Future<void> openMaps(Future<bool> Function(TripForm) open) async {
      final opened = await open(trip);
      if (!opened && context.mounted) {
        _showMessage(context, l10n.openMapsFailed);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: share,
          icon: const Icon(Icons.share_outlined),
          label: Text(l10n.share),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => openMaps(service.openGoogleMaps),
          icon: const Icon(Icons.map_outlined),
          label: Text(l10n.openInGoogleMaps),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => openMaps(service.openYandexMaps),
          icon: const Icon(Icons.map_outlined),
          label: Text(l10n.openInYandexMaps),
        ),
      ],
    );
  }
}
