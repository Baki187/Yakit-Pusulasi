import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/trim.dart';
import '../models/vehicle_suggestion.dart';

final suggestionApiProvider =
    Provider<SuggestionApi>((ref) => SuggestionApi(ref.watch(dioProvider)));

typedef SuggestionPage = ({
  List<VehicleSuggestion> items,
  int page,
  int totalPages,
});

/// Araç önerileri: gönderme, kendi önerilerim ve yönetici incelemesi.
class SuggestionApi {
  final Dio _dio;

  SuggestionApi(this._dio);

  Future<VehicleSuggestion> submit({
    required String brandName,
    required String modelName,
    int? year,
    String? engineInfo,
    String? fuelType,
    SuggestedConsumption? consumption,
  }) async {
    final res = await _dio.post('/api/vehicles/suggestions', data: {
      'brandName': brandName,
      'modelName': modelName,
      'year': year,
      'engineInfo': engineInfo,
      'fuelType': fuelType,
      'consumption': consumption?.toJson(),
    });
    return VehicleSuggestion.fromJson(res.data);
  }

  Future<List<VehicleSuggestion>> mySuggestions() async {
    final res = await _dio.get('/api/me/suggestions');
    return _parse(res.data);
  }

  Future<SuggestionPage> list({
    required String status,
    required int page,
    required int size,
  }) async {
    final res = await _dio.get('/api/admin/suggestions', queryParameters: {
      'status': status,
      'page': page,
      'size': size,
    });
    return (
      items: _parse(res.data['content']),
      page: res.data['page'] as int,
      totalPages: res.data['totalPages'] as int,
    );
  }

  Future<VehicleSuggestion> approve(
    int id, {
    required String brandName,
    String? brandCountry,
    required String modelName,
    required Trim trim,
    String? adminNote,
  }) async {
    final res = await _dio.put('/api/admin/suggestions/$id/approve', data: {
      'brandName': brandName,
      'brandCountry': brandCountry,
      'modelName': modelName,
      'trim': trim.toJson(),
      'adminNote': adminNote,
    });
    return VehicleSuggestion.fromJson(res.data);
  }

  Future<VehicleSuggestion> reject(int id, String adminNote) async {
    final res = await _dio.put(
      '/api/admin/suggestions/$id/reject',
      data: {'adminNote': adminNote},
    );
    return VehicleSuggestion.fromJson(res.data);
  }

  static List<VehicleSuggestion> _parse(dynamic json) =>
      [for (final item in json as List) VehicleSuggestion.fromJson(item)];
}
