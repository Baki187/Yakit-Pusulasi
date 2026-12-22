import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/widgets/date_field.dart';
import 'package:mobile_app/core/widgets/loading_list.dart';
import 'package:mobile_app/features/admin/models/audit_log.dart';
import 'package:mobile_app/features/admin/screens/audit_log_screen.dart';
import 'package:mobile_app/features/admin/utils/audit_text.dart';
import 'package:mobile_app/l10n/app_localizations.dart';
import 'package:mobile_app/l10n/app_localizations_en.dart';
import 'package:mobile_app/l10n/app_localizations_tr.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

const _list = 'GET $auditPath';

void main() {
  final tr = AppLocalizationsTr();
  final en = AppLocalizationsEn();

  AuditLog log(
    String type,
    String id, {
    String? name,
    Map<String, Object?>? details,
  }) =>
      AuditLog.fromJson(auditJson(1, 'X',
          targetType: type, targetId: id, targetName: name, details: details));

  group('metinler', () {
    test('her olay iki dilde ve farklı', () {
      expect(AuditLog.actions, hasLength(16));
      for (final l10n in <AppLocalizations>[tr, en]) {
        final labels = {
          for (final action in AuditLog.actions) auditActionLabel(l10n, action),
        };
        expect(labels, hasLength(16));
        expect(labels.intersection(AuditLog.actions.toSet()), isEmpty);
      }
    });

    test('her hedef türü iki dilde', () {
      for (final type in [
        'user',
        'brand',
        'model',
        'trim',
        'vehicle_suggestion',
        'fuel_price',
        'toll_point',
        'toll_road',
        'setting',
      ]) {
        for (final l10n in <AppLocalizations>[tr, en]) {
          expect(auditTargetText(l10n, log(type, '1', name: 'Ad')),
              allOf(endsWith(' • Ad'), isNot(startsWith(type))),
              reason: type);
        }
      }
    });

    test('değişiklik', () {
      String? change(AuditLog log, [AppLocalizations? l10n]) =>
          auditChangeText(l10n ?? tr, log);
      final price =
          log('fuel_price', 'lpg', details: {'from': '22.000', 'to': '23.500'});
      expect(change(price), 'LPG: 22,00 → 23,50');
      expect(change(price, en), 'LPG: 22.00 → 23.50');
      expect(change(log('user', '9', details: {'from': 'USER', 'to': 'ADMIN'})),
          'Kullanıcı → Yönetici');
      expect(
          change(log('setting', 'max_vehicles_per_user',
              details: {'from': '5', 'to': '1'})),
          'Araç sınırı: 5 → 1');
      expect(
          change(log('toll_road', '3',
              name: 'O-32', details: {'operation': 'delete', 'name': 'O-32'})),
          'Silindi');
      expect(change(log('user', '9')), isNull);
    });

    test('silinmiş hesap hedefi kimliğiyle yazılır', () {
      expect(auditTargetText(tr, log('user', '12')), 'Kullanıcı • #12');
    });

    test('tanınmayan kod olduğu gibi yazılır', () {
      expect(auditActionLabel(tr, 'NEW_EVENT'), 'NEW_EVENT');
      final unknown = log('planet', '3',
          details: {'operation': 'merge', 'from': null, 'to': null});
      expect(auditTargetText(tr, unknown), 'planet • #3');
      expect(auditChangeText(tr, unknown), 'merge');
      expect(
          auditChangeText(tr,
              log('fuel_price', 'hydrogen', details: {'from': '?', 'to': '1'})),
          'hydrogen: ? → 1,00');
      expect(auditChangeText(tr, log('user', '1', details: {'to': 'OWNER'})),
          '– → OWNER');
      expect(
          auditChangeText(
              tr, log('setting', 'yeni_ayar', details: {'from': '1', 'to': '2'})),
          'yeni_ayar: 1 → 2');
    });
  });

  Future<AuthTestKit> open(
    WidgetTester tester, {
    ResponseBody? Function(RequestOptions)? override,
    List<String> permissions = superAdminPermissions,
    String lang = 'tr',
  }) async {
    final kit =
        await adminKit(tester, override: override, permissions: permissions);
    await kit.pump(tester, const AuditLogScreen(),
        size: const Size(400, 1200), lang: lang);
    await tester.pumpAndSettle();
    return kit;
  }

  /// Tarih seçicide bu ayın veya [previousMonth] ise önceki ayın [day] günü.
  Future<void> pick(WidgetTester tester, String label, int day,
      {bool previousMonth = false}) async {
    await tester.tap(find.widgetWithText(DateField, label));
    await tester.pumpAndSettle();
    if (previousMonth) {
      await tester.tap(find.byTooltip('Önceki ay'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.descendant(
        of: find.byType(DatePickerDialog), matching: find.text('$day')));
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
  }

  testWidgets('dolu liste: olay, değişiklik, yapan, hedef ve saat',
      (tester) async {
    final kit = await open(tester);
    for (final text in [
      'Rol atandı',
      'Kullanıcı → Yönetici',
      'Hedef: Kullanıcı • Ayşe',
      'Giriş yapıldı',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Yapan: Mehmet'), findsNWidgets(2));
    expect(find.text('22 Ara 2026 14:05'), findsNWidgets(2));
    expect(lastQuery(kit, auditPath), {'page': 0, 'size': 20});
  });

  testWidgets('yapan yoksa ve kodlar tanınmıyorsa ekran çalışır',
      (tester) async {
    await open(tester,
        override: (o) => o.path == auditPath
            ? pageResponse([
                auditJson(1, 'NEW_EVENT',
                    actor: null, targetType: null, targetId: null),
              ])
            : null);
    expect(find.text('NEW_EVENT'), findsOneWidget);
    expect(find.text('Yapan: Sistem veya silinmiş hesap'), findsOneWidget);
    expect(find.textContaining('Hedef:'), findsNothing);
  });

  testWidgets('olay türü filtresi ve temizleme', (tester) async {
    final kit = await open(tester);
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kullanıcı engellendi').last);
    await tester.pumpAndSettle();
    expect(lastQuery(kit, auditPath),
        {'action': 'USER_BLOCKED', 'page': 0, 'size': 20});
    await tester.tap(find.text('Filtreleri temizle'));
    await tester.pumpAndSettle();
    expect(find.text('Filtreleri temizle'), findsNothing);
    expect(find.text('Kullanıcı engellendi'), findsNothing);
  });

  testWidgets('tarih aralığı; hatalı sırada istek atılmaz', (tester) async {
    final kit = await open(tester);
    final now = DateTime.now();
    String iso(DateTime date) => date.toIso8601String().substring(0, 10);
    final previous = DateTime(now.year, now.month - 1, 10);

    await pick(tester, 'Bitiş tarihi', 10, previousMonth: true);
    expect(lastQuery(kit, auditPath)['to'], iso(previous));
    final sent = kit.server.count(_list);

    await pick(tester, 'Başlangıç tarihi', 1);
    expect(find.text('Başlangıç tarihi bitişten sonra olamaz.'),
        findsOneWidget);
    expect(kit.server.count(_list), sent);

    await pick(tester, 'Bitiş tarihi', 1);
    // Bitiş seçici önceki aydan açılır: uyarı sürer, istek yine atılmaz.
    expect(kit.server.count(_list), sent);

    await pick(tester, 'Başlangıç tarihi', 1, previousMonth: true);
    expect(find.text('Başlangıç tarihi bitişten sonra olamaz.'), findsNothing);
    final first = iso(DateTime(now.year, now.month - 1, 1));
    expect(lastQuery(kit, auditPath),
        {'from': first, 'to': first, 'page': 0, 'size': 20});
  });

  testWidgets('sonraki sayfa', (tester) async {
    await open(tester,
        override: (o) => o.path != auditPath
            ? null
            : o.queryParameters['page'] == 0
                ? pageResponse([auditJson(2, 'LOGIN')], totalPages: 2)
                : pageResponse([auditJson(1, 'LOGOUT')],
                    page: 1, totalPages: 2));
    await tester.tap(find.text('Daha fazla yükle'));
    await tester.pumpAndSettle();
    expect(find.text('Giriş yapıldı'), findsOneWidget);
    expect(find.text('Çıkış yapıldı'), findsOneWidget);
    expect(find.text('Daha fazla yükle'), findsNothing);
  });

  testWidgets('boş ve hata durumu', (tester) async {
    var fail = true;
    await open(tester,
        override: (o) => o.path != auditPath
            ? null
            : fail
                ? networkError(o)
                : pageResponse([]));
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Kayıt yok'), findsOneWidget);
  });

  testWidgets('yükleniyor', (tester) async {
    final kit = await adminKit(tester);
    kit.server.handler = (_) => Future.delayed(
        const Duration(seconds: 1), () => pageResponse([auditJson(1, 'LOGIN')]));
    await kit.pump(tester, const AuditLogScreen(), size: const Size(400, 900));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingList), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Giriş yapıldı'), findsOneWidget);
  });

  testWidgets('AUDIT_VIEW yoksa istek atılmaz', (tester) async {
    final kit = await open(tester, permissions: adminRolePermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count(_list), 0);
  });

  testWidgets('İngilizce', (tester) async {
    await open(tester, lang: 'en');
    expect(find.text('Role assigned'), findsOneWidget);
    expect(find.text('User → Admin'), findsOneWidget);
    expect(find.text('Dec 22, 2026 14:05'), findsNWidgets(2));
  });
}
