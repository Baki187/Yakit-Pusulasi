import '../../vehicle/utils/vehicle_format.dart';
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

  /// Kaydedilmemiş araç için girilen yakıt fiyatı, yazıldığı gibi; boşsa
  /// güncel fiyat kullanılır.
  final String customFuelPriceText;

  const TripForm({
    this.origin,
    this.stops = const [],
    this.destination,
    this.roundTrip = false,
    this.passengerCount = 1,
    this.customFuelPriceText = '',
  });

  /// Boş veya geçersizse `null`.
  double? get customFuelPrice {
    final price = parseDecimal(customFuelPriceText);
    return VehicleValidators.isPositive(price,
            max: VehicleValidators.maxFuelPrice)
        ? price
        : null;
  }

  bool get hasInvalidFuelPrice =>
      customFuelPriceText.trim().isNotEmpty && customFuelPrice == null;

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
    String? customFuelPriceText,
  }) =>
      withEnds(origin, destination,
          stops: stops,
          roundTrip: roundTrip,
          passengerCount: passengerCount,
          customFuelPriceText: customFuelPriceText);

  /// Başlangıç ve varış `null` da olabilir.
  TripForm withEnds(
    GeoPoint? origin,
    GeoPoint? destination, {
    List<GeoPoint>? stops,
    bool? roundTrip,
    int? passengerCount,
    String? customFuelPriceText,
  }) =>
      TripForm(
        origin: origin,
        stops: stops ?? this.stops,
        destination: destination,
        roundTrip: roundTrip ?? this.roundTrip,
        passengerCount: passengerCount ?? this.passengerCount,
        customFuelPriceText: customFuelPriceText ?? this.customFuelPriceText,
      );

  /// Etiketler dışında aynı mı (etiket hesabı değiştirmez).
  bool hasSameInputs(TripForm other) {
    bool same(GeoPoint? a, GeoPoint? b) =>
        a == null || b == null ? a == b : a.isSamePlace(b);
    if (!same(origin, other.origin) ||
        !same(destination, other.destination) ||
        stops.length != other.stops.length ||
        roundTrip != other.roundTrip ||
        passengerCount != other.passengerCount ||
        customFuelPriceText.trim() != other.customFuelPriceText.trim()) {
      return false;
    }
    for (var i = 0; i < stops.length; i++) {
      if (!same(stops[i], other.stops[i])) return false;
    }
    return true;
  }
}
