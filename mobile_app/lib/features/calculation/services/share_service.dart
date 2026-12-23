import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../models/geo_point.dart';
import '../models/route_cost_result.dart';
import '../models/trip_form.dart';
import '../utils/trip_format.dart';

/// Uygulama dışına açılan eylemler; testte sahtesi verilir.
abstract interface class ExternalActions {
  Future<void> shareText(String text);

  /// Bağlantı açılamazsa `false`.
  Future<bool> openUrl(Uri url);
}

final externalActionsProvider =
    Provider<ExternalActions>((ref) => const DeviceExternalActions());

final shareServiceProvider = Provider<ShareService>(
    (ref) => ShareService(ref.watch(externalActionsProvider)));

class DeviceExternalActions implements ExternalActions {
  const DeviceExternalActions();

  @override
  Future<void> shareText(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Future<bool> openUrl(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);
}

class ShareService {
  static final Uri mapCopyrightUri =
      Uri.parse('https://www.openstreetmap.org/copyright');

  final ExternalActions _actions;

  ShareService(this._actions);

  Future<void> shareTrip(
    AppLocalizations l10n,
    TripForm trip,
    RouteCostResult result,
  ) =>
      _actions.shareText(tripText(l10n, trip, result));

  Future<bool> openGoogleMaps(TripForm trip) =>
      openLink(googleMapsUri(trip.points));

  Future<bool> openYandexMaps(TripForm trip) =>
      openLink(yandexMapsUri(trip.points));

  Future<bool> openMapCopyright() => openLink(mapCopyrightUri);

  /// Bağlantı açılamazsa `false`.
  Future<bool> openLink(Uri url) async {
    try {
      return await _actions.openUrl(url);
    } catch (_) {
      // Açacak uygulama yoksa eklenti istisna fırlatabilir.
      return false;
    }
  }

  static String _coordinates(GeoPoint point) => '${point.lat},${point.lon}';

  /// [points]: başlangıç, duraklar, varış.
  static Uri googleMapsUri(List<GeoPoint> points) {
    final stops = points.sublist(1, points.length - 1);
    return Uri.parse([
      'https://www.google.com/maps/dir/?api=1',
      'origin=${_coordinates(points.first)}',
      'destination=${_coordinates(points.last)}',
      if (stops.isNotEmpty) 'waypoints=${stops.map(_coordinates).join('|')}',
      'travelmode=driving',
    ].join('&'));
  }

  static Uri yandexMapsUri(List<GeoPoint> points) => Uri.parse(
      'https://yandex.com.tr/harita/?rtext=${points.map(_coordinates).join('~')}&rtt=auto');

  static String _tollsText(AppLocalizations l10n, RouteCostResult result) {
    if (!result.tollsIncluded) return l10n.shareTollsNotIncluded;
    if (result.tolls.isEmpty) {
      return result.tollsPartial ? l10n.shareTollsUnknown : l10n.shareTollsNone;
    }
    final cost = formatMoney(l10n, result.tollCostTl);
    if (result.tollsPartial) return l10n.shareTollsPartial(cost);
    return hasEstimatedToll(result)
        ? l10n.shareTollsEstimated(cost)
        : l10n.shareTolls(cost);
  }

  static String tripText(
    AppLocalizations l10n,
    TripForm trip,
    RouteCostResult result,
  ) {
    final route = trip.points.map((p) => p.displayName).join(' → ');
    final amounts =
        fuelAmounts(l10n, result.fuel).map((a) => a.amount).join(' + ');
    final total = formatMoney(l10n, result.totalCostTl);
    final vehicle = result.vehicle;
    return [
      '${l10n.appTitle} · '
          '${trip.roundTrip ? l10n.shareRoundTrip(route) : route}',
      l10n.shareDistance(
        formatKm(l10n, result.totalDistanceKm),
        formatDuration(l10n, result.durationMin),
      ),
      l10n.shareFuel(amounts, formatMoney(l10n, result.fuelCostTl)),
      _tollsText(l10n, result),
      if (result.passengerCount > 1)
        l10n.shareTotalPerPerson(
          total,
          formatMoney(l10n, result.perPersonTl),
          '${result.passengerCount}',
        )
      else
        l10n.shareTotal(total),
      l10n.shareVehicle(
        vehicle.displayName,
        fuelTypeLabel(l10n, vehicle.activeFuelType),
      ),
    ].join('\n');
  }
}
