import 'package:dio/dio.dart';
import '../models/models.dart';

class FuelRepository {
  final Dio _dio;

  FuelRepository(this._dio);

  Future<List<FuelPrice>> getFuelPrices() async {
    final res = await _dio.get('/api/fuel/prices');
    return (res.data as List).map((e) => FuelPrice.fromJson(e)).toList();
  }
}

class CalculationRepository {
  final Dio _dio;

  CalculationRepository(this._dio);

  Future<RouteCostResponse> calculateRouteCost(RouteCostRequest request) async {
    final res = await _dio.post('/api/calculate/route-cost', data: request.toJson());
    return RouteCostResponse.fromJson(res.data);
  }
}
