/// Yakıt kaydının girilen alanları; `POST` ve `PUT` gövdesi.
class FuelLogDraft {
  final int userVehicleId;

  /// Yalnızca gün; saat dikkate alınmaz.
  final DateTime fueledAt;
  final String fuelType;

  /// Litre; elektrikte kWh.
  final double liters;
  final double totalCostTl;
  final int odometerKm;
  final bool isFullTank;

  const FuelLogDraft({
    required this.userVehicleId,
    required this.fueledAt,
    required this.fuelType,
    required this.liters,
    required this.totalCostTl,
    required this.odometerKm,
    required this.isFullTank,
  });

  Map<String, dynamic> toJson() => {
        'userVehicleId': userVehicleId,
        'fueledAt': _isoDate(fueledAt),
        'fuelType': fuelType,
        'liters': liters,
        'totalCostTl': totalCostTl,
        'odometerKm': odometerKm,
        'isFullTank': isFullTank,
      };

  static String _isoDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .toIso8601String()
          .substring(0, 10);
}

class FuelLog {
  final int id;
  final FuelLogDraft data;

  /// `L` veya `kWh`.
  final String unit;
  final double unitPriceTl;

  const FuelLog({
    required this.id,
    required this.data,
    required this.unit,
    required this.unitPriceTl,
  });

  factory FuelLog.fromJson(Map<String, dynamic> json) => FuelLog(
        id: json['id'] as int,
        data: FuelLogDraft(
          userVehicleId: json['userVehicleId'] as int,
          fueledAt: DateTime.parse(json['fueledAt'] as String),
          fuelType: json['fuelType'] as String,
          liters: (json['liters'] as num).toDouble(),
          totalCostTl: (json['totalCostTl'] as num).toDouble(),
          odometerKm: json['odometerKm'] as int,
          isFullTank: json['isFullTank'] as bool? ?? false,
        ),
        unit: json['unit'] as String,
        unitPriceTl: (json['unitPriceTl'] as num).toDouble(),
      );
}
