import 'trim.dart';

class UserVehicle {
  /// Kaydedilmemiş araçta ([isSaved] `false`) anlamsızdır.
  final int id;
  final Trim trim;
  final String? nickname;
  final String activeFuelType;
  final double? customFuelPrice;

  /// Kişisel tüketim: yüzde fark veya doğrudan değer; ikisi birlikte dolu olmaz.
  final double? consumptionAdjustmentPercent;
  final double? customConsumptionCityL100km;
  final double? customConsumptionHighwayL100km;

  /// Sunucunun hesapladığı, hesaplamada kullanılan tüketim.
  final double? effectiveConsumptionCityL100km;
  final double? effectiveConsumptionHighwayL100km;
  final bool isPrimary;
  final DateTime? createdAt;
  final String? brandName;
  final String? modelName;

  /// `false`: misafirin seçimi; yalnızca bellektedir, sunucuda kaydı yoktur.
  final bool isSaved;

  const UserVehicle({
    required this.id,
    required this.trim,
    this.nickname,
    required this.activeFuelType,
    this.customFuelPrice,
    this.consumptionAdjustmentPercent,
    this.customConsumptionCityL100km,
    this.customConsumptionHighwayL100km,
    this.effectiveConsumptionCityL100km,
    this.effectiveConsumptionHighwayL100km,
    required this.isPrimary,
    this.createdAt,
    this.brandName,
    this.modelName,
  }) : isSaved = true;

  UserVehicle.unsaved({
    required this.trim,
    required this.activeFuelType,
    this.nickname,
    this.brandName,
    this.modelName,
  })  : id = 0,
        customFuelPrice = null,
        consumptionAdjustmentPercent = null,
        customConsumptionCityL100km = null,
        customConsumptionHighwayL100km = null,
        effectiveConsumptionCityL100km = trim.consumptionCityL100km,
        effectiveConsumptionHighwayL100km = trim.consumptionHighwayL100km,
        isPrimary = false,
        createdAt = null,
        isSaved = false;

  factory UserVehicle.fromJson(Map<String, dynamic> json) {
    double? number(String key) => (json[key] as num?)?.toDouble();
    final trim = Trim.fromJson(json['trim'] as Map<String, dynamic>);
    return UserVehicle(
      id: json['id'] as int,
      trim: trim,
      nickname: json['nickname'] as String?,
      activeFuelType: json['activeFuelType'] as String,
      customFuelPrice: number('customFuelPrice'),
      consumptionAdjustmentPercent: number('consumptionAdjustmentPercent'),
      customConsumptionCityL100km: number('customConsumptionCityL100km'),
      customConsumptionHighwayL100km: number('customConsumptionHighwayL100km'),
      effectiveConsumptionCityL100km: number('effectiveConsumptionCityL100km'),
      effectiveConsumptionHighwayL100km:
          number('effectiveConsumptionHighwayL100km'),
      isPrimary: json['isPrimary'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      brandName: trim.brandName,
      modelName: trim.modelName,
    );
  }

  int get trimId => trim.id;

  bool get _hasNickname => nickname?.isNotEmpty ?? false;

  /// Marka, model ve yıl; katalog adları çevrilmez.
  String get catalogName {
    if (brandName == null || modelName == null) return trim.displayName;
    final year = trim.year;
    return year == null
        ? '$brandName $modelName'
        : '$brandName $modelName ($year)';
  }

  String get displayName => _hasNickname ? nickname! : catalogName;

  String get subDetails => [
        if (_hasNickname) catalogName,
        if (trim.trimName?.isNotEmpty ?? false) trim.trimName!,
      ].join(' • ');
}
