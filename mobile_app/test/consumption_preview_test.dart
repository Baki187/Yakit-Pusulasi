import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/vehicle/utils/consumption_preview.dart';

void main() {
  ConsumptionPair preview({
    double? city = 8,
    double? highway = 5,
    double? percent,
    double? customCity,
    double? customHighway,
  }) =>
      previewConsumption(
        factoryCity: city,
        factoryHighway: highway,
        adjustmentPercent: percent,
        customCity: customCity,
        customHighway: customHighway,
      );

  test('fabrika değeri', () => expect(preview(), (city: 8.0, highway: 5.0)));

  test('yüzde fark artı ve eksi', () {
    expect(preview(percent: 10), (city: 8.8, highway: 5.5));
    expect(preview(percent: -50), (city: 4.0, highway: 2.5));
  });

  test('kendi değerim; tek değer girilirse diğeri fabrikadan', () {
    expect(preview(customCity: 9.1, customHighway: 6.2),
        (city: 9.1, highway: 6.2));
    expect(preview(customCity: 9.1), (city: 9.1, highway: 5.0));
    expect(preview(customHighway: 6.2), (city: 8.0, highway: 6.2));
  });

  test('iki ondalığa HALF_UP yuvarlanır', () {
    // 8,085 ve 1,005: ikili gösterimde sınırın altına düşebilen değerler.
    expect(preview(city: 7.35, highway: 0.67, percent: 10),
        (city: 8.09, highway: 0.74));
    expect(preview(city: 2.01, percent: -50).city, 1.01);
  });

  test('fabrika değeri yoksa yüzde uygulanmaz', () {
    expect(preview(city: null, percent: 10), (city: null, highway: 5.5));
  });
}
