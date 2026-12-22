/// Kayıtlı rota listesinin satırı.
class SavedRouteSummary {
  static const int _expiryWarningDays = 7;

  final int id;
  final String name;
  final String originLabel;
  final String destinationLabel;
  final int stopCount;
  final String? vehicleName;
  final DateTime? lastUsedAt;

  /// Saklama süresi sınırsızsa `null`.
  final DateTime? expiresAt;

  const SavedRouteSummary({
    required this.id,
    required this.name,
    required this.originLabel,
    required this.destinationLabel,
    required this.stopCount,
    this.vehicleName,
    this.lastUsedAt,
    this.expiresAt,
  });

  factory SavedRouteSummary.fromJson(Map<String, dynamic> json) =>
      SavedRouteSummary(
        id: json['id'] as int,
        name: json['name'] as String,
        originLabel: json['originLabel'] as String,
        destinationLabel: json['destinationLabel'] as String,
        stopCount: json['stopCount'] as int? ?? 0,
        vehicleName: json['vehicleName'] as String?,
        lastUsedAt: DateTime.tryParse(json['lastUsedAt'] as String? ?? ''),
        expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      );

  /// Silinmeye 7 günden az kaldıysa kalan takvim günü, değilse `null`.
  int? daysUntilExpiry(DateTime now) {
    final expiresAt = this.expiresAt;
    if (expiresAt == null) return null;
    final days =
        DateTime.utc(expiresAt.year, expiresAt.month, expiresAt.day)
            .difference(DateTime.utc(now.year, now.month, now.day))
            .inDays;
    if (days >= _expiryWarningDays) return null;
    return days < 0 ? 0 : days;
  }
}
