/// Geçiş ücreti kalemi; geçiş ücreti modülü gelene kadar liste boştur.
class TollItem {
  final String name;
  final double amountTl;
  final bool estimated;

  /// `BRIDGE` veya `HIGHWAY`.
  final String type;

  const TollItem({
    required this.name,
    required this.type,
    required this.amountTl,
    required this.estimated,
  });

  factory TollItem.fromJson(Map<String, dynamic> json) => TollItem(
        name: json['name'] as String,
        type: json['type'] as String,
        amountTl: (json['amountTl'] as num).toDouble(),
        estimated: json['estimated'] as bool? ?? false,
      );
}
