import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import '../repositories/repositories.dart';
import '../models/models.dart';

// ─── Repository Providers ───────────────────────────────────────────
final fuelRepositoryProvider =
    Provider((ref) => FuelRepository(ref.watch(dioProvider)));

// ─── Fuel Prices ─────────────────────────────────────────────────────
final fuelPricesProvider = FutureProvider<List<FuelPrice>>((ref) {
  return ref.read(fuelRepositoryProvider).getFuelPrices();
});
