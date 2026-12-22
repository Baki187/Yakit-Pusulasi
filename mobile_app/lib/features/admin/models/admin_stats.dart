class DailyCount {
  final DateTime date;
  final int count;

  const DailyCount({required this.date, required this.count});

  factory DailyCount.fromJson(Map<String, dynamic> json) => DailyCount(
        date: DateTime.parse(json['date'] as String),
        count: json['count'] as int,
      );
}

class TopVehicle {
  final String brandName;
  final String modelName;
  final String? trimName;
  final int? year;
  final int count;

  const TopVehicle({
    required this.brandName,
    required this.modelName,
    this.trimName,
    this.year,
    required this.count,
  });

  factory TopVehicle.fromJson(Map<String, dynamic> json) => TopVehicle(
        brandName: json['brandName'] as String,
        modelName: json['modelName'] as String,
        trimName: json['trimName'] as String?,
        year: json['year'] as int?,
        count: json['count'] as int,
      );

  String get title => '$brandName $modelName';

  /// Donanım ve yıl; ikisi de yoksa boş.
  String get detail => [trimName, year].nonNulls.join(' • ');
}

/// `GET /api/admin/stats` yanıtı.
class AdminStats {
  final int totalUsers;
  final int newUsersLast7Days;
  final int blockedUsers;
  final int pendingSuggestions;
  final int calculationsToday;
  final int calculationsInPeriod;
  final int days;

  /// Eskiden yeniye, dönemin her günü.
  final List<DailyCount> dailyCalculations;
  final List<TopVehicle> topVehicles;

  const AdminStats({
    required this.totalUsers,
    required this.newUsersLast7Days,
    required this.blockedUsers,
    required this.pendingSuggestions,
    required this.calculationsToday,
    required this.calculationsInPeriod,
    required this.days,
    required this.dailyCalculations,
    required this.topVehicles,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) => AdminStats(
        totalUsers: json['totalUsers'] as int,
        newUsersLast7Days: json['newUsersLast7Days'] as int,
        blockedUsers: json['blockedUsers'] as int,
        pendingSuggestions: json['pendingSuggestions'] as int,
        calculationsToday: json['calculationsToday'] as int,
        calculationsInPeriod: json['calculationsInPeriod'] as int,
        days: json['days'] as int,
        dailyCalculations: [
          for (final item in json['dailyCalculations'] as List)
            DailyCount.fromJson(item),
        ],
        topVehicles: [
          for (final item in json['topVehicles'] as List)
            TopVehicle.fromJson(item),
        ],
      );
}
