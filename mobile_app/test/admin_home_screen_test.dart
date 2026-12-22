import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/widgets/loading_list.dart';
import 'package:mobile_app/features/admin/screens/admin_home_screen.dart';
import 'package:mobile_app/features/admin/widgets/daily_calculations_chart.dart';
import 'package:mobile_app/features/vehicle/screens/admin_suggestions_screen.dart';
import 'helpers/admin_test_kit.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

const _stats = 'GET $statsPath';

void main() {
  Future<AuthTestKit> open(
    WidgetTester tester, {
    ResponseBody? Function(RequestOptions)? override,
    List<String> permissions = superAdminPermissions,
    Size size = const Size(360, 1800),
    String lang = 'tr',
  }) async {
    final kit =
        await adminKit(tester, override: override, permissions: permissions);
    await kit.pump(tester, const AdminHomeScreen(), size: size, lang: lang);
    await tester.pumpAndSettle();
    return kit;
  }

  Finder bar(int day) => find.byKey(ValueKey(DateTime(2026, 12, day)));

  testWidgets('sayılar, araçlar ve 30 günlük dönem', (tester) async {
    final kit = await open(tester);
    for (final text in [
      '1.250',
      'Son 7 günde 12 yeni',
      '87',
      '4',
      '3',
      'Son 30 günde 435 hesaplama',
      'Fiat Egea',
      '41',
      'Ford Focus',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(lastQuery(kit, statsPath), {'days': 30});
    expect(kit.server.count(_stats), 1);
  });

  testWidgets('7 gün seçilince yeni dönem istenir ve grafik değişir',
      (tester) async {
    final kit = await open(tester);
    expect(bar(1), findsOneWidget);
    await tester.tap(find.text('7 gün'));
    await tester.pumpAndSettle();
    expect(lastQuery(kit, statsPath), {'days': 7});
    expect(find.text('Son 7 günde 21 hesaplama'), findsOneWidget);
    expect(bar(1), findsNothing);
    expect(bar(16), findsOneWidget);
  });

  testWidgets('çubuğa dokununca gün ve sayı; tarih etiketleri', (tester) async {
    await open(tester);
    final chart = find.byType(DailyCalculationsChart);
    for (final label in ['23 Kas', '8 Ara', '22 Ara']) {
      expect(find.descendant(of: chart, matching: find.text(label)),
          findsOneWidget,
          reason: label);
    }
    await tester.tap(bar(20));
    await tester.pump();
    expect(find.text('20 Aralık: 27 hesaplama'), findsOneWidget);
    // Sayısı 0 olan günün sütununa da dokunulabilir.
    await tester.tap(find.byKey(ValueKey(DateTime(2026, 11, 23))));
    await tester.pump();
    expect(find.text('23 Kasım: 0 hesaplama'), findsOneWidget);
  });

  testWidgets('çubuklar en yüksek değere göre ölçeklenir, 360 dp\'ye sığar',
      (tester) async {
    await open(tester);
    double height(int day) => tester
        .getSize(find.descendant(
            of: bar(day), matching: find.byType(DecoratedBox)))
        .height;
    expect(height(22) / height(1), closeTo(29 / 8, 0.1));
    expect(tester.getRect(bar(22)).right, lessThan(360 - 31));
  });

  testWidgets('değerler ekran okuyucuya metin olarak verilir', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    expect(find.bySemanticsLabel('20 Aralık: 27 hesaplama'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('tüm değerler 0 ve araç yok: Henüz veri yok', (tester) async {
    await open(tester,
        override: (o) => o.path == statsPath
            ? jsonResponse(200, statsJson(counts: (_) => 0, vehicles: []))
            : null);
    expect(find.text('Henüz veri yok'), findsNWidgets(2));
    expect(bar(22), findsNothing);
  });

  testWidgets('STATS_VIEW yoksa istek atılmaz, kısayollar durur',
      (tester) async {
    final kit = await open(tester, permissions: ['USER_VIEW']);
    expect(kit.server.count(_stats), 0);
    expect(find.text('Toplam kullanıcı'), findsNothing);
    expect(find.text('Kullanıcılar'), findsOneWidget);
  });

  testWidgets('yönetim yetkisi yoksa ekran açılmaz', (tester) async {
    final kit = await open(tester, permissions: userPermissions);
    expect(find.text('Bu işlem için yetkin yok.'), findsOneWidget);
    expect(kit.server.count(_stats), 0);
  });

  testWidgets('hata: kısayollar kullanılır, Tekrar dene ile yüklenir',
      (tester) async {
    var fail = true;
    await open(tester,
        override: (o) =>
            fail && o.path == statsPath ? networkError(o) : null);
    expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
    expect(find.text('Denetim kaydı'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('İnternet bağlantını kontrol et.'), findsNothing);
    expect(find.text('1.250'), findsOneWidget);
  });

  testWidgets('dönem yüklenemezse eski sayılar ve kendi dönemi görünür',
      (tester) async {
    await open(tester,
        override: (o) => o.queryParameters['days'] == 7
            ? errorResponse(500, 'INTERNAL_ERROR')
            : null);
    await tester.tap(find.text('7 gün'));
    await tester.pumpAndSettle();
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
    expect(find.text('Son 30 günde 435 hesaplama'), findsOneWidget);
  });

  testWidgets('yükleniyor: iskelet ve kullanılabilir kısayollar',
      (tester) async {
    final kit = await adminKit(tester);
    final pending = Completer<ResponseBody>();
    final server = kit.server.handler;
    kit.server.handler =
        (o) => o.path == statsPath ? pending.future : server(o);
    await kit.pump(tester, const AdminHomeScreen(),
        size: const Size(360, 1200));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingList), findsOneWidget);
    expect(find.text('Kullanıcılar'), findsOneWidget);
    pending.complete(jsonResponse(200, statsJson()));
    await tester.pumpAndSettle();
    expect(find.text('1.250'), findsOneWidget);
  });

  testWidgets('bekleyen öneri kartı S25\'i açar, dönüşte sayılar yenilenir',
      (tester) async {
    final kit = await open(tester);
    await tester.tap(find.text('Bekleyen öneri'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminSuggestionsScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(kit.server.count(_stats), 2);
  });

  testWidgets('aşağı çekince yenilenir', (tester) async {
    final kit = await open(tester, size: const Size(360, 640));
    await tester.fling(
        find.text('Toplam kullanıcı'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(kit.server.count(_stats), 2);
  });

  testWidgets('İngilizce', (tester) async {
    await open(tester, lang: 'en');
    expect(find.text('Admin panel'), findsOneWidget);
    expect(find.text('1,250'), findsOneWidget);
    expect(find.text('435 calculations in the last 30 days'), findsOneWidget);
  });
}
