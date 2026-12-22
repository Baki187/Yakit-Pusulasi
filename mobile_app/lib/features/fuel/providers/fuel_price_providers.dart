import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../models/admin_fuel_prices.dart';
import '../models/fuel_price.dart';
import '../services/fuel_api.dart';

final fuelPricesProvider = FutureProvider<List<FuelPrice>>(
    (ref) => ref.watch(fuelApiProvider).prices());

/// Ekran her açılışta güncel değerlerle dolar.
final adminFuelPricesProvider =
    FutureProvider.autoDispose<AdminFuelPrices>((ref) {
  ref.watch(signedInUserIdProvider);
  return ref.watch(fuelApiProvider).adminPrices();
});
