import 'package:latlong2/latlong.dart';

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
  /// Kaydedilmemiş araçta ([isSaved] `false`) anlamsızdır.
  final int id;
  final int trimId;
  final String? nickname;
  final String activeFuelType;
  final double? customFuelPrice;
  final bool isPrimary;
  final String? brandName;
  final String? modelName;
  final String? trimName;
  final int? year;

  /// `false`: misafirin seçimi; yalnızca bellektedir, sunucuda kaydı yoktur.
  final bool isSaved;

  const UserVehicle({
    required this.id,
    required this.trimId,
    this.nickname,
    required this.activeFuelType,
    this.customFuelPrice,
    required this.isPrimary,
    this.brandName,
    this.modelName,
    this.trimName,
    this.year,
  }) : isSaved = true;

  UserVehicle.unsaved({
    required Trim trim,
    required this.activeFuelType,
    this.nickname,
    this.brandName,
    this.modelName,
  })  : id = 0,
        trimId = trim.id,
        customFuelPrice = null,
        isPrimary = false,
        trimName = trim.trimName,
        year = trim.year,
        isSaved = false;

  factory UserVehicle.fromJson(Map<String, dynamic> json) => UserVehicle(
        id: json['id'] as int,
        trimId: json['trim']?['id'] as int? ?? json['trimId'] as int,
        nickname: json['nickname'] as String?,
        activeFuelType: json['activeFuelType'] as String,
        customFuelPrice: (json['customFuelPrice'] as num?)?.toDouble(),
        isPrimary: json['isPrimary'] as bool? ?? false,
        brandName: json['trim']?['brandName'] as String?,
        modelName: json['trim']?['modelName'] as String?,
        trimName: json['trim']?['trimName'] as String?,
        year: json['trim']?['year'] as int?,
      );

  String get displayName {
    if (nickname != null && nickname!.isNotEmpty) {
      return nickname!;
    }
    if (brandName != null && modelName != null) {
      final yearStr = year != null ? ' ($year)' : '';
      return '$brandName $modelName$yearStr';
    }
    return 'Araç #$id';
  }

  String get subDetails {
    final parts = <String>[];
    if (brandName != null && modelName != null && nickname != null && nickname!.isNotEmpty) {
      final yearStr = year != null ? ' ($year)' : '';
      parts.add('$brandName $modelName$yearStr');
    }
    if (trimName != null && trimName!.isNotEmpty) {
      parts.add(trimName!);
    }
    return parts.join(' • ');
  }
}

/// Tarihi Türkçe biçimde yazar: 06.07.2026
String formatTrDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

class FuelPrice {
  final String fuelType;
  final double priceTl;
  final DateTime? updatedAt;

  /// true ise fiyat backend'deki süreden (varsayılan 7 gün) eski
  final bool stale;

  const FuelPrice({
    required this.fuelType,
    required this.priceTl,
    this.updatedAt,
    this.stale = false,
  });

  factory FuelPrice.fromJson(Map<String, dynamic> json) => FuelPrice(
        fuelType: json['fuelType'] as String,
        priceTl: (json['priceTl'] as num).toDouble(),
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String)
            : null,
        stale: json['stale'] as bool? ?? false,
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

class RouteCostRequest {
  final double originLat;
  final double originLon;
  final double destinationLat;
  final double destinationLon;
  final int trimId;
  final String activeFuelType;
  final double? customFuelPrice;
  final bool roundTrip;

  const RouteCostRequest({
    required this.originLat,
    required this.originLon,
    required this.destinationLat,
    required this.destinationLon,
    required this.trimId,
    required this.activeFuelType,
    this.customFuelPrice,
    required this.roundTrip,
  });

  Map<String, dynamic> toJson() => {
        'origin': {'lat': originLat, 'lon': originLon},
        'destination': {'lat': destinationLat, 'lon': destinationLon},
        'trimId': trimId,
        'activeFuelType': activeFuelType,
        if (customFuelPrice != null) 'customFuelPrice': customFuelPrice,
        'roundTrip': roundTrip,
      };
}

class OsrmSegment {
  final String type;
  final double distanceKm;

  const OsrmSegment({required this.type, required this.distanceKm});

