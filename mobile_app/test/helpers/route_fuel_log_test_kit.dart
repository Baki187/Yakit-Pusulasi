import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'calculation_test_kit.dart';
import 'fake_http_adapter.dart';

/// Gerçek harf genişlikleri; test yazı tipinde her harf kare genişliğindedir.
Future<void> loadRoboto(WidgetTester tester) => tester.runAsync(() async {
      final fonts =
          '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
      final loader = FontLoader('Roboto');
      for (final weight in ['Regular', 'Medium', 'Bold']) {
        final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    });

Map<String, Object?> _point(GeoPoint p) =>
    {'lat': p.lat, 'lon': p.lon, 'label': p.label};

/// `SavedRouteResponseDto`; [vehicleId] `null` ise araçsız rota.
Map<String, Object?> routeJson({
  int id = 3,
  String name = 'İş yolu',
  int? vehicleId = 1,
  String vehicleName = 'Fiat Egea (2022)',
  int? days,
  bool roundTrip = true,
  int passengers = 2,
}) =>
    {
      'id': id,
      'name': name,
      'origin': _point(kadikoy),
      'stops': [_point(bolu)],
      'destination': _point(kizilay),
      'userVehicleId': vehicleId,
      'vehicle': vehicleId == null
          ? null
          : {'userVehicleId': vehicleId, 'displayName': vehicleName},
      'roundTrip': roundTrip,
      'passengerCount': passengers,
      'daysPerWeek': days,
      'createdAt': '2026-12-01T10:00:00',
      'updatedAt': '2026-12-01T10:00:00',
      'lastUsedAt': '2026-12-19T10:00:00',
      'expiresAt': '2027-03-19T10:00:00',
    };

/// `PUT` gövdesinden sunucunun döndüreceği rota.
Map<String, Object?> routeFromBody(Object? body, {int id = 3}) {
  final json = body as Map<String, dynamic>;
  return routeJson(
    id: id,
    name: json['name'] as String,
    vehicleId: json['userVehicleId'] as int?,
    days: json['daysPerWeek'] as int?,
  );
}

Map<String, Object?> routeSummaryJson(
  int id, {
  String name = 'İş yolu',
  int stops = 1,
  String? vehicle = 'Fiat Egea (2022)',
  int? expiresInDays = 60,
}) {
  final now = DateTime.now();
  return {
    'id': id,
    'name': name,
    'originLabel': 'Kadıköy',
    'destinationLabel': 'Kızılay',
    'stopCount': stops,
    'vehicleName': vehicle,
    'roundTrip': false,
    'daysPerWeek': null,
    'lastUsedAt': '2026-12-19T10:00:00',
    'expiresAt': expiresInDays == null
        ? null
        : DateTime(now.year, now.month, now.day + expiresInDays, 12)
            .toIso8601String(),
  };
}

Map<String, Object?> fuelLogJson(
  int id, {
  int vehicleId = 1,
  String date = '2026-12-10',
  String fuel = 'petrol',
  double liters = 40,
  double cost = 2205,
  int km = 10000,
  bool full = true,
}) =>
    {
      'id': id,
      'userVehicleId': vehicleId,
      'fueledAt': date,
      'fuelType': fuel,
      'liters': liters,
      'unit': fuel == 'electric' ? 'kWh' : 'L',
      'totalCostTl': cost,
      'unitPriceTl': cost / liters,
      'odometerKm': km,
      'isFullTank': full,
      'createdAt': '${date}T10:00:00',
    };

ResponseBody fuelLogPage(
  List<Map<String, Object?>> items, {
  int page = 0,
  int totalPages = 1,
}) =>
    jsonResponse(200, {
      'content': items,
      'page': page,
      'size': 20,
      'totalElements': items.length,
      'totalPages': totalPages,
    });

Map<String, Object?> fuelStatsJson({
  String fuel = 'petrol',
  double? real,
  double? difference,
  bool suggest = false,
}) =>
    {
      'userVehicleId': 1,
      'activeFuelType': fuel,
      'unit': fuel == 'electric' ? 'kWh' : 'L',
      'realConsumption': real,
      'intervalCount': real == null ? 0 : 2,
      'intervalDistanceKm': real == null ? 0 : 1600,
      'effectiveCombinedConsumption': 6.5,
      'differencePercent': difference,
      'suggestApply': suggest,
      'monthly': [
        for (final (month, cost) in [
          ('2026-07', 0),
          ('2026-08', 1200.5),
          ('2026-09', 0),
          ('2026-10', 900),
          ('2026-11', 3100),
          ('2026-12', 2205),
        ])
          {
            'month': month,
            'totalCostTl': cost,
            'totalAmount': 0,
            'logCount': cost == 0 ? 0 : 1,
          },
      ],
    };
