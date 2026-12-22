// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/screens/my_vehicles_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

Future<AuthTestKit> _open(
  WidgetTester tester,
  List<Map<String, Object?>> vehicles,
) async {
  final kit = await signedInKit(
    tester,
    (o) => o.method == 'GET' && o.path == '/api/me/vehicles'
        ? jsonResponse(200, vehicles)
        : o.method == 'DELETE'
            ? jsonResponse(204)
            : null,
  );
  await kit.pump(tester, const MyVehiclesScreen());
  await tester.pumpAndSettle();
  return kit;
}

Finder _addButton() => find.ancestor(
      of: find.text('Araç ekle'),
      matching: find.bySubtype<FilledButton>(),
    );

void main() {
  testWidgets('boş durum ve ekle düğmesi', (tester) async {
    await _open(tester, []);
    expect(find.text('Henüz araç eklemedin'), findsOneWidget);
    expect(tester.widget<FilledButton>(_addButton()).onPressed, isNotNull);
  });

  testWidgets('5 araçta "Araç ekle" devre dışı ve açıklama görünür',
      (tester) async {
    await _open(tester,
        [for (var i = 1; i <= 5; i++) vehicleJson(i, primary: i == 1)]);
    expect(tester.widget<FilledButton>(_addButton()).onPressed, isNull);
    expect(find.text('En fazla 5 araç ekleyebilirsin.'), findsOneWidget);
  });

  testWidgets('4 araçta ekleme açık; kart etkin tüketimi gösterir',
      (tester) async {
    await _open(tester, [
      vehicleJson(1,
          primary: true,
          nickname: 'Aile',
          effectiveCity: 8.8,
          effectiveHighway: 5.5),
      vehicleJson(2, fuel: 'phev', activeFuel: 'electric', electric: 16.5),
      vehicleJson(3),
      vehicleJson(4),
    ]);
    expect(tester.widget<FilledButton>(_addButton()).onPressed, isNotNull);
    expect(find.text('En fazla 5 araç ekleyebilirsin.'), findsNothing);
    expect(find.text('Aile'), findsOneWidget);
    expect(find.text('Ana araç'), findsOneWidget);
    expect(find.text('Şehir içi 8,8 · Otoyol 5,5 L/100 km'), findsOneWidget);
    expect(find.text('16,5 kWh/100 km'), findsOneWidget);
  });

  testWidgets('silme onay ister', (tester) async {
    final kit = await _open(tester, [vehicleJson(1, primary: true)]);
    Future<void> openDialog() async {
      await tester.tap(find.byTooltip('Diğer işlemler'));
      await tester.pumpAndSettle();
      expect(find.text('Ana araç yap'), findsNothing);
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
    }

    await openDialog();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(kit.server.count('DELETE /api/me/vehicles/1'), 0);
    await openDialog();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(kit.server.count('DELETE /api/me/vehicles/1'), 1);
  });

  testWidgets('hata ve Tekrar dene', (tester) async {
    final kit = await signedInKit(tester, (o) => null);
    kit.server.handler = networkError;
    await kit.pump(tester, const MyVehiclesScreen());
    await tester.pumpAndSettle();
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    kit.server.handler = (_) => jsonResponse(200, [vehicleJson(1)]);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Fiat Egea (2022)'), findsOneWidget);
  });
}
