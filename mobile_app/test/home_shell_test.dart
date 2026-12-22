// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/navigation/home_shell.dart';
import 'package:mobile_app/features/calculation/widgets/route_map.dart';
import 'package:mobile_app/features/notification/providers/notification_providers.dart';
import 'package:mobile_app/features/notification/widgets/notification_bell.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

List<String> _barLabels(WidgetTester tester) => tester
    .widgetList<NavigationDestination>(find.byType(NavigationDestination))
    .map((d) => d.label)
    .toList();

/// Dio ve konum zamanlayıcılarını bitirir; harita sürekli çizim isteyebildiği
/// için `pumpAndSettle` kullanılmaz.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const _userTabs = ['Hesapla', 'Rotalar', 'Defter', 'Araçlarım', 'Hesabım'];

Future<AuthTestKit> _signedIn(
  WidgetTester tester, {
  String role = 'USER',
  List<String> permissions = userPermissions,
}) async {
  final kit = AuthTestKit(
    tokens: oldTokens,
    handler: (o) => o.path == '/api/me'
        ? jsonResponse(200, meJson(role: role, permissions: permissions))
        : happyServer(o),
  );
  // Dio gerçek zamanlayıcı kullanır; sahte saatte beklenirse takılır.
  await tester.runAsync(kit.auth.bootstrap);
  return kit;
}

