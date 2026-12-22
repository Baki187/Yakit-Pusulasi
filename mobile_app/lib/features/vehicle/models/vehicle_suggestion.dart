/// Öneride kullanıcının bildiği tüketim değerleri; hepsi isteğe bağlıdır.
class SuggestedConsumption {
  final double? cityL100km;
  final double? highwayL100km;
  final double? electricKwh100km;

  const SuggestedConsumption({
    this.cityL100km,
    this.highwayL100km,
    this.electricKwh100km,
  });

  factory SuggestedConsumption.fromJson(Map<String, dynamic> json) =>
      SuggestedConsumption(
        cityL100km: (json['cityL100km'] as num?)?.toDouble(),
        highwayL100km: (json['highwayL100km'] as num?)?.toDouble(),
        electricKwh100km: (json['electricKwh100km'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'cityL100km': cityL100km,
        'highwayL100km': highwayL100km,
        'electricKwh100km': electricKwh100km,
      };

  bool get isEmpty =>
      cityL100km == null && highwayL100km == null && electricKwh100km == null;
}

/// Öneriyi gönderen veya inceleyen kullanıcı (yönetici görünümü).
class SuggestionUser {
  final int id;
  final String displayName;

  const SuggestionUser({required this.id, required this.displayName});

  factory SuggestionUser.fromJson(Map<String, dynamic> json) => SuggestionUser(
        id: json['id'] as int,
        displayName: json['displayName'] as String,
      );
}

class VehicleSuggestion {
  static const String pending = 'pending';
  static const String approved = 'approved';
  static const String rejected = 'rejected';

  final int id;
  final String brandName;
  final String modelName;
  final int? year;
  final String? engineInfo;
  final String? fuelType;
  final SuggestedConsumption? consumption;
  final String status;
  final String? adminNote;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final int? approvedTrimId;

  /// Yalnızca yönetici yanıtında gelir; hesap silindiyse `null`.
  final SuggestionUser? submittedBy;
  final SuggestionUser? reviewedBy;

  const VehicleSuggestion({
    required this.id,
    required this.brandName,
    required this.modelName,
    this.year,
    this.engineInfo,
    this.fuelType,
    this.consumption,
    required this.status,
    this.adminNote,
    this.submittedAt,
    this.reviewedAt,
    this.approvedTrimId,
    this.submittedBy,
    this.reviewedBy,
  });

  factory VehicleSuggestion.fromJson(Map<String, dynamic> json) {
    SuggestionUser? user(String key) => json[key] == null
        ? null
        : SuggestionUser.fromJson(json[key] as Map<String, dynamic>);
    return VehicleSuggestion(
      id: json['id'] as int,
      brandName: json['brandName'] as String,
      modelName: json['modelName'] as String,
      year: json['year'] as int?,
      engineInfo: json['engineInfo'] as String?,
      fuelType: json['fuelType'] as String?,
      consumption: json['consumption'] == null
          ? null
          : SuggestedConsumption.fromJson(
              json['consumption'] as Map<String, dynamic>),
      status: json['status'] as String,
      adminNote: json['adminNote'] as String?,
      submittedAt: DateTime.tryParse(json['submittedAt'] as String? ?? ''),
      reviewedAt: DateTime.tryParse(json['reviewedAt'] as String? ?? ''),
      approvedTrimId: json['approvedTrimId'] as int?,
      submittedBy: user('submittedBy'),
      reviewedBy: user('reviewedBy'),
    );
  }

  bool get isPending => status == pending;

  String get title => [brandName, modelName, if (year != null) '($year)'].join(' ');
}
