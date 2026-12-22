/// Sunucu biçimiyle, bugünden [days] gün önce güncellenmiş fiyat.
Map<String, Object?> fuelPriceJson(
  String type,
  double price, {
  int days = 0,
  bool stale = false,
}) =>
    {
      'fuelType': type,
      'priceTl': price,
      'unit': type == 'electric' ? 'kWh' : 'L',
      'updatedAt': _daysAgo(days).toIso8601String(),
      'stale': stale,
    };

DateTime _daysAgo(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - days, now.hour, now.minute);
}

List<Map<String, Object?>> fuelPricesJson({bool stale = false}) => [
      fuelPriceJson('petrol', 55.125),
      fuelPriceJson('diesel', 54, days: 1),
      fuelPriceJson('lpg', 28.5, days: 3),
      fuelPriceJson('electric', 9.1, days: stale ? 12 : 5, stale: stale),
    ];

Map<String, Object?> adminFuelPricesJson({
  bool autoSync = false,
  double petrol = 55.125,
}) =>
    {
      'prices': [
        {
          ...fuelPriceJson('petrol', petrol, days: 3),
          'updatedBy': {'id': 1, 'displayName': 'Ayşe'},
        },
        for (final price in fuelPricesJson().skip(1))
          {...price, 'updatedBy': null},
      ],
      'autoSyncEnabled': autoSync,
      'maxAgeDays': 7,
    };
