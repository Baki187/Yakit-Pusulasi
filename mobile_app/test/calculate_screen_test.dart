import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'package:mobile_app/features/calculation/providers/trip_form_provider.dart';
import 'package:mobile_app/features/calculation/screens/calculate_screen.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/calculation/widgets/route_map.dart';
import 'package:mobile_app/features/fuel/screens/fuel_prices_screen.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/fuel_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _calculate = 'POST /api/calculate/route-cost';
const _waking = 'Sunucu uyanıyor, birkaç dakika sürebilir…';

void main() {
  final button = find.widgetWithText(FilledButton, 'Hesapla');

  Future<AuthTestKit> open(
    WidgetTester tester, {
    FutureOr<ResponseBody> Function(RequestOptions)? handler,
    bool filled = true,
    Size size = const Size(360, 640),
  }) async {
    final kit = AuthTestKit(
        handler: handler ?? (_) => jsonResponse(200, resultJson()));
    await kit.auth.continueAsGuest();
    if (filled) {
      kit.container.read(selectedVehicleProvider.notifier).select(guestVehicle);
      kit.container.read(tripFormProvider.notifier)
        ..setOrigin(kadikoy)
        ..setDestination(kizilay);
    }
    await kit.pump(tester, const CalculateScreen(), size: size);
    await tester.pumpAndSettle();
    return kit;
  }

  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(button).onPressed != null;

  testWidgets('Hesapla: başlangıç, varış ve araç seçilince etkin',
      (tester) async {
    final kit = await open(tester, filled: false);
    final form = kit.container.read(tripFormProvider.notifier);
    expect(enabled(tester), isFalse);
    form.setOrigin(kadikoy);
    await tester.pumpAndSettle();
    expect(enabled(tester), isFalse);
    form.setDestination(kizilay);
    await tester.pumpAndSettle();
    expect(enabled(tester), isFalse);
    kit.container.read(selectedVehicleProvider.notifier).select(guestVehicle);
    await tester.pumpAndSettle();
    expect(enabled(tester), isTrue);
    expect(find.text('Ford Focus'), findsOneWidget);
    // Misafirde Araçlarım kısayolu yoktur.
    expect(find.text('Araçlarım'), findsNothing);
  });

  testWidgets('başarıda sonuç açılır; rota form değişene kadar çizili kalır',
      (tester) async {
    final kit = await open(tester);
    int lines() => tester
        .widget<PolylineLayer>(find.byType(PolylineLayer))
        .polylines
        .length;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(ResultScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(lines(), 2);
    kit.container.read(tripFormProvider.notifier).setPassengerCount(2);
    await tester.pumpAndSettle();
    expect(lines(), 0);
  });

  testWidgets('misafir özel fiyatı: kullanılan fiyat, geçersiz değer, S11',
      (tester) async {
    final kit = await open(tester,
        size: const Size(400, 1600),
        handler: (o) => jsonResponse(200,
            o.path == '/api/fuel/prices' ? fuelPricesJson() : resultJson()));
    final field = find.widgetWithText(
        TextFormField, 'Kendi yakıt fiyatın (isteğe bağlı)');
    expect(find.text('28,50 ₺/L · Güncel fiyat'), findsOneWidget);
    await tester.enterText(field, '40');
    await tester.pumpAndSettle();
    expect(find.text('40,00 ₺/L · Özel fiyat'), findsOneWidget);
    expect(enabled(tester), isTrue);
    await tester.enterText(field, '0');
    await tester.pumpAndSettle();
    expect(find.textContaining("0'dan büyük"), findsOneWidget);
    expect(enabled(tester), isFalse);

    kit.container.read(selectedVehicleProvider.notifier).select(
        UserVehicle.unsaved(trim: guestVehicle.trim, activeFuelType: 'petrol'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field).controller!.text, isEmpty);
    expect(enabled(tester), isTrue);

    await tester.tap(find.text('Kullanılan fiyat'));
    await tester.pumpAndSettle();
    expect(find.byType(FuelPricesScreen), findsOneWidget);
  });

  testWidgets('ROUTE_NOT_FOUND şeritte, Tekrar dene yok', (tester) async {
    await open(tester, handler: (_) => errorResponse(422, 'ROUTE_NOT_FOUND'));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Bu noktalar arasında rota bulunamadı.'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Tekrar dene'), findsNothing);
    expect(enabled(tester), isTrue);
  });

  testWidgets('ROUTING_UNAVAILABLE şeridinden yeniden denenir', (tester) async {
    final kit = await open(tester,
        handler: (_) => errorResponse(503, 'ROUTING_UNAVAILABLE'));
    await tester.tap(button);
    await tester.pumpAndSettle();
    kit.server.handler = (_) => jsonResponse(200, resultJson());
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(kit.server.count(_calculate), 2);
    expect(find.byType(ResultScreen), findsOneWidget);
  });

  testWidgets('TOO_MANY_REQUESTS ve FUEL_PRICE_MISSING snackbar', (tester) async {
    final kit = await open(tester,
        handler: (_) => errorResponse(429, 'TOO_MANY_REQUESTS'));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
        find.widgetWithText(
            SnackBar, 'Çok fazla istek gönderdin, biraz bekle.'),
        findsOneWidget);
    kit.server.handler = (_) => errorResponse(422, 'FUEL_PRICE_MISSING');
    // Snackbar düğmenin üstünde olabilir; kapanması beklenir.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('Yakıt fiyatı bulunamadı'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('5 sn sonra "Sunucu uyanıyor", yanıt gelince kaybolur',
      (tester) async {
    final response = Completer<ResponseBody>();
    await open(tester,
        handler: (o) => switch (o.path) {
              '/api/fuel/prices' => jsonResponse(200, fuelPricesJson()),
              '/api/app-config' => errorResponse(500, 'INTERNAL_ERROR'),
              _ => response.future,
            });
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 4900));
    expect(find.text(_waking), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Hesapla'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(_waking), findsOneWidget);
    response.complete(errorResponse(422, 'ROUTE_NOT_FOUND'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text(_waking), findsNothing);
  });

  testWidgets('haritaya uzun basınca durak eklenir, adresi sonra gelir',
      (tester) async {
    final kit = await open(tester,
        handler: (_) => jsonResponse(200, geocodeJson('Gerede')));
    await tester.longPress(find.byType(FlutterMap));
    await tester.pumpAndSettle();
    expect(find.text('Başlangıç yap'), findsOneWidget);
    expect(find.text('Varış yap'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Durak ekle'));
    await tester.pumpAndSettle();
    expect(
        kit.container.read(tripFormProvider).stops.single.label, 'Gerede');
    expect(find.byType(PointMark), findsWidgets);
  });

  testWidgets('8 durakta ekleme kapanır; sürükleyerek sıralanır',
      (tester) async {
    final kit = await open(tester, size: const Size(400, 2000));
    final form = kit.container.read(tripFormProvider.notifier);
    for (var i = 1; i <= 8; i++) {
      form.addStop(GeoPoint(lat: 39.0 + i / 10, lon: 30, label: 'Yer $i'));
    }
    await tester.pumpAndSettle();
    expect(find.text('En fazla 8 durak ekleyebilirsin.'), findsOneWidget);
    expect(
        tester
            .widget<ButtonStyleButton>(find.ancestor(
              of: find.text('Durak ekle'),
              matching: find.bySubtype<ButtonStyleButton>(),
            ))
            .onPressed,
        isNull);

    final handles = find.byIcon(Icons.drag_handle);
    final gesture = await tester.startGesture(tester.getCenter(handles.first));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final labels = [
      for (final s in kit.container.read(tripFormProvider).stops) s.label,
    ];
    expect(labels.indexOf('Yer 1'), greaterThan(0));
    expect(labels.toSet(), hasLength(8));
  });

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'taşma yok: ${size.width.toInt()}x${size.height.toInt()}, metin x$scale',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final kit = await signedInKit(
          tester,
          (o) => switch (o.path) {
            '/api/me/vehicles' =>
              jsonResponse(200, [vehicleJson(1, primary: true)]),
            '/api/calculate/route-cost' =>
              errorResponse(503, 'ROUTING_UNAVAILABLE'),
            _ => null,
          },
        );
        kit.container.read(tripFormProvider.notifier)
          ..setOrigin(kadikoy)
          ..addStop(bolu)
          ..setDestination(kizilay);
        await kit.pump(tester, const CalculateScreen(), size: size, dark: true);
        await tester.pumpAndSettle();
        expect(find.text('Araçlarım'), findsOneWidget);
        // Kayıtlı aracın özel fiyatı araç ayarlarındadır.
        expect(find.textContaining('Kendi yakıt fiyatın'), findsNothing);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Tekrar dene'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await kit.pump(
          tester,
          ResultScreen(
            trip: kit.container.read(tripFormProvider),
            result: parseResult(resultJson(stale: true)),
          ),
          size: size,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('geniş ekranda form solda, harita sağda', (tester) async {
    await open(tester, size: const Size(800, 600));
    expect(tester.getCenter(button).dx,
        lessThan(tester.getTopLeft(find.byType(RouteMap)).dx));
  });
}
