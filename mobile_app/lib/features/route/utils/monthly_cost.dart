/// `toplam × haftalık gün × 52 / 12`, kuruşa yuvarlanır (HALF_UP).
///
/// Yalnızca gösterim içindir (docs/modules/route.md Bölüm 5 kural 5). Tam sayı
/// hesabı, sunucudaki yuvarlamayla aynı sonucu verir.
double monthlyCost(double totalCostTl, int daysPerWeek) {
  final cents = (totalCostTl * 100).round() * daysPerWeek * 13;
  return (cents * 2 + 3) ~/ 6 / 100;
}
