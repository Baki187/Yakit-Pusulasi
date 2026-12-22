// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app.dart';
import 'package:mobile_app/core/navigation/home_shell.dart';
import 'package:mobile_app/core/splash_screen.dart';
import 'package:mobile_app/features/auth/providers/auth_controller.dart';
import 'package:mobile_app/features/auth/screens/change_password_screen.dart';
import 'package:mobile_app/features/auth/screens/delete_account_screen.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'package:mobile_app/features/auth/screens/profile_screen.dart';
import 'package:mobile_app/features/settings/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpApp(WidgetTester tester, AuthTestKit kit) async {
  AuthTestKit.setSize(tester, const Size(360, 640));
  await tester.pumpWidget(UncontrolledProviderScope(
    container: kit.container,
    child: const App(),
  ));
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

const _tr = {'app_locale': 'tr'};

void main() {
  testWidgets('ilk açılış girişe, misafir seçimi ana ekrana götürür',
      (tester) async {
    final kit = AuthTestKit(prefs: _tr);
    await _pumpApp(tester, kit);
    await _settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Misafir olarak devam et'));
    await tester.tap(find.text('Misafir olarak devam et'));
    await _settle(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('kökten kayıt: ana ekran açılır, geride giriş kalmaz',
      (tester) async {
    final kit = AuthTestKit(prefs: _tr);
    await _pumpApp(tester, kit);
    await _settle(tester);
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await _settle(tester);
    await tester.enterText(_field('Görünen ad'), 'Deneme');
    await tester.enterText(_field('E-posta'), 'a@b.co');
    await tester.enterText(_field('Parola'), 'parola123');
    await tester.enterText(_field('Parola tekrar'), 'parola123');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kayıt ol'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kayıt ol'));
    await _settle(tester);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(LoginScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('açılış: 5 sn sonra uyarı, ağ hatasında Tekrar dene',
      (tester) async {
    final kit = AuthTestKit(
      tokens: oldTokens,
      prefs: _tr,
      handler: (o) async {
        await Future<void>.delayed(const Duration(seconds: 8));
        return networkError(o);
      },
    );
    await _pumpApp(tester, kit);
    await tester.pump(const Duration(milliseconds: 4900));
    expect(find.textContaining('Sunucu uyanıyor'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('Sunucu uyanıyor'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await _settle(tester);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(kit.storage.tokens, same(oldTokens));

    kit.server.handler = happyServer;
    await tester.tap(find.text('Tekrar dene'));
    await _settle(tester);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('oturum düşünce açık ekranlar kapanır, neden gösterilir',
      (tester) async {
    final kit = AuthTestKit(tokens: oldTokens, prefs: _tr);
    await _pumpApp(tester, kit);
    await _settle(tester);
    await tester.tap(find.text('Hesabım'));
    await _settle(tester);
    await tester.tap(find.text('Parolayı değiştir'));
    await _settle(tester);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);

    kit.server.handler = (_) => errorResponse(401, 'UNAUTHORIZED');
    await tester.runAsync(
        () => kit.auth.refreshProfile().catchError((Object _) {}));
    await _settle(tester);
    expect(find.byType(ChangePasswordScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Oturumun sona erdi, tekrar giriş yap.'), findsOneWidget);
  });

  testWidgets('hesap silme uçtan uca', (tester) async {
    final kit = AuthTestKit(tokens: oldTokens, prefs: _tr);
    await _pumpApp(tester, kit);
    await _settle(tester);
    await tester.tap(find.text('Hesabım'));
    await _settle(tester);
    await tester.tap(find.text('Ayarlar'));
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Hesabı sil'), 200);
    await tester.tap(find.text('Hesabı sil'));
    await _settle(tester);

    final submit = find.widgetWithText(FilledButton, 'Hesabı sil');
    await tester.ensureVisible(submit);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.enterText(_field('Parola'), 'parola123');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    kit.server.handler =
        (_) => errorResponse(400, 'INVALID_REQUEST', fields: ['password']);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _settle(tester);
    expect(find.text('Parola hatalı'), findsOneWidget);

    kit.server.handler = (_) => errorResponse(409, 'LAST_SUPER_ADMIN');
    await tester.enterText(_field('Parola'), 'parola124');
    await tester.pump();
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _settle(tester);
    expect(find.text('Son yönetici hesabı üzerinde bu işlem yapılamaz.'),
        findsOneWidget);
    await tester.tap(find.text('Tamam'));
    await _settle(tester);

    kit.server.handler = happyServer;
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _settle(tester);
    expect(find.byType(DeleteAccountScreen), findsNothing);
    expect(find.text('Hesabın silindi.'), findsOneWidget);
  });

  group('profil ve ayarlar', () {
    Future<AuthTestKit> signedIn(WidgetTester tester,
        {String role = 'USER'}) async {
      final kit = AuthTestKit(
        tokens: oldTokens,
        handler: (o) => o.path == '/api/me' && o.method == 'GET'
            ? jsonResponse(200, meJson(role: role))
            : happyServer(o),
      );
      await tester.runAsync(kit.auth.bootstrap);
      return kit;
    }

    testWidgets('rol gösterimi, ad düzenleme ve çıkış onayı', (tester) async {
      final kit = await signedIn(tester, role: 'SUPER_ADMIN');
      await kit.pump(tester, const ProfileScreen());
      expect(find.text('Sistem sahibi'), findsOneWidget);

      kit.server.handler =
          (_) => jsonResponse(200, meJson(displayName: 'Yeni Ad'));
      await tester.tap(find.byTooltip('Görünen adı düzenle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '  Yeni Ad ');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Yeni Ad'), findsOneWidget);
      expect(kit.server.requests.last.data, {'displayName': 'Yeni Ad'});

      await tester.tap(find.text('Çıkış yap'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(kit.state, isA<AuthSignedIn>());
    });

    testWidgets('yanlış mevcut parola alan altında, başarıda bilgi',
        (tester) async {
      final kit = await signedIn(tester);
      await kit.pump(tester, const ChangePasswordScreen());
      await tester.enterText(_field('Mevcut parola'), 'eski1234');
      await tester.enterText(_field('Yeni parola'), 'yeni1234');
      await tester.enterText(_field('Yeni parola tekrar'), 'yeni1234');
      kit.server.handler = (_) =>
          errorResponse(400, 'INVALID_REQUEST', fields: ['currentPassword']);
      final submit = find.widgetWithText(FilledButton, 'Parolayı değiştir');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Mevcut parola hatalı'), findsOneWidget);

      kit.server.handler = happyServer;
      await tester.enterText(_field('Mevcut parola'), 'eski1235');
      await tester.pump();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining('Parolan değiştirildi'), findsOneWidget);
      expect(kit.storage.tokens?.refreshToken, 'r2');
    });

    testWidgets('saklama süresi hatada eski değere döner; dil sunucuya yazılır',
        (tester) async {
      final kit = await signedIn(tester);
      await kit.pump(tester, const SettingsScreen());
      String? retention() => tester
          .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
          .groupValue;

      kit.server.handler = (o) =>
          o.path == '/api/me/settings' ? networkError(o) : happyServer(o);
      await tester.scrollUntilVisible(find.text('Sınırsız'), 200);
      await tester.ensureVisible(find.text('Sınırsız'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sınırsız'));
      await tester.pumpAndSettle();
      expect(kit.server.requests.last.data, {'routeRetention': 'unlimited'});
      expect(retention(), '3m');
      expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);

      kit.server.handler = happyServer;
      await tester.scrollUntilVisible(find.text('English'), -200);
      await tester.ensureVisible(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(kit.server.requests.last.data, {'preferredLanguage': 'en'});
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_locale'), 'en');
    });

    testWidgets('misafir ayarlarında hesap seçenekleri yok', (tester) async {
      final kit = AuthTestKit();
      await kit.auth.continueAsGuest();
      await kit.pump(tester, const SettingsScreen(), size: const Size(360, 1600));
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Rota saklama süresi'), findsNothing);
      expect(find.text('Hesabı sil'), findsNothing);
      expect(kit.server.requests, isEmpty);
    });
  });
}
