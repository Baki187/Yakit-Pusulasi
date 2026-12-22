// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/settings/screens/settings_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _path = '/api/me/notification-preferences';
const _title = 'Yakıt fiyatı bildirimleri';
const _tall = Size(360, 1800);

void main() {
  bool value(WidgetTester tester) =>
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

  testWidgets('fiyat bildirimleri kapatılır ve sunucuya yazılır',
      (tester) async {
    final kit = await signedInKit(
        tester,
        (o) => o.path == _path && o.method == 'PUT'
            ? jsonResponse(200, o.data)
            : null);
    await kit.pump(tester, const SettingsScreen(), size: _tall);
    await tester.pumpAndSettle();
    expect(find.text(_title), findsOneWidget);
    expect(value(tester), isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(value(tester), isFalse);
    expect(lastBody(kit, 'PUT $_path'), {'fuelPriceAlerts': false});
  });

  testWidgets('kaydedilemezse önceki değere döner', (tester) async {
    final kit = await signedInKit(tester,
        (o) => o.path == _path && o.method == 'PUT' ? networkError(o) : null);
    await kit.pump(tester, const SettingsScreen(), size: _tall);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(kit.server.count('PUT $_path'), 1);
    expect(value(tester), isTrue);
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
  });

  testWidgets('tercih okunamazsa anahtar yerine yeniden deneme',
      (tester) async {
    var fail = true;
    final kit = await signedInKit(
        tester, (o) => o.path == _path && fail ? networkError(o) : null);
    await kit.pump(tester, const SettingsScreen(), size: _tall);
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNothing);
    fail = false;
    await tester.tap(find.byTooltip('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(value(tester), isTrue);
  });

  testWidgets('misafirde ve yetki yokken tercih görünmez', (tester) async {
    final guest = AuthTestKit();
    await guest.auth.continueAsGuest();
    final limited = await signedInKit(tester, (_) => null,
        permissions: ['CALC_RUN', 'PROFILE_OWN_MANAGE']);
    for (final kit in [guest, limited]) {
      await kit.pump(tester, const SettingsScreen(), size: _tall);
      await tester.pumpAndSettle();
      expect(find.text(_title), findsNothing);
      expect(kit.server.count('GET $_path'), 0);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
