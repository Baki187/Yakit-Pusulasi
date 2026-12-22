/// Bir bacaktaki geçiş ücreti; aynı geçiş gidiş ve dönüşte ayrı kalemdir.
class TollItem {
  static const String bridge = 'BRIDGE';
  static const String tunnel = 'TUNNEL';
  static const String highway = 'HIGHWAY';

  final String name;

  /// [bridge], [tunnel] veya [highway].
  final String type;
  final double amountTl;
  final bool estimated;

  /// `OUTBOUND` veya `RETURN`.
  final String direction;

  /// Otoyolda gidilen mesafe; köprü ve tünelde `null`.
  final double? distanceKm;
  final DateTime tariffDate;

  const TollItem({
    required this.name,
    required this.type,
    required this.amountTl,
    required this.estimated,
    required this.direction,
    this.distanceKm,
    required this.tariffDate,
  });

  factory TollItem.fromJson(Map<String, dynamic> json) => TollItem(
        name: json['name'] as String,
        type: json['type'] as String,
        amountTl: (json['amountTl'] as num).toDouble(),
        estimated: json['estimated'] as bool? ?? false,
        direction: json['direction'] as String,
        distanceKm: (json['distanceKm'] as num?)?.toDouble(),
        tariffDate: DateTime.parse(json['tariffDate'] as String),
      );
}
