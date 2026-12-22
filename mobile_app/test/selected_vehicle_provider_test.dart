import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'package:mobile_app/features/vehicle/providers/user_vehicles_provider.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  /// Sunucudaki liste; silme isteği kaydı çıkarır ve ilk aracı ana araç yapar.
  Future<(AuthTestKit, List<Map<String, Object?>>)> open(
      List<Map<String, Object?>> vehicles) async {
    final kit = AuthTestKit(
      tokens: oldTokens,
      handler: (o) {
        if (o.method == 'DELETE' && o.path.startsWith('/api/me/vehicles/')) {
          vehicles.removeWhere((v) => o.path.endsWith('/${v['id']}'));
          if (vehicles.isNotEmpty) vehicles.first['isPrimary'] = true;
          return jsonResponse(204);
        }
        return o.path == '/api/me/vehicles'
            ? jsonResponse(200, vehicles)
            : happyServer(o);
      },
    );
    kit.container.listen(selectedVehicleProvider, (_, __) {});
    await kit.auth.bootstrap();
    await kit.container.read(userVehiclesProvider.future);
    return (kit, vehicles);
  }

  int? selectedId(AuthTestKit kit) =>
      kit.container.read(selectedVehicleProvider)?.id;

  test('girişte ana araç seçilir', () async {
    final (kit, _) = await open([vehicleJson(1), vehicleJson(2, primary: true)]);
    expect(selectedId(kit), 2);
  });

  test('seçili araç silinince ana araca, sonra boşa düşer', () async {
    final (kit, _) =
        await open([vehicleJson(1, primary: true), vehicleJson(2)]);
    final list = kit.container.read(userVehiclesProvider.notifier);
    final second = kit.container.read(userVehiclesProvider).requireValue[1];
    kit.container.read(selectedVehicleProvider.notifier).select(second);

    await list.delete(2);
    await kit.container.read(userVehiclesProvider.future);
    expect(selectedId(kit), 1);
    await list.delete(1);
    await kit.container.read(userVehiclesProvider.future);
    expect(selectedId(kit), isNull);
  });

  test('başka araç silinince seçim korunur ve yeni veriyle yenilenir',
      () async {
    final (kit, vehicles) =
        await open([vehicleJson(1, primary: true), vehicleJson(2)]);
    final second = kit.container.read(userVehiclesProvider).requireValue[1];
    kit.container.read(selectedVehicleProvider.notifier).select(second);
    vehicles[1]['nickname'] = 'Yeni ad';
    await kit.container.read(userVehiclesProvider.notifier).delete(1);
    await kit.container.read(userVehiclesProvider.future);
    expect(selectedId(kit), 2);
    expect(kit.container.read(selectedVehicleProvider)?.displayName, 'Yeni ad');
  });

  test('çıkışta kayıtlı seçim silinir', () async {
    final (kit, _) = await open([vehicleJson(1, primary: true)]);
    await kit.auth.logout();
    await kit.container.read(userVehiclesProvider.future);
    expect(selectedId(kit), isNull);
  });
}
