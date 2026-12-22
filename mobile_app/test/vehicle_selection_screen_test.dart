import 'dart:async';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/auth/widgets/login_required_sheet.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_edit_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_selection_screen.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _search = 'GET /api/vehicles/search';

ResponseBody? _catalog(RequestOptions o) => switch (o.path) {
      '/api/vehicles/brands' => jsonResponse(200, [
          {'id': 1, 'name': 'Fiat', 'country': 'İtalya'},
          {'id': 2, 'name': 'Boş'},
        ]),
      '/api/vehicles/brands/1/models' => jsonResponse(200, [
          {'id': 2, 'name': 'Egea', 'startYear': 2015},
        ]),
      '/api/vehicles/models/2/trims' => jsonResponse(200, [
          trimJson(id: 3, name: 'Urban'),
          trimJson(id: 4, name: 'Multijet', fuel: 'diesel'),
        ]),
      '/api/vehicles/search' => jsonResponse(200, [
          {
            'trimId': 3,
            'brandName': 'Fiat',
            'modelName': 'Egea',
            'trimName': o.queryParameters['q'],
            'year': 2022,
            'engineFuelType': 'petrol',
          },
        ]),
      _ => null,
    };

Future<AuthTestKit> _guest(WidgetTester tester) async {
  final kit = AuthTestKit(handler: (o) => _catalog(o) ?? happyServer(o));
  await kit.auth.continueAsGuest();
  await kit.pump(tester, const VehicleSelectionScreen());
  await tester.pumpAndSettle();
  return kit;
}

/// Seçim ekranını alttaki bir ekranın üstünde açar.
Future<void> _openOverHome(WidgetTester tester, AuthTestKit kit) async {
  await kit.pump(
    tester,
    Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
                builder: (_) => const VehicleSelectionScreen()),
          ),
          child: const Text('aç'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('aç'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('marka → model → donanım → yakıt; geri bir adım döner',
      (tester) async {
    final kit = await _guest(tester);
    expect(find.text('Araç seç'), findsOneWidget);
    await tapVisible(tester, find.text('Fiat'));
    expect(find.text('2015–günümüz'), findsOneWidget);
    await tapVisible(tester, find.text('Egea'));
    expect(find.text('Fiat › Egea'), findsOneWidget);
    expect(find.text('Şehir içi 8 · Otoyol 5 L/100 km'), findsNWidgets(2));
    expect(find.text('Motorin'), findsOneWidget);

    await tapVisible(tester, find.textContaining('Urban'));
    expect(find.text('Benzin'), findsOneWidget);
    expect(find.text('LPG'), findsOneWidget);

    for (final text in ['Multijet', '2015–günümüz', 'İtalya']) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining(text), findsOneWidget);
    }
    // Geri dönülen adımlar yeniden istenmez.
    expect(kit.server.count('GET /api/vehicles/brands'), 1);
    expect(kit.server.count('GET /api/vehicles/brands/1/models'), 1);
    expect(kit.server.count('GET /api/vehicles/models/2/trims'), 1);
  });

  testWidgets('modeli olmayan markada boş durum', (tester) async {
    await _guest(tester);
    await tapVisible(tester, find.text('Boş'));
    expect(find.text('Bu markada model yok'), findsOneWidget);
  });

  testWidgets('arama: 1 karakterde istek yok, 2 karakterde 400 ms sonra sonuç',
      (tester) async {
    final kit = await _guest(tester);
    await tester.enterText(find.byType(TextField), 'e');
    await tester.pump(const Duration(seconds: 1));
    expect(kit.server.count(_search), 0);
    expect(find.text('Fiat'), findsOneWidget);
    expect(find.text('Aramak için en az 2 karakter yaz.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'eg');
    await tester.pump(const Duration(milliseconds: 390));
    expect(kit.server.count(_search), 0);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(kit.server.count(_search), 1);
    expect(find.text('Fiat Egea'), findsOneWidget);

    await tapVisible(tester, find.text('Fiat Egea'));
    expect(find.text('Hangi yakıtı kullanıyorsun?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Fiat Egea'), findsOneWidget);
  });

  testWidgets('geç gelen eski arama yanıtı yenisini ezmez', (tester) async {
    final kit = await _guest(tester);
    final slow = Completer<ResponseBody>();
    ResponseBody reply(RequestOptions o) => _catalog(o) ?? happyServer(o);
    kit.server.handler = (o) => o.queryParameters['q'] == 'eski'
        ? slow.future
        : reply(o);
    await tester.enterText(find.byType(TextField), 'eski');
    await tester.pump(const Duration(milliseconds: 410));
    await tester.pump(const Duration(milliseconds: 100));
    expect(kit.server.count(_search), 1);
    final oldRequest = kit.server.requests.last;

    await tester.enterText(find.byType(TextField), 'yeni');
    await tester.pump(const Duration(milliseconds: 410));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('2022 • yeni'), findsOneWidget);
    slow.complete(reply(oldRequest));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('2022 • yeni'), findsOneWidget);
    expect(find.text('2022 • eski'), findsNothing);
  });

  testWidgets('tek izinli yakıtta yakıt adımı atlanır, araç kaydedilir',
      (tester) async {
    final kit = await signedInKit(tester, (o) {
      if (o.method == 'POST' && o.path == '/api/me/vehicles') {
        return jsonResponse(201,
            vehicleJson(9, primary: true, fuel: 'diesel', activeFuel: 'diesel'));
      }
      return _catalog(o);
    });
    await _openOverHome(tester, kit);
    await tapVisible(tester, find.text('Fiat'));
    await tapVisible(tester, find.text('Egea'));
    await tester.tap(find.textContaining('Multijet'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));

    expect(lastBody(kit, 'POST /api/me/vehicles'),
        {'trimId': 4, 'activeFuelType': 'diesel'});
    expect(find.byType(VehicleSelectionScreen), findsNothing);
    expect(find.text('Araç eklendi'), findsOneWidget);

    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();
    expect(find.byType(VehicleEditScreen), findsOneWidget);
  });

  testWidgets('araç sınırı hatasında ekran açık kalır', (tester) async {
    final kit = await signedInKit(
      tester,
      (o) => o.method == 'POST'
          ? (o.path == '/api/me/vehicles'
              ? errorResponse(409, 'MAX_VEHICLE_LIMIT_REACHED')
              : null)
          : _catalog(o),
    );
    await _openOverHome(tester, kit);
    await tapVisible(tester, find.text('Fiat'));
    await tapVisible(tester, find.text('Egea'));
    await tapVisible(tester, find.textContaining('Urban'));
    await tapVisible(tester, find.text('LPG'));
    expect(lastBody(kit, 'POST /api/me/vehicles'),
        {'trimId': 3, 'activeFuelType': 'lpg'});
    expect(find.text('En fazla 5 araç ekleyebilirsin.'), findsOneWidget);
    expect(find.byType(VehicleSelectionScreen), findsOneWidget);
    expect(kit.container.read(selectedVehicleProvider), isNull);
  });

  testWidgets('misafirde "Aracım listede yok" giriş istemini açar',
      (tester) async {
    await _guest(tester);
    await tapVisible(tester, find.text('Aracım listede yok'));
    expect(find.byType(LoginRequiredSheet), findsOneWidget);
  });
}
