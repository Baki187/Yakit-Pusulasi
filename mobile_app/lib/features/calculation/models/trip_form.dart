import 'geo_point.dart';

/// Hesapla ekranının girdileri.
class TripForm {
  static const int maxStops = 8;
  static const int maxPassengers = 9;

  final GeoPoint? origin;
  final List<GeoPoint> stops;
  final GeoPoint? destination;
  final bool roundTrip;
  final int passengerCount;

  const TripForm({
    this.origin,
    this.stops = const [],
    this.destination,
    this.roundTrip = false,
    this.passengerCount = 1,
  });

  /// Seçili noktalar: başlangıç, duraklar, varış.
  List<GeoPoint> get points => [
        if (origin != null) origin!,
        ...stops,
        if (destination != null) destination!,
      ];

  bool get canAddStop => stops.length < maxStops;

  TripForm copyWith({
    List<GeoPoint>? stops,
    bool? roundTrip,
    int? passengerCount,
  }) =>
      withEnds(origin, destination,
          stops: stops, roundTrip: roundTrip, passengerCount: passengerCount);

  /// Başlangıç ve varış `null` da olabilir.
  TripForm withEnds(
    GeoPoint? origin,
    GeoPoint? destination, {
    List<GeoPoint>? stops,
    bool? roundTrip,
    int? passengerCount,
  }) =>
      TripForm(
        origin: origin,
        stops: stops ?? this.stops,
        destination: destination,
        roundTrip: roundTrip ?? this.roundTrip,
        passengerCount: passengerCount ?? this.passengerCount,
      );

  /// Etiketler dışında aynı mı (etiket hesabı değiştirmez).
  bool hasSameInputs(TripForm other) {
    bool same(GeoPoint? a, GeoPoint? b) =>
        a == null || b == null ? a == b : a.isSamePlace(b);
    if (!same(origin, other.origin) ||
        !same(destination, other.destination) ||
        stops.length != other.stops.length ||
        roundTrip != other.roundTrip ||
        passengerCount != other.passengerCount) {
      return false;
    }
    for (var i = 0; i < stops.length; i++) {
      if (!same(stops[i], other.stops[i])) return false;
    }
    return true;
  }
}
