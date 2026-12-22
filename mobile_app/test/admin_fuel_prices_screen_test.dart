import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/fuel/screens/admin_fuel_prices_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/fuel_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

const _path = '/api/admin/fuel/prices';
const _syncLabel = 'Otomatik kaynaktan güncelle';

void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  final save = find.widgetWithText(FilledButton, 'Kaydet');
  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save).onPressed != null;

  Future<AuthTestKit> open(
    WidgetTester tester, {
    bool autoSync = false,
    ResponseBody Function()? write,
    List<String> permissions = const [...userPermissions, 'FUEL_PRICE_UPDATE'],
    Size size = const Size(400, 1400),
  }) async {
    final kit = await signedInKit(
      tester,
      (o) => !o.path.startsWith(_path)
          ? null
          : o.method == 'GET'
              ? jsonResponse(200, adminFuelPricesJson(autoSync: autoSync))
              : write?.call() ??
                  jsonResponse(
                      200, adminFuelPricesJson(autoSync: autoSync, petrol: 60)),
      permissions: permissions,
    );
    await kit.pump(tester, const AdminFuelPricesScreen(), size: size);
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('yetki yoksa istek atılmaz', (tester) async {
    final kit = await open(tester, permissions: userPermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count('GET $_path'), 0);
  });

  testWidgets('mevcut değerler, son güncelleme ve güncelleyen', (tester) async {
    await open(tester);
    for (final text in ['55,125', '54', '28,5', '9,1']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Son güncelleme: 3 gün önce\nGüncelleyen: Ayşe'),
        findsOneWidget);
    expect(find.textContaining('Güncelleyen: Belirtilmedi'), findsNWidgets(3));
    expect(canSave(tester), isFalse);
    expect(find.text(_syncLabel), findsNothing);
    expect(
        find.text('Fiyatı değişen yakıtı kullananlara bildirim gönderilir.'),
        findsOneWidget);
  });

  testWidgets('0, 4 ondalık ve boş değer gönderilmez', (tester) async {
    final kit = await open(tester);
    for (final (value, message) in [
      ('0', "0'dan büyük, en fazla 1000 olan bir değer gir."),
      ('1000,5', "0'dan büyük, en fazla 1000 olan bir değer gir."),
      ('55,1234', 'En fazla 3 ondalık basamak gir.'),
      ('', 'Bu alan zorunlu.'),
    ]) {
      await tester.enterText(field('Benzin'), value);
      await tapVisible(tester, save);
      expect(find.text(message), findsOneWidget, reason: value);
    }
    expect(kit.server.count('PUT $_path'), 0);
  });

  testWidgets('yalnızca değişen ve teyit edilen fiyatlar gönderilir',
      (tester) async {
    final kit = await open(tester);
    await tester.enterText(field('Benzin'), '60,005');
    await tester.enterText(field('LPG'), '28,50'); // aynı değer
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byType(CheckboxListTile).at(1));
    await tapVisible(tester, save);
    expect(lastBody(kit, 'PUT $_path'), {
      'items': [
        {'fuelType': 'petrol', 'priceTl': 60.005},
        {'fuelType': 'diesel', 'priceTl': 54.0},
      ],
    });
    expect(find.text('Kaydedildi'), findsOneWidget);
    expect(find.text('60'), findsOneWidget); // sunucunun döndürdüğü değer
    expect(canSave(tester), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sunucunun bildirdiği alan işaretlenir', (tester) async {
    await open(tester,
        write: () => errorResponse(400, 'INVALID_REQUEST',
            fields: ['items[0].priceTl']));
    await tester.enterText(field('LPG'), '30');
    await tapVisible(tester, save);
    expect(
        find.descendant(
            of: field('LPG'),
            matching: find.text('Girdiğin bilgileri kontrol et.')),
        findsOneWidget);
    expect(find.text('30'), findsOneWidget);
  });

  testWidgets('otomatik kaynak: düğme, başarı ve FUEL_SYNC_UNAVAILABLE',
      (tester) async {
    ResponseBody? failure = errorResponse(503, 'FUEL_SYNC_UNAVAILABLE');
    final kit = await open(tester,
        autoSync: true,
        write: () =>
            failure ??
            jsonResponse(200, adminFuelPricesJson(autoSync: true, petrol: 61)));
    await tapVisible(tester, find.text(_syncLabel));
    expect(
        find.text('Otomatik fiyat kaynağına şu an ulaşılamıyor; '
            'fiyatları elle girebilirsin.'),
        findsOneWidget);
    failure = null;
    await tapVisible(tester, find.text(_syncLabel));
    expect(find.text('61'), findsOneWidget);
    expect(kit.server.count('POST $_path/sync'), 2);
  });

  testWidgets('kaydetmeden çıkışta onay istenir', (tester) async {
    await open(tester);
    await tester.enterText(field('Benzin'), '60');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('60'), findsOneWidget);
  });

  for (final size in const [Size(360, 640), Size(800, 360)]) {
    testWidgets('taşma yok: ${size.width.toInt()}, metin x2', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await open(tester, autoSync: true, size: size);
      expect(find.text(_syncLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
