import 'package:latlong2/latlong.dart';
import 'package:dio/dio.dart';
import 'package:mobile_app/core/network/api_client.dart';

class GeocodingResult {
  final String displayName;
  final LatLng location;

  const GeocodingResult({
    required this.displayName,
    required this.location,
  });

  factory GeocodingResult.fromJson(Map<String, dynamic> json) {
    return GeocodingResult(
      displayName: json['displayName'] ?? json['label'] ?? 'Bilinmeyen Konum',
      location: LatLng(
        (json['lat'] as num).toDouble(),
        (json['lon'] as num).toDouble(),
      ),
    );
  }
}

class GeocodingService {
  final Dio _dio = ApiClient.instance;
  
  Future<List<GeocodingResult>> searchAddress(String query) async {
    if (query.trim().length < 3) return [];

    try {
      final res = await _dio.get('/api/geocode/search', queryParameters: {'q': query});
      final data = res.data as List?;
      if (data == null) return [];

      return data.map((e) => GeocodingResult.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<GeocodingResult?> reverseGeocode(LatLng point) async {
    try {
      final res = await _dio.get('/api/geocode/reverse', queryParameters: {
        'lat': point.latitude,
        'lon': point.longitude,
      });
      if (res.data != null && res.data.isNotEmpty) {
        return GeocodingResult.fromJson(res.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<GeocodingResult?> resolveSharedLink(String url) async {
    try {
      final res = await _dio.post('/api/geocode/resolve-shared-link', data: {'url': url});
      if (res.data != null && res.data.isNotEmpty) {
        return GeocodingResult.fromJson(res.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
