// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/navigation/admin_shortcuts.dart';
import 'package:mobile_app/features/admin/screens/admin_home_screen.dart';
import 'package:mobile_app/features/admin/screens/admin_users_screen.dart';
import 'package:mobile_app/features/admin/screens/app_settings_screen.dart';
import 'package:mobile_app/features/admin/screens/audit_log_screen.dart';
import 'package:mobile_app/features/auth/screens/profile_screen.dart';
import 'package:mobile_app/features/fuel/screens/admin_fuel_prices_screen.dart';
import 'package:mobile_app/features/toll/screens/admin_tolls_screen.dart';
import 'package:mobile_app/features/vehicle/screens/admin_catalog_screen.dart';
import 'package:mobile_app/features/vehicle/screens/admin_suggestions_screen.dart';
import 'package:mobile_app/l10n/app_localizations_tr.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/toll_test_kit.dart';

const _all = [
  'Kullanıcılar',
  'Araç önerileri',
  'Katalog yönetimi',
  'Yakıt fiyatı güncelle',
  'Geçiş tarifeleri',
  'Denetim kaydı',
  'Uygulama ayarları',
];

void main() {
  final l10n = AppLocalizationsTr();
  List<String> labels(List<String> permissions) => [
        for (final shortcut in adminShortcutsFor(permissions.toSet()))
          shortcut.label(l10n),
      ];

  Future<void> openProfile(
      WidgetTester tester, List<String> permissions) async {
    final kit = await adminKit(tester,
        override: tollServer(), permissions: permissions);
    await kit.pump(tester, const ProfileScreen(), size: const Size(360, 1200));
    await tester.pumpAndSettle();
  }

  test('yetki → kısayol', () {
    expect(labels(userPermissions), isEmpty);
    expect(labels(adminRolePermissions), _all.take(5));
    expect(labels(superAdminPermissions), _all);
    expect(labels(['TOLL_EDIT']), ['Geçiş tarifeleri']);
  });

  testWidgets('USER yetkileriyle yönetim girişi yok', (tester) async {
    await openProfile(tester, userPermissions);
    expect(find.text('Yönetim'), findsNothing);
    expect(find.text('Yönetim paneli'), findsNothing);
  });

  for (final permission in ['STATS_VIEW', 'TOLL_EDIT', 'AUDIT_VIEW']) {
    testWidgets('yalnızca $permission: Hesabım\'da tek giriş paneli açar',
        (tester) async {
      await openProfile(tester, [...userPermissions, permission]);
      expect(find.text('Geçiş tarifeleri'), findsNothing);
      await tester.tap(find.text('Yönetim paneli'));
      await tester.pumpAndSettle();
      expect(find.byType(AdminHomeScreen), findsOneWidget);
    });
  }

  testWidgets('kısayollar kendi ekranını açar', (tester) async {
    final kit = await adminKit(tester, override: tollServer());
    final screens = <String, Type>{
      'Kullanıcılar': AdminUsersScreen,
      'Araç önerileri': AdminSuggestionsScreen,
      'Katalog yönetimi': AdminCatalogScreen,
      'Yakıt fiyatı güncelle': AdminFuelPricesScreen,
      'Geçiş tarifeleri': AdminTollsScreen,
      'Denetim kaydı': AuditLogScreen,
      'Uygulama ayarları': AppSettingsScreen,
    };
    await kit.pump(tester, const AdminHomeScreen(),
        size: const Size(400, 1800));
    await tester.pumpAndSettle();
    for (final MapEntry(key: label, value: screen) in screens.entries) {
      await tester.tap(find.widgetWithText(ListTile, label));
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget, reason: label);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
  });
}
