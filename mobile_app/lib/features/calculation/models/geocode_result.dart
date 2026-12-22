import 'geo_point.dart';

/// Adres arama, ters arama ve paylaşılan bağlantı sonucu.
class GeocodeResult {
  final double lat;
  final double lon;
  final String name;
  final String displayAddress;
  final String? city;
  final String? country;

  const GeocodeResult({
    required this.lat,
    required this.lon,
    required this.name,
    required this.displayAddress,
    this.city,
    this.country,
  });

  factory GeocodeResult.fromJson(Map<String, dynamic> json) => GeocodeResult(
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
        name: json['name'] as String? ?? '',
        displayAddress: json['displayAddress'] as String? ?? '',
        city: json['city'] as String?,
        country: json['country'] as String?,
      );

  /// Ad, o yoksa adres; ikisi de boşsa `null`.
  String? get label {
    for (final text in [name.trim(), displayAddress.trim()]) {
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  GeoPoint toPoint() => GeoPoint(lat: lat, lon: lon, label: label);
}
