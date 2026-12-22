import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/screens/admin_catalog_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

Future<AuthTestKit> _open(
  WidgetTester tester, {
  ResponseBody Function(RequestOptions)? admin,
}) async {
  final kit = await signedInKit(
    tester,
    (o) => switch (o.path) {
      '/api/vehicles/brands' => jsonResponse(200, [
          {'id': 1, 'name': 'Fiat'},
          {'id': 2, 'name': 'Isuzu'},
        ]),
      '/api/vehicles/brands/1/models' => jsonResponse(200, [
          {'id': 3, 'name': 'Egea', 'startYear': 2015, 'endYear': 2024},
        ]),
      '/api/vehicles/models/3/trims' => jsonResponse(200, [trimJson()]),
      _ when o.path.startsWith('/api/admin/catalog') =>
        admin?.call(o) ?? jsonResponse(204),
      _ => null,
    },
    permissions: adminPermissions,
  );
  await kit.pump(tester, const AdminCatalogScreen());
  await tester.pumpAndSettle();
  return kit;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String action) async {
  await _tap(tester, find.byTooltip('Diğer işlemler').first);
  await _tap(tester, find.text(action));
}

void main() {
  testWidgets('yerel arama Türkçe I/i farkını yok sayar', (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField), 'isu');
    await tester.pumpAndSettle();
    expect(find.text('Isuzu'), findsOneWidget);
    expect(find.text('Fiat'), findsNothing);
  });

  testWidgets('CATALOG_DUPLICATE ad alanının altında; düzeltince eklenir',
      (tester) async {
    var duplicate = true;
    final kit = await _open(
      tester,
      admin: (_) => duplicate
          ? errorResponse(409, 'CATALOG_DUPLICATE')
          : jsonResponse(201, {'id': 9, 'name': 'Dacia'}),
    );
    await _tap(tester, find.byTooltip('Marka ekle'));
    await tester.enterText(_field('Marka'), 'fiat');
    await _tap(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(
      find.descendant(
        of: _field('Marka'),
        matching: find.text('Bu adla bir kayıt zaten var.'),
      ),
      findsOneWidget,
    );

    duplicate = false;
    await tester.enterText(_field('Marka'), 'Dacia');
    await tester.pump();
    await _tap(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(lastBody(kit, 'POST /api/admin/catalog/brands'),
        {'name': 'Dacia', 'country': null});
    expect(kit.server.count('GET /api/vehicles/brands'), 2);
  });

  testWidgets('CATALOG_IN_USE silmede diyalog', (tester) async {
    await _open(tester, admin: (_) => errorResponse(409, 'CATALOG_IN_USE'));
    await _menu(tester, 'Sil');
    await _tap(tester, find.widgetWithText(FilledButton, 'Sil'));
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(
            'Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('marka → model → donanım; model yılı sırası ve donanım kaydı',
      (tester) async {
    final kit = await _open(tester);
    await _tap(tester, find.text('Fiat'));
    expect(find.text('2015–2024'), findsOneWidget);
    await _menu(tester, 'Düzenle');
    await tester.enterText(_field('Bitiş yılı (isteğe bağlı)'), '2010');
    await _tap(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(find.text('Bitiş yılı başlangıç yılından önce olamaz.'),
        findsOneWidget);
    await _tap(tester, find.text('Vazgeç'));

    await _tap(tester, find.text('Egea'));
    await _tap(tester, find.text('2022 • Urban'));
    await tester.enterText(_field('Şehir içi'), '61');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(find.text("0'dan büyük, en fazla 60 olan bir değer gir."),
        findsOneWidget);
    await tester.enterText(_field('Şehir içi'), '7,2');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    final body = lastBody(kit, 'PUT /api/admin/catalog/trims/5')! as Map;
    expect(body['consumptionCityL100km'], 7.2);
    expect(body['trimName'], 'Urban');
    expect(kit.server.count('GET /api/vehicles/models/3/trims'), 2);
  });
}
