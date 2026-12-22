import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../../auth/providers/permission_provider.dart';
import '../models/user_vehicle.dart';
import '../services/vehicle_api.dart';

/// İstemcide gösterilen araç sınırı; asıl denetim backend'dedir.
const int maxVehiclesPerUser = 5;

final userVehiclesProvider =
    AsyncNotifierProvider<UserVehiclesNotifier, List<UserVehicle>>(
        UserVehiclesNotifier.new);

/// Kullanıcının kayıtlı araçları. İstek hataları çağırana iletilir.
class UserVehiclesNotifier extends AsyncNotifier<List<UserVehicle>> {
  VehicleApi get _api => ref.read(vehicleApiProvider);

  @override
  Future<List<UserVehicle>> build() async {
    // Kullanıcı değişince liste yeniden çekilir.
    ref.watch(signedInUserIdProvider);
    final canManage = ref.watch(permissionProvider
        .select((codes) => codes.contains(AppPermission.vehicleOwnManage)));
    if (!canManage) return const [];
    return _api.list();
  }

  Future<UserVehicle> add({
    required int trimId,
    required String activeFuelType,
  }) async {
    final vehicle =
        await _api.add(trimId: trimId, activeFuelType: activeFuelType);
    _change((list) => [...list, vehicle]);
    return vehicle;
  }

  Future<UserVehicle> updateVehicle(
    int id, {
    required String? nickname,
    required String activeFuelType,
    required double? customFuelPrice,
    required double? consumptionAdjustmentPercent,
    required double? customConsumptionCityL100km,
    required double? customConsumptionHighwayL100km,
  }) async {
    final vehicle = await _api.update(
      id,
      nickname: nickname,
      activeFuelType: activeFuelType,
      customFuelPrice: customFuelPrice,
      consumptionAdjustmentPercent: consumptionAdjustmentPercent,
      customConsumptionCityL100km: customConsumptionCityL100km,
      customConsumptionHighwayL100km: customConsumptionHighwayL100km,
    );
    _change((list) => [for (final v in list) v.id == id ? vehicle : v]);
    return vehicle;
  }

  Future<void> setPrimary(int id) async {
    await _api.setPrimary(id);
    ref.invalidateSelf();
  }

  Future<void> delete(int id) async {
    await _api.delete(id);
    _change((list) => [
          for (final v in list)
            if (v.id != id) v,
        ]);
  }

  /// Sonucu hemen yansıtır, sonra sunucudaki listeyi yeniden okur (sıra ve ana
  /// araç sunucuda değişmiş olabilir).
  void _change(List<UserVehicle> Function(List<UserVehicle>) change) {
    final list = state.valueOrNull;
    if (list != null) state = AsyncData(change(list));
    ref.invalidateSelf();
  }
}
