// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../notification/widgets/notification_bell.dart';
import '../models/geo_point.dart';
import '../models/trip_form.dart';
import '../providers/calculation_provider.dart';
import '../providers/trip_form_provider.dart';
import '../widgets/route_map.dart';
import '../widgets/trip_points_editor.dart';
import '../widgets/trip_price_section.dart';
import '../widgets/vehicle_summary_tile.dart';
import 'address_search_screen.dart';
import 'result_screen.dart';

enum _MapAction { origin, stop, destination }

/// S04 Hesapla: harita ve yolculuk formu.
class CalculateScreen extends ConsumerStatefulWidget {
  const CalculateScreen({super.key});

  @override
  ConsumerState<CalculateScreen> createState() => _CalculateScreenState();
}

class _CalculateScreenState extends ConsumerState<CalculateScreen> {
  static const double _wideBreakpoint = 600;

  /// Bu hatalar geçicidir veya formla ilgili değildir; snackbar'da gösterilir.
  static const Set<String> _snackBarErrors = {
    'TOO_MANY_REQUESTS',
    'FUEL_PRICE_MISSING',
    'FORBIDDEN',
  };

  /// Aynı istekle yeniden denemek sonucu değiştirmez.
  static const Set<String> _finalErrors = {
    'ROUTE_NOT_FOUND',
    'INVALID_REQUEST',
    'RESOURCE_NOT_FOUND',
  };

  // Ekran döndürülünce harita ve kaydırma konumu korunur.
  final _mapKey = GlobalKey();
  final _formKey = GlobalKey();
  final _scrollController = ScrollController();

  TripFormNotifier get _form => ref.read(tripFormProvider.notifier);

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _apply(GeoPoint point, void Function(GeoPoint) set) {
    set(point);
    if (point.label == null) {
      _form.fillLabel(point, AppLocalizations.of(context).localeName);
    }
  }

