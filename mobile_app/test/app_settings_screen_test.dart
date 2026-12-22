import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/config/app_config_provider.dart';
import 'package:mobile_app/core/widgets/loading_list.dart';
import 'package:mobile_app/features/admin/screens/app_settings_screen.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _put = 'PUT $settingsPath';

void main() {
  Finder field(String label) => find.widgetWithText(TextFormField, label);
  final save = find.widgetWithText(FilledButton, 'Kaydet');
  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save).onPressed != null;

  /// Kaydedilen değerleri uygulayan sunucu.
  Future<AuthTestKit> open(
    WidgetTester tester, {
    ResponseBody Function()? write,
    List<String> permissions = superAdminPermissions,
  }) async {
    final values = {'max_vehicles_per_user': 5, 'max_route_stops': 8};
    final kit = await adminKit(tester, permissions: permissions, override: (o) {
      if (o.path == settingsPath && o.method == 'PUT') {
        final failure = write?.call();
        if (failure != null) return failure;
        for (final item in (o.data as Map)['settings'] as List) {
          values[(item as Map)['key'] as String] = item['value'] as int;
        }
      }
      final vehicles = values['max_vehicles_per_user']!;
      final stops = values['max_route_stops']!;
      return switch (o.path) {
        settingsPath =>
          jsonResponse(200, settingsJson(vehicles: vehicles, stops: stops)),
        appConfigPath => appConfigResponse(vehicles: vehicles, stops: stops),
        _ => null,
      };
    });
    await kit.pump(tester, const AppSettingsScreen(),
        size: const Size(400, 1600));
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('dört ayar: değer, aralık, güncelleyen ve tarih', (tester) async {
    await open(tester);
    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(find.text('İzin verilen aralık: 1–20 · Varsayılan: 5'),
        findsOneWidget);
    expect(find.text('Güncelleyen: Ayşe'), findsOneWidget);
    expect(find.text('Güncelleyen: Belirtilmedi'), findsNWidgets(3));
    expect(find.text('Son güncelleme: 20 Ara 2026'), findsNWidgets(4));
    expect(canSave(tester), isFalse);
  });

  testWidgets('aralık dışı ve boş değer gönderilmez', (tester) async {
    final kit = await open(tester);
    for (final (label, value, message) in [
      ('Araç sınırı', '0', '1 ile 20 arasında bir değer gir.'),
      ('Araç sınırı', '21', '1 ile 20 arasında bir değer gir.'),
      ('Araç sınırı', '', 'Bu alan zorunlu.'),
    ]) {
      await tester.enterText(field(label), value);
      await tapVisible(tester, save);
      expect(find.text(message), findsOneWidget, reason: value);
    }
    await tester.enterText(field('Araç sınırı'), '5');
    await tester.enterText(field('Durak sınırı'), '9');
    await tapVisible(tester, save);
    expect(find.text('1 ile 8 arasında bir değer gir.'), findsOneWidget);
    expect(kit.server.count(_put), 0);
  });

  testWidgets('yalnızca değişenler gönderilir; sınır hemen geçerli olur',
      (tester) async {
    final kit = await open(tester);
    AppLimits limits() => kit.container.read(appLimitsProvider);
    kit.container.listen(appLimitsProvider, (_, __) {});
    await tester.pumpAndSettle();
    expect(limits().maxVehiclesPerUser, 5);

    await tester.enterText(field('Araç sınırı'), '1');
    await tester.enterText(field('Durak sınırı'), '08'); // aynı değer
    await tester.pump();
    await tapVisible(tester, save);
    expect(lastBody(kit, _put), {
      'settings': [
        {'key': 'max_vehicles_per_user', 'value': 1},
      ],
    });
    expect(find.text('Kaydedildi'), findsOneWidget);
    expect(limits().maxVehiclesPerUser, 1);
    expect(canSave(tester), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sunucunun reddettiği alan işaretlenir, değer kalır',
      (tester) async {
    final kit = await open(tester,
        write: () => errorResponse(400, 'INVALID_REQUEST',
            fields: ['max_route_stops']));
    await tester.enterText(field('Durak sınırı'), '4');
    await tester.pump();
    await tapVisible(tester, save);
    expect(
        find.descendant(
            of: field('Durak sınırı'),
            matching: find.text('Girdiğin bilgileri kontrol et.')),
        findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(canSave(tester), isTrue);
    expect(kit.server.count('GET $appConfigPath'), 0);
  });

  testWidgets('kaydetmeden çıkışta onay istenir', (tester) async {
    await open(tester);
    await tester.enterText(field('Araç sınırı'), '3');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('yükleniyor, hata, boş ve dolu', (tester) async {
    final kit = await adminKit(tester);
    kit.server.handler = (o) => Future.delayed(
        const Duration(seconds: 1), () => errorResponse(500, 'INTERNAL_ERROR'));
    await kit.pump(tester, const AppSettingsScreen());
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingList), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);

    kit.server.handler = (_) => jsonResponse(200, []);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Burada henüz bir şey yok.'), findsOneWidget);
  });

  testWidgets('SETTINGS_EDIT yoksa istek atılmaz', (tester) async {
    final kit = await open(tester, permissions: adminRolePermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count('GET $settingsPath'), 0);
  });
}
