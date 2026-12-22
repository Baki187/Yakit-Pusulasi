import 'fuel_usage.dart';
import 'route_leg.dart';
import 'route_vehicle_summary.dart';
import 'toll_item.dart';

/// Hesaplama yanıtı.
class RouteCostResult {
  /// Gidiş, varsa dönüş.
  final List<RouteLeg> legs;
  final double totalDistanceKm;
  final double cityKm;
  final double highwayKm;
  final double durationMin;
  final FuelUsage fuel;
  final double fuelCostTl;
  final List<TollItem> tolls;
  final double tollCostTl;

  /// `false`: geçiş ücretleri toplama dahil değildir.
  final bool tollsIncluded;

  /// Rota verisi eksikti; otoyol ücretleri hesaba katılmamış olabilir.
  final bool tollsPartial;
  final double totalCostTl;
  final int passengerCount;
  final double perPersonTl;
  final double co2Kg;

  /// `TAILPIPE_ONLY`: elektrikle gidilen kısım sıfır sayılmıştır.
  final String? co2Note;
  final RouteVehicleSummary vehicle;

  const RouteCostResult({
    required this.legs,
    required this.totalDistanceKm,
    required this.cityKm,
    required this.highwayKm,
    required this.durationMin,
    required this.fuel,
    required this.fuelCostTl,
    required this.tolls,
    required this.tollCostTl,
    required this.tollsIncluded,
    required this.tollsPartial,
    required this.totalCostTl,
    required this.passengerCount,
    required this.perPersonTl,
    required this.co2Kg,
    this.co2Note,
    required this.vehicle,
  });

  factory RouteCostResult.fromJson(Map<String, dynamic> json) {
    double number(String key) => (json[key] as num).toDouble();
    return RouteCostResult(
      legs: [
        for (final leg in json['legs'] as List)
          RouteLeg.fromJson(leg as Map<String, dynamic>),
      ],
      totalDistanceKm: number('totalDistanceKm'),
      cityKm: number('cityKm'),
      highwayKm: number('highwayKm'),
      durationMin: number('durationMin'),
      fuel: FuelUsage.fromJson(json['fuel'] as Map<String, dynamic>),
      fuelCostTl: number('fuelCostTl'),
      tolls: [
        for (final toll in json['tolls'] as List? ?? const [])
          TollItem.fromJson(toll as Map<String, dynamic>),
      ],
      tollCostTl: number('tollCostTl'),
      tollsIncluded: json['tollsIncluded'] as bool? ?? false,
      tollsPartial: json['tollsPartial'] as bool? ?? false,
      totalCostTl: number('totalCostTl'),
      passengerCount: json['passengerCount'] as int,
      perPersonTl: number('perPersonTl'),
      co2Kg: number('co2Kg'),
      co2Note: json['co2Note'] as String?,
      vehicle: RouteVehicleSummary.fromJson(
          json['vehicle'] as Map<String, dynamic>),
    );
  }

  bool get hasNoTailpipeEmission => co2Note == 'TAILPIPE_ONLY' && co2Kg == 0;
}
