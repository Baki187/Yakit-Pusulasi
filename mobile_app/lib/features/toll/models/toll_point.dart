import 'toll_tariff.dart';

/// Köprü veya tünel tarifesi.
class TollPoint extends TollTariff {
  static const String bridge = 'bridge';
  static const String tunnel = 'tunnel';

  /// [bridge] veya [tunnel].
  final String type;
  final double latitude;
  final double longitude;
  final int detectionRadiusM;

  const TollPoint({
    super.id,
    required super.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.detectionRadiusM,
    required super.priceTl,
    required super.tariffDate,
    required super.active,
    super.updatedAt,
    super.updatedBy,
  });

  factory TollPoint.fromJson(Map<String, dynamic> json) => TollPoint(
        id: json['id'] as int,
        name: json['name'] as String,
        type: json['type'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        detectionRadiusM: json['detectionRadiusM'] as int,
        priceTl: (json['priceTl'] as num).toDouble(),
        tariffDate: DateTime.parse(json['tariffDate'] as String),
        active: json['active'] as bool,
        updatedAt: TollTariff.updatedAtOf(json),
        updatedBy: TollTariff.updatedByOf(json),
      );

  @override
  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'latitude': latitude,
        'longitude': longitude,
        'detectionRadiusM': detectionRadiusM,
        'priceTl': priceTl,
        'tariffDate': TollTariff.isoDate(tariffDate),
        'active': active,
      };

  @override
  TollPoint withActive(bool active) => TollPoint(
        id: id,
        name: name,
        type: type,
        latitude: latitude,
        longitude: longitude,
        detectionRadiusM: detectionRadiusM,
        priceTl: priceTl,
        tariffDate: tariffDate,
        active: active,
        updatedAt: updatedAt,
        updatedBy: updatedBy,
      );
}
