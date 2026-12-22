import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/utils/fuel_type_rules.dart';

void main() {
  const expected = {
    'diesel': ['diesel'],
    'petrol': ['petrol', 'lpg'],
    'electric': ['electric'],
    'phev': ['petrol', 'electric'],
    'hev': ['petrol'],
  };

  for (final MapEntry(key: engine, value: fuels) in expected.entries) {
    test('$engine → ${fuels.join(', ')}', () {
      expect(allowedActiveFuels(engine), fuels);
    });
  }

  test('tüm fabrika yakıt türleri kapsanır', () {
    expect(engineFuelTypes.toSet(), expected.keys.toSet());
  });
}
