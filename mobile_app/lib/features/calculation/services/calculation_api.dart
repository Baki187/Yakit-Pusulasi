import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/route_cost_request.dart';
import '../models/route_cost_result.dart';

final calculationApiProvider =
    Provider<CalculationApi>((ref) => CalculationApi(ref.watch(dioProvider)));

class CalculationApi {
  final Dio _dio;

  CalculationApi(this._dio);

  Future<RouteCostResult> calculate(RouteCostRequest request) async {
    final res =
        await _dio.post('/api/calculate/route-cost', data: request.toJson());
    return RouteCostResult.fromJson(res.data);
  }
}
