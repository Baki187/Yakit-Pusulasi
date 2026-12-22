import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/features/route/models/saved_route_summary.dart';
import 'package:mobile_app/features/route/providers/saved_routes_provider.dart';
import 'package:mobile_app/features/route/utils/monthly_cost.dart';
import 'helpers/route_fuel_log_test_kit.dart';

void main() {
  test('toplam × gün × 52 / 12', () {
    expect(monthlyCost(120, 5), 2600);
    expect(monthlyCost(1871.03, 5), 40538.98);
    expect(monthlyCost(0, 7), 0);
  });

  test('kuruşa yuvarlanır', () {
    // 0,01 × 13 / 3 = 0,0433; 0,02 × 13 / 3 = 0,0867
    expect(monthlyCost(0.01, 1), 0.04);
    expect(monthlyCost(0.02, 1), 0.09);
    expect(monthlyCost(100, 1), 433.33);
    expect(monthlyCost(100, 2), 866.67);
  });

  test('gün aynıysa sunucunun tutarı, değiştiyse formül', () {
    const calculation = RouteCalculation(
        totalCostTl: 120, daysPerWeek: 5, monthlyCostTl: 2600.01);
    expect(calculation.monthlyFor(5), 2600.01);
    expect(calculation.monthlyFor(1), 520);
  });

  test('silinme uyarısı yalnızca 7 günden yakında', () {
    int? days(int? expiresIn) => SavedRouteSummary.fromJson(
            routeSummaryJson(1, expiresInDays: expiresIn))
        .daysUntilExpiry(DateTime.now());
    expect(days(null), isNull);
    expect(days(7), isNull);
    expect(days(6), 6);
    expect(days(0), 0);
    expect(days(-2), 0);
  });
}
