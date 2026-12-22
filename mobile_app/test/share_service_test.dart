import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/services/share_service.dart';
import 'package:mobile_app/l10n/app_localizations.dart';
import 'helpers/calculation_test_kit.dart';

const _trip = TripForm(
  origin: kadikoy,
  stops: [bolu],
  destination: kizilay,
  roundTrip: true,
  passengerCount: 3,
);

void main() {
  final tr = lookupAppLocalizations(const Locale('tr'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('Türkçe paylaşım metni', () {
    expect(ShareService.tripText(tr, _trip, parseResult(resultJson())), '''
Yakıt Pusulası · Kadıköy → Bolu → Kızılay (gidiş-dönüş)
Mesafe: 870,9 km · Süre: 9 sa 12 dk
Yakıt: 44,54 L · 1.871,03 ₺
Geçiş ücretleri: henüz dahil değil
Toplam: 1.871,03 ₺ · Kişi başı: 623,68 ₺ (3 kişi)
Araç: Ford Focus 1.6 (LPG)''');
  });

  test('İngilizce paylaşım metni', () {
    expect(ShareService.tripText(en, _trip, parseResult(resultJson())), '''
Fuel Compass · Kadıköy → Bolu → Kızılay (round trip)
Distance: 870.9 km · Duration: 9 h 12 min
Fuel: 44.54 L · ₺1,871.03
Tolls: not included yet
Total: ₺1,871.03 · Per person: ₺623.68 (3 people)
Vehicle: Ford Focus 1.6 (LPG)''');
  });

  test('tek yön, tek kişi, PHEV ve geçiş ücretli metin', () {
    const trip = TripForm(origin: kadikoy, destination: kizilay);
    final text = ShareService.tripText(
      tr,
      trip,
      parseResult(resultJson(passengers: 1, phev: true, tolls: [
        tollJson('KMO', 220, type: 'HIGHWAY', km: 40),
      ])),
    );
    expect(text, contains('Kadıköy → Kızılay\n'));
    expect(text, contains('Yakıt: 10,20 kWh + 31,50 L · '));
    expect(text, contains('Geçiş ücretleri: 220,00 ₺ (tahmini)'));
    expect(text, isNot(contains('Kişi başı')));
  });

  test('geçiş ücreti metinleri: tahmini, yok, eksik, hesaplanamadı (TR, EN)', () {
    final bridge = [tollJson('Osmangazi Köprüsü', 1454.58)];
    for (final (tolls, partial, trText, enText) in [
      (
        bridge,
        false,
        'Geçiş ücretleri: 1.454,58 ₺ (tahmini)',
        'Tolls: ₺1,454.58 (estimated)',
      ),
      (
        <Map<String, Object?>>[],
        false,
        'Geçiş ücretleri: yok',
        'Tolls: none',
      ),
      (
        bridge,
        true,
        'Geçiş ücretleri: 1.454,58 ₺ (tahmini, eksik olabilir)',
        'Tolls: ₺1,454.58 (estimated, may be incomplete)',
      ),
      (
        <Map<String, Object?>>[],
        true,
        'Geçiş ücretleri: hesaplanamadı',
        'Tolls: could not be calculated',
      ),
    ]) {
      final result =
          parseResult(resultJson(tolls: tolls, tollsPartial: partial));
      expect(ShareService.tripText(tr, _trip, result).split('\n')[3], trText);
      expect(ShareService.tripText(en, _trip, result).split('\n')[3], enText);
    }
  });

  test('Google Maps bağlantısı: duraklar sırayla waypoints içinde', () {
    final uri = ShareService.googleMapsUri(const [
      kadikoy,
      bolu,
      GeoPoint(lat: 40.1, lon: 32.1),
      kizilay,
    ]);
    expect(Uri.decodeFull('$uri'),
        'https://www.google.com/maps/dir/?api=1&origin=40.99,29.03&destination=39.92,32.85&waypoints=40.73,31.6|40.1,32.1&travelmode=driving');
    expect('${ShareService.googleMapsUri(const [kadikoy, kizilay])}',
        isNot(contains('waypoints')));
  });

  test('Yandex bağlantısı: tüm noktalar ~ ile', () {
    expect('${ShareService.yandexMapsUri(const [kadikoy, bolu, kizilay])}',
        'https://yandex.com.tr/harita/?rtext=40.99,29.03~40.73,31.6~39.92,32.85&rtt=auto');
  });
}
