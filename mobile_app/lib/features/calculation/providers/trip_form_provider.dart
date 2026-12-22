import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config_provider.dart';
import '../../vehicle/providers/selected_vehicle_provider.dart';
import '../models/geo_point.dart';
import '../models/route_cost_request.dart';
import '../models/trip_form.dart';
import '../services/geocoding_api.dart';

final tripFormProvider =
    NotifierProvider<TripFormNotifier, TripForm>(TripFormNotifier.new);

/// Durak sınırı düşürülünce mevcut duraklar kalır, yenisi eklenemez.
final canAddStopProvider = Provider<bool>((ref) =>
    ref.watch(tripFormProvider.select((trip) => trip.stops.length)) <
    ref.watch(appLimitsProvider).maxRouteStops);

/// Form ve araç tamamsa gönderilecek istek, değilse `null`.
final routeCostRequestProvider = Provider<RouteCostRequest?>((ref) {
  final form = ref.watch(tripFormProvider);
  final vehicle = ref.watch(selectedVehicleProvider);
  final origin = form.origin;
  final destination = form.destination;
  if (origin == null || destination == null || vehicle == null) return null;
  if (!vehicle.isSaved && form.hasInvalidFuelPrice) return null;
  return RouteCostRequest(
    origin: origin,
    stops: form.stops,
    destination: destination,
    vehicle: vehicle,
    customFuelPrice: vehicle.isSaved ? null : form.customFuelPrice,
    roundTrip: form.roundTrip,
    passengerCount: form.passengerCount,
  );
});

/// Yalnızca bellekte tutulur; sekme değişince kaybolmaz.
class TripFormNotifier extends Notifier<TripForm> {
  @override
  TripForm build() {
    // Özel fiyat araca ve yakıtına aittir.
    ref.listen(selectedVehicleProvider, (previous, next) {
      if (!isSameVehicle(previous, next)) setCustomFuelPrice('');
    });
    return const TripForm();
  }

  /// Kayıtlı yolculuğu tek adımda yükler; özel fiyat seçili araca ait kalır.
  void load(TripForm trip) => state = trip.copyWith(
        stops: [for (final stop in trip.stops) _unique(stop)],
        customFuelPriceText: state.customFuelPriceText,
      );

  void setOrigin(GeoPoint point) =>
      state = state.withEnds(point, state.destination);

  void setDestination(GeoPoint point) =>
      state = state.withEnds(state.origin, point);

  /// Durak sınırına ulaşıldıysa eklemez.
  void addStop(GeoPoint point) {
    if (state.stops.length >= ref.read(appLimitsProvider).maxRouteStops) return;
    state = state.copyWith(stops: [...state.stops, _unique(point)]);
  }

  void setStop(int index, GeoPoint point) => state = state.copyWith(
      stops: [...state.stops]..[index] = _unique(point));

  void removeStop(int index) =>
      state = state.copyWith(stops: [...state.stops]..removeAt(index));

  /// [newIndex], durak listeden çıkarıldıktan sonraki sıradır.
  void moveStop(int oldIndex, int newIndex) {
    final stops = [...state.stops];
    stops.insert(newIndex, stops.removeAt(oldIndex));
    state = state.copyWith(stops: stops);
  }

  void swapEnds() => state = state.withEnds(state.destination, state.origin);

  void setRoundTrip(bool value) => state = state.copyWith(roundTrip: value);

  void setPassengerCount(int count) => state = state.copyWith(
      passengerCount: count.clamp(1, TripForm.maxPassengers));

  void setCustomFuelPrice(String text) =>
      state = state.copyWith(customFuelPriceText: text);

  /// Etiketsiz noktanın adresini bulur; bulunamazsa koordinat görünmeye
  /// devam eder.
  Future<void> fillLabel(GeoPoint point, String lang) async {
    final String? label;
    try {
      final result = await ref
          .read(geocodingApiProvider)
          .reverse(point.lat, point.lon, lang);
      label = result.label;
    } catch (_) {
      return;
    }
    GeoPoint? fill(GeoPoint? p) =>
        p != null && p.label == null && p.isSamePlace(point)
            ? p.withLabel(label)
            : p;
    state = state.withEnds(
      fill(state.origin),
      fill(state.destination),
      stops: [for (final stop in state.stops) fill(stop)!],
    );
  }

  /// Sıralanabilir liste durakları nesne kimliğiyle ayırır; aynı yer iki kez
  /// eklenince kimlikler çakışmasın.
  static GeoPoint _unique(GeoPoint point) => point.withLabel(point.label);
}
