/// Kullanıcının bildirim tercihleri.
class NotificationPreferences {
  final bool fuelPriceAlerts;

  const NotificationPreferences({required this.fuelPriceAlerts});

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) =>
      NotificationPreferences(fuelPriceAlerts: json['fuelPriceAlerts'] as bool);

  Map<String, dynamic> toJson() => {'fuelPriceAlerts': fuelPriceAlerts};
}
