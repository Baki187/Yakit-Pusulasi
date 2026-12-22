import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/fuel_log/screens/fuel_log_form_screen.dart';
import 'package:mobile_app/features/fuel_log/screens/fuel_log_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _vehicles = 'GET /api/me/vehicles';
const _stats = 'GET /api/me/vehicles/1/fuel-stats';
const _logs = 'GET /api/me/fuel-logs';
const _apply = 'POST /api/me/vehicles/1/apply-real-consumption';

void main() {
  final applyButton = find.widgetWithText(FilledButton, 'Bu değeri kullan');

  Future<AuthTestKit> open(
    WidgetTester tester, {
    List<Map<String, Object?>>? vehicles,
    Map<String, Object?>? stats,
    List<Map<String, Object?>>? logs,
    ResponseBody? Function(RequestOptions)? override,
    VoidCallback? onOpenVehicles,
    List<String> permissions = userPermissions,
  }) async {
    final kit = await signedInKit(
      tester,
      (o) =>
          override?.call(o) ??
          switch ('${o.method} ${o.path}') {
            _vehicles => jsonResponse(
                200, vehicles ?? [vehicleJson(1, primary: true)]),
            _stats || 'GET /api/me/vehicles/2/fuel-stats' =>
              jsonResponse(200, stats ?? fuelStatsJson()),
            _logs => fuelLogPage(logs ?? [fuelLogJson(1)]),
            _apply => jsonResponse(200, {
                'vehicle': vehicleJson(1, primary: true, percent: 20),
                'appliedAdjustmentPercent': 20,
              }),
            _ => null,
          },
      permissions: permissions,
    );
    await kit.pump(
      tester,
      FuelLogScreen(onOpenVehicles: onOpenVehicles ?? () {}),
      size: const Size(360, 1200),
    );
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('veri yetersiz; kayıt satırı ve aylık grafik', (tester) async {
    final handle = tester.ensureSemantics();
    final kit = await open(tester);
    expect(
        find.text("Gerçek tüketim için en az iki 'depo doldu' kaydı gerekir"),
        findsOneWidget);
    expect(applyButton, findsNothing);
    expect(find.text('10 Ara 2026'), findsOneWidget);
    expect(find.text('2.205,00 ₺'), findsOneWidget);
    expect(find.text('40,00 L · 55,125 ₺/L · 10.000 km'), findsOneWidget);
    expect(find.text('Depo doldu'), findsOneWidget);
    expect(find.text('3.100 ₺'), findsOneWidget);
    expect(find.text('Kas'), findsOneWidget);
    expect(find.bySemanticsLabel('Ağustos 2026: 1.200,50 ₺'), findsOneWidget);
    expect(
        kit.server.requests
            .lastWhere((r) => r.path.endsWith('fuel-stats'))
            .queryParameters,
        {'months': 6});
    expect(
        kit.server.requests
            .lastWhere((r) => r.path == '/api/me/fuel-logs')
            .queryParameters,
        {'vehicleId': 1, 'page': 0, 'size': 20});
    handle.dispose();
  });

  testWidgets('değer var, öneri yok', (tester) async {
    await open(tester, stats: fuelStatsJson(real: 6.7, difference: -3.08));
    expect(find.text('6,7 L/100 km'), findsOneWidget);
    expect(find.text('2 aralık · 1.600 km'), findsOneWidget);
    expect(find.text('Aracın etkin tüketiminden %3,08 az'), findsOneWidget);
    expect(applyButton, findsNothing);
  });

  testWidgets('öneri: onay iki değeri gösterir; uygulanınca araçlar yenilenir',
      (tester) async {
    final kit = await open(tester,
        stats: fuelStatsJson(real: 7.8, difference: 20, suggest: true));
    expect(find.text('Aracın etkin tüketiminden %20 fazla'), findsOneWidget);
    await tapVisible(tester, applyButton);
    expect(find.textContaining('6,5 L/100 km yerine 7,8 L/100 km'),
        findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(kit.server.count(_apply), 0);

    final vehicles = kit.server.count(_vehicles);
    final stats = kit.server.count(_stats);
    await tapVisible(tester, applyButton);
    await tester.tap(find.widgetWithText(FilledButton, 'Onayla'));
    await tester.pumpAndSettle();
    expect(kit.server.count(_apply), 1);
    expect(kit.server.count(_vehicles), vehicles + 1);
    expect(kit.server.count(_stats), greaterThan(stats));
    expect(find.text('Aracın tüketimi güncellendi'), findsOneWidget);
  });

  testWidgets('öneri hataları: sınır dışı ve veri yetersiz', (tester) async {
    var error = errorResponse(400, 'INVALID_REQUEST');
    await open(
      tester,
      stats: fuelStatsJson(real: 30, difference: 361, suggest: true),
      override: (o) => o.path.endsWith('apply-real-consumption') ? error : null,
    );
    Future<void> apply() async {
      await tapVisible(tester, applyButton);
      await tester.tap(find.widgetWithText(FilledButton, 'Onayla'));
      await tester.pumpAndSettle();
    }

    await apply();
    expect(find.textContaining('fabrika değerinden çok farklı'), findsOneWidget);
    error = errorResponse(409, 'REAL_CONSUMPTION_UNAVAILABLE');
    await apply();
    expect(
        find.text("Gerçek tüketim için yeterli 'depo doldu' kaydı yok."),
        findsOneWidget);
  });

  testWidgets('araç yetkisi yoksa öneri düğmesi yok', (tester) async {
    // Araç yetkisi olmayanın araç listesi boştur; defter de açılmaz.
    await open(tester, permissions: const ['FUEL_LOG_OWN_MANAGE']);
    expect(find.text('Önce bir araç ekle'), findsOneWidget);
    expect(applyButton, findsNothing);
  });

  testWidgets('PHEV elektrik modu', (tester) async {
    await open(
      tester,
      vehicles: [
        vehicleJson(1,
            primary: true, fuel: 'phev', activeFuel: 'electric', electric: 16),
      ],
      stats: fuelStatsJson(fuel: 'electric'),
    );
    expect(find.text('Elektrik modunda gerçek tüketim hesaplanmaz'),
        findsOneWidget);
    expect(find.textContaining('en az iki'), findsNothing);
  });

  testWidgets('aracı olmayan kullanıcı Araçlarım\'a yönlendirilir',
      (tester) async {
    var opened = 0;
    final kit = await open(tester,
        vehicles: const [], onOpenVehicles: () => opened++);
    expect(find.text('Önce bir araç ekle'), findsOneWidget);
    expect(find.text('Kayıt ekle'), findsNothing);
    expect(kit.server.count(_logs), 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Araçlarım'));
    expect(opened, 1);
  });

  testWidgets('ana araç varsayılan; seçim değişince o aracın kayıtları',
      (tester) async {
    final kit = await open(tester, vehicles: [
      vehicleJson(2, nickname: 'Aile'),
      vehicleJson(1, primary: true, nickname: 'Şehir'),
    ]);
    int last() => kit.server.requests
        .lastWhere((r) => r.path == '/api/me/fuel-logs')
        .queryParameters['vehicleId'] as int;
    expect(last(), 1);
    await tester.tap(find.text('Şehir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aile').last);
    await tester.pumpAndSettle();
    expect(last(), 2);
  });

  testWidgets('"Daha fazla yükle" ikinci sayfayı ekler; hata listeyi korur',
      (tester) async {
    var fail = true;
    final kit = await open(tester, override: (o) {
      if ('${o.method} ${o.path}' != _logs) return null;
      final page = o.queryParameters['page'] as int;
      if (page == 1 && fail) return errorResponse(500, 'INTERNAL_ERROR');
      return fuelLogPage(
        page == 0
            ? [fuelLogJson(3, km: 30000), fuelLogJson(2, km: 20000)]
            : [fuelLogJson(2, km: 20000), fuelLogJson(1)],
        page: page,
        totalPages: 2,
      );
    });
    await tapVisible(tester, find.text('Daha fazla yükle'));
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
    expect(find.textContaining('30.000 km'), findsOneWidget);
    fail = false;
    await tester.pump(const Duration(seconds: 5));
    await tapVisible(tester, find.text('Daha fazla yükle'));
    expect(find.textContaining('20.000 km'), findsOneWidget);
    expect(find.textContaining('10.000 km'), findsOneWidget);
    expect(find.text('Daha fazla yükle'), findsNothing);
    expect(kit.server.count(_logs), 3);
  });

  testWidgets('boş durum; "Kayıt ekle" S15\'i açar', (tester) async {
    await open(tester, logs: const []);
    expect(find.text('İlk yakıt alımını ekle'), findsOneWidget);
    await tester.tap(find.text('Kayıt ekle'));
    await tester.pumpAndSettle();
    expect(find.byType(FuelLogFormScreen), findsOneWidget);
  });

  testWidgets('istatistik hatası kayıtları engellemez', (tester) async {
    final kit = await open(
      tester,
      override: (o) => o.path.endsWith('fuel-stats') ? networkError(o) : null,
    );
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    expect(find.text('2.205,00 ₺'), findsOneWidget);
    final before = kit.server.count(_stats);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(kit.server.count(_stats), before + 1);
  });

  testWidgets('kayıtlar alınamazsa hata ve Tekrar dene', (tester) async {
    var fail = true;
    await open(
      tester,
      override: (o) => fail && o.path == '/api/me/fuel-logs'
          ? networkError(o)
          : null,
    );
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('2.205,00 ₺'), findsOneWidget);
  });

  testWidgets('kayıt düzenlenince liste ve istatistik yenilenir',
      (tester) async {
    final kit = await open(
      tester,
      override: (o) =>
          o.method == 'PUT' ? jsonResponse(200, fuelLogJson(1)) : null,
    );
    final logs = kit.server.count(_logs);
    final stats = kit.server.count(_stats);
    final vehicles = kit.server.count(_vehicles);
    await tester.tap(find.text('10 Ara 2026'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(find.byType(FuelLogFormScreen), findsNothing);
    expect(kit.server.count(_logs), logs + 1);
    expect(kit.server.count(_stats), stats + 1);
    expect(kit.server.count(_vehicles), vehicles);
  });
}
