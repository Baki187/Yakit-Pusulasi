/// Hesaplamada kullanılan araç ve etkin tüketimi.
class RouteVehicleSummary {
  final int? userVehicleId;
  final int trimId;
  final String displayName;
  final String engineFuelType;
  final String activeFuelType;
  final double? consumptionCity;
  final double? consumptionHighway;

  const RouteVehicleSummary({
    this.userVehicleId,
    required this.trimId,
    required this.displayName,
    required this.engineFuelType,
    required this.activeFuelType,
    this.consumptionCity,
    this.consumptionHighway,
  });

  factory RouteVehicleSummary.fromJson(Map<String, dynamic> json) =>
      RouteVehicleSummary(
        userVehicleId: json['userVehicleId'] as int?,
        trimId: json['trimId'] as int,
        displayName: json['displayName'] as String,
        engineFuelType: json['engineFuelType'] as String,
        activeFuelType: json['activeFuelType'] as String,
        consumptionCity: (json['consumptionCity'] as num?)?.toDouble(),
        consumptionHighway: (json['consumptionHighway'] as num?)?.toDouble(),
      );
}
