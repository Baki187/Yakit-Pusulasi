import 'toll_point.dart';
import 'toll_road.dart';
import 'toll_tariff.dart';

/// Pasifler dahil bütün tarifeler, ada göre sıralı.
class AdminTolls {
  final List<TollPoint> points;
  final List<TollRoad> roads;

  const AdminTolls({required this.points, required this.roads});

  factory AdminTolls.fromJson(Map<String, dynamic> json) => AdminTolls(
        points: [
          for (final item in json['points'] as List)
            TollPoint.fromJson(item as Map<String, dynamic>),
        ],
        roads: [
          for (final item in json['roads'] as List)
            TollRoad.fromJson(item as Map<String, dynamic>),
        ],
      );

  bool get isEmpty => points.isEmpty && roads.isEmpty;

  /// Aynı türdeki ve kimlikteki kaydı [tariff] ile değiştirir.
  AdminTolls replace(TollTariff tariff) => AdminTolls(
        points: [
          for (final point in points)
            tariff is TollPoint && tariff.id == point.id ? tariff : point,
        ],
        roads: [
          for (final road in roads)
            tariff is TollRoad && tariff.id == road.id ? tariff : road,
        ],
      );
}
