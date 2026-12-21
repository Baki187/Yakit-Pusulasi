// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/navigation/home_shell.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'package:mobile_app/features/auth/widgets/login_required_sheet.dart';
import 'package:mobile_app/features/vehicle/screens/my_vehicles_screen.dart';
import 'helpers/auth_test_kit.dart';

/// Harita sürekli çizim isteyebildiği için `pumpAndSettle` kullanılmaz.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('misafir Araçlarım kısayolu: alt sayfa, giriş, araç ekranı',
      (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const HomeShell());

    await tester.tap(find.byTooltip('Araçlarım'));
    await _settle(tester);
    expect(find.byType(LoginRequiredSheet), findsOneWidget);
    expect(find.text('Giriş yap veya kayıt ol'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await _settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'E-posta'), 'a@b.co');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Parola'), 'parola123');
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await _settle(tester);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(MyVehiclesScreen), findsOneWidget);
  });

  testWidgets('Vazgeç sayfayı kapatır, istek atılmaz', (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const HomeShell(), size: const Size(800, 360));
    await tester.tap(find.byTooltip('Araçlarım'));
    await _settle(tester);
    await tester.ensureVisible(find.text('Vazgeç'));
    await tester.tap(find.text('Vazgeç'));
    await _settle(tester);
    expect(find.byType(LoginRequiredSheet), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(kit.server.count('GET /api/me/vehicles'), 0);
  });
}
