import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/app_notification.dart';
import '../models/notification_preferences.dart';

final notificationApiProvider =
    Provider<NotificationApi>((ref) => NotificationApi(ref.watch(dioProvider)));

typedef NotificationPage = ({
  List<AppNotification> items,
  int page,
  int totalPages,
});

class NotificationApi {
  static const String _path = '/api/me/notifications';
  static const String _preferencesPath = '/api/me/notification-preferences';

  final Dio _dio;

  NotificationApi(this._dio);

  Future<NotificationPage> list({required int page, required int size}) async {
    final res =
        await _dio.get(_path, queryParameters: {'page': page, 'size': size});
    return (
      items: [
        for (final item in res.data['content'] as List)
          AppNotification.fromJson(item),
      ],
      page: res.data['page'] as int,
      totalPages: res.data['totalPages'] as int,
    );
  }

  Future<int> unreadCount() async {
    final res = await _dio.get('$_path/unread-count');
    return res.data['count'] as int;
  }

  Future<void> markRead(int id) async {
    await _dio.patch('$_path/$id/read');
  }

  Future<void> markAllRead() async {
    await _dio.patch('$_path/read-all');
  }

  Future<void> delete(int id) async {
    await _dio.delete('$_path/$id');
  }

  Future<NotificationPreferences> preferences() async {
    final res = await _dio.get(_preferencesPath);
    return NotificationPreferences.fromJson(res.data);
  }

  Future<NotificationPreferences> updatePreferences(
      NotificationPreferences preferences) async {
    final res = await _dio.put(_preferencesPath, data: preferences.toJson());
    return NotificationPreferences.fromJson(res.data);
  }
}
