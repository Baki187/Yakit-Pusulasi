import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'auth_test_kit.dart';
import 'fake_http_adapter.dart';

const adminPermissions = [
  ...userPermissions,
  'SUGGESTION_REVIEW',
  'CATALOG_MANAGE',
];

Map<String, Object?> trimJson({
  int id = 5,
  String fuel = 'petrol',
  String name = 'Urban',
  double city = 8,
  double highway = 5,
  double? electric,
}) =>
    {
      'id': id,
      'trimName': name,
      'year': 2022,
      'engineFuelType': fuel,
      'consumptionCityL100km': city,
      'consumptionHighwayL100km': highway,
      'consumptionElectricKwh100km': electric,
      'electricRangeKm': electric == null ? null : 50,
      'verified': true,
    };

Map<String, Object?> vehicleJson(
  int id, {
  bool primary = false,
  String? nickname,
  String fuel = 'petrol',
  String activeFuel = 'petrol',
  double? electric,
  double? percent,
  double effectiveCity = 8,
  double effectiveHighway = 5,
}) =>
    {
      'id': id,
      'trim': {
        ...trimJson(fuel: fuel, electric: electric),
        'brandName': 'Fiat',
        'modelName': 'Egea',
      },
      'nickname': nickname,
      'activeFuelType': activeFuel,
      'consumptionAdjustmentPercent': percent,
      'effectiveConsumptionCityL100km': effectiveCity,
      'effectiveConsumptionHighwayL100km': effectiveHighway,
      'isPrimary': primary,
      'createdAt': '2026-12-01T10:00:00',
    };

Map<String, Object?> suggestionJson(
  int id, {
  String status = 'pending',
  String model = 'Duster',
  String? note,
  String? submitter = 'Ayşe',
}) =>
    {
      'id': id,
      'brandName': 'Dacia',
      'modelName': model,
      'year': 2021,
      'engineInfo': '1.3 TCe',
      'fuelType': 'petrol',
      'consumption': {'cityL100km': 7.5, 'highwayL100km': 5.5},
      'status': status,
      'adminNote': note,
      'submittedAt': '2026-12-19T10:00:00',
      'submittedBy':
          submitter == null ? null : {'id': 9, 'displayName': submitter},
    };

ResponseBody suggestionPage(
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

/// Girişli kullanıcı; [handler] `null` dönerse [happyServer] yanıtlar.
Future<AuthTestKit> signedInKit(
  WidgetTester tester,
  ResponseBody? Function(RequestOptions) handler, {
  List<String> permissions = userPermissions,
}) async {
  final kit = AuthTestKit(
    tokens: oldTokens,
    handler: (o) =>
        handler(o) ??
        (o.path == '/api/me'
            ? jsonResponse(200, meJson(permissions: permissions))
            : happyServer(o)),
  );
  await tester.runAsync(kit.auth.bootstrap);
  return kit;
}

/// Son [request] (`METOT /yol`) isteğinin gövdesi.
Object? lastBody(AuthTestKit kit, String request) => kit.server.requests
    .lastWhere((r) => '${r.method} ${r.path}' == request)
    .data;

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  // Odaklanan alan kendini görünür yapmak için kaydırır; önce o biter.
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
