import 'dart:convert';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'package:mobile_app/features/calculation/screens/address_search_screen.dart';
import 'package:mobile_app/features/calculation/services/location_service.dart';
import 'package:mobile_app/features/calculation/services/recent_searches_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

const _search = 'GET /api/geocode/search';

void main() {
  GeoPoint? picked;

  /// Seçimle kapanışı görebilmek için ekran bir düğmeyle açılır.
  Future<void> open(WidgetTester tester, AuthTestKit kit) async {
    picked = null;
    await kit.pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await Navigator.push<GeoPoint>(
            context,
            MaterialPageRoute(
              builder: (_) => const AddressSearchScreen(title: 'Varış'),
            ),
          ),
          child: const Text('aç'),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
  }

  /// Yazar ve değişikliği çizer; aramayı başlatmaz.
  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.pump();
  }

  /// Klavyenin arama tuşu
  Future<void> submit(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
  }

  final searchButton = find.widgetWithIcon(IconButton, Icons.search);

  testWidgets('yazarken istek yok; arama tuşu tek istek gönderir',
      (tester) async {
    final kit = AuthTestKit(
        handler: (_) => jsonResponse(200, [geocodeJson('Kadıköy')]));
    await open(tester, kit);
    expect(find.text('Varış'), findsOneWidget);
    await type(tester, 'K');
    await submit(tester);
    expect(tester.widget<IconButton>(searchButton).onPressed, isNull);
    expect(find.text('Aramak için en az 2 karakter yaz.'), findsOneWidget);
    expect(kit.server.requests, isEmpty);

    await type(tester, 'Ka');
    await type(tester, 'Kad');
    await tester.pump(const Duration(seconds: 5));
    expect(kit.server.requests, isEmpty);
    expect(find.text('Haritadan seç'), findsOneWidget);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(kit.server.count(_search), 1);
    expect(kit.server.requests.single.queryParameters,
        {'q': 'Kad', 'lang': 'tr'});

    await tester.tap(find.text('Kadıköy'));
    await tester.pumpAndSettle();
    expect(picked!.label, 'Kadıköy');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('recent_searches'), hasLength(1));
  });

  testWidgets('arama düğmesi; metin değişince sonuçlar silinir',
      (tester) async {
    final kit = AuthTestKit(
        handler: (_) => jsonResponse(200, [geocodeJson('Kadıköy')]));
    await open(tester, kit);
    await type(tester, 'Kad');
    await tester.tap(searchButton);
    await tester.pumpAndSettle();
    expect(find.text('Kadıköy'), findsOneWidget);
    expect(find.text('Haritadan seç'), findsNothing);

    await type(tester, 'Kadı');
    expect(find.text('Kadıköy'), findsNothing);
    expect(find.text('Haritadan seç'), findsOneWidget);
    expect(find.text('Konumum'), findsOneWidget);
    // Eski metne dönmek aramayı kendiliğinden başlatmaz.
    await type(tester, 'Kad');
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Kadıköy'), findsNothing);
    expect(kit.server.count(_search), 1);

    await tester.tap(searchButton);
    await tester.pumpAndSettle();
    expect(find.text('Kadıköy'), findsOneWidget);
    await tester.tap(find.byTooltip('Temizle'));
    await tester.pumpAndSettle();
    expect(find.text('Kadıköy'), findsNothing);
    expect(find.text('Haritadan seç'), findsOneWidget);
    expect(kit.server.count(_search), 2);
  });

  testWidgets('hatadan sonra aynı metin yeniden aranabilir', (tester) async {
    final kit = AuthTestKit(
        handler: (_) => errorResponse(503, 'GEOCODING_UNAVAILABLE'));
    await open(tester, kit);
    await type(tester, 'Bolu');
    await tester.tap(searchButton);
    await tester.pumpAndSettle();
    expect(find.text('Adres arama şu an çalışmıyor.'), findsOneWidget);

    kit.server.handler = (_) => jsonResponse(200, [geocodeJson('Bolu Dağı')]);
    await tester.tap(searchButton);
    await tester.pumpAndSettle();
    expect(find.text('Bolu Dağı'), findsOneWidget);
    expect(kit.server.count(_search), 2);
  });

  testWidgets('Geoapify gösterimi yalnızca sonuç varken görünür',
      (tester) async {
    final actions = FakeExternalActions();
    final kit = AuthTestKit(
      device: fakeDevice(actions: actions),
      handler: (_) => jsonResponse(200, [geocodeJson('Kadıköy')]),
    );
    final attribution = find.text('Powered by Geoapify');
    await open(tester, kit);
    expect(attribution, findsNothing);
    await type(tester, 'Kad');
    expect(attribution, findsNothing);
    await submit(tester);
    await tester.pumpAndSettle();
    expect(attribution, findsOneWidget);
    expect(
      tester.getTopLeft(attribution).dy,
      greaterThan(tester.getBottomLeft(find.text('Kadıköy')).dy),
    );
    await tester.tap(attribution);
    await tester.pumpAndSettle();
    expect(actions.opened.single.toString(), 'https://www.geoapify.com/');
    expect(picked, isNull);

    actions.canOpen = false;
    await tester.tap(attribution);
    await tester.pumpAndSettle();
    expect(find.text('Bağlantı açılamadı.'), findsOneWidget);

    kit.server.handler = (_) => jsonResponse(200, const <Object>[]);
    await type(tester, 'yok');
    await submit(tester);
    await tester.pumpAndSettle();
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);
    expect(attribution, findsNothing);

    kit.server.handler = (_) => errorResponse(503, 'GEOCODING_UNAVAILABLE');
    await type(tester, 'hata');
    await submit(tester);
    await tester.pumpAndSettle();
    expect(find.text('Adres arama şu an çalışmıyor.'), findsOneWidget);
    expect(attribution, findsNothing);
  });

  testWidgets('eski isteğin sonucu yenisini ezmez', (tester) async {
    final kit = AuthTestKit(
      handler: (o) async {
        final query = o.queryParameters['q'] as String;
        if (query == 'eski') await Future.delayed(const Duration(seconds: 3));
        return jsonResponse(200, [geocodeJson('sonuç $query')]);
      },
    );
    await open(tester, kit);
    await type(tester, 'eski');
    await submit(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await type(tester, 'yeni');
    await submit(tester);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(kit.server.count(_search), 2);
    expect(find.text('sonuç yeni'), findsOneWidget);
    expect(find.text('sonuç eski'), findsNothing);
  });

  testWidgets('son aramalar listelenir, seçilir ve temizlenir', (tester) async {
    final kit = AuthTestKit(prefs: {
      'recent_searches': [
        for (final p in [kadikoy, bolu]) jsonEncode(p.toJson()),
      ],
    });
    await open(tester, kit);
    expect(find.text('Son aramalar'), findsOneWidget);
    await tester.tap(find.text('Bolu'));
    await tester.pumpAndSettle();
    expect(picked!.lat, bolu.lat);

    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Temizle'));
    await tester.pumpAndSettle();
    expect(find.text('Son aramalar'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('recent_searches'), isNull);
  });

  test('en çok 10 arama tutulur, aynı yer başa taşınır', () async {
    SharedPreferences.setMockInitialValues({});
    const store = RecentSearchesStore();
    for (var i = 0; i < 12; i++) {
      await store.add(GeoPoint(lat: 30.0 + i, lon: 30, label: '$i'));
    }
    await store.add(const GeoPoint(lat: 35, lon: 30, label: '5'));
    final labels = [for (final p in await store.load()) p.label];
    expect(labels, ['5', '11', '10', '9', '8', '7', '6', '4', '3', '2']);
  });

  testWidgets('GEOCODING_UNAVAILABLE: metin ve Tekrar dene; boş sonuç',
      (tester) async {
    final kit = AuthTestKit(
        handler: (_) => errorResponse(503, 'GEOCODING_UNAVAILABLE'));
    await open(tester, kit);
    await type(tester, 'Bolu');
    await submit(tester);
    await tester.pumpAndSettle();
    expect(find.text('Adres arama şu an çalışmıyor.'), findsOneWidget);

    kit.server.handler = (_) => jsonResponse(200, const <Object>[]);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);
  });

  testWidgets('Haritadan seç ortadaki noktayı verir', (tester) async {
    await open(tester, AuthTestKit());
    await tester.tap(find.text('Haritadan seç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bu noktayı seç'));
    await tester.pumpAndSettle();
    expect(picked!.lat, closeTo(39, 0.01));
    expect(picked!.label, isNull);
  });

  testWidgets('Konumum: açıklama, ret ipucu, kalıcı rette ayarlar',
      (tester) async {
    final location = FakeLocationService(
      access: LocationAccess.denied,
      answer: LocationAccess.deniedForever,
    );
    await open(tester, AuthTestKit(device: fakeDevice(location: location)));
    await tester.tap(find.text('Konumum'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Konumun saklanmaz'), findsOneWidget);
    expect(location.requests, 0);
    await tester.tap(find.text('Onayla'));
    await tester.pumpAndSettle();
    expect(location.requests, 1);
    expect(
        find.text(
            'Konum izni yok; noktayı aramayla veya haritadan seçebilirsin.'),
        findsOneWidget);
    await tester.tap(find.text('Ayarları aç'));
    expect(location.settingsOpened, 1);

    location.access = LocationAccess.granted;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konumum'));
    await tester.pumpAndSettle();
    expect(picked!.lat, 41);
  });
}
