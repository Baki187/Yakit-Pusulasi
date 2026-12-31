import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'auth_test_kit.dart';
import 'fake_http_adapter.dart';
import 'vehicle_test_kit.dart';

const statsPath = '/api/admin/stats';
const usersPath = '/api/admin/users';
const auditPath = '/api/admin/audit-logs';
const settingsPath = '/api/admin/settings';
const appConfigPath = '/api/app-config';

/// docs/security/authorization.md Bölüm 1.1'deki ADMIN yetkileri.
const adminRolePermissions = [
  ...userPermissions,
  'FUEL_PRICE_UPDATE',
  'CATALOG_MANAGE',
  'SUGGESTION_REVIEW',
  'TOLL_EDIT',
  'USER_VIEW',
  'USER_BLOCK',
  'STATS_VIEW',
];

const superAdminPermissions = [
  ...adminRolePermissions,
  'ROLE_ASSIGN',
  'AUDIT_VIEW',
  'SETTINGS_EDIT',
];

/// Son gün 22 Aralık 2026; [counts] verilmezse sayılar 0, 1, 2, … artar.
Map<String, Object?> statsJson({
  int days = 30,
  int Function(int index)? counts,
  List<Map<String, Object?>>? vehicles,
  int pending = 3,
}) {
  final count = counts ?? (i) => i;
  final last = DateTime.utc(2026, 12, 22);
  return {
    'totalUsers': 1250,
    'newUsersLast7Days': 12,
    'blockedUsers': 4,
    'pendingSuggestions': pending,
    'calculationsToday': 87,
    'calculationsInPeriod':
        [for (var i = 0; i < days; i++) count(i)].fold<int>(0, (a, b) => a + b),
    'days': days,
    'dailyCalculations': [
      for (var i = 0; i < days; i++)
        {
          'date': last
              .subtract(Duration(days: days - 1 - i))
              .toIso8601String()
              .substring(0, 10),
          'count': count(i),
        },
    ],
    'topVehicles': vehicles ??
        [
          topVehicleJson('Fiat', 'Egea', 41),
          topVehicleJson('Ford', 'Focus', 17),
        ],
  };
}

Map<String, Object?> topVehicleJson(String brand, String model, int count) => {
      'trimId': 5,
      'brandName': brand,
      'modelName': model,
      'trimName': '1.4 Urban',
      'year': 2022,
      'count': count,
    };

Map<String, Object?> adminUserJson(
  int id, {
  String name = 'Ayşe Yılmaz',
  String role = 'USER',
  String status = 'active',
  String? lastLogin = '2026-12-21T09:30:00',
}) =>
    {
      'id': id,
      'email': 'hesap$id@example.com',
      'displayName': name,
      'role': role,
      'status': status,
      'preferredLanguage': 'tr',
      'routeRetention': '3m',
      'createdAt': '2026-11-05T10:00:00',
      'updatedAt': '2026-11-05T10:00:00',
      'lastLoginAt': lastLogin,
      'vehicleCount': 2,
    };

Map<String, Object?> auditJson(
  int id,
  String action, {
  String? actor = 'Mehmet',
  String? targetType = 'user',
  String? targetId = '9',
  String? targetName,
  Map<String, Object?>? details,
}) =>
    {
      'id': id,
      'action': action,
      'actorUserId': actor == null ? null : 1,
      'actorName': actor,
      'targetType': targetType,
      'targetId': targetId,
      'targetName': targetName,
      'details': details,
      'createdAt': '2026-12-22T14:05:00',
    };

Map<String, Object?> settingJson(
  String key,
  int value,
  int defaultValue,
  int max, {
  String? updatedBy,
}) =>
    {
      'key': key,
      'value': value,
      'defaultValue': defaultValue,
      'min': 1,
      'max': max,
      'updatedAt': '2026-12-20T10:00:00',
      'updatedByName': updatedBy,
    };

List<Map<String, Object?>> settingsJson({int vehicles = 5, int stops = 8}) => [
      settingJson('max_vehicles_per_user', vehicles, 5, 20, updatedBy: 'Ayşe'),
      settingJson('max_route_stops', stops, 8, 8),
      settingJson('fuel_price_max_age_days', 7, 7, 90),
      settingJson('calculation_stats_retention_months', 12, 12, 36),
    ];

ResponseBody appConfigResponse({int vehicles = 5, int stops = 8}) =>
    jsonResponse(
        200, {'maxVehiclesPerUser': vehicles, 'maxRouteStops': stops});

ResponseBody pageResponse(
  List<Map<String, Object?>> items, {
  int page = 0,
  int totalPages = 1,
}) =>
    jsonResponse(200, {
      'content': items,
      'page': page,
      'size': 20,
      'totalElements': items.length,
      'totalPages': totalPages,
    });

/// Yönetim uçlarının olağan yanıtları; [override] önceliklidir.
ResponseBody? Function(RequestOptions) adminServer({
  ResponseBody? Function(RequestOptions)? override,
}) =>
    (o) =>
        override?.call(o) ??
        switch (o.path) {
          statsPath => jsonResponse(
              200, statsJson(days: o.queryParameters['days'] as int)),
          usersPath => pageResponse([
              adminUserJson(9),
              adminUserJson(10, name: 'Can Demir', status: 'blocked'),
            ]),
          auditPath => pageResponse([
              auditJson(2, 'ROLE_ASSIGNED',
                  targetName: 'Ayşe', details: {'from': 'USER', 'to': 'ADMIN'}),
              auditJson(1, 'LOGIN', targetName: 'Mehmet'),
            ]),
          settingsPath => jsonResponse(200, settingsJson()),
          appConfigPath => appConfigResponse(),
          _ => null,
        };

/// Son [path] isteğinin sorgu parametreleri.
Map<String, dynamic> lastQuery(AuthTestKit kit, String path) =>
    kit.server.requests.lastWhere((r) => r.path == path).queryParameters;

Future<AuthTestKit> adminKit(
  WidgetTester tester, {
  ResponseBody? Function(RequestOptions)? override,
  List<String> permissions = superAdminPermissions,
}) =>
    signedInKit(tester, adminServer(override: override),
        permissions: permissions);
