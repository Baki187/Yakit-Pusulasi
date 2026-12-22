import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/screens/admin_suggestions_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _list = 'GET /api/admin/suggestions';
const _reject = 'PUT /api/admin/suggestions/1/reject';
const _approve = 'PUT /api/admin/suggestions/1/approve';
const _reviewed = 'Bu öneri zaten incelenmiş.';

Future<AuthTestKit> _open(
  WidgetTester tester, {
  ResponseBody Function(RequestOptions)? list,
  ResponseBody Function()? review,
  List<String> permissions = adminPermissions,
}) async {
  final kit = await signedInKit(
    tester,
    (o) => o.path == '/api/admin/suggestions'
        ? (list?.call(o) ?? suggestionPage([suggestionJson(1)]))
        : o.path.startsWith('/api/admin/suggestions/')
            ? (review?.call() ??
                jsonResponse(200, suggestionJson(1, status: 'rejected')))
            : null,
    permissions: permissions,
  );
  await kit.pump(tester, const AdminSuggestionsScreen());
  await tester.pumpAndSettle();
  return kit;
}

Future<void> _openReject(WidgetTester tester) async {
  await tapVisible(tester, find.text('Dacia Duster (2021)'));
  await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Reddet'));
}

Finder _rejectButton() => find.widgetWithText(FilledButton, 'Reddet');
Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('yetki yoksa hata görünümü, istek yok', (tester) async {
    final kit = await _open(tester, permissions: userPermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count(_list), 0);
  });

  testWidgets('varsayılan filtre bekleyen; silinmiş hesap ve boş durum',
      (tester) async {
    final kit = await _open(
      tester,
      list: (o) => o.queryParameters['status'] == 'all'
          ? suggestionPage([suggestionJson(1, submitter: null)])
          : suggestionPage([]),
    );
    expect(kit.server.requests.last.queryParameters,
        {'status': 'pending', 'page': 0, 'size': 20});
    expect(find.text('Bekleyen öneri yok'), findsOneWidget);
    await tapVisible(tester, find.text('Tümü'));
    expect(find.text('Silinmiş hesap • 19 Ara 2026'), findsOneWidget);
  });

  testWidgets('Daha fazla yükle: hata listeyi bozmaz, tekrar eden öğe eklenmez',
      (tester) async {
    var fail = true;
    final kit = await _open(tester, list: (o) {
      if (o.queryParameters['page'] == 0) {
        return suggestionPage([suggestionJson(1)], totalPages: 2);
      }
      return fail
          ? errorResponse(500, 'INTERNAL_ERROR')
          : suggestionPage(
              [suggestionJson(1), suggestionJson(2, model: 'Sandero')],
              page: 1, totalPages: 2);
    });
    await tapVisible(tester, find.text('Daha fazla yükle'));
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
    expect(find.text('Dacia Duster (2021)'), findsOneWidget);

    fail = false;
    await tapVisible(tester, find.text('Daha fazla yükle'));
    expect(find.text('Dacia Duster (2021)'), findsOneWidget);
    expect(find.text('Dacia Sandero (2021)'), findsOneWidget);
    expect(find.text('Daha fazla yükle'), findsNothing);
    expect(kit.server.requests.last.queryParameters['page'], 1);
  });

  testWidgets('notsuz ret gönderilemez; notla gönderilir', (tester) async {
    final kit = await _open(tester);
    await _openReject(tester);
    await tester.tap(_rejectButton());
    await tester.pumpAndSettle();
    expect(find.text('Bu alan zorunlu.'), findsOneWidget);
    expect(kit.server.count(_reject), 0);

    await tester.enterText(_field('Yönetici notu'), ' Zaten var ');
    await tester.tap(_rejectButton());
    await tester.pumpAndSettle();
    expect(lastBody(kit, _reject), {'adminNote': 'Zaten var'});
    expect(find.text('Öneri reddedildi'), findsOneWidget);
    expect(find.text('Öneri detayı'), findsNothing);
    expect(kit.server.count(_list), 2);
  });

  testWidgets('SUGGESTION_ALREADY_REVIEWED: snackbar ve liste yenilenir',
      (tester) async {
    final kit = await _open(tester,
        review: () => errorResponse(409, 'SUGGESTION_ALREADY_REVIEWED'));
    await _openReject(tester);
    await tester.enterText(_field('Yönetici notu'), 'Not');
    await tester.tap(_rejectButton());
    await tester.pumpAndSettle();
    expect(find.text(_reviewed), findsOneWidget);
    expect(find.text('Öneri detayı'), findsNothing);
    expect(kit.server.count(_list), 2);
  });

  testWidgets('onay formu öneriden dolar ve düzenlenmiş veriyi gönderir',
      (tester) async {
    final kit = await _open(tester);
    await tapVisible(tester, find.text('Dacia Duster (2021)'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Onayla'));
    expect(find.text('Dacia'), findsOneWidget);
    expect(find.text('7,5'), findsOneWidget);
    await tester.enterText(_field('Donanım adı'), 'Comfort');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Onayla'));
    expect(lastBody(kit, _approve), {
      'brandName': 'Dacia',
      'brandCountry': null,
      'modelName': 'Duster',
      'trim': {
        'trimName': 'Comfort',
        'year': 2021,
        'engineDisplacementCc': null,
        'enginePowerHp': null,
        'engineFuelType': 'petrol',
        'consumptionCityL100km': 7.5,
        'consumptionHighwayL100km': 5.5,
        'consumptionElectricKwh100km': null,
        'electricRangeKm': null,
        'co2GKm': null,
      },
      'adminNote': null,
    });
    expect(find.text('Öneri detayı'), findsNothing);
  });

  testWidgets('yakıt türü değişince zorunlu alanlar değişir', (tester) async {
    final kit = await _open(tester);
    await tapVisible(tester, find.text('Dacia Duster (2021)'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Onayla'));
    expect(_field('Elektrikli menzil'), findsNothing);
    await tapVisible(tester, find.text('Benzin'));
    await tester.tap(find.text('Şarjlı hibrit').last);
    await tester.pumpAndSettle();
    expect(_field('Elektrik tüketimi'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Onayla'));
    expect(find.text('Bu alan zorunlu.'), findsNWidgets(2));
    expect(kit.server.count(_approve), 0);
  });
}
