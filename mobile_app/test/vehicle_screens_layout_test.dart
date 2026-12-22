// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'package:mobile_app/features/vehicle/screens/admin_catalog_screen.dart';
import 'package:mobile_app/features/vehicle/screens/admin_suggestions_screen.dart';
import 'package:mobile_app/features/vehicle/screens/my_vehicles_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_edit_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_selection_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_suggestion_screen.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

/// Taşma, test ortamında istisna olarak yakalanır.
void main() {
  final phev = vehicleJson(1,
      primary: true, fuel: 'phev', electric: 16.5, percent: 10, nickname: 'Aile');
  final screens = <Widget>[
    const VehicleSelectionScreen(),
    const MyVehiclesScreen(),
    VehicleEditScreen(vehicle: UserVehicle.fromJson(phev)),
    const VehicleSuggestionScreen(),
    const AdminSuggestionsScreen(),
    const AdminCatalogScreen(),
  ];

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
              jsonResponse(200, [for (var i = 1; i <= 5; i++) {...phev, 'id': i}]),
            '/api/me/suggestions' =>
              jsonResponse(200, [suggestionJson(1, status: 'rejected', note: 'Not')]),
            '/api/admin/suggestions' => suggestionPage([suggestionJson(1)]),
            '/api/vehicles/brands' => jsonResponse(200, [
                {'id': 1, 'name': 'Fiat', 'country': 'İtalya'},
              ]),
            _ => null,
          },
          permissions: adminPermissions,
        );
        for (final screen in screens) {
          await kit.pump(tester, screen, size: size);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen');
        }
      });
    }
  }
}
