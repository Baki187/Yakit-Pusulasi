import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/notification/models/app_notification.dart';
import 'package:mobile_app/features/notification/utils/notification_text.dart';
import 'package:mobile_app/l10n/app_localizations.dart';
import 'package:mobile_app/l10n/app_localizations_en.dart';
import 'package:mobile_app/l10n/app_localizations_tr.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'helpers/notification_test_kit.dart';

final _tr = AppLocalizationsTr();
final _en = AppLocalizationsEn();

AppNotification _fuel(String fuel, double oldPrice, double newPrice) =>
    AppNotification.fromJson(notificationJson(1,
        payload:
            fuelPayload(fuel: fuel, oldPrice: oldPrice, newPrice: newPrice)));

void main() {
  setUpAll(initializeDateFormatting);

  test('zam ve indirim: fiyat, önceki fiyat ve yüzde', () {
    expect(notificationText(_tr, _fuel('petrol', 42, 45.2)), (
      title: 'Benzine zam geldi',
      body: 'Yeni fiyat 45,20 ₺/L (önceki 42,00 ₺/L, +%7,6)',
    ));
    expect(notificationText(_tr, _fuel('petrol', 42, 40)), (
      title: 'Benzinde indirim',
      body: 'Yeni fiyat 40,00 ₺/L (önceki 42,00 ₺/L, −%4,8)',
    ));
    expect(notificationText(_en, _fuel('petrol', 42, 45.2)), (
      title: 'Petrol price went up',
      body: 'New price ₺45.20/L (was ₺42.00/L, +7.6%)',
    ));
    expect(notificationText(_en, _fuel('petrol', 42, 40)).body,
        'New price ₺40.00/L (was ₺42.00/L, −4.8%)');
  });

  test('dört yakıtın başlığı; elektrikte birim kWh', () {
    String title(AppLocalizations l10n, String fuel, double to) =>
        notificationText(l10n, _fuel(fuel, 10, to)).title;
    const expected = {
      'petrol': [
        'Benzine zam geldi',
        'Benzinde indirim',
        'Petrol price went up',
        'Petrol price dropped'
      ],
      'diesel': [
        'Motorine zam geldi',
        'Motorinde indirim',
        'Diesel price went up',
        'Diesel price dropped'
      ],
      'lpg': [
        "LPG'ye zam geldi",
        "LPG'de indirim",
        'LPG price went up',
        'LPG price dropped'
      ],
      'electric': [
        'Elektriğe zam geldi',
        'Elektrikte indirim',
        'Electricity price went up',
        'Electricity price dropped'
      ],
    };
    for (final MapEntry(key: fuel, value: titles) in expected.entries) {
      expect([
        title(_tr, fuel, 12),
        title(_tr, fuel, 8),
        title(_en, fuel, 12),
        title(_en, fuel, 8),
      ], titles);
    }
    expect(notificationText(_tr, _fuel('electric', 8, 9)).body,
        'Yeni fiyat 9,00 ₺/kWh (önceki 8,00 ₺/kWh, +%12,5)');
  });

  test('öneri onayı ve reddi', () {
    final approved = AppNotification.fromJson(approvedJson(1));
    final rejected = AppNotification.fromJson(rejectedJson(2));
    expect(notificationText(_tr, approved), (
      title: 'Araç önerin onaylandı',
      body: 'Ford Focus artık araç listesinde.',
    ));
    expect(notificationText(_tr, rejected), (
      title: 'Araç önerin reddedildi',
      body: 'Ford Focus: Katalogda var',
    ));
    expect(notificationText(_en, approved).body,
        'Ford Focus is now in the vehicle list.');
    expect(notificationText(_en, rejected).title,
        'Your vehicle suggestion was rejected');
  });

  test('bilinmeyen tür, bilinmeyen yakıt ve eksik veri genel metin', () {
    for (final notification in [
      AppNotification.fromJson(notificationJson(1, type: 'yeni_tur')),
      _fuel('hydrogen', 10, 12),
      AppNotification.fromJson(notificationJson(1, payload: {})),
      AppNotification.fromJson(notificationJson(1,
          type: AppNotification.suggestionApproved, payload: {})),
    ]) {
      expect(notificationText(_tr, notification),
          (title: 'Yeni bir bildirimin var', body: null));
      expect(notificationText(_en, notification).title,
          'You have a new notification');
    }
  });

  test('göreli zaman', () {
    final now = DateTime(2026, 12, 22, 10);
    String text(DateTime at) => notificationTimeText(_tr, at, now);
    expect(text(now.add(const Duration(minutes: 5))), 'az önce');
    expect(text(now.subtract(const Duration(seconds: 59))), 'az önce');
    expect(text(now.subtract(const Duration(minutes: 5))), '5 dk önce');
    expect(text(now.subtract(const Duration(hours: 23))), '23 sa önce');
    expect(text(DateTime(2026, 12, 21, 9)), 'dün');
    expect(text(DateTime(2026, 12, 16, 9)), '6 gün önce');
    expect(text(DateTime(2026, 12, 15, 9)), '15 Ara 2026');
  });
}
