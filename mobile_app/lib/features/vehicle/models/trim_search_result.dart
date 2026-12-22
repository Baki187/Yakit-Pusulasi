import 'trim.dart';

/// `GET /api/vehicles/search` satırı.
class TrimSearchResult {
  final int trimId;
  final String brandName;
  final String modelName;
  final String? trimName;
  final int? year;
  final String engineFuelType;

  const TrimSearchResult({
    required this.trimId,
    required this.brandName,
    required this.modelName,
    this.trimName,
    this.year,
    required this.engineFuelType,
  });

  factory TrimSearchResult.fromJson(Map<String, dynamic> json) =>
      TrimSearchResult(
        trimId: json['trimId'] as int,
        brandName: json['brandName'] as String,
        modelName: json['modelName'] as String,
        trimName: json['trimName'] as String?,
        year: json['year'] as int?,
        engineFuelType: json['engineFuelType'] as String,
      );

  /// Seçim akışı için yeterlidir; tüketim alanları arama yanıtında yoktur.
  Trim toTrim() => Trim(
        id: trimId,
        trimName: trimName,
        year: year,
        engineFuelType: engineFuelType,
        brandName: brandName,
        modelName: modelName,
      );
}
