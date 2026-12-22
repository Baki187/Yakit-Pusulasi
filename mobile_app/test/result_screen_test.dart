import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/calculation/widgets/estimated_badge.dart';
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
    expect(find.text('Gidiş'), findsOneWidget);
    expect(find.text('Dönüş'), findsOneWidget);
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
    expect(find.text('Dönüş'), findsNothing);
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
        {
          'name': 'Kuzey Marmara',
          'type': 'HIGHWAY',
          'amountTl': 220,
          'estimated': true,
        },
      ]),
    );
    expect(find.text('Egzoz salınımı yok'), findsOneWidget);
    expect(find.text('Kuzey Marmara'), findsOneWidget);
    expect(find.text('tahmini'), findsNWidgets(2));
    expect(find.textContaining('dahil değil'), findsNothing);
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