  Future<void> _pick(
    String title,
    GeoPoint? current,
    void Function(GeoPoint) set,
  ) async {
    final point = await Navigator.push<GeoPoint>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressSearchScreen(title: title, initial: current),
      ),
    );
    if (point != null && mounted) _apply(point, set);
  }

  void _pickStop(int index) {
    final stops = ref.read(tripFormProvider).stops;
    final isNew = index == stops.length;
    _pick(
      AppLocalizations.of(context).tripStop('${index + 1}'),
      isNew ? null : stops[index],
      isNew ? _form.addStop : (point) => _form.setStop(index, point),
    );
  }

  Future<void> _onMapLongPress(GeoPoint point) async {
    final action = await showModalBottomSheet<_MapAction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _MapActionSheet(
        point: point,
        canAddStop: ref.read(canAddStopProvider),
        maxStops: ref.read(appLimitsProvider).maxRouteStops,
      ),
    );
    if (action == null || !mounted) return;
    _apply(
      point,
      switch (action) {
        _MapAction.origin => _form.setOrigin,
        _MapAction.stop => _form.addStop,
        _MapAction.destination => _form.setDestination,
      },
    );
  }

  static bool _showsBanner(Object error) =>
      !_snackBarErrors.contains(ApiException.from(error).code);

  Future<void> _calculate() async {
    final result = await ref.read(calculationProvider.notifier).calculate();
    if (!mounted) return;
    if (result != null) {
      // Açık kalan sonuç, formun sonraki değişikliklerinden etkilenmez.
      final trip = ref.read(tripFormProvider);
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            trip: trip,
            result: result,
            canSave: true,
          ),
        ),
      );
      return;
    }
    final error = ref.read(calculationProvider).error;
    if (error == null) return;
    if (!_showsBanner(error)) {
      showApiErrorSnackBar(context, error);
    } else if (_scrollController.hasClients) {
      // Hata şeridi formun üstündedir.
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = ref.watch(tripFormProvider);
    final calculation = ref.watch(calculationProvider);
    final wide = MediaQuery.sizeOf(context).width >= _wideBreakpoint;

    final map = Stack(
      children: [
        Positioned.fill(
          child: RouteMap(
            key: _mapKey,
            trip: trip,
            legs: calculation.result?.legs ?? const [],
            onLongPress: _onMapLongPress,
          ),
        ),
        const Positioned(
          top: 8,
          right: 8,
          child: NotificationBell(onMap: true),
        ),
      ],
    );
    final form = KeyedSubtree(key: _formKey, child: _formPanel(l10n));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (calculation.serverWaking)
              StatusBanner(
                message: l10n.serverWaking,
                kind: StatusBannerKind.info,
              ),
            Expanded(
              child: wide
                  ? Row(children: [
                      Expanded(child: form),
                      Expanded(child: map),
                    ])
                  : Column(children: [
                      Expanded(flex: 2, child: map),
                      Expanded(flex: 3, child: form),
                    ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formPanel(AppLocalizations l10n) {
    final trip = ref.watch(tripFormProvider);
    final calculation = ref.watch(calculationProvider);
    final canCalculate =
        ref.watch(routeCostRequestProvider.select((r) => r != null));
    final error = calculation.error;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null && _showsBanner(error))
                    StatusBanner(
                      message: apiErrorText(l10n, error),
                      kind: StatusBannerKind.error,
                      actionLabel: l10n.retry,
                      onAction:
                          _finalErrors.contains(ApiException.from(error).code)
                              ? null
                              : _calculate,
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TripPointsEditor(
                          onPickOrigin: () => _pick(
                              l10n.tripOrigin, trip.origin, _form.setOrigin),
                          onPickStop: _pickStop,
                          onPickDestination: () => _pick(l10n.tripDestination,
                              trip.destination, _form.setDestination),
                          onMyLocation: (point) =>
                              _apply(point, _form.setOrigin),
                        ),
                        const Divider(),
                        const VehicleSummaryTile(),
                        const TripPriceSection(),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.tripRoundTrip),
                          value: trip.roundTrip,
                          onChanged: _form.setRoundTrip,
                        ),
                        _PassengerStepper(
                          count: trip.passengerCount,
                          onChanged: _form.setPassengerCount,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SubmitButton(
              label: l10n.calculate,
              busy: calculation.isLoading,
              onPressed: canCalculate ? _calculate : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _PassengerStepper extends StatelessWidget {
  final int count;
  final ValueChanged<int> onChanged;

  const _PassengerStepper({required this.count, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(l10n.tripPassengers, style: theme.bodyLarge)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: l10n.tripPassengersLess,
          onPressed: count > 1 ? () => onChanged(count - 1) : null,
        ),
        Text('$count', style: theme.titleMedium),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          tooltip: l10n.tripPassengersMore,
          onPressed: count < TripForm.maxPassengers
              ? () => onChanged(count + 1)
              : null,
        ),
      ],
    );
  }
}

class _MapActionSheet extends StatelessWidget {
  final GeoPoint point;
  final bool canAddStop;
  final int maxStops;

  const _MapActionSheet({
    required this.point,
    required this.canAddStop,
    required this.maxStops,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(_MapAction action, IconData icon, String label) {
      final enabled = action != _MapAction.stop || canAddStop;
      return ListTile(
        enabled: enabled,
        leading: Icon(icon),
        title: Text(label),
        subtitle: enabled ? null : Text(l10n.tripStopLimit(maxStops)),
        onTap: () => Navigator.pop(context, action),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(point.displayName,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            tile(_MapAction.origin, Icons.trip_origin, l10n.mapMakeOrigin),
            tile(_MapAction.stop, Icons.add_location_alt_outlined,
                l10n.tripAddStop),
            tile(_MapAction.destination, Icons.flag_outlined,
                l10n.mapMakeDestination),
          ],
        ),
      ),
    );
  }
}
