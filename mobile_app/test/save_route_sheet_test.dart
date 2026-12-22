import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/route/screens/route_detail_screen.dart';
import 'package:mobile_app/features/route/widgets/save_route_sheet.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _create = 'POST /api/me/routes';
const _note =
    'Bu araç hesabına kayıtlı değil; rota araçsız kaydedilecek';
const _trip = TripForm(
  origin: kadikoy,
  stops: [bolu, GeoPoint(lat: 40.1234567, lon: 32.5)],
  destination: kizilay,
  roundTrip: true,
  passengerCount: 3,
);

Map<String, Object?> _result({int? vehicleId}) {
  final json = resultJson();
  return {
    ...json,
    'vehicle': {...json['vehicle'] as Map, 'userVehicleId': vehicleId},
  };
}

void main() {
  final saveButton = find.widgetWithText(FilledButton, 'Kaydet');
  final nameField = find.widgetWithText(TextFormField, 'Rota adı');

  Widget screen({int? vehicleId, bool canSave = true}) => ResultScreen(
        trip: _trip,
        result: parseResult(_result(vehicleId: vehicleId)),
        canSave: canSave,
      );

  Future<AuthTestKit> open(
    WidgetTester tester,
    ResponseBody? Function(RequestOptions) handler, {
    int? vehicleId,
    List<String> permissions = userPermissions,
  }) async {
    final kit = await signedInKit(tester, handler, permissions: permissions);
    await kit.pump(tester, screen(vehicleId: vehicleId));
    await tester.pumpAndSettle();
    return kit;
  }

  ResponseBody? created(RequestOptions o) =>
      '${o.method} ${o.path}' == _create
          ? jsonResponse(201, routeFromBody(o.data))
          : o.path == '/api/me/routes/3'
              ? jsonResponse(200, routeJson())
              : null;

  /// Sayfadaki düğme, arkadaki S06 düğmesinden sonra gelir.
  Future<void> submit(WidgetTester tester) =>
      tapVisible(tester, saveButton.last);

  testWidgets('kayıtlı araçla kaydetme; "Görüntüle" S13\'ü açar',
      (tester) async {
    final kit = await open(tester, created, vehicleId: 1);
    await tapVisible(tester, saveButton);
    expect(tester.widget<TextFormField>(nameField).controller!.text,
        'Kadıköy → Kızılay');
    expect(find.text(_note), findsNothing);
    await tester.enterText(nameField, '  Bayram  ');
    await tapVisible(tester, find.widgetWithText(ChoiceChip, '5'));
    await submit(tester);

    expect(lastBody(kit, _create), {
      'name': 'Bayram',
      'origin': {'lat': 40.99, 'lon': 29.03, 'label': 'Kadıköy'},
      'stops': [
        {'lat': 40.73, 'lon': 31.6, 'label': 'Bolu'},
        // Etiketsiz noktada koordinat metni etiket olur.
        {'lat': 40.1234567, 'lon': 32.5, 'label': '40.1235, 32.5000'},
      ],
      'destination': {'lat': 39.92, 'lon': 32.85, 'label': 'Kızılay'},
      'userVehicleId': 1,
      'roundTrip': true,
      'passengerCount': 3,
      'daysPerWeek': 5,
    });
    final done = find.widgetWithText(FilledButton, 'Kaydedildi');
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.tap(find.text('Görüntüle'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteDetailScreen), findsOneWidget);
  });

  testWidgets('kaydedilen sonuç hesaplama sayılır: aylık tutar S13\'te hazır',
      (tester) async {
    Map<String, Object?>? saved;
    final kit = await open(
      tester,
      (o) => switch ('${o.method} ${o.path}') {
        _create ||
        'PUT /api/me/routes/3' =>
          jsonResponse(200, saved = routeFromBody(o.data)),
        'GET /api/me/routes/3' => jsonResponse(200, saved!),
        'GET /api/me/vehicles' => jsonResponse(200, [
            vehicleJson(1, primary: true),
            vehicleJson(2, nickname: 'Aile'),
          ]),
        _ => null,
      },
      vehicleId: 1,
    );
    await tapVisible(tester, saveButton);
    await tapVisible(tester, find.widgetWithText(ChoiceChip, '5'));
    await submit(tester);
    await tester.tap(find.text('Görüntüle'));
    await tester.pumpAndSettle();
    // 1871,03 × 5 × 52 / 12
    expect(find.text('40.538,98 ₺'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(ChoiceChip, '1'));
    expect(find.text('8.107,80 ₺'), findsOneWidget);
    expect(kit.server.count('POST /api/me/routes/3/calculate'), 0);

    // Tutar kaydedilen araca aittir.
    await tapVisible(tester, find.text('Araç'));
    await tester.tap(find.text('Aile'));
    await tester.pumpAndSettle();
    expect(find.text('8.107,80 ₺'), findsNothing);
    expect(find.text('Aylık tutarı görmek için güncel fiyatla hesapla'),
        findsOneWidget);
  });

  testWidgets('gün seçilmeden kaydedilirse tutar S13\'te gün seçilince görünür',
      (tester) async {
    await open(
      tester,
      (o) => o.method == 'PUT'
          ? jsonResponse(200, routeFromBody(o.data))
          : created(o),
      vehicleId: 1,
    );
    await tapVisible(tester, saveButton);
    await submit(tester);
    await tester.tap(find.text('Görüntüle'));
    await tester.pumpAndSettle();
    expect(find.text('Haftada kaç gün kullandığını seç'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(ChoiceChip, '5'));
    expect(find.text('40.538,98 ₺'), findsOneWidget);
  });

  testWidgets('kaydedilmemiş araçta not görünür, rota araçsız kaydedilir',
      (tester) async {
    final kit = await open(tester, created);
    await tapVisible(tester, saveButton);
    expect(find.text(_note), findsOneWidget);
    await submit(tester);
    final body = lastBody(kit, _create) as Map;
    expect(body['userVehicleId'], isNull);
    expect(body['daysPerWeek'], isNull);
  });

  testWidgets('misafir: giriş istemi, girişten sonra aynı S06\'da kaydetme',
      (tester) async {
    final kit = AuthTestKit(handler: (o) => created(o) ?? happyServer(o));
    await kit.auth.continueAsGuest();
    await kit.pump(tester, screen());
    await tester.pumpAndSettle();
    await tapVisible(tester, saveButton);
    expect(
        find.text('Rotalarını kaydetmek için giriş yap.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş yap'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'E-posta'), 'a@b.co');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Parola'), 'parola123');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Giriş yap'));
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Rotayı kaydet'), findsOneWidget);
    await submit(tester);
    expect(kit.server.count(_create), 1);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Kaydedildi'), findsOneWidget);
  });

  testWidgets('misafir vazgeçerse kaydetme açılmaz', (tester) async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    await kit.pump(tester, screen());
    await tester.pumpAndSettle();
    await tapVisible(tester, saveButton);
    await tapVisible(tester, find.text('Vazgeç'));
    expect(find.text('Rotayı kaydet'), findsNothing);
    expect(saveButton, findsOneWidget);
  });

  testWidgets('ROUTE_NAME_EXISTS ad alanının altında; yazınca silinir',
      (tester) async {
    await open(
      tester,
      (o) => '${o.method} ${o.path}' == _create
          ? errorResponse(409, 'ROUTE_NAME_EXISTS')
          : null,
    );
    await tapVisible(tester, saveButton);
    await submit(tester);
    const message = 'Bu adla kayıtlı bir rotan var.';
    expect(find.descendant(of: nameField, matching: find.text(message)),
        findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.enterText(nameField, 'Başka ad');
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  testWidgets('ROUTE_LIMIT_REACHED snackbar; boş ad gönderilmez',
      (tester) async {
    final kit = await open(
      tester,
      (o) => '${o.method} ${o.path}' == _create
          ? errorResponse(409, 'ROUTE_LIMIT_REACHED')
          : null,
    );
    await tapVisible(tester, saveButton);
    await tester.enterText(nameField, '   ');
    await submit(tester);
    expect(find.text('Bu alan zorunlu.'), findsOneWidget);
    expect(kit.server.count(_create), 0);
    await tester.enterText(nameField, 'İş');
    await submit(tester);
    expect(
        find.widgetWithText(SnackBar, 'En fazla 50 rota kaydedebilirsin.'),
        findsOneWidget);
    expect(nameField, findsNothing);
    expect(saveButton, findsOneWidget);
  });

  testWidgets('ağ hatası sayfada gösterilir, yazılan ad korunur',
      (tester) async {
    await open(
      tester,
      (o) => '${o.method} ${o.path}' == _create ? networkError(o) : null,
    );
    await tapVisible(tester, saveButton);
    await tester.enterText(nameField, 'Yazlık');
    await submit(tester);
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    expect(find.text('Yazlık'), findsOneWidget);
  });

  testWidgets('kayıt sürerken sayfa kapanmaz', (tester) async {
    final response = Completer<ResponseBody>();
    final kit = await open(tester, created);
    kit.server.handler = (o) => response.future;
    await tapVisible(tester, saveButton);
    await tester.tap(saveButton.last);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(10, 10));
    await tester.pump(const Duration(seconds: 1));
    expect(nameField, findsOneWidget);
    response.complete(jsonResponse(201, routeJson()));
    await tester.pumpAndSettle();
    expect(nameField, findsNothing);
    expect(find.widgetWithText(FilledButton, 'Kaydedildi'), findsOneWidget);
  });

  testWidgets('yetki yoksa veya kayıtlı rotadan açıldıysa düğme yok',
      (tester) async {
    final kit =
        await open(tester, created, permissions: const ['CALC_RUN']);
    expect(saveButton, findsNothing);
    await tester.runAsync(kit.auth.continueAsGuest);
    await kit.pump(tester, screen(canSave: false));
    await tester.pumpAndSettle();
    expect(saveButton, findsNothing);
  });

  test('varsayılan ad 100 karakteri aşarsa kısaltılır', () {
    TripForm trip(String origin) => TripForm(
        origin: GeoPoint(lat: 1, lon: 1, label: origin), destination: kizilay);
    expect(defaultRouteName(trip('Ev')), 'Ev → Kızılay');
    final long = defaultRouteName(trip('a' * 150));
    expect(long, '${'a' * 99}…');
    // Emoji ortadan bölünmez.
    expect(defaultRouteName(trip('${'a' * 98}😀bcd')), '${'a' * 98}…');
  });
}
