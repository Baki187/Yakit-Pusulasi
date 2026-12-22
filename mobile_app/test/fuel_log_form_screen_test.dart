import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/fuel_log/models/fuel_log.dart';
import 'package:mobile_app/features/fuel_log/screens/fuel_log_form_screen.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _create = 'POST /api/me/fuel-logs';
const _update = 'PUT /api/me/fuel-logs/4';

void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  final amount = field('Miktar');
  final cost = field('Tutar');
  final odometer = field('Kilometre sayacı');
  final save = find.widgetWithText(FilledButton, 'Kaydet');
  final fuelDropdown =
      find.widgetWithText(DropdownButtonFormField<String>, 'Yakıt türü');

  Future<AuthTestKit> open(
    WidgetTester tester, {
    Map<String, Object?>? vehicle,
    Map<String, Object?>? log,
    ResponseBody? Function(RequestOptions)? override,
    String lang = 'tr',
  }) async {
    final json = vehicle ?? vehicleJson(1, primary: true);
    final kit = await signedInKit(
      tester,
      (o) =>
          override?.call(o) ??
          switch ('${o.method} ${o.path}') {
            'GET /api/me/vehicles' => jsonResponse(200, [
                json,
                vehicleJson(2, nickname: 'Dizel', fuel: 'diesel', activeFuel: 'diesel'),
              ]),
            'GET /api/me/fuel-logs' => fuelLogPage([
                fuelLogJson(9, km: 10600),
                fuelLogJson(8, km: 10300),
              ]),
            _create => jsonResponse(201, fuelLogJson(10)),
            _update => jsonResponse(200, fuelLogJson(4)),
            'DELETE /api/me/fuel-logs/4' => jsonResponse(204),
            _ => null,
          },
    );
    await kit.pump(tester, const Scaffold(),
        size: const Size(360, 1100), lang: lang);
    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
            builder: (_) => FuelLogFormScreen(
              vehicle: UserVehicle.fromJson(json),
              log: log == null ? null : FuelLog.fromJson(log),
            ),
          ),
        );
    await tester.pumpAndSettle();
    return kit;
  }

  Future<void> fill(WidgetTester tester, String l, String tl, String km) async {
    await tester.enterText(amount, l);
    await tester.enterText(cost, tl);
    await tester.enterText(odometer, km);
    await tester.pumpAndSettle();
  }

  testWidgets('virgüllü ve noktalı sayı; birim fiyat ve istek gövdesi',
      (tester) async {
    final kit = await open(tester);
    expect(find.text('–'), findsOneWidget);
    expect(find.text('Son kayıt: 10.600 km'), findsOneWidget);
    await fill(tester, '40,5', '2230.45', '10900');
    expect(find.text('55,073 ₺/L'), findsOneWidget);
    await tapVisible(tester, find.text('Depo doldu'));
    await tapVisible(tester, save);
    final today = DateTime.now();
    String two(int n) => '$n'.padLeft(2, '0');
    expect(lastBody(kit, _create), {
      'userVehicleId': 1,
      'fueledAt': '${today.year}-${two(today.month)}-${two(today.day)}',
      'fuelType': 'petrol',
      'liters': 40.5,
      'totalCostTl': 2230.45,
      'odometerKm': 10900,
      'isFullTank': true,
    });
    expect(find.byType(FuelLogFormScreen), findsNothing);
    expect(find.text('Kaydedildi'), findsOneWidget);
  });

  testWidgets('sınırlar', (tester) async {
    final kit = await open(tester);
    await tapVisible(tester, save);
    expect(find.text('Bu alan zorunlu.'), findsNWidgets(3));

    await fill(tester, '200,01', '100000,01', '2000001');
    await tapVisible(tester, save);
    expect(find.text("0'dan büyük, en fazla 200 olan bir değer gir."),
        findsOneWidget);
    expect(find.text('0 ile 100000 arasında bir değer gir.'), findsOneWidget);
    expect(find.text('0 ile 2000000 arasında bir değer gir.'), findsOneWidget);

    await fill(tester, '0', '1,234', '0');
    await tapVisible(tester, save);
    expect(find.text("0'dan büyük, en fazla 200 olan bir değer gir."),
        findsOneWidget);
    expect(find.text('En fazla 2 ondalık basamak gir.'), findsOneWidget);
    expect(kit.server.count(_create), 0);

    await fill(tester, '200', '0', '2000000');
    await tapVisible(tester, save);
    expect(kit.server.count(_create), 1);
  });

  testWidgets('tarih seçici 2000-01-01 ile bugün arası', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    final dialog =
        tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(dialog.firstDate, DateTime(2000));
    expect(dialog.lastDate, DateUtils.dateOnly(DateTime.now()));
  });

  testWidgets('araca izinli yakıtlar; araç değişince yakıt da değişir',
      (tester) async {
    final kit = await open(tester,
        vehicle: vehicleJson(1, primary: true, activeFuel: 'lpg'));
    await tester.tap(fuelDropdown);
    await tester.pumpAndSettle();
    expect(find.text('Benzin'), findsWidgets);
    expect(find.text('LPG'), findsWidgets);
    expect(find.text('Motorin'), findsNothing);
    expect(find.text('Elektrik'), findsNothing);
    await tester.tap(find.text('LPG').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dizel').last);
    await tester.pumpAndSettle();
    await fill(tester, '10', '500', '10900');
    await tapVisible(tester, save);
    final body = lastBody(kit, _create) as Map;
    expect(body['userVehicleId'], 2);
    expect(body['fuelType'], 'diesel');
  });

  testWidgets('elektrikli araçta birim kWh', (tester) async {
    await open(tester,
        vehicle: vehicleJson(1,
            primary: true, fuel: 'electric', activeFuel: 'electric'));
    await fill(tester, '50', '455', '100');
    expect(find.text('9,10 ₺/kWh'), findsOneWidget);
  });

  testWidgets('odometerKm hatası alan altında; değişiklikte silinir',
      (tester) async {
    const message = 'Kilometre, önceki ve sonraki kayıtlarla uyumlu değil';
    await open(
      tester,
      override: (o) => '${o.method} ${o.path}' == _create
          ? errorResponse(400, 'INVALID_REQUEST', fields: ['odometerKm'])
          : null,
    );
    await fill(tester, '10', '500', '5');
    await tapVisible(tester, save);
    expect(find.descendant(of: odometer, matching: find.text(message)),
        findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(FuelLogFormScreen), findsOneWidget);
    await tester.enterText(odometer, '10900');
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  testWidgets('sunucunun tarih hatası alanda ve snackbar\'da', (tester) async {
    await open(
      tester,
      override: (o) => '${o.method} ${o.path}' == _create
          ? errorResponse(400, 'INVALID_REQUEST', fields: ['fueledAt'])
          : null,
    );
    await fill(tester, '10', '500', '10900');
    await tapVisible(tester, save);
    expect(find.text('Girdiğin bilgileri kontrol et.'), findsNWidgets(2));
  });

  testWidgets('düzenleme: dolu form, PUT, değişiklikte çıkış onayı',
      (tester) async {
    final kit = await open(tester,
        log: fuelLogJson(4, liters: 40.25, km: 10100, full: false));
    expect(find.text('Kaydı düzenle'), findsOneWidget);
    expect(find.text('40,25'), findsOneWidget);
    expect(find.text('10 Ara 2026'), findsOneWidget);
    await tester.enterText(cost, '2300');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    await tapVisible(tester, save);
    final body = lastBody(kit, _update) as Map;
    expect(body['fueledAt'], '2026-12-10');
    expect(body['liters'], 40.25);
    expect(body['totalCostTl'], 2300);
    expect(body['isFullTank'], false);
  });

  testWidgets('silme onay ister', (tester) async {
    final kit = await open(tester, log: fuelLogJson(4));
    await tester.tap(find.byTooltip('Kaydı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(kit.server.count('DELETE /api/me/fuel-logs/4'), 1);
    expect(find.byType(FuelLogFormScreen), findsNothing);
    expect(find.text('Kayıt silindi'), findsOneWidget);
  });

  testWidgets('İngilizce: noktalı değer ve metinler', (tester) async {
    await open(tester, log: fuelLogJson(4, liters: 40.25), lang: 'en');
    expect(find.text('40.25'), findsOneWidget);
    expect(find.text('Dec 10, 2026'), findsOneWidget);
    expect(find.text('Last entry: 10,600 km'), findsOneWidget);
  });
}
