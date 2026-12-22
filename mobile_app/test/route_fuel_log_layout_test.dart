// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/fuel_log/models/fuel_log.dart';
import 'package:mobile_app/features/fuel_log/screens/fuel_log_form_screen.dart';
import 'package:mobile_app/features/fuel_log/screens/fuel_log_screen.dart';
import 'package:mobile_app/features/route/screens/route_detail_screen.dart';
import 'package:mobile_app/features/route/screens/saved_routes_screen.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/route_fuel_log_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

/// Taşma, test ortamında istisna olarak yakalanır.
void main() {
  final vehicle =
      vehicleJson(1, primary: true, nickname: 'Uzun takma adlı aile arabası');
  final log = fuelLogJson(1, liters: 123.45, cost: 98765.43, km: 1999999);
  final screens = <Widget>[
    const SavedRoutesScreen(),
    const RouteDetailScreen(routeId: 3),
    FuelLogScreen(onOpenVehicles: () {}),
    FuelLogFormScreen(
      vehicle: UserVehicle.fromJson(vehicle),
      log: FuelLog.fromJson(log),
    ),
  ];

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          'taşma yok: ${size.width.toInt()}x${size.height.toInt()}, metin x$scale',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final kit = await signedInKit(
          tester,
          (o) => switch (o.path) {
            '/api/me/vehicles' => jsonResponse(200, [vehicle]),
            '/api/me/routes' => jsonResponse(200, [
                routeSummaryJson(1,
                    name: 'Uzun adlı bir kayıtlı rota ' * 3,
                    vehicle: 'Uzun takma adlı aile arabası',
                    expiresInDays: 2),
              ]),
            '/api/me/routes/3' =>
              jsonResponse(200, routeJson(vehicleId: null, days: 5)),
            '/api/me/fuel-logs' => fuelLogPage([log], totalPages: 2),
            '/api/me/vehicles/1/fuel-stats' => jsonResponse(200,
                fuelStatsJson(real: 17.85, difference: 174.6, suggest: true)),
            _ => null,
          },
        );
        for (final screen in screens) {
          await kit.pump(tester, screen, size: size, dark: scale == 1.3);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen');
          final scrollable = find.byType(Scrollable).last;
          await tester.drag(scrollable, const Offset(0, -600),
              warnIfMissed: false);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen (kaydırma)');
        }

        await kit.pump(
          tester,
          ResultScreen(
            trip: const TripForm(origin: kadikoy, destination: kizilay),
            result: parseResult(resultJson()),
            canSave: true,
          ),
          size: size,
        );
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Kaydet'));
        expect(find.text('Rotayı kaydet'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'kaydetme sayfası');
      });
    }
  }
}