  factory OsrmSegment.fromJson(Map<String, dynamic> json) => OsrmSegment(
        type: json['type'] as String,
        distanceKm: (json['distanceKm'] as num).toDouble(),
      );
}

class RouteLegCost {
  final double totalDistanceKm;
  final double cityKm;
  final double highwayKm;
  final double estimatedFuelL;

  /// Yalnızca PHEV elektrik modu: elektrikle (kWh) ve menzil bitince benzinle (L) harcanan
  final double? electricKwh;
  final double? petrolL;
  final double totalCostTL;
  final List<OsrmSegment> segments;
  final List<LatLng> routeGeometry;

  const RouteLegCost({
    required this.totalDistanceKm,
    required this.cityKm,
    required this.highwayKm,
    required this.estimatedFuelL,
    this.electricKwh,
    this.petrolL,
    required this.totalCostTL,
    required this.segments,
    required this.routeGeometry,
  });

  factory RouteLegCost.fromJson(Map<String, dynamic> json) => RouteLegCost(
        totalDistanceKm: (json['totalDistanceKm'] as num).toDouble(),
        cityKm: (json['cityKm'] as num).toDouble(),
        highwayKm: (json['highwayKm'] as num).toDouble(),
        estimatedFuelL: (json['estimatedFuelL'] as num).toDouble(),
        electricKwh: (json['electricKwh'] as num?)?.toDouble(),
        petrolL: (json['petrolL'] as num?)?.toDouble(),
        totalCostTL: (json['totalCostTL'] as num).toDouble(),
        segments: (json['segments'] as List)
            .map((e) => OsrmSegment.fromJson(e))
            .toList(),
        routeGeometry: (json['routeGeometry'] as List?)
                ?.map((e) => LatLng(
                      (e[1] as num).toDouble(),
                      (e[0] as num).toDouble(),
                    ))
                .toList() ??
            const [],
      );
}

class CombinedCost {
  final double totalDistanceKm;
  final double estimatedFuelL;
  final double? electricKwh; // Yalnızca PHEV elektrik modu
  final double? petrolL;     // Yalnızca PHEV elektrik modu
  final double totalCostTL;

  const CombinedCost({
    required this.totalDistanceKm,
    required this.estimatedFuelL,
    this.electricKwh,
    this.petrolL,
    required this.totalCostTL,
  });

  factory CombinedCost.fromJson(Map<String, dynamic> json) => CombinedCost(
        totalDistanceKm: (json['totalDistanceKm'] as num).toDouble(),
        estimatedFuelL: (json['estimatedFuelL'] as num).toDouble(),
        electricKwh: (json['electricKwh'] as num?)?.toDouble(),
        petrolL: (json['petrolL'] as num?)?.toDouble(),
        totalCostTL: (json['totalCostTL'] as num).toDouble(),
      );
}

class RouteCostResponse {
  final RouteLegCost outbound;
  final RouteLegCost? returnLeg;
  final CombinedCost? combined;
  final double fuelPriceUsed;
  final String fuelPriceSource;
  final DateTime? fuelPriceUpdatedAt;
  final bool fuelPriceStale;

  /// Yalnızca PHEV elektrik modu: menzil sonrası benzin için kullanılan fiyat (₺/L)
  final double? petrolPriceUsed;

  const RouteCostResponse({
    required this.outbound,
    this.returnLeg,
    this.combined,
    required this.fuelPriceUsed,
    required this.fuelPriceSource,
    this.fuelPriceUpdatedAt,
    this.fuelPriceStale = false,
    this.petrolPriceUsed,
  });

  factory RouteCostResponse.fromJson(Map<String, dynamic> json) =>
      RouteCostResponse(
        outbound: RouteLegCost.fromJson(json['outbound']),
        returnLeg: json['returnLeg'] != null
            ? RouteLegCost.fromJson(json['returnLeg'])
            : null,
        combined: json['combined'] != null
            ? CombinedCost.fromJson(json['combined'])
            : null,
        fuelPriceUsed: (json['fuelPriceUsed'] as num).toDouble(),
        fuelPriceSource: json['fuelPriceSource'] as String,
        fuelPriceUpdatedAt: json['fuelPriceUpdatedAt'] != null
            ? DateTime.tryParse(json['fuelPriceUpdatedAt'] as String)
            : null,
        fuelPriceStale: json['fuelPriceStale'] as bool? ?? false,
        petrolPriceUsed: (json['petrolPriceUsed'] as num?)?.toDouble(),
      );
}
