import '../../calculation/models/geo_point.dart';
import '../../calculation/models/trip_form.dart';

/// Rotanın kaydedilen alanları; `POST` ve `PUT` gövdesi (tam değiştirme).
class RouteDraft {
  static const int maxNameLength = 100;

  final String name;
  final GeoPoint origin;
  final List<GeoPoint> stops;
  final GeoPoint destination;

  /// Araç seçilmediyse veya silindiyse `null`.
  final int? userVehicleId;
  final bool roundTrip;
  final int passengerCount;

  /// 1–7; belirtilmediyse `null`.
  final int? daysPerWeek;

  const RouteDraft({
    required this.name,
    required this.origin,
    this.stops = const [],
    required this.destination,
    this.userVehicleId,
    this.roundTrip = false,
    this.passengerCount = 1,
    this.daysPerWeek,
  });

  /// Hesaplanan yolculuktan; başlangıç ve varış dolu olmalıdır.
  RouteDraft.fromTrip(
    TripForm trip, {
    required this.name,
    this.userVehicleId,
    this.daysPerWeek,
  })  : origin = trip.origin!,
        stops = trip.stops,
        destination = trip.destination!,
        roundTrip = trip.roundTrip,
        passengerCount = trip.passengerCount;

  RouteDraft withName(String name) =>
      _copy(name: name, vehicleId: userVehicleId, days: daysPerWeek);

  RouteDraft withDaysPerWeek(int? days) =>
      _copy(vehicleId: userVehicleId, days: days);

  RouteDraft withVehicle(int vehicleId) =>
      _copy(vehicleId: vehicleId, days: daysPerWeek);

  RouteDraft _copy({
    String? name,
    required int? vehicleId,
    required int? days,
  }) =>
      RouteDraft(
        name: name ?? this.name,
        origin: origin,
        stops: stops,
        destination: destination,
        userVehicleId: vehicleId,
        roundTrip: roundTrip,
        passengerCount: passengerCount,
        daysPerWeek: days,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'origin': _pointJson(origin),
        'stops': [for (final stop in stops) _pointJson(stop)],
        'destination': _pointJson(destination),
        'userVehicleId': userVehicleId,
        'roundTrip': roundTrip,
        'passengerCount': passengerCount,
        'daysPerWeek': daysPerWeek,
      };

  /// Kayıtlı rotada etiket zorunludur; yoksa koordinat metni yazılır.
  static Map<String, dynamic> _pointJson(GeoPoint point) =>
      point.withLabel(point.displayName).toJson();
}

class SavedRoute {
  final int id;
  final RouteDraft data;
  final String? vehicleName;

  const SavedRoute({required this.id, required this.data, this.vehicleName});

  factory SavedRoute.fromJson(Map<String, dynamic> json) {
    GeoPoint point(Object? value) =>
        GeoPoint.fromJson(value as Map<String, dynamic>);
    final vehicle = json['vehicle'] as Map<String, dynamic>?;
    return SavedRoute(
      id: json['id'] as int,
      data: RouteDraft(
        name: json['name'] as String,
        origin: point(json['origin']),
        stops: [for (final stop in json['stops'] as List) point(stop)],
        destination: point(json['destination']),
        userVehicleId: vehicle?['userVehicleId'] as int?,
        roundTrip: json['roundTrip'] as bool? ?? false,
        passengerCount: json['passengerCount'] as int? ?? 1,
        daysPerWeek: json['daysPerWeek'] as int?,
      ),
      vehicleName: vehicle?['displayName'] as String?,
    );
  }

  TripForm toTrip() => TripForm(
        origin: data.origin,
        stops: data.stops,
        destination: data.destination,
        roundTrip: data.roundTrip,
        passengerCount: data.passengerCount,
      );
}
