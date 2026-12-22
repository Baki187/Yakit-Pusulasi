/// Uygulama içi bildirim. Sunucu metin değil veri gönderir; metin
/// `notification_text.dart` içinde seçili dilde üretilir.
class AppNotification {
  static const String fuelPriceChange = 'fuel_price_change';
  static const String suggestionApproved = 'suggestion_approved';
  static const String suggestionRejected = 'suggestion_rejected';

  final int id;
  final String type;
  final NotificationPayload payload;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.payload,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as int,
        type: json['type'] as String,
        payload: NotificationPayload.fromJson(
            json['payload'] as Map<String, dynamic>? ?? const {}),
        isRead: json['isRead'] as bool,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  AppNotification withRead(bool value) => AppNotification(
        id: id,
        type: type,
        payload: payload,
        isRead: value,
        createdAt: createdAt,
      );
}

/// Hangi alanların dolu olduğu bildirimin türüne bağlıdır.
class NotificationPayload {
  final String? fuelType;
  final double? oldPrice;
  final double? newPrice;
  final String? brandName;
  final String? modelName;
  final String? adminNote;

  const NotificationPayload({
    this.fuelType,
    this.oldPrice,
    this.newPrice,
    this.brandName,
    this.modelName,
    this.adminNote,
  });

  factory NotificationPayload.fromJson(Map<String, dynamic> json) =>
      NotificationPayload(
        fuelType: json['fuelType'] as String?,
        oldPrice: (json['oldPrice'] as num?)?.toDouble(),
        newPrice: (json['newPrice'] as num?)?.toDouble(),
        brandName: json['brandName'] as String?,
        modelName: json['modelName'] as String?,
        adminNote: json['adminNote'] as String?,
      );

  /// Marka ve model adı; ikisi de yoksa boş.
  String get vehicleName => [brandName, modelName].nonNulls.join(' ');
}
