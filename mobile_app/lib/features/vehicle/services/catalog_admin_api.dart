import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/trim.dart';

final catalogAdminApiProvider = Provider<CatalogAdminApi>(
    (ref) => CatalogAdminApi(ref.watch(dioProvider)));

/// Katalog yönetimi (`CATALOG_MANAGE`). Değişiklikten sonra liste yeniden
/// okunduğu için yanıt gövdeleri kullanılmaz.
class CatalogAdminApi {
  static const String _base = '/api/admin/catalog';

  final Dio _dio;

  CatalogAdminApi(this._dio);

  Future<void> addBrand({required String name, String? country}) =>
      _dio.post('$_base/brands', data: {'name': name, 'country': country});

  Future<void> updateBrand(int id, {required String name, String? country}) =>
      _dio.put('$_base/brands/$id', data: {'name': name, 'country': country});

  Future<void> deleteBrand(int id) => _dio.delete('$_base/brands/$id');

  Future<void> addModel(
    int brandId, {
    required String name,
    int? startYear,
    int? endYear,
  }) =>
      _dio.post('$_base/brands/$brandId/models',
          data: {'name': name, 'startYear': startYear, 'endYear': endYear});

  Future<void> updateModel(
    int id, {
    required String name,
    int? startYear,
    int? endYear,
  }) =>
      _dio.put('$_base/models/$id',
          data: {'name': name, 'startYear': startYear, 'endYear': endYear});

  Future<void> deleteModel(int id) => _dio.delete('$_base/models/$id');

  Future<void> addTrim(int modelId, Trim trim) =>
      _dio.post('$_base/models/$modelId/trims', data: trim.toJson());

  Future<void> updateTrim(int id, Trim trim) =>
      _dio.put('$_base/trims/$id', data: trim.toJson());

  Future<void> deleteTrim(int id) => _dio.delete('$_base/trims/$id');
}
