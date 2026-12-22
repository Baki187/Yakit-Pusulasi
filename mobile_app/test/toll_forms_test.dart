import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mobile_app/features/toll/models/toll_point.dart';
import 'package:mobile_app/features/toll/models/toll_road.dart';
import 'package:mobile_app/features/toll/screens/toll_point_form_screen.dart';
import 'package:mobile_app/features/toll/screens/toll_road_form_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/toll_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  final save = find.widgetWithText(FilledButton, 'Kaydet');
  final deactivate = find.widgetWithText(OutlinedButton, 'Pasif yap');
  final section = find.text('Eşleme ayarları');
  const savedDate = '1 Temmuz 2026';

  setUpAll(() => initializeDateFormatting('tr'));

  String todayText() => DateFormat.yMMMMd('tr').format(DateTime.now());
  String todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<AuthTestKit> open(
    WidgetTester tester,
    Widget form, {
    ResponseBody? Function(RequestOptions)? override,
  }) async {
    final kit = await signedInKit(tester, tollServer(override: override),
        permissions: tollPermissions);
    await kit.pump(tester, const Scaffold(), size: const Size(400, 1600));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => form));
    await tester.pumpAndSettle();
    return kit;
  }

  Widget pointForm({bool active = true}) => TollPointFormScreen(
      point: TollPoint.fromJson(tollPointJson(2, active: active)));
  Widget roadForm() =>
      TollRoadFormScreen(road: TollRoad.fromJson(tollRoadJson(1)));

  Future<void> expectErrors(
    WidgetTester tester,
    String label,
    List<(String, String)> cases,
  ) async {
    for (final (value, message) in cases) {
      await tester.enterText(field(label), value);
      await tapVisible(tester, save);
      expect(
        find.descendant(of: field(label), matching: find.text(message)),
        findsOneWidget,
        reason: '$label: $value',
      );
    }
  }

  testWidgets('yeni geçiş: bölüm açık, virgüllü giriş, POST gövdesi',
      (tester) async {
    final kit = await open(tester, const TollPointFormScreen());
    expect(field('Enlem'), findsOneWidget);
    expect(find.text(todayText()), findsOneWidget);
    expect(deactivate, findsNothing);
    await tester.enterText(field('Ad'), '  Yeni Tünel ');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tünel').last);
    await tester.pumpAndSettle();
    await tester.enterText(field('Ücret'), '59,75');
    await tester.enterText(field('Enlem'), '-41,123456');
    await tester.enterText(field('Boylam'), '-179.123456');
    await tapVisible(tester, save);
    expect(lastBody(kit, 'POST $tollsPath/points'), {
      'name': 'Yeni Tünel',
      'type': 'tunnel',
      'latitude': -41.123456,
      'longitude': -179.123456,
      'detectionRadiusM': 300,
      'priceTl': 59.75,
      'tariffDate': todayIso(),
      'active': true,
    });
    expect(find.byType(TollPointFormScreen), findsNothing);
    expect(find.text('Kaydedildi'), findsOneWidget);
  });

  testWidgets('geçiş sınırları', (tester) async {
    final kit = await open(tester, const TollPointFormScreen());
    await tapVisible(tester, save);
    expect(find.text('Bu alan zorunlu.'), findsNWidgets(4));
    await expectErrors(tester, 'Ücret', [
      ('100000,01', '0 ile 100000 arasında bir değer gir.'),
      ('1,234', 'En fazla 2 ondalık basamak gir.'),
    ]);
    await expectErrors(tester, 'Enlem', [
      ('90,1', '-90 ile 90 arasında bir değer gir.'),
      ('1,1234567', 'En fazla 6 ondalık basamak gir.'),
    ]);
    await expectErrors(tester, 'Boylam', [
      ('-180,1', '-180 ile 180 arasında bir değer gir.'),
    ]);
    await expectErrors(tester, 'Tespit yarıçapı', [
      ('49', '50 ile 2000 arasında bir değer gir.'),
      ('2001', '50 ile 2000 arasında bir değer gir.'),
    ]);
    expect(kit.server.count('POST $tollsPath/points'), 0);

    for (final (label, value) in [
      ('Ad', 'A'),
      ('Ücret', '0'),
      ('Enlem', '90'),
      ('Boylam', '-180'),
      ('Tespit yarıçapı', '50'),
    ]) {
      await tester.enterText(field(label), value);
    }
    await tapVisible(tester, save);
    expect(kit.server.count('POST $tollsPath/points'), 1);
  });

  testWidgets('yeni otoyol: sınırlar, kod veya kalıp, ters sınır, POST',
      (tester) async {
    final kit = await open(tester, const TollRoadFormScreen());
    await tester.enterText(field('Ad'), 'Yeni Yol');
    await tester.enterText(field('Tam parkur ücreti'), '432');
    await expectErrors(tester, 'Uzunluk', [
      ('1,9', '2 ile 2000 arasında bir değer gir.'),
      ('2000,1', '2 ile 2000 arasında bir değer gir.'),
      ('10,25', 'En fazla 1 ondalık basamak gir.'),
    ]);
    await tester.enterText(field('Uzunluk'), '390,6');
    await expectErrors(tester, 'Yol kodu', [
      ('', 'Yol kodu veya ad kalıbı gir.'),
      (' , ', 'Yol kodu veya ad kalıbı gir.'),
    ]);
    await expectErrors(tester, 'Ad kalıbı', [('ab', 'En az 3 karakter yaz.')]);
    await tester.enterText(field('Ad kalıbı'), 'Anadolu');
    const maxLat = 'En yüksek enlem (isteğe bağlı)';
    const minLat = 'En düşük enlem (isteğe bağlı)';
    await tester.enterText(field(maxLat), '40,5');
    await expectErrors(tester, minLat, [
      ('40.5', 'Alt sınır üst sınırdan küçük olmalı.'),
      ('41', 'Alt sınır üst sınırdan küçük olmalı.'),
    ]);
    expect(kit.server.count('POST $tollsPath/roads'), 0);
    await tester.enterText(field(minLat), '40,25');
    await tapVisible(tester, save);
    expect(lastBody(kit, 'POST $tollsPath/roads'), {
      'name': 'Yeni Yol',
      'roadRef': ',',
      'namePattern': 'Anadolu',
      'fullPriceTl': 432.0,
      'lengthKm': 390.6,
      'minLat': 40.25,
      'maxLat': 40.5,
      'minLng': null,
      'maxLng': null,
      'tariffDate': todayIso(),
      'active': true,
    });
  });

  testWidgets('ücret değişince tarih bugün olur; eski ücrette geri döner',
      (tester) async {
    final kit = await open(tester, pointForm());
    expect(find.text(savedDate), findsOneWidget);
    await tester.enterText(field('Ücret'), '1.250');
    await tester.enterText(field('Ücret'), '1250');
    await tester.pumpAndSettle();
    expect(find.text(todayText()), findsOneWidget);
    await tester.enterText(field('Ücret'), '1170,00');
    await tester.pumpAndSettle();
    expect(find.text(savedDate), findsOneWidget);

    await tester.enterText(field('Ücret'), '1250');
    await tapVisible(tester, save);
    final body = lastBody(kit, 'PUT $tollsPath/points/2') as Map;
    expect(body['priceTl'], 1250);
    expect(body['tariffDate'], todayIso());
  });

  testWidgets('kullanıcının seçtiği tarih ücret değişince korunur',
      (tester) async {
    await open(tester, pointForm());
    await tester.tap(find.text(savedDate));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(find.text('15 Temmuz 2026'), findsOneWidget);
    await tester.enterText(field('Ücret'), '1250');
    await tester.pumpAndSettle();
    expect(find.text('15 Temmuz 2026'), findsOneWidget);
  });

  testWidgets('düzenlemede bölüm kapalı; elle kapatılan hatalı bölüm açılır',
      (tester) async {
    final kit = await open(tester, roadForm());
    expect(find.text('Otoyolu düzenle'), findsOneWidget);
    expect(find.text('Son güncelleme: 20 Ara 2026\nGüncelleyen: Belirtilmedi'),
        findsOneWidget);
    expect(field('Uzunluk'), findsNothing);
    await tapVisible(tester, section);
    expect(find.textContaining('Yalnızca ücret güncelliyorsan değiştirme.'),
        findsOneWidget);
    expect(find.text('56,9'), findsOneWidget);
    await tester.enterText(field('Uzunluk'), '1');
    await tapVisible(tester, section);
    expect(field('Uzunluk'), findsNothing);

    await tapVisible(tester, save);
    expect(field('Uzunluk'), findsOneWidget);
    expect(find.text('2 ile 2000 arasında bir değer gir.'), findsOneWidget);
    expect(kit.server.count('PUT $tollsPath/roads/1'), 0);
  });

  testWidgets('kapalı bölümdeki alanın sunucu hatası bölümü açar',
      (tester) async {
    await open(tester, roadForm(),
        override: (o) => o.method == 'PUT'
            ? errorResponse(400, 'INVALID_REQUEST', fields: ['minLat'])
            : null);
    await tapVisible(tester, save);
    expect(
      find.descendant(
        of: field('En düşük enlem (isteğe bağlı)'),
        matching: find.text('Girdiğin bilgileri kontrol et.'),
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('kapalı bölümün değerleri PUT gövdesinde aynen gider',
      (tester) async {
    final kit = await open(tester, roadForm());
    await tapVisible(tester, find.text('Aktif'));
    await tapVisible(tester, save);
    expect(lastBody(kit, 'PUT $tollsPath/roads/1'), {
      ...tollRoadJson(1, active: false)
        ..remove('id')
        ..remove('updatedAt')
        ..remove('updatedBy'),
    });
  });

  testWidgets('TOLL_NAME_EXISTS ad alanının altında; değişince silinir',
      (tester) async {
    const message = 'Bu adla bir tarife zaten var.';
    await open(tester, pointForm(),
        override: (o) => o.method == 'PUT'
            ? errorResponse(409, 'TOLL_NAME_EXISTS')
            : null);
    await tester.enterText(field('Ad'), 'Avrasya Tüneli');
    await tapVisible(tester, save);
    expect(find.descendant(of: field('Ad'), matching: find.text(message)),
        findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    await tester.enterText(field('Ad'), 'Başka');
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  testWidgets('diğer hatalar snackbar\'da, form açık kalır', (tester) async {
    await open(tester, pointForm(),
        override: (o) => o.method == 'PUT' ? networkError(o) : null);
    await tapVisible(tester, save);
    expect(find.widgetWithText(SnackBar, 'İnternet bağlantını kontrol et.'),
        findsOneWidget);
    expect(find.byType(TollPointFormScreen), findsOneWidget);
  });

  testWidgets('Pasif yap: onay metni, DELETE; pasif kayıtta düğme yok',
      (tester) async {
    final kit = await open(tester, pointForm());
    await tapVisible(tester, deactivate);
    expect(
        find.text('Osmangazi Köprüsü hesaplamalarda kullanılmaz. '
            'Kayıt listede kalır ve yeniden açılabilir.'),
        findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Pasif yap'));
    await tester.pumpAndSettle();
    expect(kit.server.count('DELETE $tollsPath/points/2'), 1);
    expect(find.byType(TollPointFormScreen), findsNothing);
    expect(find.text('Tarife pasif yapıldı'), findsOneWidget);

    await open(tester, pointForm(active: false));
    expect(deactivate, findsNothing);
  });

  testWidgets('değişiklik varken çıkış onayı; yoksa doğrudan çıkar',
      (tester) async {
    await open(tester, pointForm());
    await tapVisible(tester, find.text('Aktif'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Aktif'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TollPointFormScreen), findsNothing);
  });
}
