import 'package:dio/dio.dart';
import 'auth_test_kit.dart';
import 'fake_http_adapter.dart';

const tollsPath = '/api/admin/tolls';
const tollPermissions = [...userPermissions, 'TOLL_EDIT'];

Map<String, Object?> tollPointJson(
  int id, {
  String name = 'Osmangazi Köprüsü',
  String type = 'bridge',
  double price = 1170,
  bool active = true,
}) =>
    {
      'id': id,
      'name': name,
      'type': type,
      'latitude': 40.7547,
      'longitude': 29.5153,
      'detectionRadiusM': 300,
      'priceTl': price,
      'tariffDate': '2026-07-01',
      'active': active,
      'updatedAt': '2026-12-20T10:00:00',
      'updatedBy': {'id': 1, 'displayName': 'Ayşe'},
    };

Map<String, Object?> tollRoadJson(
  int id, {
  String name = 'İzmir–Çeşme Otoyolu',
  bool active = true,
}) =>
    {
      'id': id,
      'name': name,
      'roadRef': 'O-32',
      'namePattern': null,
      'fullPriceTl': 68.5,
      'lengthKm': 56.9,
      'minLat': null,
      'maxLat': null,
      'minLng': null,
      'maxLng': 26.9,
      'tariffDate': '2026-01-01',
      'active': active,
      'updatedAt': '2026-12-20T10:00:00',
      'updatedBy': null,
    };

Map<String, Object?> tollsJson() => {
      'points': [
        tollPointJson(1, name: 'Avrasya Tüneli', type: 'tunnel', price: 330),
        tollPointJson(2),
      ],
      'roads': [tollRoadJson(1), tollRoadJson(2, name: 'Pasif Yol', active: false)],
    };

/// Yazma isteğine gönderilen gövdeyi kayıt olarak döner; [override] önceliklidir.
ResponseBody? Function(RequestOptions) tollServer({
  ResponseBody? Function(RequestOptions)? override,
}) =>
    (o) {
      if (!o.path.startsWith(tollsPath)) return null;
      final custom = override?.call(o);
      if (custom != null) return custom;
      return switch (o.method) {
        'GET' => jsonResponse(200, tollsJson()),
        'DELETE' => jsonResponse(204),
        _ => jsonResponse(o.method == 'POST' ? 201 : 200, {
            ...o.data as Map,
            'id': int.tryParse(o.path.split('/').last) ?? 99,
            'updatedAt': '2026-12-22T10:00:00',
            'updatedBy': {'id': 7, 'displayName': 'Deneme'},
          }),
      };
    };
