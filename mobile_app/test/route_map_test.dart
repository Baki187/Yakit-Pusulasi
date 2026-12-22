// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/trip_form.dart';
import 'package:mobile_app/features/calculation/screens/address_search_screen.dart';
import 'package:mobile_app/features/calculation/widgets/route_map.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/calculation_test_kit.dart';
import 'helpers/vehicle_test_kit.dart';

void main() {
  final source = find.text('OpenStreetMap katkıda bulunanlar');

  testWidgets('kaynak metni görünür; dokununca telif sayfası açılır',
      (tester) async {
    final actions = FakeExternalActions();
    final kit = AuthTestKit(device: fakeDevice(actions: actions));
    await kit.pump(tester, const Scaffold(body: RouteMap(trip: TripForm())));
    await tester.pumpAndSettle();
    expect(find.textContaining('©'), findsOneWidget);
    await tester.tap(source);
    await tester.pumpAndSettle();
    expect(actions.opened.single.toString(),
        'https://www.openstreetmap.org/copyright');

    actions.canOpen = false;
    await tester.tap(source);
    await tester.pumpAndSettle();
    expect(find.text('Bağlantı açılamadı.'), findsOneWidget);
  });

  testWidgets('İngilizce kaynak metni', (tester) async {
    final kit = AuthTestKit();
    await kit.pump(tester, const Scaffold(body: RouteMap(trip: TripForm())),
        lang: 'en');
    await tester.pumpAndSettle();
    expect(find.text('OpenStreetMap contributors'), findsOneWidget);
  });

  testWidgets('haritadan seç ekranında da kaynak metni var', (tester) async {
    final kit = AuthTestKit();
    await kit.pump(tester, const AddressSearchScreen(title: 'Varış'));
    await tapVisible(tester, find.text('Haritadan seç'));
    expect(source, findsOneWidget);
  });
}
