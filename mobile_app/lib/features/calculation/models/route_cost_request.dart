import '../../vehicle/models/user_vehicle.dart';
import 'geo_point.dart';

/// `POST /api/calculate/route-cost` gövdesi.
class RouteCostRequest {
  final GeoPoint origin;
  final List<GeoPoint> stops;
  final GeoPoint destination;
  final UserVehicle vehicle;
  /// Yalnızca kaydedilmemiş araçta; kayıtlı aracın özel fiyatı sunucudadır.
  final double? customFuelPrice;
  final bool roundTrip;
  final int passengerCount;

  const RouteCostRequest({
    required this.origin,
    this.stops = const [],
    required this.destination,
    required this.vehicle,
    this.customFuelPrice,
    this.roundTrip = false,
    this.passengerCount = 1,
  });

  /// Kayıtlı araç kimliğiyle, misafirin seçimi donanım ve yakıtla gönderilir.
  Map<String, dynamic> toJson() => {
        'origin': origin.toJson(),
        'stops': [for (final stop in stops) stop.toJson()],
        'destination': destination.toJson(),
        'vehicle': vehicle.isSaved
            ? {'userVehicleId': vehicle.id}
            : {
                'trimId': vehicle.trimId,
                'activeFuelType': vehicle.activeFuelType,
                if (customFuelPrice != null) 'customFuelPrice': customFuelPrice,
              },
        'roundTrip': roundTrip,
        'passengerCount': passengerCount,
      };
}
