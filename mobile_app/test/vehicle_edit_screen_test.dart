// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_edit_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _put = 'PUT /api/me/vehicles/1';

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<AuthTestKit> _open(
  WidgetTester tester,
  Map<String, Object?> vehicle,
) async {
  final kit = await signedInKit(
    tester,
    (o) => o.path.startsWith('/api/me/vehicles/')
        ? jsonResponse(200, vehicle)
        : null,
  );
  await kit.pump(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) =>
                  VehicleEditScreen(vehicle: UserVehicle.fromJson(vehicle)),
            ),
          ),
          child: const Text('aç'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('aç'));
  await tester.pumpAndSettle();
  return kit;
}

void main() {
  testWidgets('tüketim modu alanları ve önizlemeyi değiştirir', (tester) async {
    await _open(tester, vehicleJson(1, primary: true));
    expect(_field('Fabrika değerine göre fark'), findsNothing);
    expect(find.text('8'), findsNWidgets(2));

    await tapVisible(tester, find.text('Yüzde fark'));
    expect(find.text('–'), findsNWidgets(2));
    await tester.enterText(_field('Fabrika değerine göre fark'), '10');
    await tester.pumpAndSettle();
    expect(find.text('8,8'), findsOneWidget);
    expect(find.text('5,5'), findsOneWidget);

    await tapVisible(tester, find.text('Kendi değerim'));
    expect(_field('Fabrika değerine göre fark'), findsNothing);
    await tester.enterText(_field('Şehir içi'), '9,25');
    await tester.pumpAndSettle();
    // Biri alanda, biri önizlemede; otoyol fabrika değerinden gelir.
    expect(find.text('9,25'), findsNWidgets(2));
    expect(find.text('5'), findsNWidgets(2));
  });

  testWidgets('"Fabrika değeri" üç tüketim alanını null gönderir',
      (tester) async {
    final kit =
        await _open(tester, vehicleJson(1, primary: true, percent: 10));
    await tapVisible(tester, find.text('Fabrika değeri'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(lastBody(kit, _put), {
      'nickname': null,
      'activeFuelType': 'petrol',
      'customFuelPrice': null,
      'consumptionAdjustmentPercent': null,
      'customConsumptionCityL100km': null,
      'customConsumptionHighwayL100km': null,
    });
    expect(find.byType(VehicleEditScreen), findsNothing);
  });

  testWidgets('yüzde kaydı ve sınır doğrulaması', (tester) async {
    final kit = await _open(tester, vehicleJson(1, primary: true));
    await tapVisible(tester, find.text('Yüzde fark'));
    await tester.enterText(_field('Fabrika değerine göre fark'), '-51');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(find.text('-50 ile 100 arasında bir değer gir.'), findsOneWidget);
    expect(kit.server.count(_put), 0);

    await tester.enterText(_field('Fabrika değerine göre fark'), '-12,5');
    await tester.enterText(_field('Özel yakıt fiyatı'), '52,4');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    final body = lastBody(kit, _put)! as Map;
    expect(body['consumptionAdjustmentPercent'], -12.5);
    expect(body['customConsumptionCityL100km'], isNull);
    expect(body['customFuelPrice'], 52.4);
  });

  testWidgets('ana araç anahtarı: açılınca PATCH, sonra kapatılamaz',
      (tester) async {
    final kit = await _open(tester, vehicleJson(1));
    await tapVisible(tester, find.byType(Switch));
    expect(kit.server.count('PATCH /api/me/vehicles/1/primary'), 1);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    expect(find.text('Değiştirmek için başka bir aracı ana araç yap.'),
        findsOneWidget);
  });

  testWidgets('değişiklik varken geri çıkış onay ister', (tester) async {
    await _open(tester, vehicleJson(1, primary: true));
    await tester.enterText(_field('Takma ad'), 'Aile');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleEditScreen), findsOneWidget);

    await tester.enterText(_field('Takma ad'), '');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(VehicleEditScreen), findsNothing);
  });

  testWidgets('sunucunun alan hatası alanın altında gösterilir',
      (tester) async {
    final kit = await _open(tester, vehicleJson(1, primary: true));
    kit.server.handler = (_) =>
        errorResponse(400, 'INVALID_REQUEST', fields: ['customFuelPrice']);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(
      find.descendant(
        of: _field('Özel yakıt fiyatı'),
        matching: find.text('Girdiğin bilgileri kontrol et.'),
      ),
      findsOneWidget,
    );
  });
}
