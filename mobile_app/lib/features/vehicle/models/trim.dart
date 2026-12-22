/// Katalogdaki donanım.
class Trim {
  /// Henüz kaydedilmemiş form verisinde 0'dır.
  final int id;
  final String? trimName;
  final int? year;
  final int? engineDisplacementCc;
  final int? enginePowerHp;
  final String engineFuelType;

  /// Elektrikli araçta kWh/100 km, diğerlerinde L/100 km.
  final double? consumptionCityL100km;
  final double? consumptionHighwayL100km;

  /// Yalnızca PHEV.
  final double? consumptionElectricKwh100km;
  final int? electricRangeKm;
  final int? co2GKm;
  final String? dataSource;
  final bool verified;

  /// Yalnızca kullanıcı aracının içindeki donanımda doludur.
  final String? brandName;
  final String? modelName;

  const Trim({
    required this.id,
    this.trimName,
    this.year,
    this.engineDisplacementCc,
    this.enginePowerHp,
    required this.engineFuelType,
    this.consumptionCityL100km,
    this.consumptionHighwayL100km,
    this.consumptionElectricKwh100km,
    this.electricRangeKm,
    this.co2GKm,
    this.dataSource,
    this.verified = false,
    this.brandName,
    this.modelName,
  });

  factory Trim.fromJson(Map<String, dynamic> json) => Trim(
        id: json['id'] as int,
        trimName: json['trimName'] as String?,
        year: json['year'] as int?,
        engineDisplacementCc: json['engineDisplacementCc'] as int?,
        enginePowerHp: json['enginePowerHp'] as int?,
        engineFuelType: json['engineFuelType'] as String,
        consumptionCityL100km:
            (json['consumptionCityL100km'] as num?)?.toDouble(),
        consumptionHighwayL100km:
            (json['consumptionHighwayL100km'] as num?)?.toDouble(),
        consumptionElectricKwh100km:
            (json['consumptionElectricKwh100km'] as num?)?.toDouble(),
        electricRangeKm: json['electricRangeKm'] as int?,
        co2GKm: json['co2GKm'] as int?,
        dataSource: json['dataSource'] as String?,
        verified: json['verified'] as bool? ?? false,
        brandName: json['brandName'] as String?,
        modelName: json['modelName'] as String?,
      );

  /// `TrimRequestDto` gövdesi; kaynak ve doğrulama bilgisini sunucu belirler.
  Map<String, dynamic> toJson() => {
        'trimName': trimName,
        'year': year,
        'engineDisplacementCc': engineDisplacementCc,
        'enginePowerHp': enginePowerHp,
        'engineFuelType': engineFuelType,
        'consumptionCityL100km': consumptionCityL100km,
        'consumptionHighwayL100km': consumptionHighwayL100km,
        'consumptionElectricKwh100km': consumptionElectricKwh100km,
        'electricRangeKm': electricRangeKm,
        'co2GKm': co2GKm,
      };

  String get displayName {
    final name = trimName ?? '';
    final cc = engineDisplacementCc;
    final parts = [
      if (year != null) '$year',
      if (name.isNotEmpty) name,
      if (cc != null) '${(cc / 1000).toStringAsFixed(1)}L',
      if (enginePowerHp != null) '${enginePowerHp}hp',
    ];
    return parts.isEmpty ? '#$id' : parts.join(' • ');
  }
}
