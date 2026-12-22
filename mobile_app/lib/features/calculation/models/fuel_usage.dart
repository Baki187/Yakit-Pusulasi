/// Yolculuğun toplam yakıtı ve kullanılan fiyat.
class FuelUsage {
  final String activeFuelType;
  final double amount;

  /// `L` veya `kWh`.
  final String unit;

  /// Yalnızca PHEV elektrik modu.
  final double? electricKwh;
  final double? petrolL;
  final double priceUsed;

  /// `true`: kullanıcının özel fiyatı, `false`: sistemdeki güncel fiyat.
  final bool isCustomPrice;
  final DateTime? priceUpdatedAt;
  final bool priceStale;

  /// Yalnızca PHEV elektrik modu: menzil sonrası benzinin fiyatı.
  final double? petrolPriceUsed;

  const FuelUsage({
    required this.activeFuelType,
    required this.amount,
    required this.unit,
    this.electricKwh,
    this.petrolL,
    required this.priceUsed,
    required this.isCustomPrice,
    this.priceUpdatedAt,
    required this.priceStale,
    this.petrolPriceUsed,
  });

  factory FuelUsage.fromJson(Map<String, dynamic> json) => FuelUsage(
        activeFuelType: json['activeFuelType'] as String,
        amount: (json['amount'] as num).toDouble(),
        unit: json['unit'] as String,
        electricKwh: (json['electricKwh'] as num?)?.toDouble(),
        petrolL: (json['petrolL'] as num?)?.toDouble(),
        priceUsed: (json['priceUsed'] as num).toDouble(),
        isCustomPrice: json['priceSource'] == 'custom',
        priceUpdatedAt:
            DateTime.tryParse(json['priceUpdatedAt'] as String? ?? ''),
        priceStale: json['priceStale'] as bool? ?? false,
        petrolPriceUsed: (json['petrolPriceUsed'] as num?)?.toDouble(),
      );
}
