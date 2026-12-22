import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/app.dart';
import 'package:mobile_app/features/auth/screens/login_screen.dart';
import 'package:mobile_app/features/calculation/providers/trip_form_provider.dart';
import 'package:mobile_app/features/calculation/screens/calculate_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _resolve = 'POST /api/geocode/resolve-shared-link';
const _shared = 'Kızılay https://maps.app.goo.gl/abc123';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<AuthTestKit> _open(
    WidgetTester tester, FakeSharedTextSource source) async {
  AuthTestKit.setSize(tester, const Size(360, 640));
  final kit = AuthTestKit(
    prefs: {'app_locale': 'tr'},
    device: fakeDevice(sharedTexts: source),
    handler: (o) => o.path == '/api/geocode/resolve-shared-link'
        ? jsonResponse(200, geocodeJson('Kızılay'))
        : happyServer(o),
  );
  await tester.pumpWidget(UncontrolledProviderScope(
    container: kit.container,
    child: const App(),
  ));
  await _settle(tester);
  return kit;
}

void main() {
  testWidgets('paylaşımla açılış: giriş bekler, sonra varış noktası olur',
      (tester) async {
    final kit = await _open(tester, FakeSharedTextSource(initial: _shared));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(kit.server.count(_resolve), 0);

    await kit.auth.continueAsGuest();
    await _settle(tester);
    expect(lastBody(kit, _resolve),
        {'url': 'https://maps.app.goo.gl/abc123'});
    expect(kit.container.read(tripFormProvider).destination!.label, 'Kızılay');
    expect(find.text('Kızılay'), findsOneWidget);
  });

  testWidgets('açıkken paylaşım Hesapla sekmesine geçirir', (tester) async {
    final source = FakeSharedTextSource();
    final kit = await _open(tester, source);
    await kit.auth.continueAsGuest();
    await _settle(tester);
    await tester.tap(find.text('Fiyatlar'));
    await _settle(tester);
    expect(find.byType(CalculateScreen), findsNothing);
    source.controller.add(_shared);
    await _settle(tester);
    expect(find.byType(CalculateScreen), findsOneWidget);
    expect(find.text('Kızılay'), findsOneWidget);
  });

  testWidgets('çözülemezse uyarı; bağlantısız metin istek göndermez',
      (tester) async {
    final source = FakeSharedTextSource();
    final kit = await _open(tester, source);
    await kit.auth.continueAsGuest();
    await _settle(tester);
    kit.server.handler = (_) => errorResponse(404, 'RESOURCE_NOT_FOUND');
    source.controller.add(_shared);
    await _settle(tester);
    expect(find.text('Konum okunamadı'), findsOneWidget);
    expect(kit.container.read(tripFormProvider).destination, isNull);
    source.controller.add('yalnızca metin');
    await _settle(tester);
    expect(kit.server.count(_resolve), 1);
  });
}
