import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/geocode_result.dart';

final geocodingApiProvider =
    Provider<GeocodingApi>((ref) => GeocodingApi(ref.watch(dioProvider)));

/// Adres işlemleri; hepsi backend üzerinden yapılır.
class GeocodingApi {
  final Dio _dio;

  GeocodingApi(this._dio);

  Future<List<GeocodeResult>> search(
    String query,
    String lang, {
    CancelToken? cancelToken,
  }) async {
    final res = await _dio.get(
      '/api/geocode/search',
      queryParameters: {'q': query, 'lang': lang},
      cancelToken: cancelToken,
    );
    return [for (final item in res.data as List) GeocodeResult.fromJson(item)];
  }

  Future<GeocodeResult> reverse(double lat, double lon, String lang) async {
    final res = await _dio.get(
      '/api/geocode/reverse',
      queryParameters: {'lat': lat, 'lon': lon, 'lang': lang},
    );
    return GeocodeResult.fromJson(res.data);
  }

  Future<GeocodeResult> resolveSharedLink(String url) async {
    final res = await _dio
        .post('/api/geocode/resolve-shared-link', data: {'url': url});
    return GeocodeResult.fromJson(res.data);
  }
}
