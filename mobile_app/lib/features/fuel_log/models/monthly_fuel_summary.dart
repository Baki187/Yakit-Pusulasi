/// Aracın bir takvim ayındaki yakıt harcaması (tüm yakıt türleri).
class MonthlyFuelSummary {
  /// Ayın ilk günü.
  final DateTime month;
  final double totalCostTl;

  const MonthlyFuelSummary({required this.month, required this.totalCostTl});

  factory MonthlyFuelSummary.fromJson(Map<String, dynamic> json) =>
      MonthlyFuelSummary(
        // Sunucu `YYYY-MM` gönderir.
        month: DateTime.parse('${json['month']}-01'),
        totalCostTl: (json['totalCostTl'] as num).toDouble(),
      );
}
