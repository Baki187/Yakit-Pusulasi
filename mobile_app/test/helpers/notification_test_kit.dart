import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/notification/models/app_notification.dart';
import 'auth_test_kit.dart';
import 'fake_http_adapter.dart';
import 'vehicle_test_kit.dart';

const listPath = '/api/me/notifications';
const unreadPath = '$listPath/unread-count';

/// `NotificationResponseDto`; [minutes] oluşturulmasından bu yana geçen süre.
Map<String, Object?> notificationJson(
  int id, {
  String type = AppNotification.fuelPriceChange,
  Map<String, Object?>? payload,
  bool read = false,
  int minutes = 5,
}) =>
    {
      'id': id,
      'type': type,
      'payload': payload ?? fuelPayload(),
      'isRead': read,
      'createdAt': DateTime.now()
          .subtract(Duration(minutes: minutes, seconds: 10))
          .toIso8601String(),
      'readAt': null,
    };

Map<String, Object?> fuelPayload({
  String fuel = 'petrol',
  double oldPrice = 42,
  double newPrice = 45.2,
}) =>
    {'fuelType': fuel, 'oldPrice': oldPrice, 'newPrice': newPrice};

Map<String, Object?> vehiclePayload({String? note}) => {
      'brandName': 'Ford',
      'modelName': 'Focus',
      if (note != null) 'adminNote': note,
    };

Map<String, Object?> approvedJson(int id,
        {bool read = false, int minutes = 5}) =>
    notificationJson(id,
        type: AppNotification.suggestionApproved,
        payload: vehiclePayload(),
        read: read,
        minutes: minutes);

Map<String, Object?> rejectedJson(int id,
        {bool read = false, int minutes = 5}) =>
    notificationJson(id,
        type: AppNotification.suggestionRejected,
        payload: vehiclePayload(note: 'Katalogda var'),
        read: read,
        minutes: minutes);

/// Bildirimleri bellekte tutan sunucu; listeleme, sayı, okundu ve silme
/// gerçek uçlar gibi davranır.
class FakeNotificationServer {
  final List<Map<String, Object?>> items;

  /// `null` dönerse istek olağan biçimde yanıtlanır.
  ResponseBody? Function(RequestOptions)? override;

  FakeNotificationServer(this.items);

  int get unread => items.where((n) => n['isRead'] == false).length;

  ResponseBody? call(RequestOptions o) {
    final custom = override?.call(o);
    if (custom != null) return custom;
    if (o.path == unreadPath) return jsonResponse(200, {'count': unread});
    if (o.path == '$listPath/read-all') {
      for (final item in items) {
        item['isRead'] = true;
      }
      return jsonResponse(204);
    }
    if (o.path == listPath) {
      final page = o.queryParameters['page'] as int;
      final size = o.queryParameters['size'] as int;
      return jsonResponse(200, {
        'content': items.skip(page * size).take(size).toList(),
        'page': page,
        'size': size,
        'totalElements': items.length,
        'totalPages': (items.length / size).ceil(),
      });
    }
    if (!o.path.startsWith('$listPath/')) return null;
    final id = int.parse(o.path.split('/')[4]);
    final index = items.indexWhere((n) => n['id'] == id);
    if (index < 0) return errorResponse(404, 'RESOURCE_NOT_FOUND');
    if (o.method == 'DELETE') {
      items.removeAt(index);
      return jsonResponse(204);
    }
    items[index]['isRead'] = true;
    return jsonResponse(200, items[index]);
  }
}

Future<AuthTestKit> notificationKit(
        WidgetTester tester, FakeNotificationServer server) =>
    signedInKit(tester, server.call);
