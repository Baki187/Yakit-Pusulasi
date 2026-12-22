import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/calculation/models/toll_item.dart';
import 'package:mobile_app/features/calculation/utils/toll_lines.dart';
import 'helpers/calculation_test_kit.dart';

void main() {
  List<TollItem> items(List<Map<String, Object?>> json) =>
      [for (final item in json) TollItem.fromJson(item)];

  test('eşit tutarlı gidiş ve dönüş: tek satır, × 2, toplam', () {
    final line = tollLines(items([
      tollJson('Köprü', 59.1),
      tollJson('Köprü', 59.1, isReturn: true),
    ])).single;
    expect(line.times, 2);
    expect(line.amountTl, 118.2);
    expect(line.distanceKm, isNull);
  });

  test('farklı mesafede yalnızca toplam; km toplanır', () {
    final line = tollLines(items([
      tollJson('Yol', 284.58, type: 'HIGHWAY', km: 85),
      tollJson('Yol', 0.1, type: 'HIGHWAY', km: 2.5, isReturn: true),
    ])).single;
    expect(line.times, 1);
    expect(line.amountTl, 284.68);
    expect(line.distanceKm, 87.5);
  });

  test('ad veya tür farklıysa birleşmez; sıra korunur', () {
    final lines = tollLines(items([
      tollJson('B', 1),
      tollJson('A', 1),
      tollJson('B', 1, type: 'TUNNEL'),
      tollJson('A', 1, isReturn: true),
    ]));
    expect([for (final l in lines) (l.name, l.type, l.times)], [
      ('B', 'BRIDGE', 1),
      ('A', 'BRIDGE', 2),
      ('B', 'TUNNEL', 1),
    ]);
  });

  test('en eski tarife tarihi; kalem yoksa null', () {
    expect(
      oldestTariffDate(items([
        tollJson('A', 1, date: '2026-07-01'),
        tollJson('B', 1, date: '2026-01-01'),
        tollJson('C', 1, date: '2026-03-01'),
      ])),
      DateTime(2026),
    );
    expect(oldestTariffDate(const []), isNull);
    expect(tollLines(const []), isEmpty);
  });
}
