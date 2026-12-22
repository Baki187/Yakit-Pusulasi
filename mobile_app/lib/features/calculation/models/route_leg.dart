import 'package:latlong2/latlong.dart';

/// Gidiş veya dönüş.
class RouteLeg {
  final bool isReturn;
  final double distanceKm;
  final double cityKm;
  final double highwayKm;
  final double durationMin;

  /// L; aktif yakıt elektrikse kWh.
  final double fuelAmount;
  final double fuelCostTl;

  /// Yalnızca PHEV elektrik modu.
  final double? electricKwh;
  final double? petrolL;
  final List<LatLng> geometry;

  const RouteLeg({
    required this.isReturn,
    required this.distanceKm,
    required this.cityKm,
    required this.highwayKm,
    required this.durationMin,
    required this.fuelAmount,
    required this.fuelCostTl,
    this.electricKwh,
    this.petrolL,
    required this.geometry,
  });

  factory RouteLeg.fromJson(Map<String, dynamic> json) {
    double number(String key) => (json[key] as num).toDouble();
    return RouteLeg(
      isReturn: json['direction'] == 'RETURN',
      distanceKm: number('distanceKm'),
      cityKm: number('cityKm'),
      highwayKm: number('highwayKm'),
      durationMin: number('durationMin'),
      fuelAmount: number('fuelAmount'),
      fuelCostTl: number('fuelCostTl'),
      electricKwh: (json['electricKwh'] as num?)?.toDouble(),
      petrolL: (json['petrolL'] as num?)?.toDouble(),
      // Sunucu [boylam, enlem] sırasıyla gönderir.
      geometry: [
        for (final point in json['geometry'] as List? ?? const [])
          LatLng((point[1] as num).toDouble(), (point[0] as num).toDouble()),
      ],
    );
  }
}
