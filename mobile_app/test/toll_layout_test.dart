// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/screens/result_screen.dart';
import 'package:mobile_app/features/toll/models/toll_road.dart';
import 'package:mobile_app/features/toll/screens/admin_tolls_screen.dart';
import 'package:mobile_app/features/toll/screens/toll_point_form_screen.dart';
import 'package:mobile_app/features/toll/screens/toll_road_form_screen.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/toll_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

/// Taşma, test ortamında istisna olarak yakalanır.
void main() {
  const longName = 'Kuzey Marmara Otoyolu (Odayeri–Kurnaköy) uzun adlı kesim';
  final screens = <Widget>[
    const AdminTollsScreen(),
    const TollPointFormScreen(),
    const TollRoadFormScreen(),
    TollRoadFormScreen(
        road: TollRoad.fromJson(tollRoadJson(1, name: longName))),
    ResultScreen(
      trip: const TripForm(origin: kadikoy, destination: kizilay),
      result: parseResult(resultJson(tollsPartial: true, tolls: [
        tollJson(longName, 99999.99, type: 'HIGHWAY', km: 1234.5),
        tollJson(longName, 99999.99,
            type: 'HIGHWAY', km: 1234.5, isReturn: true),
      ])),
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
          tollServer(
            override: (o) => jsonResponse(200, {
              'points': [
                tollPointJson(1, name: longName, price: 99999.99, active: false),
              ],
              'roads': [tollRoadJson(1, name: longName, active: false)],
            }),
          ),
          permissions: tollPermissions,
        );
        for (final screen in screens) {
          await kit.pump(tester, screen, size: size, dark: scale == 1.3);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$screen');
          for (var i = 0; i < 3; i++) {
            await tester.drag(
                find.byType(Scrollable).last, const Offset(0, -600),
                warnIfMissed: false);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$screen (kaydırma)');
          }
        }
      });
    }
  }
}
