import 'fuel_price.dart';

class AdminFuelPrice {
  final FuelPrice price;

  /// Otomatik güncellemede veya hesap silindiyse `null`.
  final String? updatedBy;

  const AdminFuelPrice({required this.price, this.updatedBy});

  factory AdminFuelPrice.fromJson(Map<String, dynamic> json) => AdminFuelPrice(
        price: FuelPrice.fromJson(json),
        updatedBy: (json['updatedBy'] as Map<String, dynamic>?)?['displayName']
            as String?,
      );
}

/// Yönetici görünümü: dört fiyat ve otomatik kaynağın durumu.
class AdminFuelPrices {
  final List<AdminFuelPrice> prices;
  final bool autoSyncEnabled;
  final int maxAgeDays;

  const AdminFuelPrices({
    required this.prices,
    required this.autoSyncEnabled,
    required this.maxAgeDays,
  });

  factory AdminFuelPrices.fromJson(Map<String, dynamic> json) =>
      AdminFuelPrices(
        prices: [
          for (final item in json['prices'] as List)
            AdminFuelPrice.fromJson(item as Map<String, dynamic>),
        ],
        autoSyncEnabled: json['autoSyncEnabled'] as bool,
        maxAgeDays: json['maxAgeDays'] as int,
      );
}
