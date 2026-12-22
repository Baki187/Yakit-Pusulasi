import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/admin_stats.dart';
import '../models/admin_user.dart';
import '../models/app_setting.dart';
import '../models/audit_log.dart';

final adminApiProvider =
    Provider<AdminApi>((ref) => AdminApi(ref.watch(dioProvider)));

typedef AdminPage<T> = ({List<T> items, int page, int totalPages});

class AdminApi {
  static const String _usersPath = '/api/admin/users';
  static const String _settingsPath = '/api/admin/settings';

  final Dio _dio;

  AdminApi(this._dio);

  Future<AdminStats> stats(int days) async {
    final res =
        await _dio.get('/api/admin/stats', queryParameters: {'days': days});
    return AdminStats.fromJson(res.data);
  }

  /// Boş [query] ve `null` [status] gönderilmez.
  Future<AdminPage<AdminUserSummary>> users({
    required String query,
    required String? status,
    required int page,
    required int size,
  }) =>
      _page(_usersPath, AdminUserSummary.fromJson, {
        if (query.isNotEmpty) 'q': query,
        if (status != null) 'status': status,
        'page': page,
        'size': size,
      });

  Future<AdminUserDetail> user(int id) async {
    final res = await _dio.get('$_usersPath/$id');
    return AdminUserDetail.fromJson(res.data);
  }

  Future<void> setBlocked(int id, bool blocked) async {
    await _dio.put('$_usersPath/$id/${blocked ? 'block' : 'unblock'}');
  }

  Future<void> assignRole(int id, String role) async {
    await _dio.put('$_usersPath/$id/role', data: {'role': role});
  }

  /// Tarihlerin ikisi de aralığa dahildir.
  Future<AdminPage<AuditLog>> auditLogs({
    required String? action,
    required DateTime? from,
    required DateTime? to,
    required int page,
    required int size,
  }) =>
      _page('/api/admin/audit-logs', AuditLog.fromJson, {
        if (action != null) 'action': action,
        if (from != null) 'from': _isoDate(from),
        if (to != null) 'to': _isoDate(to),
        'page': page,
        'size': size,
      });

  Future<List<AppSetting>> settings() async =>
      _settings(await _dio.get(_settingsPath));

  /// [changes]: ayar anahtarı → yeni değer.
  Future<List<AppSetting>> updateSettings(Map<String, int> changes) async =>
      _settings(await _dio.put(_settingsPath, data: {
        'settings': [
          for (final MapEntry(:key, :value) in changes.entries)
            {'key': key, 'value': value},
        ],
      }));

  static List<AppSetting> _settings(Response<dynamic> res) =>
      [for (final item in res.data as List) AppSetting.fromJson(item)];

  Future<AdminPage<T>> _page<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
    Map<String, dynamic> query,
  ) async {
    final res = await _dio.get(path, queryParameters: query);
    return (
      items: [for (final item in res.data['content'] as List) fromJson(item)],
      page: res.data['page'] as int,
      totalPages: res.data['totalPages'] as int,
    );
  }

  static String _isoDate(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}
