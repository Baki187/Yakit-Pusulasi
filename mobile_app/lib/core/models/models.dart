import 'package:latlong2/latlong.dart';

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
