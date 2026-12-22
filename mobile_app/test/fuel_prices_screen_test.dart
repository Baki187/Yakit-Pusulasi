import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/widgets/status_banner.dart';
import 'package:mobile_app/features/fuel/providers/fuel_price_providers.dart';
import 'package:mobile_app/features/fuel/screens/fuel_prices_screen.dart';
import 'package:mobile_app/features/fuel/widgets/fuel_price_card.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/fuel_test_kit.dart';

void main() {
  Future<AuthTestKit> open(
    WidgetTester tester,
    Object body, {
    String lang = 'tr',
    Size size = const Size(360, 900),
    bool dark = false,
  }) async {
    final kit = AuthTestKit(handler: (_) => jsonResponse(200, body));
    await kit.pump(tester, const FuelPricesScreen(),
        lang: lang, size: size, dark: dark);
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('dört kart, birimler ve göreli tarih (TR)', (tester) async {
    await open(tester, fuelPricesJson());
    expect(find.byType(FuelPriceCard), findsNWidgets(4));
    for (final text in [
      'Benzin', 'Motorin', 'LPG', 'Elektrik', //
      '55,125 ₺/L', '54,00 ₺/L', '28,50 ₺/L', '9,10 ₺/kWh',
      'Son güncelleme: bugün', 'Son güncelleme: dün',
      'Son güncelleme: 3 gün önce', 'Son güncelleme: 5 gün önce',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(StatusBanner), findsNothing);
  });

  testWidgets('eskime şeridi', (tester) async {
    await open(tester, fuelPricesJson(stale: true));
    expect(
        find.text('Fiyatlar 12 günden eski olabilir; '
            'hesaplamada kendi fiyatını girebilirsin.'),
        findsOneWidget);
  });

  testWidgets('İngilizce', (tester) async {
    await open(tester, fuelPricesJson(stale: true), lang: 'en');
    expect(find.text('₺55.125/L'), findsOneWidget);
    expect(find.text('Last updated: yesterday'), findsOneWidget);
    expect(find.textContaining('more than 12 days old'), findsOneWidget);
  });

  testWidgets('boş liste; aşağı çekince yenilenir', (tester) async {
    final kit = await open(tester, const <Object>[]);
    expect(find.text('Fiyat verisi yok'), findsOneWidget);

    kit.server.handler = (_) => jsonResponse(200, fuelPricesJson());
    kit.container.invalidate(fuelPricesProvider);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    final before = kit.server.count('GET /api/fuel/prices');
    await tester.fling(
        find.byType(FuelPriceCard).first, const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(kit.server.count('GET /api/fuel/prices'), before + 1);
  });

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    testWidgets('taşma yok: ${size.width.toInt()}, metin x2', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await open(tester, fuelPricesJson(stale: true), size: size, dark: true);
      expect(tester.takeException(), isNull);
    });
  }
}
