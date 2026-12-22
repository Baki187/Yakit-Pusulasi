import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/navigation/home_tab.dart';
import 'package:mobile_app/features/calculation/providers/trip_form_provider.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/route/screens/route_detail_screen.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _path = '/api/me/routes/3';
const _put = 'PUT $_path';
const _calculate = 'POST $_path/calculate';

void main() {
  final calculateButton =
      find.widgetWithText(FilledButton, 'Güncel fiyatla hesapla');
  Finder day(String label) => find.widgetWithText(ChoiceChip, label);
  bool selected(WidgetTester tester, String label) =>
      tester.widget<ChoiceChip>(day(label)).selected;

  /// Kaydedilen rotayı tutan sunucu.
  Future<AuthTestKit> open(
    WidgetTester tester, {
    Map<String, Object?>? route,
    ResponseBody? Function(RequestOptions)? override,
  }) async {
    var current = route ?? routeJson();
    final kit = await signedInKit(tester, (o) {
      final overridden = override?.call(o);
      if (overridden != null) return overridden;
      switch ('${o.method} ${o.path}') {
        case 'GET $_path':
          return jsonResponse(200, current);
        case _put:
          return jsonResponse(200, current = routeFromBody(o.data));
        case 'DELETE $_path':
          return jsonResponse(204);
        case _calculate:
          final days = current['daysPerWeek'] as int?;
          return jsonResponse(200, {
            'result': resultJson(),
            'monthlyCostTl': days == null ? null : 40538.98,
          });
        case 'GET /api/me/vehicles':
          return jsonResponse(200, [
            vehicleJson(1, primary: true),
            vehicleJson(2, nickname: 'Aile'),
          ]);
      }
      return null;
    });
    await tester.runAsync(() async {
      kit.container.listen(selectedVehicleProvider, (_, __) {});
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await kit.pump(tester, const Scaffold());
    tester.state<NavigatorState>(find.byType(Navigator)).push(
        MaterialPageRoute<void>(
            builder: (_) => const RouteDetailScreen(routeId: 3)));
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('noktalar sırayla, araç, gidiş-dönüş, kişi sayısı',
      (tester) async {
    await open(tester);
    double y(String text) => tester.getCenter(find.text(text)).dy;
    expect(y('Kadıköy'), lessThan(y('Bolu')));
    expect(y('Bolu'), lessThan(y('Kızılay')));
    expect(find.text('Durak 1'), findsOneWidget);
    expect(find.text('Fiat Egea (2022)'), findsOneWidget);
    expect(find.text('Evet'), findsOneWidget);
  });

  testWidgets('aylık kart: gün yok, hesaplama yok, tutar; gün değişince formül',
      (tester) async {
    final kit = await open(tester);
    expect(find.text('Haftada kaç gün kullandığını seç'), findsOneWidget);
    expect(selected(tester, 'Belirtilmedi'), isTrue);

    await tapVisible(tester, day('5'));
    expect(lastBody(kit, _put), {
      'name': 'İş yolu',
      'origin': {'lat': 40.99, 'lon': 29.03, 'label': 'Kadıköy'},
      'stops': [
        {'lat': 40.73, 'lon': 31.6, 'label': 'Bolu'},
      ],
      'destination': {'lat': 39.92, 'lon': 32.85, 'label': 'Kızılay'},
      'userVehicleId': 1,
      'roundTrip': true,
      'passengerCount': 2,
      'daysPerWeek': 5,
    });
    expect(find.text('Aylık tutarı görmek için güncel fiyatla hesapla'),
        findsOneWidget);
    expect(find.text('Yakıt ve geçiş ücretleri dahil'), findsNothing);

    await tapVisible(tester, calculateButton);
    expect(find.byType(ResultScreen), findsOneWidget);
    // Rota zaten kayıtlıdır.
    expect(find.widgetWithText(FilledButton, 'Kaydet'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('40.538,98 ₺'), findsOneWidget);
    expect(find.text('Yakıt ve geçiş ücretleri dahil'), findsOneWidget);

    await tapVisible(tester, day('1'));
    // 1871,03 × 1 × 52 / 12
    expect(find.text('8.107,80 ₺'), findsOneWidget);
    expect(kit.server.count(_calculate), 1);

    await tapVisible(tester, day('Belirtilmedi'));
    expect((lastBody(kit, _put) as Map)['daysPerWeek'], isNull);
    expect(find.text('Haftada kaç gün kullandığını seç'), findsOneWidget);
  });

  testWidgets('kaydedilemeyen gün önceki değere döner', (tester) async {
    await open(
      tester,
      route: routeJson(days: 2),
      override: (o) => o.method == 'PUT' ? networkError(o) : null,
    );
    await tapVisible(tester, day('6'));
    expect(selected(tester, '2'), isTrue);
    expect(selected(tester, '6'), isFalse);
    expect(find.widgetWithText(SnackBar, 'İnternet bağlantını kontrol et.'),
        findsOneWidget);
  });

  testWidgets('araçsız rota: uyarı, araç seçimi PUT ile yazılır',
      (tester) async {
    final kit = await open(tester, route: routeJson(vehicleId: null));
    expect(
        find.text('Bu rotanın aracı yok; hesaplamak için bir araç seç.'),
        findsOneWidget);
    expect(tester.widget<FilledButton>(calculateButton).onPressed, isNull);
    await tapVisible(tester, find.text('Araç seç'));
    await tester.tap(find.text('Aile'));
    await tester.pumpAndSettle();
    expect((lastBody(kit, _put) as Map)['userVehicleId'], 2);
    expect(find.textContaining('aracı yok'), findsNothing);
    expect(tester.widget<FilledButton>(calculateButton).onPressed, isNotNull);
  });

  testWidgets('araç değişince önceki araca ait aylık tutar silinir',
      (tester) async {
    await open(tester, route: routeJson(days: 5));
    await tapVisible(tester, calculateButton);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('40.538,98 ₺'), findsOneWidget);
    await tapVisible(tester, find.text('Araç'));
    await tester.tap(find.text('Aile'));
    await tester.pumpAndSettle();
    expect(find.text('Aylık tutarı görmek için güncel fiyatla hesapla'),
        findsOneWidget);
  });

  testWidgets('"Hesapla ekranında aç": form, seçili araç ve sekme',
      (tester) async {
    final kit = await open(tester, route: routeJson(vehicleId: 2));
    final tab = kit.container.listen(homeTabProvider, (_, __) {});
    kit.container.read(homeTabProvider.notifier).state = HomeTab.routes;
    kit.container.read(tripFormProvider.notifier).addStop(kadikoy);
    expect(kit.container.read(selectedVehicleProvider)?.id, 1);

    await tapVisible(tester, find.text('Hesapla ekranında aç'));
    final form = kit.container.read(tripFormProvider);
    expect([for (final p in form.points) p.label],
        ['Kadıköy', 'Bolu', 'Kızılay']);
    expect(form.roundTrip, isTrue);
    expect(form.passengerCount, 2);
    expect(kit.container.read(selectedVehicleProvider)?.id, 2);
    expect(tab.read(), HomeTab.calculate);
    expect(find.byType(RouteDetailScreen), findsNothing);
  });

  testWidgets('hesaplama hataları S04 metinleriyle; silinmiş araç yenilenir',
      (tester) async {
    var code = 'ROUTE_NOT_FOUND';
    var deleted = false;
    await open(tester, override: (o) {
      if ('${o.method} ${o.path}' == _calculate) return errorResponse(422, code);
      return deleted && '${o.method} ${o.path}' == 'GET $_path'
          ? jsonResponse(200, routeJson(vehicleId: null))
          : null;
    });
    await tapVisible(tester, calculateButton);
    expect(find.text('Bu noktalar arasında rota bulunamadı.'), findsOneWidget);
    code = 'ROUTE_VEHICLE_MISSING';
    deleted = true;
    await tester.pump(const Duration(seconds: 5));
    await tapVisible(tester, calculateButton);
    expect(
        find.text('Bu rotanın aracı silinmiş; hesaplamak için bir araç seç.'),
        findsOneWidget);
    expect(find.text('Araç seç'), findsOneWidget);
  });

  testWidgets('5 sn sonra "Sunucu uyanıyor"', (tester) async {
    final response = Completer<ResponseBody>();
    final kit = await open(tester);
    kit.server.handler = (o) => response.future;
    await tester.ensureVisible(calculateButton);
    await tester.pumpAndSettle();
    await tester.tap(calculateButton);
    await tester.pump(const Duration(milliseconds: 4900));
    expect(find.textContaining('Sunucu uyanıyor'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('Sunucu uyanıyor'), findsOneWidget);
    response.complete(errorResponse(503, 'ROUTING_UNAVAILABLE'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sunucu uyanıyor'), findsNothing);
  });

  testWidgets('yeniden adlandırma: ad varsa hata alanda; sonra kaydedilir',
      (tester) async {
    var taken = true;
    final kit = await open(
      tester,
      override: (o) => o.method == 'PUT' && taken
          ? errorResponse(409, 'ROUTE_NAME_EXISTS')
          : null,
    );
    await tester.tap(find.byTooltip('Yeniden adlandır'));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextFormField, 'Rota adı');
    await tester.enterText(field, 'Yazlık');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(
        find.descendant(
            of: field, matching: find.text('Bu adla kayıtlı bir rotan var.')),
        findsOneWidget);
    // Arkadaki ekran eski ada döner.
    expect(find.text('İş yolu'), findsOneWidget);
    taken = false;
    await tester.enterText(field, 'Yayla');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
    expect(field, findsNothing);
    expect(find.text('Yayla'), findsOneWidget);
    expect((lastBody(kit, _put) as Map)['name'], 'Yayla');
  });

  testWidgets('silme onay ister ve ekranı kapatır', (tester) async {
    final kit = await open(tester);
    await tester.tap(find.byTooltip('Rotayı sil'));
    await tester.pumpAndSettle();
    expect(find.text('İş yolu silinsin mi?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(kit.server.count('DELETE $_path'), 1);
    expect(find.byType(RouteDetailScreen), findsNothing);
    expect(find.text('Rota silindi'), findsOneWidget);
  });
}
