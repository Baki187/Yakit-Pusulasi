import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/geo_point.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/providers/calculation_provider.dart';
import 'package:mobile_app/features/calculation/providers/trip_form_provider.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'package:mobile_app/features/vehicle/providers/user_vehicles_provider.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  late AuthTestKit kit;
  TripFormNotifier form() => kit.container.read(tripFormProvider.notifier);
  TripForm trip() => kit.container.read(tripFormProvider);
  List<String?> labels() => [for (final p in trip().points) p.label];

  setUp(() => kit = AuthTestKit());

  test('en çok 8 durak eklenir', () {
    for (var i = 0; i < 9; i++) {
      form().addStop(GeoPoint(lat: 40.0 + i, lon: 30, label: '$i'));
    }
    expect(trip().stops, hasLength(8));
    expect(kit.container.read(canAddStopProvider), isFalse);
    form().removeStop(0);
    expect(kit.container.read(canAddStopProvider), isTrue);
    expect(labels().first, '1');
  });

  test('durak sıralama ve başlangıç–varış değiştirme', () {
    form()
      ..setOrigin(kadikoy)
      ..setDestination(kizilay);
    for (final name in ['1', '2', '3']) {
      form().addStop(GeoPoint(lat: 40, lon: 30, label: name));
    }
    form().moveStop(0, 2);
    expect(labels(), ['Kadıköy', '2', '3', '1', 'Kızılay']);
    form().moveStop(2, 0);
    expect(labels(), ['Kadıköy', '1', '2', '3', 'Kızılay']);
    form().swapEnds();
    expect(labels(), ['Kızılay', '1', '2', '3', 'Kadıköy']);
  });

  test('kişi sayısı 1–9 arasında kalır', () {
    form().setPassengerCount(12);
    expect(trip().passengerCount, 9);
    form().setPassengerCount(0);
    expect(trip().passengerCount, 1);
  });

  test('misafir isteği: trimId ve activeFuelType', () async {
    kit.server.handler = (_) => jsonResponse(200, resultJson());
    kit.container.read(selectedVehicleProvider.notifier).select(guestVehicle);
    form()
      ..setOrigin(kadikoy)
      ..addStop(bolu)
      ..setDestination(kizilay)
      ..setRoundTrip(true)
      ..setPassengerCount(3);
    final result =
        await kit.container.read(calculationProvider.notifier).calculate();
    expect(result!.legs, hasLength(2));
    expect(result.legs.first.geometry.first.latitude, 40.99);
    expect(lastBody(kit, 'POST /api/calculate/route-cost'), {
      'origin': {'lat': 40.99, 'lon': 29.03, 'label': 'Kadıköy'},
      'stops': [
        {'lat': 40.73, 'lon': 31.6, 'label': 'Bolu'},
      ],
      'destination': {'lat': 39.92, 'lon': 32.85, 'label': 'Kızılay'},
      'vehicle': {'trimId': 5, 'activeFuelType': 'lpg'},
      'roundTrip': true,
      'passengerCount': 3,
    });
  });

  test('misafirin özel fiyatı isteğe girer, araç değişince temizlenir',
      () async {
    kit.server.handler = (_) => jsonResponse(200, resultJson());
    final selected = kit.container.read(selectedVehicleProvider.notifier);
    selected.select(guestVehicle);
    form()
      ..setOrigin(kadikoy)
      ..setDestination(kizilay)
      ..setCustomFuelPrice('48,75');
    await kit.container.read(calculationProvider.notifier).calculate();
    final body = lastBody(kit, 'POST /api/calculate/route-cost')! as Map;
    expect(body['vehicle'],
        {'trimId': 5, 'activeFuelType': 'lpg', 'customFuelPrice': 48.75});

    // Fiyat değişince eski sonuç geçersizdir; geçersiz fiyatla istek kurulmaz.
    for (final text in ['0', '1000,5', '0,001']) {
      form().setCustomFuelPrice(text);
      expect(kit.container.read(calculationProvider).result, isNull);
      expect(kit.container.read(routeCostRequestProvider), isNull);
    }

    selected.select(guestVehicle); // aynı seçim
    expect(trip().customFuelPriceText, '0,001');
    selected.select(UserVehicle.unsaved(
        trim: guestVehicle.trim, activeFuelType: 'petrol'));
    expect(trip().customFuelPriceText, isEmpty);
    expect(kit.container.read(routeCostRequestProvider), isNotNull);
  });

  test('kayıtlı araç isteği: yalnızca userVehicleId', () async {
    kit = AuthTestKit(
      tokens: oldTokens,
      handler: (o) => switch (o.path) {
        '/api/me/vehicles' => jsonResponse(200, [vehicleJson(4, primary: true)]),
        '/api/calculate/route-cost' => jsonResponse(200, resultJson()),
        _ => happyServer(o),
      },
    );
    kit.container.listen(selectedVehicleProvider, (_, __) {});
    await kit.auth.bootstrap();
    await kit.container.read(userVehiclesProvider.future);
    form()
      ..setOrigin(kadikoy)
      ..setDestination(kizilay);
    await kit.container.read(calculationProvider.notifier).calculate();
    final body = lastBody(kit, 'POST /api/calculate/route-cost')! as Map;
    expect(body['vehicle'], {'userVehicleId': 4});
    expect(body['stops'], isEmpty);
    expect(body['roundTrip'], isFalse);
    expect(body['passengerCount'], 1);
  });

  test('form değişince eski sonuç silinir, etiket gelince silinmez', () async {
    kit.server.handler = (o) => o.path == '/api/geocode/reverse'
        ? jsonResponse(200, geocodeJson('Moda'))
        : jsonResponse(200, resultJson());
    kit.container.read(selectedVehicleProvider.notifier).select(guestVehicle);
    const unlabelled = GeoPoint(lat: 40.98, lon: 29.02);
    form()
      ..setOrigin(unlabelled)
      ..setDestination(kizilay);
    CalculationState state() => kit.container.read(calculationProvider);
    final notifier = kit.container.read(calculationProvider.notifier);

    await notifier.calculate();
    expect(trip().origin!.displayName, '40.9800, 29.0200');
    await form().fillLabel(unlabelled, 'tr');
    expect(trip().origin!.label, 'Moda');
    expect(state().result, isNotNull);

    form().setRoundTrip(true);
    expect(state().result, isNull);

    // Yoldaki isteğin sonucu, form değiştiyse kullanılmaz.
    final pending = notifier.calculate();
    form().addStop(bolu);
    expect(await pending, isNull);
    expect(state().result, isNull);
    expect(state().isLoading, isFalse);
  });

  test('adres bulunamazsa koordinat kalır', () async {
    kit.server.handler = networkError;
    const point = GeoPoint(lat: 41, lon: 29);
    form().setOrigin(point);
    await form().fillLabel(point, 'tr');
    expect(trip().origin!.displayName, '41.0000, 29.0000');
  });
}