void main() {
  testWidgets('misafir sekmeleri', (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    expect(_barLabels(tester), ['Hesapla', 'Fiyatlar', 'Hesap']);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('misafirde zil ve bildirim isteği yok', (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    for (final tab in ['Fiyatlar', 'Hesap', 'Hesapla']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await _settle(tester);
      expect(find.byIcon(Icons.notifications_outlined, skipOffstage: false),
          findsNothing);
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    expect(
        kit.server.requests.where((r) => r.path.contains('notification')),
        isEmpty);
  });

  testWidgets('zil beş sekmede de var, dokunma alanı 48 dp', (tester) async {
    final kit = await _signedIn(tester);
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    for (final tab in _userTabs) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await _settle(tester);
      final bell = find.byType(NotificationBell);
      expect(bell, findsOneWidget, reason: tab);
      expect(tester.getSize(bell).shortestSide, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('Hesapla\'da zil haritanın sağ üstünde, kaynak gösterimini örtmez',
      (tester) async {
    final kit = await _signedIn(tester);
    await kit.pump(tester, const HomeShell());
    for (final size in const [Size(360, 640), Size(800, 360)]) {
      AuthTestKit.setSize(tester, size);
      await _settle(tester);
      final map = tester.getRect(find.byType(RouteMap));
      final bell = tester.getRect(find.byType(NotificationBell));
      expect(map.contains(bell.topLeft), isTrue);
      expect(map.right - bell.right, 8);
      expect(bell.top - map.top, 8);
      final attribution = tester.getRect(find.descendant(
          of: find.byType(MapAttribution),
          matching: find.byType(RichText)).first);
      expect(bell.overlaps(attribution), isFalse);
    }
  });

  testWidgets('okunmamış sayısı: girişte, sekme ve öne gelişte en sık 60 sn',
      (tester) async {
    const count = 'GET /api/me/notifications/unread-count';
    var now = DateTime(2026, 12, 22, 10);
    final kit = AuthTestKit(
      tokens: oldTokens,
      device: [
        ...fakeDevice(),
        notificationClockProvider.overrideWithValue(() => now),
      ],
    );
    await tester.runAsync(kit.auth.bootstrap);
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    expect(kit.server.count(count), 1);

    Future<void> openTab(String tab) async {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await _settle(tester);
    }

    Future<void> resume() async {
      tester.binding
          .handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
    }

    now = now.add(const Duration(seconds: 59));
    await openTab('Rotalar');
    await resume();
    expect(kit.server.count(count), 1);

    now = now.add(const Duration(seconds: 1));
    await openTab('Defter');
    expect(kit.server.count(count), 2);

    now = now.add(const Duration(seconds: 60));
    await resume();
    expect(kit.server.count(count), 3);

    // Kendiliğinden istek atılmaz.
    now = now.add(const Duration(hours: 1));
    await tester.pump(const Duration(hours: 1));
    expect(kit.server.count(count), 3);
  });

  testWidgets('kullanıcı sekmeleri', (tester) async {
    final kit = await _signedIn(tester);
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    expect(_barLabels(tester), _userTabs);
  });

  testWidgets('Rotalar ve Defter verisi sekme ilk açılınca istenir',
      (tester) async {
    final kit = await signedInKit(
      tester,
      (o) => switch (o.path) {
        '/api/me/vehicles' => jsonResponse(200, [vehicleJson(1, primary: true)]),
        '/api/me/fuel-logs' => fuelLogPage([]),
        '/api/me/vehicles/1/fuel-stats' => jsonResponse(200, fuelStatsJson()),
        _ => null,
      },
    );
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    expect(kit.server.count('GET /api/me/routes'), 0);
    expect(kit.server.count('GET /api/me/fuel-logs'), 0);
    expect(kit.server.count('GET /api/me/vehicles/1/fuel-stats'), 0);

    await tester.tap(find.text('Rotalar'));
    await _settle(tester);
    expect(kit.server.count('GET /api/me/routes'), 1);
    expect(kit.server.count('GET /api/me/fuel-logs'), 0);

    await tester.tap(find.text('Defter'));
    await _settle(tester);
    expect(kit.server.count('GET /api/me/fuel-logs'), 1);
    expect(kit.server.count('GET /api/me/vehicles/1/fuel-stats'), 1);

    // Sekmeye dönünce veri yeniden istenmez.
    await tester.tap(find.text('Rotalar'));
    await _settle(tester);
    expect(kit.server.count('GET /api/me/routes'), 1);
  });

  for (final lang in ['tr', 'en']) {
    testWidgets('360 dp genişlikte beş etiket tek satırda sığar ($lang)',
        (tester) async {
      await loadRoboto(tester);
      final kit = await _signedIn(tester);
      await kit.pump(tester, const HomeShell(), lang: lang);
      await _settle(tester);
      expect(_barLabels(tester), hasLength(5));
      for (final label in _barLabels(tester)) {
        final text = find.descendant(
            of: find.byType(NavigationBar), matching: find.text(label));
        final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: text, matching: find.byType(RichText)).first);
        final width = paragraph.getMaxIntrinsicWidth(double.infinity);
        expect(width, lessThanOrEqualTo(paragraph.size.width + 0.01),
            reason: '$label satıra sığmıyor');
        expect(width, lessThanOrEqualTo(360 / 5), reason: label);
      }
    });
  }

  testWidgets('sekmeyi rol adı değil yetki belirler', (tester) async {
    final kit = await _signedIn(
      tester,
      role: 'SUPER_ADMIN',
      permissions: ['CALC_RUN', 'PROFILE_OWN_MANAGE'],
    );
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    expect(_barLabels(tester), ['Hesapla', 'Hesabım']);
  });

  testWidgets('geniş ekranda yan ray; dönünce harita durumu korunur',
      (tester) async {
    final kit = await _signedIn(tester);
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    final before = tester.state(find.byType(RouteMap));

    AuthTestKit.setSize(tester, const Size(800, 360));
    await _settle(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.state(find.byType(RouteMap)), same(before));
  });

  testWidgets('girişte sekmeler yenilenir, seçim geçerli sekmeye düşer',
      (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    await tester.tap(find.text('Hesap'));
    await tester.pump();
    expect(find.text('Misafir olarak kullanıyorsun'), findsOneWidget);
    final map = tester.state(find.byType(RouteMap, skipOffstage: false));

    await tester.runAsync(
        () => kit.auth.login(email: 'a@b.co', password: 'parola123'));
    await _settle(tester);
    expect(_barLabels(tester), _userTabs);
    expect(tester.state(find.byType(RouteMap)), same(map));
  });

  testWidgets('araç seçilince Hesapla sekmesine dönülür', (tester) async {
    final kit = await _signedIn(tester);
    kit.server.handler = (o) => o.path == '/api/me/vehicles'
        ? jsonResponse(200, [
            {
              'id': 1,
              'trim': {
                'id': 5,
                'engineFuelType': 'petrol',
                'brandName': 'Fiat',
                'modelName': 'Egea',
              },
              'activeFuelType': 'petrol',
              'isPrimary': true,
            }
          ])
        : happyServer(o);
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    // Hesapla ekranında da aynı adlı kısayol vardır.
    await tester
        .tap(find.widgetWithText(NavigationDestination, 'Araçlarım'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Fiat Egea'));
    await tester.pump(const Duration(seconds: 1));
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('geri tuşu önce uyarır', (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const HomeShell());
    await _settle(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Çıkmak için tekrar geri tuşuna bas.'), findsOneWidget);
    expect(find.byType(HomeShell), findsOneWidget);
  });
}
