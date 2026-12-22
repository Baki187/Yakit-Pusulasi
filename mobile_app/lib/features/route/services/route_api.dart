import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../calculation/models/route_cost_result.dart';
import '../models/saved_route.dart';
import '../models/saved_route_summary.dart';

final routeApiProvider =
    Provider<RouteApi>((ref) => RouteApi(ref.watch(dioProvider)));

/// [monthlyCostTl], rotada haftalık gün yoksa `null`.
typedef RouteRecalculation = ({RouteCostResult result, double? monthlyCostTl});

class RouteApi {
  static const String _path = '/api/me/routes';

  final Dio _dio;

  RouteApi(this._dio);

  /// [query] boşsa tüm rotalar.
  Future<List<SavedRouteSummary>> list(
    String query, {
    CancelToken? cancelToken,
  }) async {
    final res = await _dio.get(
      _path,
      queryParameters: {if (query.isNotEmpty) 'q': query},
      cancelToken: cancelToken,
    );
    return [
      for (final item in res.data as List) SavedRouteSummary.fromJson(item),
    ];
  }

  Future<SavedRoute> get(int id) async {
    final res = await _dio.get('$_path/$id');
    return SavedRoute.fromJson(res.data);
  }

  Future<SavedRoute> create(RouteDraft draft) async {
    final res = await _dio.post(_path, data: draft.toJson());
    return SavedRoute.fromJson(res.data);
  }

  Future<SavedRoute> update(int id, RouteDraft draft) async {
    final res = await _dio.put('$_path/$id', data: draft.toJson());
    return SavedRoute.fromJson(res.data);
  }

  Future<void> delete(int id) async {
    await _dio.delete('$_path/$id');
  }

  /// Rotanın kendi aracı ve güncel fiyatla.
  Future<RouteRecalculation> calculate(int id) async {
    final res = await _dio.post('$_path/$id/calculate',
        data: const <String, dynamic>{});
    return (
      result: RouteCostResult.fromJson(res.data['result']),
      monthlyCostTl: (res.data['monthlyCostTl'] as num?)?.toDouble(),
    );
  }
}
