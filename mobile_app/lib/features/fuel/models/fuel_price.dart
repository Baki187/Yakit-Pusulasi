/// Bir yakıt türünün ulusal güncel fiyatı.
class FuelPrice {
  final String fuelType;
  final double priceTl;

  /// `L` veya `kWh`.
  final String unit;
  final DateTime updatedAt;

  /// `true`: fiyat sunucudaki süreden eski.
  final bool stale;

  const FuelPrice({
    required this.fuelType,
    required this.priceTl,
    required this.unit,
    required this.updatedAt,
    required this.stale,
  });

  factory FuelPrice.fromJson(Map<String, dynamic> json) => FuelPrice(
        fuelType: json['fuelType'] as String,
        priceTl: (json['priceTl'] as num).toDouble(),
        unit: json['unit'] as String,
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        stale: json['stale'] as bool? ?? false,
      );
}
