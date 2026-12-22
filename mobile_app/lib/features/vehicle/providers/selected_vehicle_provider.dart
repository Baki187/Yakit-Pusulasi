import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../models/user_vehicle.dart';
import 'user_vehicles_provider.dart';

final selectedVehicleProvider =
    NotifierProvider<SelectedVehicleNotifier, UserVehicle?>(
        SelectedVehicleNotifier.new);

/// Hesabı değiştirmeyen seçim; liste yenilenince aynı araç yeni nesneyle gelir.
bool isSameVehicle(UserVehicle? a, UserVehicle? b) =>
    a?.isSaved == b?.isSaved &&
    a?.id == b?.id &&
    a?.trimId == b?.trimId &&
    a?.activeFuelType == b?.activeFuelType;

/// Hesaplamada kullanılan araç.
///
/// Seçim yoksa ana araç seçilir; seçili araç silinirse ana araca, o da yoksa
/// boşa düşer. Misafirin kaydedilmemiş seçimi girişten sonra korunur, oturum
/// kapanınca silinir.
class SelectedVehicleNotifier extends Notifier<UserVehicle?> {
  @override
  UserVehicle? build() {
    ref.listen(signedInUserIdProvider, (previous, _) {
      if (previous != null) state = null;
    });
    ref.listen(userVehiclesProvider, (_, next) {
      if (_isCurrent(next)) state = _reconcile(state, next.requireValue);
    });
    final vehicles = ref.read(userVehiclesProvider);
    return _isCurrent(vehicles) ? _reconcile(null, vehicles.requireValue) : null;
  }

  void select(UserVehicle vehicle) => state = vehicle;

  /// Yenileme sürerken eldeki liste önceki kullanıcıya ait olabilir.
  static bool _isCurrent(AsyncValue<List<UserVehicle>> value) =>
      value.hasValue && !value.isLoading && !value.hasError;

  static UserVehicle? _reconcile(
    UserVehicle? selected,
    List<UserVehicle> vehicles,
  ) {
    if (selected != null && !selected.isSaved) return selected;
    for (final vehicle in vehicles) {
      if (vehicle.id == selected?.id) return vehicle;
    }
    for (final vehicle in vehicles) {
      if (vehicle.isPrimary) return vehicle;
    }
    return null;
  }
}
