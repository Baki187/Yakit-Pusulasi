/// Yöneticinin değiştirebildiği ayar; aralığı sunucu belirler.
class AppSetting {
  static const String maxVehicles = 'max_vehicles_per_user';
  static const String maxStops = 'max_route_stops';
  static const String fuelPriceMaxAge = 'fuel_price_max_age_days';
  static const String statsRetention = 'calculation_stats_retention_months';

  final String key;
  final int value;
  final int defaultValue;
  final int min;
  final int max;
  final DateTime? updatedAt;
  final String? updatedByName;

  const AppSetting({
    required this.key,
    required this.value,
    required this.defaultValue,
    required this.min,
    required this.max,
    this.updatedAt,
    this.updatedByName,
  });

  factory AppSetting.fromJson(Map<String, dynamic> json) => AppSetting(
        key: json['key'] as String,
        value: json['value'] as int,
        defaultValue: json['defaultValue'] as int,
        min: json['min'] as int,
        max: json['max'] as int,
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? ''),
        updatedByName: json['updatedByName'] as String?,
      );
}
