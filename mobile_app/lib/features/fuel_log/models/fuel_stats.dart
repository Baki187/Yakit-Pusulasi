import 'monthly_fuel_summary.dart';

/// Sunucunun hesapladığı gerçek tüketim ve aylık harcama.
class FuelStats {
  final String activeFuelType;

  /// 100 km'deki tüketim; veri yetersizse `null`.
  final double? realConsumption;
  final int intervalCount;
  final int intervalDistanceKm;
  final double? effectiveCombinedConsumption;

  /// Artı değer, aracın etkin tüketiminden fazla yaktığını gösterir.
  final double? differencePercent;
  final bool suggestApply;

  /// Eskiden yeniye.
  final List<MonthlyFuelSummary> monthly;

  const FuelStats({
    required this.activeFuelType,
    this.realConsumption,
    required this.intervalCount,
    required this.intervalDistanceKm,
    this.effectiveCombinedConsumption,
    this.differencePercent,
    required this.suggestApply,
    required this.monthly,
  });

  factory FuelStats.fromJson(Map<String, dynamic> json) {
    double? number(String key) => (json[key] as num?)?.toDouble();
    return FuelStats(
      activeFuelType: json['activeFuelType'] as String,
      realConsumption: number('realConsumption'),
      intervalCount: json['intervalCount'] as int? ?? 0,
      intervalDistanceKm: json['intervalDistanceKm'] as int? ?? 0,
      effectiveCombinedConsumption: number('effectiveCombinedConsumption'),
      differencePercent: number('differencePercent'),
      suggestApply: json['suggestApply'] as bool? ?? false,
      monthly: [
        for (final month in json['monthly'] as List? ?? const [])
          MonthlyFuelSummary.fromJson(month as Map<String, dynamic>),
      ],
    );
  }
}
