import 'package:latlong2/latlong.dart';

/// Rota noktası. [label] adres bulunana kadar `null` olabilir.
class GeoPoint {
  static const int _maxLabelLength = 200;

  final double lat;
  final double lon;
  final String? label;

  const GeoPoint({required this.lat, required this.lon, this.label});

  factory GeoPoint.fromLatLng(LatLng point) =>
      GeoPoint(lat: point.latitude, lon: point.longitude);

  factory GeoPoint.fromJson(Map<String, dynamic> json) => GeoPoint(
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
        label: json['label'] as String?,
      );

  Map<String, dynamic> toJson() {
    final label = this.label;
    return {
      'lat': lat,
      'lon': lon,
      if (label != null)
        'label': label.length > _maxLabelLength
            ? label.substring(0, _maxLabelLength)
            : label,
    };
  }

  LatLng get latLng => LatLng(lat, lon);

  GeoPoint withLabel(String? label) =>
      GeoPoint(lat: lat, lon: lon, label: label);

  bool isSamePlace(GeoPoint other) => lat == other.lat && lon == other.lon;

  /// Etiket yoksa koordinat.
  String get displayName =>
      label ?? '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';
}
