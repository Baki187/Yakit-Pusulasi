import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../models/geo_point.dart';

enum LocationAccess { granted, denied, deniedForever }

/// Cihaz konumu; testte sahtesi verilir. Konum saklanmaz.
abstract interface class LocationService {
  /// İzin penceresi açmadan geçerli durumu okur.
  Future<LocationAccess> checkAccess();
  Future<LocationAccess> requestAccess();

  /// Konum alınamazsa (servis kapalı, zaman aşımı) hata fırlatır.
  Future<GeoPoint> current();
  Future<void> openSettings();
}

final locationServiceProvider =
    Provider<LocationService>((ref) => const DeviceLocationService());

class DeviceLocationService implements LocationService {
  const DeviceLocationService();

  static LocationAccess _access(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse =>
          LocationAccess.granted,
        LocationPermission.deniedForever => LocationAccess.deniedForever,
        _ => LocationAccess.denied,
      };

  @override
  Future<LocationAccess> checkAccess() async =>
      _access(await Geolocator.checkPermission());

  @override
  Future<LocationAccess> requestAccess() async =>
      _access(await Geolocator.requestPermission());

  @override
  Future<GeoPoint> current() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
    return GeoPoint(lat: position.latitude, lon: position.longitude);
  }

  @override
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }
}
