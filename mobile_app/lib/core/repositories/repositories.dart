import 'package:dio/dio.dart';
import '../network/api_client.dart';
import '../models/models.dart';
import '../services/user_identity_service.dart';

class VehicleRepository {
  final Dio _dio = ApiClient.instance;

  Future<List<Brand>> getBrands() async {
    final res = await _dio.get('/api/vehicles/brands');
    return (res.data as List).map((e) => Brand.fromJson(e)).toList();
  }

  Future<List<CarModel>> getModels(int brandId) async {
    final res = await _dio.get('/api/vehicles/brands/$brandId/models');
    return (res.data as List).map((e) => CarModel.fromJson(e)).toList();
  }

  Future<List<Trim>> getTrims(int modelId) async {
    final res = await _dio.get('/api/vehicles/models/$modelId/trims');
    return (res.data as List).map((e) => Trim.fromJson(e)).toList();
  }

  Future<Trim> getTrimDetail(int trimId) async {
    final res = await _dio.get('/api/vehicles/trims/$trimId');
    return Trim.fromJson(res.data);
  }

  Future<List<UserVehicle>> getUserVehicles() async {
    final userId = UserIdentityService.userId;
    final res = await _dio.get('/api/users/$userId/vehicles');
    return (res.data as List).map((e) => UserVehicle.fromJson(e)).toList();
  }

  Future<UserVehicle> addUserVehicle({
    required int trimId,
    required String activeFuelType,
    String? nickname,
    double? customFuelPrice,
  }) async {
    final userId = UserIdentityService.userId;
    final res = await _dio.post('/api/users/$userId/vehicles', data: {
      'trimId': trimId,
      'activeFuelType': activeFuelType,
      if (nickname != null) 'nickname': nickname,
      if (customFuelPrice != null) 'customFuelPrice': customFuelPrice,
    });
    return UserVehicle.fromJson(res.data);
  }

  Future<void> deleteUserVehicle(int vehicleId) async {
    final userId = UserIdentityService.userId;
    await _dio.delete('/api/users/$userId/vehicles/$vehicleId');
  }

  Future<UserVehicle> setPrimaryVehicle(int vehicleId) async {
    final userId = UserIdentityService.userId;
    final res = await _dio.patch('/api/users/$userId/vehicles/$vehicleId/primary');
    return UserVehicle.fromJson(res.data);
  }
}

class FuelRepository {
  final Dio _dio = ApiClient.instance;

  Future<List<FuelPrice>> getFuelPrices() async {
    final res = await _dio.get('/api/fuel/prices');
    return (res.data as List).map((e) => FuelPrice.fromJson(e)).toList();
  }
}

class CalculationRepository {
  final Dio _dio = ApiClient.instance;

  Future<RouteCostResponse> calculateRouteCost(RouteCostRequest request) async {
    final res = await _dio.post('/api/calculate/route-cost', data: request.toJson());
    return RouteCostResponse.fromJson(res.data);
  }
}
