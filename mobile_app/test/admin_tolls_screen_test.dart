import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/toll/screens/admin_tolls_screen.dart';
import 'package:mobile_app/features/toll/screens/toll_point_form_screen.dart';
import 'package:mobile_app/features/toll/screens/toll_road_form_screen.dart';
import 'package:mobile_app/features/toll/widgets/toll_tile.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/toll_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  Finder tile(String name) => find.widgetWithText(TollTile, name);
  Finder toggle(String name) =>
      find.descendant(of: tile(name), matching: find.byType(Switch));
  bool isOn(WidgetTester tester, String name) =>
      tester.widget<Switch>(toggle(name)).value;
  Finder inTile(String name, String text) =>
      find.descendant(of: tile(name), matching: find.text(text));

  Future<AuthTestKit> open(
    WidgetTester tester, {
    ResponseBody? Function(RequestOptions)? override,
    List<String> permissions = tollPermissions,
    String lang = 'tr',
  }) async {
    final kit = await signedInKit(tester, tollServer(override: override),
        permissions: permissions);
    await kit.pump(tester, const AdminTollsScreen(),
        size: const Size(400, 1000), lang: lang);
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('yetki yoksa istek atılmaz', (tester) async {
    final kit = await open(tester, permissions: userPermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count('GET $tollsPath'), 0);
  });

  testWidgets('iki bölüm; ücret, tarih ve pasif etiketi', (tester) async {
    await open(tester);
    expect(find.text('Köprü ve tüneller'), findsOneWidget);
    expect(find.text('Otoyollar'), findsOneWidget);
    expect(inTile('Osmangazi Köprüsü', '1.170,00 ₺'), findsOneWidget);
    expect(inTile('Osmangazi Köprüsü', 'Tarife tarihi: 1 Temmuz 2026'),
        findsOneWidget);
    expect(inTile('İzmir–Çeşme Otoyolu', '68,50 ₺'), findsOneWidget);
    expect(find.text('Pasif'), findsOneWidget);
    expect(inTile('Pasif Yol', 'Pasif'), findsOneWidget);
    expect(isOn(tester, 'Pasif Yol'), isFalse);
    expect(isOn(tester, 'Osmangazi Köprüsü'), isTrue);
  });

  testWidgets('anahtar: kaydın bütün alanlarıyla PUT', (tester) async {
    final kit = await open(tester);
    await tapVisible(tester, toggle('Osmangazi Köprüsü'));
    expect(lastBody(kit, 'PUT $tollsPath/points/2'), {
      'name': 'Osmangazi Köprüsü',
      'type': 'bridge',
      'latitude': 40.7547,
      'longitude': 29.5153,
      'detectionRadiusM': 300,
      'priceTl': 1170.0,
      'tariffDate': '2026-07-01',
      'active': false,
    });
    expect(isOn(tester, 'Osmangazi Köprüsü'), isFalse);
    expect(inTile('Osmangazi Köprüsü', 'Pasif'), findsOneWidget);

    await tapVisible(tester, toggle('Pasif Yol'));
    expect(lastBody(kit, 'PUT $tollsPath/roads/2'), {
      'name': 'Pasif Yol',
      'roadRef': 'O-32',
      'namePattern': null,
      'fullPriceTl': 68.5,
      'lengthKm': 56.9,
      'minLat': null,
      'maxLat': null,
      'minLng': null,
      'maxLng': 26.9,
      'tariffDate': '2026-01-01',
      'active': true,
    });
    expect(isOn(tester, 'Pasif Yol'), isTrue);
    // Aynı kimlikli köprü/tünel kaydı değişmez.
    expect(isOn(tester, 'Osmangazi Köprüsü'), isFalse);
  });

  testWidgets('anahtar hemen değişir, hatada geri döner; ikinci istek atılmaz',
      (tester) async {
    final kit = await open(tester);
    final answer = Completer<ResponseBody>();
    final server = kit.server.handler;
    kit.server.handler = (o) => o.method == 'PUT' ? answer.future : server(o);
    await tester.tap(toggle('Osmangazi Köprüsü'));
    await tester.pumpAndSettle();
    expect(isOn(tester, 'Osmangazi Köprüsü'), isFalse);
    await tester.tap(toggle('Osmangazi Köprüsü'));
    await tester.pumpAndSettle();
    expect(kit.server.count('PUT $tollsPath/points/2'), 1);

    answer.complete(errorResponse(500, 'INTERNAL_ERROR'));
    await tester.pumpAndSettle();
    expect(isOn(tester, 'Osmangazi Köprüsü'), isTrue);
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
  });

  testWidgets('arama: Türkçe i harfleri, tek bölüm, sonuç yok, temizle',
      (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'izmir');
    await tester.pumpAndSettle();
    expect(find.byType(TollTile), findsOneWidget);
    expect(tile('İzmir–Çeşme Otoyolu'), findsOneWidget);
    expect(find.text('Köprü ve tüneller'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);
    await tester.tap(find.byTooltip('Temizle'));
    await tester.pumpAndSettle();
    expect(find.byType(TollTile), findsNWidgets(4));
  });

  testWidgets('boş durum', (tester) async {
    await open(tester,
        override: (_) => jsonResponse(200, {'points': [], 'roads': []}));
    expect(find.text('Tarife yok'), findsOneWidget);
  });

  testWidgets('hata, tekrar dene ve aşağı çekerek yenileme', (tester) async {
    var fail = true;
    final kit = await open(tester,
        override: (o) => fail ? errorResponse(500, 'INTERNAL_ERROR') : null);
    fail = false;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.byType(TollTile), findsNWidgets(4));
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(kit.server.count('GET $tollsPath'), 3);
  });

  testWidgets('Ekle iki formu açar; satıra dokununca düzenleme',
      (tester) async {
    await open(tester);
    for (final (choice, form, title) in [
      ('Köprü veya tünel', TollPointFormScreen, 'Köprü veya tünel ekle'),
      ('Otoyol', TollRoadFormScreen, 'Otoyol ekle'),
    ]) {
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, choice));
      await tester.pumpAndSettle();
      expect(find.byType(form), findsOneWidget);
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Osmangazi Köprüsü'));
    await tester.pumpAndSettle();
    expect(find.text('Geçişi düzenle'), findsOneWidget);
  });

  testWidgets('formda kaydedilen değişiklik listede görünür', (tester) async {
    var price = 1170.0;
    final kit = await open(tester, override: (o) {
      if (o.method == 'PUT') price = (o.data as Map)['priceTl'] as double;
      return o.method == 'GET'
          ? jsonResponse(200, {
              'points': [tollPointJson(2, price: price)],
              'roads': [],
            })
          : null;
    });
    await tester.tap(find.text('Osmangazi Köprüsü'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Ücret'), '1250');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(find.text('1.250,00 ₺'), findsOneWidget);
    expect(find.text('Kaydedildi'), findsOneWidget);
    expect(kit.server.count('GET $tollsPath'), 2);
  });

  testWidgets('İngilizce', (tester) async {
    await open(tester, lang: 'en');
    expect(find.text('Toll tariffs'), findsOneWidget);
    expect(find.text('Motorways'), findsOneWidget);
    expect(find.text('Tariff date: July 1, 2026'), findsNWidgets(2));
    expect(find.text('Inactive'), findsOneWidget);
  });
}
