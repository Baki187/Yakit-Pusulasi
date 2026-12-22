import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/fuel_log.dart';
import '../models/fuel_stats.dart';

final fuelLogApiProvider =
    Provider<FuelLogApi>((ref) => FuelLogApi(ref.watch(dioProvider)));

typedef FuelLogPage = ({List<FuelLog> items, int page, int totalPages});

class FuelLogApi {
  static const String _path = '/api/me/fuel-logs';

  final Dio _dio;

  FuelLogApi(this._dio);

  Future<FuelLogPage> list({
    required int vehicleId,
    required int page,
    required int size,
  }) async {
    final res = await _dio.get(_path, queryParameters: {
      'vehicleId': vehicleId,
      'page': page,
      'size': size,
    });
    return (
      items: [
        for (final item in res.data['content'] as List) FuelLog.fromJson(item),
      ],
      page: res.data['page'] as int,
      totalPages: res.data['totalPages'] as int,
    );
  }

  Future<void> create(FuelLogDraft draft) async {
    await _dio.post(_path, data: draft.toJson());
  }

  Future<void> update(int id, FuelLogDraft draft) async {
    await _dio.put('$_path/$id', data: draft.toJson());
  }

  Future<void> delete(int id) async {
    await _dio.delete('$_path/$id');
  }

  Future<FuelStats> stats(int vehicleId, {required int months}) async {
    final res = await _dio.get(
      '/api/me/vehicles/$vehicleId/fuel-stats',
      queryParameters: {'months': months},
    );
    return FuelStats.fromJson(res.data);
  }

  Future<void> applyRealConsumption(int vehicleId) async {
    await _dio.post('/api/me/vehicles/$vehicleId/apply-real-consumption');
  }
}
