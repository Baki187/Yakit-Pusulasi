import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/admin_tolls.dart';
import '../models/toll_point.dart';
import '../models/toll_road.dart';
import '../models/toll_tariff.dart';

final tollApiProvider =
    Provider<TollApi>((ref) => TollApi(ref.watch(dioProvider)));

/// Tarife yönetimi uçları (`TOLL_EDIT`).
class TollApi {
  static const String _base = '/api/admin/tolls';

  final Dio _dio;

  TollApi(this._dio);

  static String _collection(TollTariff tariff) =>
      tariff is TollPoint ? '$_base/points' : '$_base/roads';

  Future<AdminTolls> list() async {
    final res = await _dio.get(_base);
    return AdminTolls.fromJson(res.data);
  }

  /// Kimliği olmayan tarife eklenir, olan bütün alanlarıyla güncellenir.
  Future<TollTariff> save(TollTariff tariff) async {
    final path = _collection(tariff);
    final res = tariff.id == null
        ? await _dio.post(path, data: tariff.toJson())
        : await _dio.put('$path/${tariff.id}', data: tariff.toJson());
    return tariff is TollPoint
        ? TollPoint.fromJson(res.data)
        : TollRoad.fromJson(res.data);
  }

  /// Kaydı silmez, pasif yapar.
  Future<void> deactivate(TollTariff tariff) =>
      _dio.delete('${_collection(tariff)}/${tariff.id}');
}
