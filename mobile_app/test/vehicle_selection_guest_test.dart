import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_selection_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

void main() {
  testWidgets('misafirin seçimi kaydedilmeden belleğe yazılır', (tester) async {
    final kit = AuthTestKit(
      handler: (o) => jsonResponse(200, [
        if (o.path.endsWith('/brands')) {'id': 1, 'name': 'Fiat'},
        if (o.path.endsWith('/models')) {'id': 2, 'name': 'Egea'},
        if (o.path.endsWith('/trims'))
          {'id': 3, 'trimName': 'Urban', 'engineFuelType': 'diesel'},
      ]),
    );
    await kit.auth.continueAsGuest();
    kit.container.listen(selectedVehicleProvider, (_, __) {});
    await kit.pump(tester, const VehicleSelectionScreen());
    for (final text in ['Fiat', 'Egea', 'Urban']) {
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
    }
    await tester.pumpAndSettle();

    final vehicle = kit.container.read(selectedVehicleProvider)!;
    expect(vehicle.isSaved, isFalse);
    expect(vehicle.trimId, 3);
    expect(vehicle.activeFuelType, 'diesel');
    expect(vehicle.displayName, 'Fiat Egea');
    expect(kit.server.requests.map((r) => r.method).toSet(), {'GET'});
  });

  testWidgets('katalog hatasında ham istisna yerine metin ve Tekrar dene',
      (tester) async {
    final kit = AuthTestKit(handler: networkError);
    await kit.auth.continueAsGuest();
    await kit.pump(tester, const VehicleSelectionScreen());
    await tester.pumpAndSettle();
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
  });
}
