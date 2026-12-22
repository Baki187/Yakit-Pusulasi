// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/calculation/widgets/estimated_badge.dart';
import 'package:mobile_app/features/calculation/widgets/value_row.dart';
import 'package:mobile_app/features/fuel/screens/fuel_prices_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _trip = TripForm(origin: kadikoy, stops: [bolu], destination: kizilay);

void main() {
  late FakeExternalActions actions;

  Future<void> open(
    WidgetTester tester,
    Map<String, Object?> json, {
    String lang = 'tr',
  }) async {
    actions = FakeExternalActions();
    final kit = AuthTestKit(device: fakeDevice(actions: actions));
    await kit.pump(
      tester,
      ResultScreen(trip: _trip, result: parseResult(json)),
      lang: lang,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('geçiş notu, kişi başı, gidiş ve dönüş (TR)', (tester) async {
    await open(tester, resultJson());
    expect(find.text('1.871,03 ₺'), findsNWidgets(3));
    expect(
        find.text('Geçiş ücretleri henüz hesaba dahil değil'), findsOneWidget);
    expect(find.text('Kişi başı (3 kişi)'), findsOneWidget);
    expect(find.text('623,68 ₺'), findsOneWidget);
    expect(find.text('Gidiş (yakıt)'), findsOneWidget);
    expect(find.text('Dönüş (yakıt)'), findsOneWidget);
    expect(find.text('870,9 km'), findsOneWidget);
    expect(find.text('Şehir içi: 174,2 km (%20)'), findsOneWidget);
    expect(find.text('Otoyol: 696,7 km (%80)'), findsOneWidget);
    expect(find.text('9 sa 12 dk'), findsOneWidget);
    expect(find.text('44,54 L'), findsOneWidget);
    expect(find.text('Şehir içi 8,8 · Otoyol 5,5 L/100 km'), findsOneWidget);
    expect(find.text('42,01 ₺/L'), findsOneWidget);
    expect(find.text('Güncel fiyat · 19 Ara 2026'), findsOneWidget);
    expect(find.text('73,9 kg'), findsOneWidget);
    expect(find.byType(EstimatedBadge), findsOneWidget);
    expect(find.text('Yakıt fiyatı güncel olmayabilir.'), findsNothing);
    expect(find.text('Kaydet'), findsNothing);
  });

  testWidgets('İngilizce metin ve sayı biçimi', (tester) async {
    await open(tester, resultJson(), lang: 'en');
    expect(find.text('₺1,871.03'), findsNWidgets(3));
    expect(find.text('870.9 km'), findsOneWidget);
    expect(find.text('Outbound (fuel)'), findsOneWidget);
    expect(find.text('Return (fuel)'), findsOneWidget);
    expect(find.text('Tolls are not included yet'), findsOneWidget);
    expect(find.text('Current price · Dec 19, 2026'), findsOneWidget);
  });

  testWidgets('tek kişi tek yön: kişi başı ve bacaklar yok; eskime ve özel fiyat',
      (tester) async {
    await open(
      tester,
      resultJson(
          passengers: 1, roundTrip: false, stale: true, customPrice: true),
    );
    expect(find.textContaining('Kişi başı'), findsNothing);
    expect(find.textContaining('Gidiş'), findsNothing);
    expect(find.textContaining('Dönüş'), findsNothing);
    expect(find.text('Yakıt fiyatı güncel olmayabilir.'), findsOneWidget);
    expect(find.text('Özel fiyat'), findsOneWidget);
  });

  testWidgets('fiyat satırına dokununca S11 açılır', (tester) async {
    await open(tester, resultJson());
    await tapVisible(tester, find.text('Kullanılan fiyat'));
    expect(find.byType(FuelPricesScreen), findsOneWidget);
  });

  testWidgets('PHEV: iki miktar ve iki fiyat', (tester) async {
    await open(tester, resultJson(phev: true, co2Note: 'TAILPIPE_ONLY'));
    expect(find.text('10,20 kWh'), findsOneWidget);
    expect(find.text('31,50 L'), findsOneWidget);
    expect(find.text('42,01 ₺/kWh'), findsOneWidget);
    expect(find.text('55,50 ₺/L'), findsOneWidget);
    expect(find.text('Egzoz salınımı yok'), findsNothing);
  });

  testWidgets('elektrikte egzoz salınımı yok; geçiş ücretleri dahilse liste',
      (tester) async {
    await open(
      tester,
      resultJson(co2: 0, co2Note: 'TAILPIPE_ONLY', tolls: [
        tollJson('Kuzey Marmara', 220, type: 'HIGHWAY', km: 40),
      ]),
    );
    expect(find.text('Egzoz salınımı yok'), findsOneWidget);
    expect(find.text('Kuzey Marmara'), findsOneWidget);
    expect(find.text('tahmini'), findsOneWidget);
    expect(find.textContaining('dahil değil'), findsNothing);
  });

  testWidgets('geçiş kalemleri: birleşen satır, km, tek rozet, en eski tarih',
      (tester) async {
    await open(
      tester,
      resultJson(co2: 0, co2Note: 'TAILPIPE_ONLY', tolls: [
        tollJson('Osmangazi Köprüsü', 1170),
        tollJson('Gebze–İzmir', 284.58, type: 'HIGHWAY', km: 85),
        tollJson('Osmangazi Köprüsü', 1170, isReturn: true),
        tollJson('Gebze–İzmir', 300, type: 'HIGHWAY', km: 89.6, isReturn: true),
        tollJson('Avrasya Tüneli', 330, type: 'TUNNEL', date: '2026-01-01'),
      ]),
    );
    expect(find.text('Osmangazi Köprüsü × 2'), findsOneWidget);
    expect(find.text('2.340,00 ₺'), findsOneWidget);
    expect(find.text('Gebze–İzmir'), findsOneWidget);
    expect(find.text('584,58 ₺'), findsOneWidget);
    expect(find.text('174,6 km'), findsOneWidget);
    expect(find.text('Avrasya Tüneli'), findsOneWidget);
    expect(find.text('3.254,58 ₺'), findsOneWidget); // geçiş toplamı
    expect(find.text('5.125,61 ₺'), findsNWidgets(2)); // yakıt + geçiş
    expect(find.byType(EstimatedBadge), findsOneWidget);
    expect(
        find.text('Tarife tarihi: 1 Ocak 2026\nGişe ücreti farklı olabilir'),
        findsOneWidget);
    for (final type in ['Köprü', 'Tünel', 'Otoyol']) {
      expect(
          find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == type),
          findsOneWidget,
          reason: type);
    }
    expect(find.textContaining('eksik olabilir'), findsNothing);
    expect(find.textContaining('ücretli geçiş yok'), findsNothing);
  });

  testWidgets('geçiş yok', (tester) async {
    await open(tester, resultJson(tolls: []));
    expect(find.text('Bu rotada ücretli geçiş yok'), findsOneWidget);
    expect(find.text('Geçiş ücretleri'), findsNothing);
    expect(find.textContaining('Tarife tarihi'), findsNothing);
    expect(find.textContaining('eksik olabilir'), findsNothing);
    expect(find.textContaining('dahil değil'), findsNothing);
  });

  testWidgets('eksik veri, liste boş: yalnızca uyarı', (tester) async {
    await open(tester, resultJson(tollsPartial: true, tolls: []));
    expect(find.text('Geçiş ücretleri eksik olabilir'), findsOneWidget);
    expect(find.text('Bu rotada ücretli geçiş yok'), findsNothing);
    expect(find.text('Geçiş ücretleri'), findsNothing);
  });

  testWidgets('gidiş ve dönüş satırları geçişi içermez, yakıt etiketlidir',
      (tester) async {
    await open(
      tester,
      resultJson(tolls: [
        tollJson('Osmangazi Köprüsü', 1170),
        tollJson('Osmangazi Köprüsü', 1170, isReturn: true),
      ]),
    );
    for (final label in ['Gidiş (yakıt)', 'Dönüş (yakıt)']) {
      expect(
        find.descendant(
          of: find.widgetWithText(ValueRow, label),
          matching: find.text('935,51 ₺'),
        ),
        findsOneWidget,
        reason: label,
      );
    }
  });

  testWidgets('eksik veri, liste dolu: kalemler ve uyarı', (tester) async {
    await open(
        tester,
        resultJson(
            tollsPartial: true, tolls: [tollJson('Osmangazi Köprüsü', 1170)]));
    expect(find.text('Osmangazi Köprüsü'), findsOneWidget);
    expect(find.text('Geçiş ücretleri eksik olabilir'), findsOneWidget);
  });

  testWidgets('geçiş dökümü İngilizce', (tester) async {
    await open(tester, resultJson(tolls: [tollJson('Osmangazi Köprüsü', 1170)]),
        lang: 'en');
    expect(find.text('Tariff date: July 1, 2026\nThe toll booth price may differ'),
        findsOneWidget);
  });

  testWidgets('paylaşma ve haritada açma; açılamazsa uyarı', (tester) async {
    await open(tester, resultJson());
    await tapVisible(tester, find.text('Paylaş'));
    expect(actions.shared.single, startsWith('Yakıt Pusulası · Kadıköy'));
    await tapVisible(tester, find.text("Google Maps'te aç"));
    expect(actions.opened.last.host, 'www.google.com');
    expect(find.text('Harita uygulaması açılamadı.'), findsNothing);
    actions.canOpen = false;
    await tapVisible(tester, find.text("Yandex Haritalar'da aç"));
    expect(actions.opened.last.host, 'yandex.com.tr');
    expect(find.text('Harita uygulaması açılamadı.'), findsOneWidget);
  });
}
