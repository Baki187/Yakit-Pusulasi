class Brand {
  final int id;
  final String name;
  final String? country;

  const Brand({required this.id, required this.name, this.country});

  factory Brand.fromJson(Map<String, dynamic> json) => Brand(
        id: json['id'] as int,
        name: json['name'] as String,
        country: json['country'] as String?,
      );
}

class CarModel {
  final int id;
  final String name;
  final int? startYear;
  final int? endYear;

  const CarModel({required this.id, required this.name, this.startYear, this.endYear});

  factory CarModel.fromJson(Map<String, dynamic> json) => CarModel(
        id: json['id'] as int,
        name: json['name'] as String,
        startYear: json['startYear'] as int?,
        endYear: json['endYear'] as int?,
      );

  String get yearRange {
    if (startYear == null) return '';
    if (endYear == null) return '$startYear–günümüz';
    return '$startYear–$endYear';
  }
}

class Trim {
  final int id;
  final String? trimName;
  final int? year;
  final int? engineDisplacementCc;
  final int? enginePowerHp;
  final String engineFuelType;
  final double? consumptionCityL100km;
  final double? consumptionHighwayL100km;
  final int? electricRangeKm;

  const Trim({
    required this.id,
    this.trimName,
    this.year,
    this.engineDisplacementCc,
    this.enginePowerHp,
    required this.engineFuelType,
    this.consumptionCityL100km,
    this.consumptionHighwayL100km,
    this.electricRangeKm,
  });

  factory Trim.fromJson(Map<String, dynamic> json) => Trim(
        id: json['id'] as int,
        trimName: json['trimName'] as String?,
        year: json['year'] as int?,
        engineDisplacementCc: json['engineDisplacementCc'] as int?,
        enginePowerHp: json['enginePowerHp'] as int?,
        engineFuelType: json['engineFuelType'] as String,
        consumptionCityL100km: (json['consumptionCityL100km'] as num?)?.toDouble(),
        consumptionHighwayL100km: (json['consumptionHighwayL100km'] as num?)?.toDouble(),
        electricRangeKm: json['electricRangeKm'] as int?,
      );

  String get displayName {
    final parts = <String>[];
    if (year != null) parts.add('$year');
    if (trimName != null && trimName!.isNotEmpty) parts.add(trimName!);
    if (engineDisplacementCc != null) parts.add('${(engineDisplacementCc! / 1000).toStringAsFixed(1)}L');
    if (enginePowerHp != null) parts.add('${enginePowerHp}hp');
    return parts.join(' • ');
  }

  /// Yakıt türüne göre izin verilen aktif yakıt türleri
  List<String> get allowedActiveFuels {
    switch (engineFuelType) {
      case 'diesel':   return ['diesel'];
      case 'petrol':   return ['petrol', 'lpg'];
      case 'electric': return ['electric'];
      case 'phev':     return ['petrol', 'electric'];
      case 'hev':      return ['petrol'];
      default:         return ['petrol'];
    }
  }
}

class UserVehicle {
  final int id;
  final int trimId;
  final String? nickname;
  final String activeFuelType;
  final double? customFuelPrice;
  final bool isPrimary;

  const UserVehicle({
    required this.id,
    required this.trimId,
    this.nickname,
    required this.activeFuelType,
    this.customFuelPrice,
    required this.isPrimary,
  });

  factory UserVehicle.fromJson(Map<String, dynamic> json) => UserVehicle(
        id: json['id'] as int,
        trimId: json['trim']?['id'] as int? ?? json['trimId'] as int,
        nickname: json['nickname'] as String?,
        activeFuelType: json['activeFuelType'] as String,
        customFuelPrice: (json['customFuelPrice'] as num?)?.toDouble(),
        isPrimary: json['isPrimary'] as bool? ?? false,
      );
}

class FuelPrice {
  final String fuelType;
  final double priceTl;

  const FuelPrice({required this.fuelType, required this.priceTl});

  factory FuelPrice.fromJson(Map<String, dynamic> json) => FuelPrice(
        fuelType: json['fuelType'] as String,
        priceTl: (json['priceTl'] as num).toDouble(),
      );

  String get displayName {
    switch (fuelType) {
      case 'petrol':   return 'Benzin';
      case 'diesel':   return 'Dizel';
      case 'lpg':      return 'LPG';
      case 'electric': return 'Elektrik';
      default:         return fuelType;
    }
  }

  String get unit => fuelType == 'electric' ? '₺/kWh' : '₺/L';
}
