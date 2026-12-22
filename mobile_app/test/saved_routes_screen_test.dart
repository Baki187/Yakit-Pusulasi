import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/route/providers/saved_routes_provider.dart';
import 'package:mobile_app/features/route/screens/route_detail_screen.dart';
import 'package:mobile_app/features/route/screens/saved_routes_screen.dart';
import 'package:mobile_app/features/settings/screens/settings_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _list = 'GET /api/me/routes';

void main() {
  Future<AuthTestKit> open(
    WidgetTester tester,
    ResponseBody? Function(RequestOptions) handler,
  ) async {
    final kit = await signedInKit(tester, handler);
    await kit.pump(tester, const SavedRoutesScreen());
    await tester.pumpAndSettle();
    return kit;
  }

  ResponseBody? routes(RequestOptions o, List<Map<String, Object?>> items) =>
      o.path == '/api/me/routes' ? jsonResponse(200, items) : null;

  testWidgets('kart içeriği, silinme uyarısı; dokununca S13', (tester) async {
    await open(
      tester,
      (o) => o.path == '/api/me/routes/1'
          ? jsonResponse(200, routeJson(id: 1))
          : routes(o, [
              routeSummaryJson(1, stops: 2, expiresInDays: 3),
              routeSummaryJson(2, name: 'Yazlık', stops: 0, vehicle: null),
            ]),
    );
    expect(find.text('İş yolu'), findsOneWidget);
    expect(find.text('Kadıköy → Kızılay'), findsNWidgets(2));
    expect(find.text('2 durak · Fiat Egea (2022)'), findsOneWidget);
    expect(find.text('Araç seçilmemiş'), findsOneWidget);
    expect(find.text('Son kullanım: 19 Ara 2026'), findsNWidgets(2));
    expect(find.text('3 gün sonra silinecek'), findsOneWidget);
    expect(find.textContaining('silinecek'), findsOneWidget);
    await tapVisible(tester, find.text('İş yolu'));
    expect(find.byType(RouteDetailScreen), findsOneWidget);
  });

  testWidgets('boş durum; saklama süresine dokununca S19', (tester) async {
    await open(tester, (o) => routes(o, []));
    expect(find.text('Kayıtlı rota yok; bir rota hesaplayıp kaydet'),
        findsOneWidget);
    await tapVisible(
        tester, find.text('Rotaların 3 ay kullanılmazsa silinir'));
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('saklama süresi sınırsızsa bilgi gösterilmez', (tester) async {
    await open(
      tester,
      (o) => o.path == '/api/me'
          ? jsonResponse(200, meJson(routeRetention: 'unlimited'))
          : routes(o, [routeSummaryJson(1, expiresInDays: null)]),
    );
    expect(find.text('İş yolu'), findsOneWidget);
    expect(find.textContaining('silinir'), findsNothing);
    expect(find.textContaining('silinecek'), findsNothing);
  });

  testWidgets('arama 400 ms bekler; sonuçsuz aramanın metni', (tester) async {
    final kit = await open(
      tester,
      (o) => routes(o,
          o.queryParameters['q'] == null ? [routeSummaryJson(1)] : const []),
    );
    expect(kit.server.count(_list), 1);
    await tester.enterText(find.byType(TextField), 'ya');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), 'yaz ');
    await tester.pump(const Duration(milliseconds: 390));
    expect(kit.server.count(_list), 1);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();
    expect(kit.server.count(_list), 2);
    expect(kit.server.requests.last.queryParameters, {'q': 'yaz'});
    expect(find.text('Aramanla eşleşen rota yok'), findsOneWidget);
    await tester.tap(find.byTooltip('Temizle'));
    await tester.pumpAndSettle();
    expect(find.text('İş yolu'), findsOneWidget);
  });

  testWidgets('eski aramanın geç gelen yanıtı yenisini ezmez', (tester) async {
    final slow = Completer<ResponseBody>();
    final kit = await open(tester, (o) => routes(o, []));
    kit.server.handler = (o) => switch (o.queryParameters['q']) {
          'eski' => slow.future,
          _ => jsonResponse(200, [routeSummaryJson(2, name: 'Yeni sonuç')]),
        };
    await tester.enterText(find.byType(TextField), 'eski');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField), 'yeni');
    await tester.pump(const Duration(milliseconds: 500));
    slow.complete(
        jsonResponse(200, [routeSummaryJson(1, name: 'Eski sonuç')]));
    await tester.pumpAndSettle();
    expect(find.text('Yeni sonuç'), findsOneWidget);
    expect(find.text('Eski sonuç'), findsNothing);
  });

  testWidgets('hata ve Tekrar dene; aşağı çekince yenilenir', (tester) async {
    final kit = await open(tester,
        (o) => o.path == '/api/me/routes' ? networkError(o) : null);
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    kit.server.handler = (o) => jsonResponse(200, [routeSummaryJson(1)]);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('İş yolu'), findsOneWidget);
    final before = kit.server.count(_list);
    await tester.fling(find.text('İş yolu'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(kit.server.count(_list), before + 1);
  });

  testWidgets('S13\'teki hesaplama, düzenleme ve silme listeyi yeniler',
      (tester) async {
    final kit = await open(
      tester,
      (o) => switch ('${o.method} ${o.path}') {
        _list => jsonResponse(200, [routeSummaryJson(3)]),
        'GET /api/me/routes/3' => jsonResponse(200, routeJson()),
        'PUT /api/me/routes/3' => jsonResponse(200, routeFromBody(o.data)),
        'DELETE /api/me/routes/3' => jsonResponse(204),
        'POST /api/me/routes/3/calculate' => jsonResponse(
            200, {'result': resultJson(), 'monthlyCostTl': null}),
        _ => null,
      },
    );
    var count = kit.server.count(_list);
    await tapVisible(tester, find.text('İş yolu'));
    await tapVisible(tester, find.text('Güncel fiyatla hesapla'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(kit.server.count(_list), ++count);
    await tapVisible(tester, find.widgetWithText(ChoiceChip, '5'));
    expect(kit.server.count(_list), ++count);

    await tester.tap(find.byTooltip('Rotayı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(find.byType(SavedRoutesScreen), findsOneWidget);
    expect(kit.server.count(_list), ++count);
  });

  testWidgets('oturum kapanınca hesaplama sonuçları temizlenir',
      (tester) async {
    final kit = await open(tester, (o) => routes(o, []));
    kit.container
        .read(routeCalculationsProvider.notifier)
        .put(3, const RouteCalculation(totalCostTl: 100));
    expect(kit.container.read(routeCalculationsProvider), hasLength(1));
    await tester.runAsync(kit.auth.logout);
    expect(kit.container.read(routeCalculationsProvider), isEmpty);
  });
}
