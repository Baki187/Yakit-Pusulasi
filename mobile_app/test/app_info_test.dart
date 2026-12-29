import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/splash_screen.dart';
import 'package:mobile_app/features/app_info/screens/privacy_policy_screen.dart';
import 'package:mobile_app/features/app_info/utils/app_info.dart';
import 'package:mobile_app/features/auth/screens/guest_account_screen.dart';
import 'package:mobile_app/features/auth/screens/register_screen.dart';
import 'package:mobile_app/features/settings/screens/settings_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _tall = Size(360, 2400);
const _email = 'iletisim@example.com';

AuthTestKit _kit({String email = '', FakeExternalActions? actions}) =>
    AuthTestKit(device: [
      ...fakeDevice(actions: actions ?? FakeExternalActions()),
      contactEmailProvider.overrideWithValue(email),
    ]);

void main() {
  test('sürüm pubspec.yaml ile aynı', () {
    final version = RegExp(r'^version: ([\d.]+)\+\d+\s*$', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync())!
        .group(1);
    expect(AppInfo.appVersion, version);
  });

  const titles = {
    'tr': [
      'Gizlilik politikası',
      'Güncelleme: 28 Ara 2026',
      'Hangi bilgileri tutuyoruz',
      'Konumun',
      'İstatistik ve güvenlik kayıtları',
      'Kimlerle paylaşılıyor',
      'Verilerini silme',
      'Misafir kullanım',
      'İletişim',
    ],
    'en': [
      'Privacy policy',
      'Updated: Dec 28, 2026',
      'What we store',
      'Your location',
      'Statistics and security records',
      'Who receives data',
      'Deleting your data',
      'Using the app as a guest',
      'Contact',
    ],
  };
  for (final MapEntry(key: lang, value: texts) in titles.entries) {
    testWidgets('S20 bölümleri ($lang), ağ isteği yok', (tester) async {
      final kit = _kit(email: _email);
      await kit.pump(tester, const PrivacyPolicyScreen(),
          size: _tall, lang: lang);
      await tester.pumpAndSettle();
      for (final text in [...texts, _email]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(kit.server.requests, isEmpty);
    });
  }

  for (final lang in ['tr', 'en']) {
    testWidgets('S20 yedek servisleri de sayar ($lang)', (tester) async {
      await _kit()
          .pump(tester, const PrivacyPolicyScreen(), size: _tall, lang: lang);
      await tester.pumpAndSettle();
      for (final service in [
        'OSRM',
        'Stadia Maps',
        'Geoapify',
        'Nominatim',
        'Photon',
      ]) {
        expect(find.textContaining(service), findsOneWidget, reason: service);
      }
    });
  }

  testWidgets('CONTACT_EMAIL boşken iletişim bölümü yok', (tester) async {
    await _kit().pump(tester, const PrivacyPolicyScreen(), size: _tall);
    await tester.pumpAndSettle();
    expect(find.text('Misafir kullanım'), findsOneWidget);
    expect(find.text('İletişim'), findsNothing);
    expect(find.byIcon(Icons.mail_outline), findsNothing);
  });

  testWidgets('e-posta uygulaması açılır; açılamazsa snackbar', (tester) async {
    final actions = FakeExternalActions();
    await _kit(email: _email, actions: actions)
        .pump(tester, const PrivacyPolicyScreen(), size: _tall);
    await tester.tap(find.text(_email));
    await tester.pumpAndSettle();
    expect(actions.opened.single.toString(), 'mailto:$_email');

    actions.canOpen = false;
    await tester.tap(find.text(_email));
    await tester.pumpAndSettle();
    expect(find.text('E-posta uygulaması açılamadı.'), findsOneWidget);
  });

  for (final (lang, dark) in [('tr', false), ('en', true)]) {
    testWidgets('S20 360 dp ve 1,3 ölçekte taşmaz ($lang)', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _kit(email: _email).pump(tester, const PrivacyPolicyScreen(),
          lang: lang, dark: dark);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(_email));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('misafir Hesap → Ayarlar → Gizlilik politikası', (tester) async {
    final kit = _kit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const GuestAccountScreen(), size: _tall);
    await tapVisible(tester, find.text('Ayarlar'));
    await tapVisible(tester, find.text('Gizlilik politikası'));
    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
  });

  testWidgets('S03 bilgilendirmesi ve bağlantısı', (tester) async {
    await _kit().pump(tester, const RegisterScreen());
    final notice =
        find.text('Kayıt olarak gizlilik politikasını okuduğunu belirtirsin.');
    expect(notice, findsOneWidget);
    expect(
      tester.getTopLeft(notice).dy,
      greaterThan(tester
          .getBottomLeft(find.widgetWithText(FilledButton, 'Kayıt ol'))
          .dy),
    );
    await tapVisible(tester, find.text('Gizlilik politikası'));
    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
  });

  testWidgets('Hakkında: sürüm, kaynaklar, bağlantılar ve lisanslar',
      (tester) async {
    final actions = FakeExternalActions();
    await _kit(actions: actions)
        .pump(tester, const SettingsScreen(), size: _tall);
    await tester.pumpAndSettle();
    expect(find.text('Hakkında'), findsOneWidget);
    expect(find.text('Sürüm ${AppInfo.appVersion}'), findsOneWidget);
    for (final source in [
      '(ODbL)',
      'OSRM (FOSSGIS',
      'Stadia Maps (Valhalla)',
      'Geoapify',
      'Nominatim',
      'Photon (komoot)',
      'GeoNames (CC BY 4.0)',
    ]) {
      expect(find.textContaining(source), findsOneWidget, reason: source);
    }

    await tester.tap(find.text('Veri kaynakları'));
    await tester.tap(find.text('Haritayı düzelt'));
    await tester.pumpAndSettle();
    expect(actions.opened.map((uri) => '$uri'), [
      'https://www.openstreetmap.org/copyright',
      'https://www.openstreetmap.org/fixthemap',
    ]);

    actions.canOpen = false;
    await tester.tap(find.text('Haritayı düzelt'));
    await tester.pumpAndSettle();
    expect(find.text('Bağlantı açılamadı.'), findsOneWidget);

    await tester.tap(find.text('Açık kaynak lisansları'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('S01 uygulama simgesini gösterir', (tester) async {
    await _kit().pump(tester, const SplashScreen());
    expect(
      find.image(const AssetImage('assets/app_icon.png')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpWidget(const SizedBox());
  });
}
