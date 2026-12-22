// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_suggestion_screen.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/vehicle_test_kit.dart';

const _post = 'POST /api/vehicles/suggestions';

Finder _field(String label) => find.widgetWithText(TextFormField, label);
Finder _submit() => find.widgetWithText(FilledButton, 'Öneriyi gönder');

void main() {
  testWidgets('zorunlu alanlar; dolunca gönderilir ve form boşalır',
      (tester) async {
    final kit = await signedInKit(
      tester,
      (o) => o.path == '/api/vehicles/suggestions'
          ? jsonResponse(201, suggestionJson(1))
          : null,
    );
    await kit.pump(tester, const VehicleSuggestionScreen());
    await tester.pumpAndSettle();
    expect(find.text('Henüz öneri göndermedin'), findsOneWidget);

    await tapVisible(tester, _submit());
    expect(find.text('Bu alan zorunlu.'), findsNWidgets(2));
    expect(kit.server.count(_post), 0);

    await tester.enterText(_field('Marka'), ' Dacia ');
    await tester.enterText(_field('Model'), 'Duster');
    await tester.enterText(_field('Şehir içi (isteğe bağlı)'), '7,5');
    await tapVisible(tester, _submit());
    expect(lastBody(kit, _post), {
      'brandName': 'Dacia',
      'modelName': 'Duster',
      'year': null,
      'engineInfo': null,
      'fuelType': null,
      'consumption': {
        'cityL100km': 7.5,
        'highwayL100km': null,
        'electricKwh100km': null,
      },
    });
    expect(find.text('Önerin gönderildi'), findsOneWidget);
    expect(find.text('Duster'), findsNothing);
    expect(find.text('Bu alan zorunlu.'), findsNothing);
    expect(kit.server.count('GET /api/me/suggestions'), 2);
  });

  testWidgets('SUGGESTION_LIMIT_REACHED snackbar; form korunur',
      (tester) async {
    final kit = await signedInKit(
      tester,
      (o) => o.path == '/api/vehicles/suggestions'
          ? errorResponse(409, 'SUGGESTION_LIMIT_REACHED')
          : null,
    );
    await kit.pump(tester, const VehicleSuggestionScreen());
    await tester.enterText(_field('Marka'), 'Dacia');
    await tester.enterText(_field('Model'), 'Duster');
    await tapVisible(tester, _submit());
    expect(find.text('En fazla 5 bekleyen önerin olabilir.'), findsOneWidget);
    expect(find.text('Duster'), findsOneWidget);
  });

  testWidgets('önerilerim: durum rozetleri ve ret notu', (tester) async {
    final kit = await signedInKit(
      tester,
      (o) => o.path == '/api/me/suggestions'
          ? jsonResponse(200, [
              suggestionJson(1),
              suggestionJson(2, status: 'approved'),
              suggestionJson(3, status: 'rejected', note: 'Zaten var'),
            ])
          : null,
    );
    await kit.pump(tester, const VehicleSuggestionScreen());
    await tester.pumpAndSettle();
    expect(find.text('Bekliyor'), findsOneWidget);
    expect(find.text('Onaylandı'), findsOneWidget);
    expect(find.text('Reddedildi'), findsOneWidget);
    expect(find.text('Yönetici notu: Zaten var'), findsOneWidget);
    expect(find.text('19 Ara 2026'), findsNWidgets(3));
  });
}
