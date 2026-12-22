// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/auth/screens/profile_screen.dart';
import 'package:mobile_app/features/fuel/screens/admin_fuel_prices_screen.dart';
import 'package:mobile_app/features/toll/screens/admin_tolls_screen.dart';
import 'package:mobile_app/features/vehicle/screens/admin_catalog_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/toll_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  Future<void> open(WidgetTester tester, List<String> permissions) async {
    final kit =
        await signedInKit(tester, tollServer(), permissions: permissions);
    await kit.pump(tester, const ProfileScreen(), size: const Size(360, 1200));
    await tester.pumpAndSettle();
  }

  testWidgets('USER yetkileriyle Yönetim bölümü yok', (tester) async {
    await open(tester, userPermissions);
    expect(find.text('Yönetim'), findsNothing);
  });

  testWidgets('yalnızca SUGGESTION_REVIEW: tek kısayol', (tester) async {
    await open(tester, [...userPermissions, 'SUGGESTION_REVIEW']);
    expect(find.text('Yönetim'), findsOneWidget);
    expect(find.text('Araç önerileri'), findsOneWidget);
    expect(find.text('Katalog yönetimi'), findsNothing);
  });

  testWidgets('FUEL_PRICE_UPDATE: S27 kısayolu ekranı açar', (tester) async {
    await open(tester, [...userPermissions, 'FUEL_PRICE_UPDATE']);
    expect(find.text('Katalog yönetimi'), findsNothing);
    await tester.tap(find.text('Yakıt fiyatı güncelle'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminFuelPricesScreen), findsOneWidget);
  });

  testWidgets('TOLL_EDIT yoksa S28 kısayolu yok', (tester) async {
    await open(tester, [...userPermissions, 'FUEL_PRICE_UPDATE']);
    expect(find.text('Yönetim'), findsOneWidget);
    expect(find.text('Geçiş tarifeleri'), findsNothing);
  });

  testWidgets('TOLL_EDIT: S28 kısayolu ekranı açar', (tester) async {
    await open(tester, [...userPermissions, 'TOLL_EDIT']);
    await tester.tap(find.text('Geçiş tarifeleri'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminTollsScreen), findsOneWidget);
    expect(find.text('Osmangazi Köprüsü'), findsOneWidget);
  });

  testWidgets('iki yetki: iki kısayol, dokununca ekran açılır', (tester) async {
    await open(tester, adminPermissions);
    expect(find.text('Araç önerileri'), findsOneWidget);
    await tester.tap(find.text('Katalog yönetimi'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminCatalogScreen), findsOneWidget);
    expect(find.text('Kayıt yok'), findsOneWidget);
  });
}
