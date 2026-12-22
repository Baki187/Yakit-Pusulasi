// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/fuel/providers/fuel_price_providers.dart';
import 'package:mobile_app/features/fuel/screens/fuel_prices_screen.dart';
import 'package:mobile_app/features/notification/providers/notification_providers.dart';
import 'package:mobile_app/features/notification/screens/notifications_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_selection_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_suggestion_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/fuel_test_kit.dart';
import 'helpers/notification_test_kit.dart';

const _fuelTitle = 'Benzine zam geldi';
const _approvedTitle = 'Araç önerin onaylandı';
const _rejectedTitle = 'Araç önerin reddedildi';

/// S16'yı, geri dönülebilen bir ekranın üstünde açar.
Future<AuthTestKit> _open(
    WidgetTester tester, FakeNotificationServer server) async {
  final kit = await notificationKit(tester, server);
  await kit.pump(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => NotificationsScreen.open(context),
          child: const Text('aç'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('aç'));
  await tester.pumpAndSettle();
  return kit;
}

Future<void> _swipe(WidgetTester tester, String title) async {
  await tester.drag(find.text(title), const Offset(-400, 0));
  await tester.pumpAndSettle();
}

/// Saati küçük adımlarla ilerletir: snackbar'ın kapanması ve ardından giden
/// istek ayrı karelerde tamamlanır.
Future<void> _elapse(WidgetTester tester, Duration duration) async {
  const step = Duration(milliseconds: 100);
  for (var t = Duration.zero; t < duration; t += step) {
    await tester.pump(step);
  }
}

int _unread(AuthTestKit kit) => kit.container.read(unreadCountProvider);

void main() {
  testWidgets('liste: metin, zaman, okunmamış işareti', (tester) async {
    await _open(
      tester,
      FakeNotificationServer([
        notificationJson(3, minutes: 5),
        approvedJson(2, minutes: 130, read: true),
        notificationJson(1, type: 'yeni_tur', read: true),
      ]),
    );
    expect(find.text(_fuelTitle), findsOneWidget);
    expect(find.text('Yeni fiyat 45,20 ₺/L (önceki 42,00 ₺/L, +%7,6)'),
        findsOneWidget);
    expect(find.text('2 sa önce'), findsOneWidget);
    expect(find.text('Yeni bir bildirimin var'), findsOneWidget);
    expect(find.byIcon(Icons.circle), findsOneWidget);
    FontWeight? weight(String title) =>
        tester.widget<Text>(find.text(title)).style?.fontWeight;
    expect(weight(_fuelTitle), FontWeight.w700);
    expect(weight(_approvedTitle), FontWeight.w400);
  });

  testWidgets('boş durum', (tester) async {
    await _open(tester, FakeNotificationServer([]));
    expect(find.text('Yeni bildirimin yok'), findsOneWidget);
    final markAll = tester
        .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.done_all));
    expect(markAll.onPressed, isNull);
  });

  testWidgets('hata ve yeniden deneme', (tester) async {
    final server = FakeNotificationServer([notificationJson(1)])
      ..override = (o) => o.path == listPath ? networkError(o) : null;
    await _open(tester, server);
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    server.override = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text(_fuelTitle), findsOneWidget);
  });

  testWidgets('fiyat bildirimi: okundu olur, S11 güncel fiyatla açılır',
      (tester) async {
    var price = 42.0;
    final server = FakeNotificationServer([notificationJson(1)])
      ..override = (o) => o.path == '/api/fuel/prices'
          ? jsonResponse(200, [fuelPriceJson('petrol', price)])
          : null;
    final kit = await _open(tester, server);
    // Fiyat bildirimden önce belleğe alınmış.
    kit.container.read(fuelPricesProvider);
    await tester.pumpAndSettle();
    price = 45.2;
    expect(_unread(kit), 1);

    await tester.tap(find.text(_fuelTitle));
    await tester.pumpAndSettle();
    expect(find.byType(FuelPricesScreen), findsOneWidget);
    expect(find.text('45,20 ₺/L'), findsOneWidget);
    expect(kit.server.count('PATCH $listPath/1/read'), 1);
    expect(_unread(kit), 0);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.circle), findsNothing);
    // Okunmuş bildirimde istek yinelenmez.
    await tester.tap(find.text(_fuelTitle));
    await tester.pumpAndSettle();
    expect(kit.server.count('PATCH $listPath/1/read'), 1);
  });

  testWidgets('onaylanan öneri: S07 marka ve model aramasıyla açılır',
      (tester) async {
    final server = FakeNotificationServer([approvedJson(1)])
      ..override = (o) => o.path == '/api/vehicles/search'
          ? jsonResponse(200, [
              {
                'trimId': 5,
                'brandName': 'Ford',
                'modelName': 'Focus',
                'trimName': 'Titanium',
                'year': 2020,
                'engineFuelType': 'petrol',
              }
            ])
          : null;
    final kit = await _open(tester, server);
    await tester.tap(find.text(_approvedTitle));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleSelectionScreen), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Ford Focus');
    expect(find.textContaining('Titanium'), findsOneWidget);
    final search = kit.server.requests
        .singleWhere((r) => r.path == '/api/vehicles/search');
    expect(search.queryParameters['q'], 'Ford Focus');
  });

  testWidgets('reddedilen öneri S10 açar; bilinmeyen tür yalnızca okunur',
      (tester) async {
    final kit = await _open(
      tester,
      FakeNotificationServer(
          [rejectedJson(2), notificationJson(1, type: 'yeni_tur')]),
    );
    await tester.tap(find.text('Yeni bir bildirimin var'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(_unread(kit), 1);
    await tester.tap(find.text(_rejectedTitle));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleSuggestionScreen), findsOneWidget);
  });

  testWidgets('okundu isteği başarısızsa işaret ve sayı geri gelir',
      (tester) async {
    final server =
        FakeNotificationServer([notificationJson(1, type: 'yeni_tur')])
          ..override = (o) => o.method == 'PATCH' ? networkError(o) : null;
    final kit = await _open(tester, server);
    await tester.tap(find.text('Yeni bir bildirimin var'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.circle), findsOneWidget);
    expect(_unread(kit), 1);
  });

  testWidgets('Tümünü okundu işaretle; hatada değişmez', (tester) async {
    final server =
        FakeNotificationServer([notificationJson(2), rejectedJson(1)]);
    final kit = await _open(tester, server);
    server.override = (o) => o.method == 'PATCH' ? networkError(o) : null;
    await tester.tap(find.byTooltip('Tümünü okundu işaretle'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.circle), findsNWidgets(2));
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);

    server.override = null;
    await tester.tap(find.byTooltip('Tümünü okundu işaretle'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.circle), findsNothing);
    expect(_unread(kit), 0);
  });

  group('silme', () {
    const delete = 'DELETE $listPath/2';

    FakeNotificationServer three() => FakeNotificationServer([
          notificationJson(3, minutes: 1),
          approvedJson(2, minutes: 2),
          rejectedJson(1, minutes: 3),
        ]);

    testWidgets('Geri al: istek gitmez, öğe yerine döner', (tester) async {
      final kit = await _open(tester, three());
      await _swipe(tester, _approvedTitle);
      expect(find.text(_approvedTitle), findsNothing);
      expect(_unread(kit), 2);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      await _elapse(tester, const Duration(seconds: 10));
      expect(kit.server.count(delete), 0);
      expect(_unread(kit), 3);
      final y = [_fuelTitle, _approvedTitle, _rejectedTitle]
          .map((t) => tester.getTopLeft(find.text(t)).dy)
          .toList();
      expect(y, [...y]..sort());
    });

    testWidgets('istek 4 saniye dolunca gider', (tester) async {
      final server = three();
      final kit = await _open(tester, server);
      await _swipe(tester, _approvedTitle);
      await _elapse(tester, const Duration(seconds: 3));
      expect(kit.server.count(delete), 0);
      await _elapse(tester, const Duration(seconds: 2));
      expect(kit.server.count(delete), 1);
      expect(find.text('Geri al'), findsNothing);
      expect(server.items, hasLength(2));
    });

    testWidgets('ekrandan çıkınca hemen gider; rozet sonra yenilenir',
        (tester) async {
      final kit = await _open(tester, three());
      await _swipe(tester, _approvedTitle);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(kit.server.count(delete), 1);
      expect(find.text('Geri al'), findsNothing);
      final last = kit.server.requests.last;
      expect('${last.method} ${last.path}', 'GET $unreadPath');
      expect(_unread(kit), 2);
      await _elapse(tester, const Duration(seconds: 10));
      expect(kit.server.count(delete), 1);
    });

    testWidgets('ikinci silme birincisini kesinleştirir', (tester) async {
      final kit = await _open(tester, three());
      await _swipe(tester, _approvedTitle);
      await _swipe(tester, _rejectedTitle);
      expect(kit.server.count(delete), 1);
      expect(kit.server.count('DELETE $listPath/1'), 0);
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(find.text(_rejectedTitle), findsOneWidget);
      expect(find.text(_approvedTitle), findsNothing);
    });

    testWidgets('başarısız olursa öğe geri gelir, snackbar çıkar',
        (tester) async {
      final server = three()
        ..override = (o) => o.method == 'DELETE' ? networkError(o) : null;
      final kit = await _open(tester, server);
      await _swipe(tester, _approvedTitle);
      await _elapse(tester, const Duration(seconds: 6));
      expect(find.text(_approvedTitle), findsOneWidget);
      expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
      expect(_unread(kit), 3);
    });

    testWidgets('sunucuda zaten yoksa silinmiş sayılır', (tester) async {
      final server = three();
      await _open(tester, server);
      await _swipe(tester, _approvedTitle);
      server.items.removeWhere((n) => n['id'] == 2);
      await _elapse(tester, const Duration(seconds: 6));
      expect(find.text(_approvedTitle), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('geri alma süresinde yenilenen listede öğe görünmez',
        (tester) async {
      final kit = await _open(tester, three());
      await _swipe(tester, _approvedTitle);
      await tester.drag(find.text(_fuelTitle), const Offset(0, 400));
      await _elapse(tester, const Duration(seconds: 2));
      expect(kit.server.count('GET $listPath'), 2);
      expect(kit.server.count(delete), 0);
      expect(find.text(_approvedTitle), findsNothing);
      await _elapse(tester, const Duration(seconds: 6));
    });
  });

  testWidgets('sayfalama: silinen öğeler yüzünden kayan öğe atlanmaz',
      (tester) async {
    final server = FakeNotificationServer([
      for (var id = 45; id >= 1; id--)
        notificationJson(id, minutes: 100 - id, read: true),
    ]);
    final kit = await _open(tester, server);
    final notifier = kit.container.read(notificationsProvider.notifier);
    List<int> ids() => [
          for (final n
              in kit.container.read(notificationsProvider).requireValue.items)
            n.id,
        ];
    final first = kit.container.read(notificationsProvider).requireValue.items;
    notifier.remove(first[0]);
    // Dio gerçek zamanlayıcı kullanır; sahte saatte beklenirse takılır.
    await tester.runAsync(() => notifier.commitRemove(first[0].id));
    notifier.remove(first[1]); // geri alma süresi sürüyor
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(notifier.loadMore);
    }
    expect(kit.container.read(notificationsProvider).requireValue.hasMore,
        isFalse);
    expect(ids(), [for (var id = 43; id >= 1; id--) id]);
    notifier.undoRemove(44);
    expect(ids(), [for (var id = 44; id >= 1; id--) id]);
    await tester.pumpAndSettle();
  });

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'taşma yok: ${size.width.toInt()}x${size.height.toInt()}, metin x$scale',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final kit = await notificationKit(
          tester,
          FakeNotificationServer([
            for (var id = 30; id >= 1; id--)
              switch (id % 3) {
                0 => notificationJson(id,
                    payload: fuelPayload(
                        fuel: 'electric', oldPrice: 1.001, newPrice: 999.999)),
                1 => approvedJson(id),
                _ => rejectedJson(id)
                  ..['payload'] = vehiclePayload(note: 'Uzun not ' * 55),
              },
          ]),
        );
        for (final lang in ['tr', 'en']) {
          await kit.pump(tester, const NotificationsScreen(),
              size: size, lang: lang, dark: lang == 'en');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (var i = 0; i < 4; i++) {
            await tester.drag(
                find.byType(Scrollable).last, const Offset(0, -600));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  }
}
