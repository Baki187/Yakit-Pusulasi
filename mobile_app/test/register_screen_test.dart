// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/auth/screens/register_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

const _rule = '8–72 karakter, en az bir harf ve bir rakam.';
const _ruleError =
    'Parola 8–72 karakter olmalı, en az bir harf ve bir rakam içermeli.';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _fill(
  WidgetTester tester, {
  required String password,
  required String repeat,
}) async {
  await tester.enterText(_field('Görünen ad'), 'Deneme');
  await tester.enterText(_field('E-posta'), 'a@b.co');
  await tester.enterText(_field('Parola'), password);
  await tester.enterText(_field('Parola tekrar'), repeat);
  final submit = find.widgetWithText(FilledButton, 'Kayıt ol');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  for (final weak in ['kisa1', 'harflervar', '12345678', 'a1${'x' * 71}']) {
    testWidgets('zayıf parola reddedilir (${weak.length} karakter)',
        (tester) async {
      final kit = AuthTestKit();
      await kit.pump(tester, const RegisterScreen());
      await _fill(tester, password: weak, repeat: weak);
      expect(find.text(_ruleError), findsOneWidget);
      expect(find.text(_rule), findsOneWidget);
      expect(kit.server.requests, isEmpty);
    });
  }

  testWidgets('parola tekrarı uyuşmuyor', (tester) async {
    final kit = AuthTestKit();
    await kit.pump(tester, const RegisterScreen(), size: const Size(800, 360));
    await _fill(tester, password: 'şifre123', repeat: 'şifre124');
    expect(find.text('Parolalar aynı değil.'), findsOneWidget);
    expect(find.text(_ruleError), findsNothing);
    expect(kit.server.requests, isEmpty);
  });

  testWidgets('EMAIL_ALREADY_EXISTS e-posta alanının altında', (tester) async {
    final kit =
        AuthTestKit(handler: (_) => errorResponse(409, 'EMAIL_ALREADY_EXISTS'));
    await kit.pump(tester, const RegisterScreen());
    await _fill(tester, password: 'parola123', repeat: 'parola123');

    final error = find.descendant(
      of: _field('E-posta'),
      matching: find.text('Bu e-posta ile zaten bir hesap var.'),
    );
    expect(error, findsOneWidget);

    await tester.enterText(_field('E-posta'), 'c@d.co');
    await tester.pumpAndSettle();
    expect(error, findsNothing);
  });
}
