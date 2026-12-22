// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/admin/screens/admin_home_screen.dart';
import 'package:mobile_app/features/admin/screens/admin_user_detail_screen.dart';
import 'package:mobile_app/features/admin/screens/admin_users_screen.dart';
import 'package:mobile_app/features/admin/screens/app_settings_screen.dart';
import 'package:mobile_app/features/admin/screens/audit_log_screen.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

/// Taşma, test ortamında istisna olarak yakalanır.
void main() {
  const longName = 'Uzun Adlı Deneme Kullanıcısı ve Soyadı Çokuzunoğulları';
  const screens = <Widget>[
    AdminHomeScreen(),
    AdminUsersScreen(),
    AdminUserDetailScreen(userId: 9),
    AuditLogScreen(),
    AppSettingsScreen(),
  ];

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final lang in ['tr', 'en']) {
        testWidgets(
            'taşma yok: ${size.width.toInt()}x${size.height.toInt()}, '
            'metin x$scale, $lang', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final kit = await adminKit(
            tester,
            override: (o) => switch (o.path) {
              usersPath =>
                pageResponse([adminUserJson(9, name: longName)], totalPages: 2),
              '$usersPath/9' =>
                jsonResponse(200, adminUserJson(9, name: longName)),
              auditPath => pageResponse([
                  auditJson(1, 'TOKEN_REUSE_DETECTED',
                      actor: longName, targetName: longName),
                ], totalPages: 2),
              _ => null,
            },
          );
          for (final screen in screens) {
            await kit.pump(tester, screen,
                size: size, dark: scale == 1.3, lang: lang);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$screen');
            for (var i = 0; i < 4; i++) {
              await tester.drag(
                  find.byType(Scrollable).first, const Offset(0, -500),
                  warnIfMissed: false);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull,
                  reason: '$screen (kaydırma)');
            }
          }
        });
      }
    }
  }
}
