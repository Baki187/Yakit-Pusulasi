/// Köprü/tünel ve otoyol tarifesinin ortak alanları.
abstract class TollTariff {
  /// Henüz kaydedilmediyse `null`.
  final int? id;
  final String name;

  /// Köprü ve tünelde geçiş, otoyolda tam parkur ücreti.
  final double priceTl;
  final DateTime tariffDate;

  /// Pasif tarife hesaplamada kullanılmaz.
  final bool active;
  final DateTime? updatedAt;

  /// Başlangıç verisinde veya hesap silindiyse `null`.
  final String? updatedBy;

  const TollTariff({
    this.id,
    required this.name,
    required this.priceTl,
    required this.tariffDate,
    required this.active,
    this.updatedAt,
    this.updatedBy,
  });

  /// `POST` ve `PUT` gövdesi; güncelleme tam değiştirmedir.
  Map<String, dynamic> toJson();

  TollTariff withActive(bool active);

  static String isoDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .toIso8601String()
          .substring(0, 10);

  static DateTime? updatedAtOf(Map<String, dynamic> json) =>
      DateTime.tryParse(json['updatedAt'] as String? ?? '');

  static String? updatedByOf(Map<String, dynamic> json) =>
      (json['updatedBy'] as Map<String, dynamic>?)?['displayName'] as String?;
}
