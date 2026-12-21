import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/auth/providers/auth_controller.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

final _submit = find.widgetWithText(FilledButton, 'Giriş yap');

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(
      find.widgetWithText(TextFormField, 'E-posta'), ' a@b.co ');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Parola'), 'parola123');
}

void main() {
  for (final size in const [Size(360, 640), Size(800, 360)]) {
    testWidgets('boş alanlarda doğrulama mesajları $size', (tester) async {
      final kit = AuthTestKit();
      await kit.pump(tester, const LoginScreen(isRoot: true), size: size);
      await tester.ensureVisible(_submit);
      await tester.tap(_submit);
      await tester.pumpAndSettle();

      expect(find.text('Geçerli bir e-posta gir.'), findsOneWidget);
      expect(find.text('Parolanı gir.'), findsOneWidget);
      expect(find.text('Misafir olarak devam et'), findsOneWidget);
      expect(kit.server.requests, isEmpty);
    });
  }

  testWidgets('yanlış bilgide formda Türkçe hata, sunucu metni yok',
      (tester) async {
    final kit =
        AuthTestKit(handler: (_) => errorResponse(401, 'INVALID_CREDENTIALS'));
    await kit.pump(tester, const LoginScreen());
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(find.text('E-posta veya parola hatalı.'), findsOneWidget);
    expect(find.text('sunucu metni'), findsNothing);
    expect(find.text('Misafir olarak devam et'), findsNothing);
    expect(kit.server.requests.single.data,
        {'email': 'a@b.co', 'password': 'parola123'});
  });

  testWidgets('gönderim sürerken düğme devre dışı', (tester) async {
    final response = Completer<ResponseBody>();
    final kit = AuthTestKit(handler: (_) => response.future);
    await kit.pump(tester, const LoginScreen());
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );

    response.complete(errorResponse(429, 'TOO_MANY_REQUESTS'));
    await tester.pumpAndSettle();
    expect(find.text('Çok fazla istek gönderdin, biraz bekle.'), findsOneWidget);
    expect(tester.widget<FilledButton>(_submit).onPressed, isNotNull);
  });

  testWidgets('engelli hesap şeritte, ağ hatası Tekrar dene ile',
      (tester) async {
    final kit =
        AuthTestKit(handler: (_) => errorResponse(403, 'ACCOUNT_BLOCKED'));
    await kit.pump(tester, const LoginScreen());
    await _fill(tester);
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    expect(find.text('Hesabın erişime kapatılmış.'), findsOneWidget);

    kit.server.handler = networkError;
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    expect(find.text('Hesabın erişime kapatılmış.'), findsNothing);
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);

    kit.server.handler = happyServer;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(kit.state, isA<AuthSignedIn>());
  });
}
