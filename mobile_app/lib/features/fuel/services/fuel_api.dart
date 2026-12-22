import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/admin_fuel_prices.dart';
import '../models/fuel_price.dart';

final fuelApiProvider =
    Provider<FuelApi>((ref) => FuelApi(ref.watch(dioProvider)));

typedef FuelPriceUpdate = ({String fuelType, double priceTl});

class FuelApi {
  final Dio _dio;

  FuelApi(this._dio);

  Future<List<FuelPrice>> prices() async {
    final res = await _dio.get('/api/fuel/prices');
    return [for (final item in res.data as List) FuelPrice.fromJson(item)];
  }

  Future<AdminFuelPrices> adminPrices() async {
    final res = await _dio.get('/api/admin/fuel/prices');
    return AdminFuelPrices.fromJson(res.data);
  }

  Future<AdminFuelPrices> update(List<FuelPriceUpdate> items) async {
    final res = await _dio.put('/api/admin/fuel/prices', data: {
      'items': [
        for (final item in items)
          {'fuelType': item.fuelType, 'priceTl': item.priceTl},
      ],
    });
    return AdminFuelPrices.fromJson(res.data);
  }

  /// Otomatik kaynaktan günceller.
  Future<AdminFuelPrices> sync() async {
    final res = await _dio.post('/api/admin/fuel/prices/sync');
    return AdminFuelPrices.fromJson(res.data);
  }
}
