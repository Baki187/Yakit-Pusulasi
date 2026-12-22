import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/widgets/loading_list.dart';
import 'package:mobile_app/features/admin/screens/admin_user_detail_screen.dart';
import 'package:mobile_app/features/admin/screens/admin_users_screen.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _list = 'GET $usersPath';

void main() {
  Future<AuthTestKit> open(
    WidgetTester tester, {
    ResponseBody? Function(RequestOptions)? override,
    List<String> permissions = superAdminPermissions,
    Size size = const Size(360, 900),
  }) async {
    final kit =
        await adminKit(tester, override: override, permissions: permissions);
    await kit.pump(tester, const AdminUsersScreen(), size: size);
    await tester.pumpAndSettle();
    return kit;
  }

  testWidgets('dolu liste: ad, e-posta, rol ve durum', (tester) async {
    final kit = await open(tester);
    final tile = find.widgetWithText(ListTile, 'Can Demir');
    for (final text in ['hesap10@example.com', 'Kullanıcı', 'Engelli']) {
      expect(find.descendant(of: tile, matching: find.text(text)),
          findsOneWidget,
          reason: text);
    }
    expect(lastQuery(kit, usersPath), {'page': 0, 'size': 20});
  });

  testWidgets('yetki yoksa istek atılmaz', (tester) async {
    final kit = await open(tester, permissions: userPermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count(_list), 0);
  });

  testWidgets('arama 400 ms bekler, temizle hemen uygular', (tester) async {
    final kit = await open(tester);
    await tester.enterText(find.byType(TextField), 'ay');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(TextField), ' ayşe ');
    await tester.pump(const Duration(milliseconds: 399));
    expect(kit.server.count(_list), 1);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(kit.server.count(_list), 2);
    expect(lastQuery(kit, usersPath)['q'], 'ayşe');

    await tester.tap(find.byTooltip('Temizle'));
    await tester.pumpAndSettle();
    expect(lastQuery(kit, usersPath).containsKey('q'), isFalse);
  });

  testWidgets('durum filtresi aramayla birlikte gönderilir', (tester) async {
    final kit = await open(tester);
    await tester.enterText(find.byType(TextField), 'can');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Engelli'));
    await tester.pumpAndSettle();
    expect(lastQuery(kit, usersPath),
        {'q': 'can', 'status': 'blocked', 'page': 0, 'size': 20});
    await tester.tap(find.widgetWithText(ChoiceChip, 'Etkin'));
    await tester.pumpAndSettle();
    expect(lastQuery(kit, usersPath)['status'], 'active');
  });

  testWidgets('sonraki sayfa eklenir, yinelenen kullanıcı atlanır',
      (tester) async {
    var fail = true;
    final kit = await open(tester, override: (o) {
      if (o.path != usersPath) return null;
      if (o.queryParameters['page'] == 0) {
        return pageResponse([adminUserJson(1, name: 'Bir')], totalPages: 2);
      }
      if (fail) return errorResponse(500, 'INTERNAL_ERROR');
      return pageResponse(
          [adminUserJson(1, name: 'Bir'), adminUserJson(2, name: 'İki')],
          page: 1, totalPages: 2);
    });
    await tapVisible(tester, find.text('Daha fazla yükle'));
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
    expect(find.text('Bir'), findsOneWidget);
    fail = false;
    await tapVisible(tester, find.text('Daha fazla yükle'));
    expect(find.text('Bir'), findsOneWidget);
    expect(find.text('İki'), findsOneWidget);
    expect(find.text('Daha fazla yükle'), findsNothing);
    expect(kit.server.count(_list), 3);
  });

  testWidgets('boş ve hata durumu', (tester) async {
    var fail = true;
    await open(tester,
        override: (o) => o.path != usersPath
            ? null
            : fail
                ? networkError(o)
                : pageResponse([]));
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Kullanıcı bulunamadı'), findsOneWidget);
  });

  testWidgets('yükleniyor', (tester) async {
    final kit = await adminKit(tester);
    kit.server.handler = (_) => Future.delayed(
        const Duration(seconds: 1), () => pageResponse([adminUserJson(9)]));
    await kit.pump(tester, const AdminUsersScreen());
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingList), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);
  });

  testWidgets('engelleme sonrası liste de yenilenir', (tester) async {
    var status = 'active';
    final kit = await open(tester, override: (o) {
      if (o.path == '$usersPath/9/block') status = 'blocked';
      if (o.path == usersPath) {
        return pageResponse([adminUserJson(9, status: status)]);
      }
      return o.path.startsWith('$usersPath/9')
          ? jsonResponse(200, adminUserJson(9, status: status))
          : null;
    });
    await tester.tap(find.text('Ayşe Yılmaz'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminUserDetailScreen), findsOneWidget);
    await tapVisible(tester, find.text('Engelle'));
    await tester.tap(find.widgetWithText(FilledButton, 'Engelle'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(kit.server.count(_list), 2);
    expect(
        find.descendant(
            of: find.byType(ListTile), matching: find.text('Engelli')),
        findsOneWidget);
  });

  testWidgets('yatay ekranda klavye açıkken taşma yok', (tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await open(tester, size: const Size(800, 360));
    expect(tester.takeException(), isNull);
  });
}
