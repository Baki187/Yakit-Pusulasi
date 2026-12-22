import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/config/app_config_provider.dart';
import 'package:mobile_app/features/calculation/providers/trip_form_provider.dart';
import 'package:mobile_app/features/calculation/screens/calculate_screen.dart';
import 'package:mobile_app/features/vehicle/screens/my_vehicles_screen.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  AppLimits limits(AuthTestKit kit) => kit.container.read(appLimitsProvider);

  test('yanıt gelene kadar varsayılan, sonra sunucudaki sınırlar', () async {
    final response = Completer<ResponseBody>();
    final kit = AuthTestKit(handler: (_) => response.future);
    await kit.auth.continueAsGuest();
    expect(limits(kit).maxVehiclesPerUser, 5);
    expect(limits(kit).maxRouteStops, 8);
    response.complete(appConfigResponse(vehicles: 3, stops: 2));
    await kit.container.read(appConfigProvider.future);
    expect(limits(kit).maxVehiclesPerUser, 3);
    expect(limits(kit).maxRouteStops, 2);
  });

  for (final (name, handler) in <(String, ResponseBody Function(RequestOptions))>[
    ('ağ hatası', networkError),
    ('sunucu hatası', (_) => errorResponse(500, 'INTERNAL_ERROR')),
    ('beklenmeyen yanıt', (_) => jsonResponse(200, <Object>[])),
  ]) {
    test('$name: varsayılan sınırlar', () async {
      final kit = AuthTestKit(handler: handler);
      await expectLater(
          kit.container.read(appConfigProvider.future), throwsA(anything));
      expect(limits(kit).maxVehiclesPerUser, 5);
      expect(limits(kit).maxRouteStops, 8);
    });
  }

  test('yenileme başarısızsa son bilinen sınır kalır', () async {
    final kit = AuthTestKit(handler: (_) => appConfigResponse(vehicles: 2));
    kit.container.listen(appLimitsProvider, (_, __) {});
    await kit.container.read(appConfigProvider.future);
    kit.server.handler = networkError;
    kit.container.invalidate(appConfigProvider);
    await expectLater(
        kit.container.read(appConfigProvider.future), throwsA(anything));
    expect(limits(kit).maxVehiclesPerUser, 2);
  });

  testWidgets('S08: sunucudaki araç sınırı', (tester) async {
    final kit = await signedInKit(
        tester,
        (o) => switch (o.path) {
              appConfigPath => appConfigResponse(vehicles: 1),
              '/api/me/vehicles' =>
                jsonResponse(200, [vehicleJson(1), vehicleJson(2)]),
              _ => null,
            });
    await kit.pump(tester, const MyVehiclesScreen());
    await tester.pumpAndSettle();
    expect(find.text('En fazla 1 araç ekleyebilirsin.'), findsOneWidget);
    expect(
        tester
            .widget<ButtonStyleButton>(find.ancestor(
                of: find.text('Araç ekle'),
                matching: find.bySubtype<ButtonStyleButton>()))
            .onPressed,
        isNull);
  });

  testWidgets('S04: sunucudaki durak sınırı; mevcut durak silinmez',
      (tester) async {
    var stops = 2;
    final kit = AuthTestKit(
        handler: (o) => o.path == appConfigPath
            ? appConfigResponse(stops: stops)
            : jsonResponse(200, const <Object>[]));
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const CalculateScreen(), size: const Size(400, 2000));
    await tester.pumpAndSettle();
    final form = kit.container.read(tripFormProvider.notifier);
    for (var i = 0; i < 3; i++) {
      form.addStop(bolu);
    }
    await tester.pumpAndSettle();
    expect(kit.container.read(tripFormProvider).stops, hasLength(2));
    expect(find.text('En fazla 2 durak ekleyebilirsin.'), findsOneWidget);

    stops = 1;
    kit.container.invalidate(appConfigProvider);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(kit.container.read(tripFormProvider).stops, hasLength(2));
    expect(find.text('En fazla 1 durak ekleyebilirsin.'), findsOneWidget);
  });
}
