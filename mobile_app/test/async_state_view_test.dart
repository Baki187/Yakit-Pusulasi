// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/api_exception.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/core/widgets/async_state_view.dart';
import 'package:mobile_app/core/widgets/empty_view.dart';
import 'package:mobile_app/core/widgets/error_view.dart';
import 'package:mobile_app/core/widgets/loading_list.dart';
import 'package:mobile_app/core/widgets/status_banner.dart';
import 'package:mobile_app/l10n/app_localizations.dart';

const _error = ApiException(code: 'NETWORK_ERROR');

Future<void> _pump(
  WidgetTester tester,
  Size size,
  AsyncValue<List<String>> value, {
  VoidCallback? onRetry,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    locale: const Locale('tr'),
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: AsyncStateView<List<String>>(
        value: value,
        isEmpty: (list) => list.isEmpty,
        onRetry: onRetry,
        data: (list) => ListView(children: [for (final s in list) Text(s)]),
      ),
    ),
  ));
}

void main() {
  for (final size in const [Size(360, 640), Size(800, 360)]) {
    group('${size.width.toInt()}x${size.height.toInt()}', () {
      testWidgets('yükleniyor göstergesi 300 ms sonra çıkar', (tester) async {
        await _pump(tester, size, const AsyncLoading());
        expect(find.byType(LoadingList), findsNothing);

        await tester.pump(const Duration(milliseconds: 299));
        expect(find.byType(LoadingList), findsNothing);

        await tester.pump(const Duration(milliseconds: 1));
        expect(find.byType(LoadingList), findsOneWidget);
      });

      testWidgets('hata görünümü ve Tekrar dene', (tester) async {
        var retries = 0;
        await _pump(
          tester,
          size,
          const AsyncError(_error, StackTrace.empty),
          onRetry: () => retries++,
        );

        expect(find.byType(ErrorView), findsOneWidget);
        expect(find.text('İnternet bağlantını kontrol et.'), findsOneWidget);
        await tester.tap(find.text('Tekrar dene'));
        expect(retries, 1);
      });

      testWidgets('boş liste EmptyView gösterir', (tester) async {
        await _pump(tester, size, const AsyncData([]));
        expect(find.byType(EmptyView), findsOneWidget);
        expect(find.byType(ErrorView), findsNothing);
      });

      testWidgets('dolu liste veriyi gösterir', (tester) async {
        await _pump(tester, size, const AsyncData(['Fiat Egea']));
        expect(find.text('Fiat Egea'), findsOneWidget);
        expect(find.byType(StatusBanner), findsNothing);
      });

      testWidgets('yenileme hatasında önceki veri ve şerit görünür',
          (tester) async {
        final value = const AsyncError<List<String>>(_error, StackTrace.empty)
            // ignore: invalid_use_of_internal_member
            .copyWithPrevious(const AsyncData(['Fiat Egea']));
        await _pump(tester, size, value);

        expect(find.text('Fiat Egea'), findsOneWidget);
        expect(find.byType(StatusBanner), findsOneWidget);
        expect(find.byType(ErrorView), findsNothing);
      });
    });
  }
}
