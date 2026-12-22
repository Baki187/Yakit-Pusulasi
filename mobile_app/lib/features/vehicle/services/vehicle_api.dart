import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/brand.dart';
import '../models/car_model.dart';
import '../models/trim.dart';
import '../models/trim_search_result.dart';
import '../models/user_vehicle.dart';

final vehicleApiProvider =
    Provider<VehicleApi>((ref) => VehicleApi(ref.watch(dioProvider)));

/// Katalog okuma ve kullanıcının araçları.
class VehicleApi {
  final Dio _dio;

  VehicleApi(this._dio);

  Future<List<Brand>> brands() =>
      _getList('/api/vehicles/brands', Brand.fromJson);

  Future<List<CarModel>> models(int brandId) =>
      _getList('/api/vehicles/brands/$brandId/models', CarModel.fromJson);

  Future<List<Trim>> trims(int modelId) =>
      _getList('/api/vehicles/models/$modelId/trims', Trim.fromJson);

  Future<Trim> trim(int trimId) async {
    final res = await _dio.get('/api/vehicles/trims/$trimId');
    return Trim.fromJson(res.data);
  }

  Future<List<TrimSearchResult>> search(String query) => _getList(
        '/api/vehicles/search',
        TrimSearchResult.fromJson,
        query: {'q': query},
      );

  Future<List<UserVehicle>> list() =>
      _getList('/api/me/vehicles', UserVehicle.fromJson);

  Future<UserVehicle> add({
    required int trimId,
    required String activeFuelType,
  }) async {
    final res = await _dio.post('/api/me/vehicles', data: {
      'trimId': trimId,
      'activeFuelType': activeFuelType,
    });
    return UserVehicle.fromJson(res.data);
  }

  /// Tam değiştirme: `null` gönderilen isteğe bağlı alan sunucuda temizlenir.
  Future<UserVehicle> update(
    int vehicleId, {
    required String? nickname,
    required String activeFuelType,
    required double? customFuelPrice,
    required double? consumptionAdjustmentPercent,
    required double? customConsumptionCityL100km,
    required double? customConsumptionHighwayL100km,
  }) async {
    final res = await _dio.put('/api/me/vehicles/$vehicleId', data: {
      'nickname': nickname,
      'activeFuelType': activeFuelType,
      'customFuelPrice': customFuelPrice,
      'consumptionAdjustmentPercent': consumptionAdjustmentPercent,
      'customConsumptionCityL100km': customConsumptionCityL100km,
      'customConsumptionHighwayL100km': customConsumptionHighwayL100km,
    });
    return UserVehicle.fromJson(res.data);
  }

  Future<UserVehicle> setPrimary(int vehicleId) async {
    final res = await _dio.patch('/api/me/vehicles/$vehicleId/primary');
    return UserVehicle.fromJson(res.data);
  }

  Future<void> delete(int vehicleId) async {
    await _dio.delete('/api/me/vehicles/$vehicleId');
  }

  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, dynamic>? query,
  }) async {
    final res = await _dio.get(path, queryParameters: query);
    return [for (final item in res.data as List) fromJson(item)];
  }
}
