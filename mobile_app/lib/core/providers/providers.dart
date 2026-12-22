import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../repositories/repositories.dart';
import '../models/models.dart';
import '../services/geocoding_service.dart';
// ─── Repository Providers ───────────────────────────────────────────
final fuelRepositoryProvider =
    Provider((ref) => FuelRepository(ref.watch(dioProvider)));
final geocodingServiceProvider =
    Provider((ref) => GeocodingService(ref.watch(dioProvider)));
final calculationRepositoryProvider =
    Provider((ref) => CalculationRepository(ref.watch(dioProvider)));

// ─── Fuel Prices ─────────────────────────────────────────────────────
final fuelPricesProvider = FutureProvider<List<FuelPrice>>((ref) {
  return ref.read(fuelRepositoryProvider).getFuelPrices();
});

// ─── Round Trip Toggle ───────────────────────────────────────────────
final roundTripProvider = StateProvider<bool>((ref) => false);
