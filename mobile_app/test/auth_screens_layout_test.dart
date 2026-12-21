// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/splash_screen.dart';
import 'package:mobile_app/features/auth/screens/change_password_screen.dart';
import 'package:mobile_app/features/auth/screens/delete_account_screen.dart';
import 'package:mobile_app/features/auth/screens/guest_account_screen.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'package:mobile_app/features/auth/screens/profile_screen.dart';
import 'package:mobile_app/features/auth/screens/register_screen.dart';
import 'package:mobile_app/features/settings/screens/settings_screen.dart';
import 'helpers/auth_test_kit.dart';

/// Taşma, test ortamında istisna olarak yakalanır.
void main() {
  const screens = <Widget>[
    SplashScreen(),
    LoginScreen(isRoot: true),
    RegisterScreen(),
    GuestAccountScreen(),
    ProfileScreen(),
    ChangePasswordScreen(),
    SettingsScreen(),
    DeleteAccountScreen(),
  ];

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'taşma yok: ${size.width.toInt()}x${size.height.toInt()}, metin x$scale',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final kit = AuthTestKit(tokens: oldTokens);
        await tester.runAsync(kit.auth.bootstrap);
        for (final screen in screens) {
          await kit.pump(tester, screen, size: size);
          await tester.pump(const Duration(milliseconds: 500));
          expect(tester.takeException(), isNull, reason: '$screen');
        }
      });
    }
  }
}
