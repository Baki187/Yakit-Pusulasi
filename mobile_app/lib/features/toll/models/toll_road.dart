import 'toll_tariff.dart';

/// Otoyol tarifesi; ücret, gidilen mesafenin [lengthKm]'ye oranıyla hesaplanır.
class TollRoad extends TollTariff {
  /// Virgülle ayrılmış yol kodları.
  final String? roadRef;

  /// Yol kodu yoksa yol adında aranır.
  final String? namePattern;
  final double lengthKm;
  final double? minLat;
  final double? maxLat;
  final double? minLng;
  final double? maxLng;

  const TollRoad({
    super.id,
    required super.name,
    this.roadRef,
    this.namePattern,
    required super.priceTl,
    required this.lengthKm,
    this.minLat,
    this.maxLat,
    this.minLng,
    this.maxLng,
    required super.tariffDate,
    required super.active,
    super.updatedAt,
    super.updatedBy,
  });

  factory TollRoad.fromJson(Map<String, dynamic> json) {
    double? bound(String key) => (json[key] as num?)?.toDouble();
    return TollRoad(
      id: json['id'] as int,
      name: json['name'] as String,
      roadRef: json['roadRef'] as String?,
      namePattern: json['namePattern'] as String?,
      priceTl: (json['fullPriceTl'] as num).toDouble(),
      lengthKm: (json['lengthKm'] as num).toDouble(),
      minLat: bound('minLat'),
      maxLat: bound('maxLat'),
      minLng: bound('minLng'),
      maxLng: bound('maxLng'),
      tariffDate: DateTime.parse(json['tariffDate'] as String),
      active: json['active'] as bool,
      updatedAt: TollTariff.updatedAtOf(json),
      updatedBy: TollTariff.updatedByOf(json),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'name': name,
        'roadRef': roadRef,
        'namePattern': namePattern,
        'fullPriceTl': priceTl,
        'lengthKm': lengthKm,
        'minLat': minLat,
        'maxLat': maxLat,
        'minLng': minLng,
        'maxLng': maxLng,
        'tariffDate': TollTariff.isoDate(tariffDate),
        'active': active,
      };

  @override
  TollRoad withActive(bool active) => TollRoad(
        id: id,
        name: name,
        roadRef: roadRef,
        namePattern: namePattern,
        priceTl: priceTl,
        lengthKm: lengthKm,
        minLat: minLat,
        maxLat: maxLat,
        minLng: minLng,
        maxLng: maxLng,
        tariffDate: tariffDate,
        active: active,
        updatedAt: updatedAt,
        updatedBy: updatedBy,
      );
}
