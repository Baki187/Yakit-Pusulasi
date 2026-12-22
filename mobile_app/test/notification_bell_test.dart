// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/notification/providers/notification_providers.dart';
import 'package:mobile_app/features/notification/screens/notifications_screen.dart';
import 'package:mobile_app/features/notification/widgets/notification_bell.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/notification_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _host = Scaffold(body: Center(child: NotificationBell()));

void main() {
  for (final (count, badge, label) in [
    (0, null, 'Bildirimler'),
    (3, '3', 'Bildirimler, 3 okunmamış'),
    (9, '9', 'Bildirimler, 9 okunmamış'),
    (12, '9+', 'Bildirimler, 12 okunmamış'),
  ]) {
    testWidgets('rozet: $count', (tester) async {
      final handle = tester.ensureSemantics();
      final kit = await signedInKit(
        tester,
        (o) =>
            o.path == unreadPath ? jsonResponse(200, {'count': count}) : null,
      );
      await kit.pump(tester, _host);
      await tester.pumpAndSettle();
      expect(find.byType(Text), badge == null ? findsNothing : findsOneWidget);
      if (badge != null) expect(find.text(badge), findsOneWidget);
      // Rozetin sayısı ayrıca okunmaz.
      expect(find.bySemanticsLabel(label), findsOneWidget);
      handle.dispose();
    });
  }

  testWidgets('sayı alınamazsa rozet ve hata yok; sonraki tetikte denenir',
      (tester) async {
    var fail = true;
    final kit = await signedInKit(tester, (o) {
      if (o.path != unreadPath) return null;
      return fail
          ? errorResponse(500, 'INTERNAL_ERROR')
          : jsonResponse(200, {'count': 2});
    });
    await kit.pump(tester, _host);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.byType(Text), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    fail = false;
    kit.container.read(unreadCountProvider.notifier).refreshIfStale();
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('misafirde ve yetkisiz kullanıcıda zil ve istek yok',
      (tester) async {
    final guest = AuthTestKit();
    await guest.auth.continueAsGuest();
    final limited =
        await signedInKit(tester, (_) => null, permissions: ['CALC_RUN']);
    for (final kit in [guest, limited]) {
      await kit.pump(tester, _host);
      await tester.pumpAndSettle();
      expect(find.byType(IconButton), findsNothing);
      expect(kit.server.count('GET $unreadPath'), 0);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('çıkışta sayı temizlenir', (tester) async {
    final kit = await notificationKit(
        tester, FakeNotificationServer([notificationJson(1)]));
    await kit.pump(tester, _host);
    await tester.pumpAndSettle();
    expect(kit.container.read(unreadCountProvider), 1);
    await tester.runAsync(kit.auth.logout);
    await tester.pumpAndSettle();
    expect(kit.container.read(unreadCountProvider), 0);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('dokununca S16; bildirim okununca dönüşte rozet kalkar',
      (tester) async {
    final server = FakeNotificationServer([rejectedJson(1)]);
    final kit = await notificationKit(tester, server);
    await kit.pump(tester, _host);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    await tester.tap(find.text('Araç önerin reddedildi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(find.text('1'), findsNothing);
    // Girişte ve S16'dan dönüşte.
    expect(kit.server.count('GET $unreadPath'), 2);
  });
}
