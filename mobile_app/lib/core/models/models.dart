/// Tarihi Türkçe biçimde yazar: 06.07.2026
String formatTrDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

class FuelPrice {
  final String fuelType;
  final double priceTl;
  final DateTime? updatedAt;

  /// true ise fiyat backend'deki süreden (varsayılan 7 gün) eski
  final bool stale;

  const FuelPrice({
    required this.fuelType,
    required this.priceTl,
    this.updatedAt,
    this.stale = false,
  });

  factory FuelPrice.fromJson(Map<String, dynamic> json) => FuelPrice(
        fuelType: json['fuelType'] as String,
        priceTl: (json['priceTl'] as num).toDouble(),
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String)
            : null,
        stale: json['stale'] as bool? ?? false,
      );

  String get displayName {
    switch (fuelType) {
      case 'petrol':   return 'Benzin';
      case 'diesel':   return 'Dizel';
      case 'lpg':      return 'LPG';
      case 'electric': return 'Elektrik';
      default:         return fuelType;
    }
  }

  String get unit => fuelType == 'electric' ? '₺/kWh' : '₺/L';
}
