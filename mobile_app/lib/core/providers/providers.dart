import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_controller.dart';
import '../../features/auth/providers/permission_provider.dart';
import '../network/api_client.dart';
import '../repositories/repositories.dart';
import '../models/models.dart';
import '../services/geocoding_service.dart';
// ─── Repository Providers ───────────────────────────────────────────
final vehicleRepositoryProvider =
    Provider((ref) => VehicleRepository(ref.watch(dioProvider)));
final fuelRepositoryProvider =
    Provider((ref) => FuelRepository(ref.watch(dioProvider)));
final geocodingServiceProvider =
    Provider((ref) => GeocodingService(ref.watch(dioProvider)));
final calculationRepositoryProvider =
    Provider((ref) => CalculationRepository(ref.watch(dioProvider)));

// ─── Brand List ─────────────────────────────────────────────────────
final brandsProvider = FutureProvider<List<Brand>>((ref) {
  return ref.read(vehicleRepositoryProvider).getBrands();
});

// ─── Models (by brand) ──────────────────────────────────────────────
final selectedBrandIdProvider = StateProvider<int?>((ref) => null);

final modelsProvider = FutureProvider<List<CarModel>>((ref) async {
  final brandId = ref.watch(selectedBrandIdProvider);
  if (brandId == null) return [];
  return ref.read(vehicleRepositoryProvider).getModels(brandId);
});

// ─── Trims (by model) ───────────────────────────────────────────────
final selectedModelIdProvider = StateProvider<int?>((ref) => null);

final trimsProvider = FutureProvider<List<Trim>>((ref) async {
  final modelId = ref.watch(selectedModelIdProvider);
  if (modelId == null) return [];
  return ref.read(vehicleRepositoryProvider).getTrims(modelId);
});

// ─── User Vehicles ───────────────────────────────────────────────────
final userVehiclesProvider = FutureProvider<List<UserVehicle>>((ref) async {
  // Kullanıcı değişince liste yeniden çekilir.
  ref.watch(signedInUserIdProvider);
  final canManage = ref.watch(permissionProvider
      .select((codes) => codes.contains(AppPermission.vehicleOwnManage)));
  if (!canManage) return const [];
  return ref.read(vehicleRepositoryProvider).getUserVehicles();
});

// ─── Selected Vehicle (for calculation) ─────────────────────────────
final selectedUserVehicleProvider = StateProvider<UserVehicle?>((ref) {
  // Misafirin seçimi girişten sonra korunur; oturum kapanınca silinir.
  ref.listen(signedInUserIdProvider, (previous, _) {
    if (previous != null) ref.controller.state = null;
  });
  return null;
});

// ─── Fuel Prices ─────────────────────────────────────────────────────
final fuelPricesProvider = FutureProvider<List<FuelPrice>>((ref) {
  return ref.read(fuelRepositoryProvider).getFuelPrices();
});

// ─── Round Trip Toggle ───────────────────────────────────────────────
final roundTripProvider = StateProvider<bool>((ref) => false);
