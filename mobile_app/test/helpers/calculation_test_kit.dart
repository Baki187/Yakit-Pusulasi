import 'dart:async';
import 'dart:convert';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'package:mobile_app/features/calculation/models/route_cost_result.dart';
import 'package:mobile_app/features/calculation/services/location_service.dart';
import 'package:mobile_app/features/calculation/services/share_service.dart';
import 'package:mobile_app/features/calculation/services/shared_location_listener.dart';
import 'package:mobile_app/features/calculation/widgets/route_map.dart';
import 'package:mobile_app/features/vehicle/models/trim.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';

const kadikoy = GeoPoint(lat: 40.99, lon: 29.03, label: 'Kadıköy');
const bolu = GeoPoint(lat: 40.73, lon: 31.6, label: 'Bolu');
const kizilay = GeoPoint(lat: 39.92, lon: 32.85, label: 'Kızılay');

final guestVehicle = UserVehicle.unsaved(
  trim: const Trim(
    id: 5,
    engineFuelType: 'petrol',
    consumptionCityL100km: 8,
    consumptionHighwayL100km: 5,
  ),
  activeFuelType: 'lpg',
  brandName: 'Ford',
  modelName: 'Focus',
);

Map<String, Object?> geocodeJson(String name, {double lat = 40.99}) => {
      'lat': lat,
      'lon': 29.03,
      'name': name,
      'displayAddress': '$name, Türkiye',
    };

Map<String, Object?> _legJson(String direction) => {
      'direction': direction,
      'distanceKm': 435.45,
      'cityKm': 87.09,
      'highwayKm': 348.36,
      'durationMin': 276,
      'fuelAmount': 22.27,
      'fuelCostTl': 935.51,
      'geometry': [
        [29.03, 40.99],
        [31.6, 40.73],
        [32.85, 39.92],
      ],
    };

Map<String, Object?> tollJson(
  String name,
  double amount, {
  String type = 'BRIDGE',
  bool isReturn = false,
  double? km,
  String date = '2026-07-01',
}) =>
    {
      'name': name,
      'type': type,
      'amountTl': amount,
      'estimated': true,
      'direction': isReturn ? 'RETURN' : 'OUTBOUND',
      'distanceKm': km,
      'tariffDate': date,
    };

/// `docs/prompts/P10` Bölüm 6.4 örneğindeki yolculuk.
Map<String, Object?> resultJson({
  bool roundTrip = true,
  int passengers = 3,
  bool stale = false,
  bool phev = false,
  bool customPrice = false,
  double co2 = 73.94,
  String? co2Note,

  /// `null`: geçiş ücretleri toplama dahil değildir.
  List<Map<String, Object?>>? tolls,
  bool tollsPartial = false,
}) {
  final tollCost = (tolls ?? const [])
      .fold(0.0, (sum, toll) => sum + (toll['amountTl']! as double));
  return {
      'legs': [_legJson('OUTBOUND'), if (roundTrip) _legJson('RETURN')],
      'totalDistanceKm': 870.9,
      'cityKm': 174.18,
      'highwayKm': 696.72,
      'durationMin': 552.0,
      'fuel': {
        'activeFuelType': phev ? 'electric' : 'lpg',
        'amount': phev ? 10.2 : 44.54,
        'unit': phev ? 'kWh' : 'L',
        'electricKwh': phev ? 10.2 : null,
        'petrolL': phev ? 31.5 : null,
        'priceUsed': 42.01,
        'priceSource': customPrice ? 'custom' : 'national',
        'priceUpdatedAt': customPrice ? null : '2026-12-19T10:00:00',
        'priceStale': stale,
        'petrolPriceUsed': phev ? 55.5 : null,
      },
      'fuelCostTl': 1871.03,
      'tolls': tolls ?? const <Object>[],
      'tollCostTl': tollCost,
      'tollsIncluded': tolls != null,
      'tollsPartial': tollsPartial,
      'totalCostTl': 1871.03 + tollCost,
      'passengerCount': passengers,
      'perPersonTl': 623.68,
      'co2Kg': co2,
      'co2Note': co2Note,
      'vehicle': {
        'userVehicleId': null,
        'trimId': 5,
        'displayName': 'Ford Focus 1.6',
        'engineFuelType': phev ? 'phev' : 'petrol',
        'activeFuelType': phev ? 'electric' : 'lpg',
        'consumptionCity': 8.8,
        'consumptionHighway': 5.5,
      },
    };
}

/// Sunucu yanıtı gibi JSON metninden geçirilir.
RouteCostResult parseResult(Map<String, Object?> json) =>
    RouteCostResult.fromJson(
        jsonDecode(jsonEncode(json)) as Map<String, dynamic>);

class FakeLocationService implements LocationService {
  LocationAccess access;

  /// İzin penceresinde verilen yanıt.
  LocationAccess answer;
  bool available;
  int requests = 0;
  int settingsOpened = 0;

  FakeLocationService({
    this.access = LocationAccess.granted,
    this.answer = LocationAccess.granted,
    this.available = true,
  });

  @override
  Future<LocationAccess> checkAccess() async => access;

  @override
  Future<LocationAccess> requestAccess() async {
    requests++;
    return access = answer;
  }

  @override
  Future<GeoPoint> current() async => available
      ? const GeoPoint(lat: 41, lon: 29)
      : throw TimeoutException('konum yok');

  @override
  Future<void> openSettings() async => settingsOpened++;
}

class FakeExternalActions implements ExternalActions {
  final List<String> shared = [];
  final List<Uri> opened = [];
  bool canOpen = true;

  @override
  Future<void> shareText(String text) async => shared.add(text);

  @override
  Future<bool> openUrl(Uri url) async {
    opened.add(url);
    return canOpen;
  }
}

class FakeSharedTextSource implements SharedTextSource {
  final String? initial;
  final controller = StreamController<String>.broadcast();

  FakeSharedTextSource({this.initial});

  @override
  Future<String?> initialText() async => initial;

  @override
  Stream<String> get texts => controller.stream;
}

/// Ağa çıkmayan boş harita karosu.
class _BlankTileProvider extends TileProvider {
  static final _pixel = MemoryImage(base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _pixel;
}

/// Gerçek konum, paylaşım, bağlantı ve karo isteği hiçbir testte yapılmaz.
List<Override> fakeDevice({
  LocationService? location,
  ExternalActions? actions,
  SharedTextSource? sharedTexts,
}) =>
    [
      mapTileProviderFactory.overrideWithValue(_BlankTileProvider.new),
      locationServiceProvider
          .overrideWithValue(location ?? FakeLocationService()),
      externalActionsProvider
          .overrideWithValue(actions ?? FakeExternalActions()),
      sharedTextSourceProvider
          .overrideWithValue(sharedTexts ?? FakeSharedTextSource()),
    ];
