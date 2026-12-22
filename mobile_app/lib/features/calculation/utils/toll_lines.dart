import '../models/toll_item.dart';

/// Dökümün bir satırı: aynı ad ve türdeki gidiş ve dönüş kalemleri.
class TollLine {
  final String name;
  final String type;

  /// Kalemlerin toplamı.
  final double amountTl;

  /// Otoyolda toplam mesafe.
  final double? distanceKm;

  /// Aynı tutarın kaç kez ödendiği; tutarlar farklıysa 1.
  final int times;

  const TollLine({
    required this.name,
    required this.type,
    required this.amountTl,
    this.distanceKm,
    this.times = 1,
  });
}

/// Satırlar, kalemlerin geliş sırasındadır.
List<TollLine> tollLines(List<TollItem> tolls) {
  final groups = <(String, String), List<TollItem>>{};
  for (final toll in tolls) {
    groups.putIfAbsent((toll.name, toll.type), () => []).add(toll);
  }
  return [for (final items in groups.values) _merge(items)];
}

TollLine _merge(List<TollItem> items) {
  final first = items.first;
  // Kuruş üzerinden: ondalık toplama hatası olmasın.
  final cents = [for (final item in items) (item.amountTl * 100).round()];
  final distances = [
    for (final item in items)
      if (item.distanceKm != null) item.distanceKm!,
  ];
  return TollLine(
    name: first.name,
    type: first.type,
    amountTl: cents.reduce((a, b) => a + b) / 100,
    distanceKm:
        distances.isEmpty ? null : distances.reduce((a, b) => a + b),
    times: cents.toSet().length == 1 ? items.length : 1,
  );
}

/// En eski tarife tarihi; kalem yoksa `null`.
DateTime? oldestTariffDate(List<TollItem> tolls) => tolls.isEmpty
    ? null
    : tolls
        .map((toll) => toll.tariffDate)
        .reduce((a, b) => b.isBefore(a) ? b : a);
