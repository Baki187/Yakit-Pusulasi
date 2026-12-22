import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/widgets/loading_list.dart';
import 'package:mobile_app/features/admin/screens/admin_user_detail_screen.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _path = '$usersPath/9';

void main() {
  /// Kullanıcıyı bellekte tutan sunucu; [failure] yazma isteklerini reddeder.
  Future<AuthTestKit> open(
    WidgetTester tester, {
    int id = 9,
    String role = 'USER',
    String status = 'active',
    String? lastLogin = '2026-12-21T09:30:00',
    List<String> permissions = superAdminPermissions,
    ResponseBody? failure,
  }) async {
    final kit =
        await adminKit(tester, permissions: permissions, override: (o) {
      if (!o.path.startsWith('$usersPath/')) return null;
      if (o.method == 'PUT') {
        if (failure != null) return failure;
        if (o.path.endsWith('/role')) role = (o.data as Map)['role'] as String;
        if (o.path.endsWith('/block')) status = 'blocked';
        if (o.path.endsWith('/unblock')) status = 'active';
      }
      return jsonResponse(200,
          adminUserJson(id, role: role, status: status, lastLogin: lastLogin));
    });
    await kit.pump(tester, AdminUserDetailScreen(userId: id),
        size: const Size(360, 900));
    await tester.pumpAndSettle();
    return kit;
  }

  final roles = find.byType(SegmentedButton<String>);
  final block = find.text('Engelle');

  testWidgets('bilgiler', (tester) async {
    await open(tester);
    for (final text in [
      'Ayşe Yılmaz',
      'hesap9@example.com',
      'Etkin',
      '5 Kas 2026',
      '21 Ara 2026',
      '2',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('hiç giriş yapmamış kullanıcı', (tester) async {
    await open(tester, lastLogin: null);
    expect(find.text('Henüz giriş yapmadı'), findsOneWidget);
  });

  testWidgets('engelleme onay ister, sonra detay yenilenir', (tester) async {
    final kit = await open(tester);
    await tapVisible(tester, block);
    expect(find.textContaining('açık oturumları kapanır'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(kit.server.count('PUT $_path/block'), 0);

    await tapVisible(tester, block);
    await tester.tap(find.widgetWithText(FilledButton, 'Engelle'));
    await tester.pumpAndSettle();
    expect(kit.server.count('PUT $_path/block'), 1);
    expect(kit.server.count('GET $_path'), 2);
    expect(find.text('Kullanıcı engellendi'), findsOneWidget);
    expect(find.text('Engelli'), findsOneWidget);

    await tapVisible(tester, find.text('Engeli kaldır'));
    expect(kit.server.count('PUT $_path/unblock'), 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Engeli kaldır'));
    await tester.pumpAndSettle();
    expect(kit.server.count('PUT $_path/unblock'), 1);
    expect(find.text('Etkin'), findsOneWidget);
  });

  testWidgets('rol değişikliği onay ister', (tester) async {
    final kit = await open(tester);
    Set<String> selected() =>
        tester.widget<SegmentedButton<String>>(roles).selected;
    await tapVisible(tester, find.text('Yönetici'));
    expect(kit.server.count('PUT $_path/role'), 0);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(selected(), {'USER'});

    await tapVisible(tester, find.text('Yönetici'));
    await tester.tap(find.widgetWithText(FilledButton, 'Rolü değiştir'));
    await tester.pumpAndSettle();
    expect(lastBody(kit, 'PUT $_path/role'), {'role': 'ADMIN'});
    expect(selected(), {'ADMIN'});
    expect(find.text('Rol değiştirildi'), findsOneWidget);
  });

  testWidgets('ADMIN: USER hedefte engelleme var, rol seçimi yok',
      (tester) async {
    await open(tester, permissions: adminRolePermissions);
    expect(block, findsOneWidget);
    expect(roles, findsNothing);
  });

  testWidgets('ROLE_ASSIGN yetkisi ADMIN hedefi yönetebilir', (tester) async {
    await open(tester, role: 'ADMIN');
    expect(block, findsOneWidget);
    expect(roles, findsOneWidget);
  });

  for (final (name, id, role, permissions, message) in [
    (
      'kendi hesabı',
      7,
      'SUPER_ADMIN',
      superAdminPermissions,
      'Kendi hesabını buradan yönetemezsin.',
    ),
    (
      'SUPER_ADMIN hedef',
      9,
      'SUPER_ADMIN',
      superAdminPermissions,
      'Sistem sahibi hesabı yönetilemez.',
    ),
    (
      'ADMIN\'in gördüğü ADMIN',
      9,
      'ADMIN',
      adminRolePermissions,
      'Yönetici hesaplarını yalnızca sistem sahibi yönetebilir.',
    ),
  ]) {
    testWidgets('izinsiz hedef: $name', (tester) async {
      await open(tester, id: id, role: role, permissions: permissions);
      expect(find.text(message), findsOneWidget);
      expect(block, findsNothing);
      expect(roles, findsNothing);
    });
  }

  testWidgets('yalnızca USER_VIEW: düğme ve açıklama yok', (tester) async {
    await open(tester, permissions: ['USER_VIEW']);
    expect(block, findsNothing);
    expect(roles, findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  for (final (status, code, message) in [
    (
      409,
      'LAST_SUPER_ADMIN',
      'Son yönetici hesabı üzerinde bu işlem yapılamaz.',
    ),
    (403, 'FORBIDDEN', 'Bu işlem için yetkin yok.'),
  ]) {
    testWidgets('$code kendi mesajıyla gösterilir', (tester) async {
      await open(tester, failure: errorResponse(status, code));
      await tapVisible(tester, block);
      await tester.tap(find.widgetWithText(FilledButton, 'Engelle'));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      expect(find.text('Etkin'), findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(find.ancestor(
              of: block, matching: find.bySubtype<ButtonStyleButton>()))
          .onPressed, isNotNull);
    });
  }

  testWidgets('yükleniyor, bulunamadı ve Tekrar dene', (tester) async {
    final kit = await adminKit(tester);
    kit.server.handler = (_) => Future.delayed(const Duration(seconds: 1),
        () => errorResponse(404, 'RESOURCE_NOT_FOUND'));
    await kit.pump(tester, const AdminUserDetailScreen(userId: 9));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingList), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Aradığın kayıt bulunamadı.'), findsOneWidget);
    kit.server.handler = (_) => jsonResponse(200, adminUserJson(9));
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Ayşe Yılmaz'), findsOneWidget);
  });
}
