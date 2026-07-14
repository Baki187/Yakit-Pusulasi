import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/repositories.dart';
import '../models/models.dart';
import '../services/geocoding_service.dart';
// ─── Repository Providers ───────────────────────────────────────────
final vehicleRepositoryProvider = Provider((_) => VehicleRepository());
final fuelRepositoryProvider = Provider((_) => FuelRepository());
final geocodingServiceProvider = Provider((_) => GeocodingService());
final calculationRepositoryProvider = Provider((_) => CalculationRepository());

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
final userVehiclesProvider = FutureProvider<List<UserVehicle>>((ref) {
  return ref.read(vehicleRepositoryProvider).getUserVehicles();
});

// ─── Selected Vehicle (for calculation) ─────────────────────────────
final selectedUserVehicleProvider = StateProvider<UserVehicle?>((ref) => null);

// ─── Fuel Prices ─────────────────────────────────────────────────────
final fuelPricesProvider = FutureProvider<List<FuelPrice>>((ref) {
  return ref.read(fuelRepositoryProvider).getFuelPrices();
});

// ─── Round Trip Toggle ───────────────────────────────────────────────
final roundTripProvider = StateProvider<bool>((ref) => false);
