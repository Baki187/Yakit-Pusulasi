import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../calculation/utils/trip_format.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../models/app_notification.dart';

typedef NotificationText = ({String title, String? body});

/// Bildirimin seçili dildeki metni. Tanınmayan tür veya eksik veri genel
/// metinle gösterilir.
NotificationText notificationText(
  AppLocalizations l10n,
  AppNotification notification,
) {
  final payload = notification.payload;
  final vehicle = payload.vehicleName;
  final text = switch (notification.type) {
    AppNotification.fuelPriceChange => _fuelPriceText(l10n, payload),
    AppNotification.suggestionApproved when vehicle.isNotEmpty => (
        title: l10n.notificationSuggestionApproved,
        body: l10n.notificationSuggestionApprovedBody(vehicle),
      ),
    AppNotification.suggestionRejected when vehicle.isNotEmpty => (
        title: l10n.notificationSuggestionRejected,
        body: [vehicle, payload.adminNote].nonNulls.join(': '),
      ),
    _ => null,
  };
  return text ?? (title: l10n.notificationUnknown, body: null);
}

NotificationText? _fuelPriceText(
  AppLocalizations l10n,
  NotificationPayload payload,
) {
  final fuelType = payload.fuelType;
  final oldPrice = payload.oldPrice;
  final newPrice = payload.newPrice;
  if (fuelType == null || oldPrice == null || newPrice == null) return null;
  if (oldPrice <= 0) return null;
  // Türkçe ekler yakıta göre değiştiği için her yakıtın kendi metni vardır.
  final increased = newPrice > oldPrice;
  final title = switch (fuelType) {
    'petrol' => increased
        ? l10n.notificationPetrolIncrease
        : l10n.notificationPetrolDecrease,
    'diesel' => increased
        ? l10n.notificationDieselIncrease
        : l10n.notificationDieselDecrease,
    'lpg' =>
      increased ? l10n.notificationLpgIncrease : l10n.notificationLpgDecrease,
    'electric' => increased
        ? l10n.notificationElectricIncrease
        : l10n.notificationElectricDecrease,
    _ => null,
  };
  if (title == null) return null;
  final unit = fuelUnit(fuelType);
  return (
    title: title,
    body: l10n.notificationFuelBody(
      formatUnitPrice(l10n, newPrice, unit),
      formatUnitPrice(l10n, oldPrice, unit),
      formatPriceChange(l10n, oldPrice, newPrice),
    ),
  );
}

/// `+%7,6`, `−%4,8` (TR); `+7.6%`, `−4.8%` (EN).
String formatPriceChange(
  AppLocalizations l10n,
  double oldPrice,
  double newPrice,
) {
  final percent = (newPrice - oldPrice) / oldPrice * 100;
  final sign = percent < 0 ? '−' : '+';
  final value = NumberFormat('#,##0.0', l10n.localeName).format(percent.abs());
  return l10n.localeName == 'tr' ? '$sign%$value' : '$sign$value%';
}

/// "az önce", "5 dk önce", "3 sa önce", "dün"; bir haftadan eskiyse tarih.
String notificationTimeText(
  AppLocalizations l10n,
  DateTime createdAt,
  DateTime now,
) {
  final elapsed = now.difference(createdAt);
  if (elapsed.inMinutes < 1) return l10n.timeJustNow;
  if (elapsed.inHours < 1) return l10n.timeMinutesAgo('${elapsed.inMinutes}');
  if (elapsed.inDays < 1) return l10n.timeHoursAgo('${elapsed.inHours}');
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(createdAt.year, createdAt.month, createdAt.day))
      .inDays;
  return days < 7 ? l10n.daysAgo(days) : formatDate(l10n, createdAt);
}
