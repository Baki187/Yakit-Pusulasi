import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_app/core/providers/providers.dart';
import 'package:mobile_app/features/vehicle/screens/my_vehicles_screen.dart';
import 'package:mobile_app/features/fuel/screens/fuel_price_screen.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();

  LatLng? _currentLocation;
  LatLng? _destination;
  bool _loadingLocation = false;

  static const _defaultCenter = LatLng(39.9334, 32.8597); // Ankara
  static const _defaultZoom = 6.0;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _loadingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
        setState(() {
          _currentLocation = LatLng(pos.latitude, pos.longitude);
        });
        _mapController.move(_currentLocation!, 12.0);
      }
    } catch (e) {
      // GPS alınamazsa Ankara varsayılan
    } finally {
      setState(() => _loadingLocation = false);
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    setState(() => _destination = point);
  }

  @override
  Widget build(BuildContext context) {
    final roundTrip = ref.watch(roundTripProvider);

    return Scaffold(
      body: Stack(
        children: [
          // ── Harita ──────────────────────────────────────────────
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation ?? _defaultCenter,
              initialZoom: _currentLocation != null ? 12.0 : _defaultZoom,
              onTap: _onMapTap,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.yolhesaplayici.mobile_app',
              ),
              MarkerLayer(
                markers: [
                  if (_currentLocation != null)
                    Marker(
                      point: _currentLocation!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.my_location,
                          color: Color(0xFF6C63FF), size: 36),
                    ),
                  if (_destination != null)
                    Marker(
                      point: _destination!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.location_pin,
                          color: Color(0xFF03DAC6), size: 40),
                    ),
                ],
              ),
            ],
          ),

          // ── Üst Bar ─────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: _TopBar(destination: _destination),
                  ),
                  const SizedBox(width: 8),
                  _IconBtn(
                    icon: Icons.directions_car,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const MyVehiclesScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Alt Panel ───────────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomPanel(
              currentLocation: _currentLocation,
              destination: _destination,
              roundTrip: roundTrip,
              onRoundTripChanged: (v) =>
                  ref.read(roundTripProvider.notifier).state = v,
              onLocateMe: _getCurrentLocation,
              isLoadingLocation: _loadingLocation,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Top Bar Widget ─────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final LatLng? destination;
  const _TopBar({this.destination});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Hedefe dokunarak nokta bırakın'),
              duration: Duration(seconds: 2)),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Color.fromRGBO(26, 26, 46, 0.95),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: Colors.white54, size: 20),
            const SizedBox(width: 10),
            Text(
              destination != null
                  ? '${destination!.latitude.toStringAsFixed(4)}, ${destination!.longitude.toStringAsFixed(4)}'
                  : 'Haritaya dokunarak hedef seçin',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Icon Button ─────────────────────────────────────────────────────
class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Color.fromRGBO(26, 26, 46, 0.95),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.3), blurRadius: 8)
          ],
        ),
        child: Icon(icon, color: Colors.white70),
      ),
    );
  }
}

// ─── Bottom Panel ─────────────────────────────────────────────────────
class _BottomPanel extends ConsumerWidget {
  final LatLng? currentLocation;
  final LatLng? destination;
  final bool roundTrip;
  final ValueChanged<bool> onRoundTripChanged;
  final VoidCallback onLocateMe;
  final bool isLoadingLocation;

  const _BottomPanel({
    this.currentLocation,
    this.destination,
    required this.roundTrip,
    required this.onRoundTripChanged,
    required this.onLocateMe,
    required this.isLoadingLocation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasRoute = currentLocation != null && destination != null;

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.fromRGBO(26, 26, 46, 0.97),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(108, 99, 255, 0.15),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Gidiş-Dönüş toggle
          Row(
            children: [
              const Icon(Icons.swap_horiz, color: Colors.white54, size: 20),
              const SizedBox(width: 8),
              const Text('Gidiş-Dönüş',
                  style: TextStyle(color: Colors.white70, fontSize: 14)),
              const Spacer(),
              Switch(
                value: roundTrip,
                onChanged: onRoundTripChanged,
                activeColor: const Color(0xFF6C63FF),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Butonlar
          Row(
            children: [
              // Konum Al
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isLoadingLocation ? null : onLocateMe,
                  icon: isLoadingLocation
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location, size: 18),
                  label: const Text('Konumum'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Hesapla
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: hasRoute
                      ? () => _onCalculate(context, ref)
                      : null,
                  icon: const Icon(Icons.calculate_outlined, size: 20),
                  label: const Text('Hesapla',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _onCalculate(BuildContext context, WidgetRef ref) {
    final vehicle = ref.read(selectedUserVehicleProvider);
    if (vehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Önce bir araç seçin (sağ üstteki araç ikonuna dokunun)'),
          backgroundColor: Color(0xFF6C63FF),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FuelPriceScreen(
          origin: currentLocation!,
          destination: destination!,
          vehicle: vehicle,
          roundTrip: roundTrip,
        ),
      ),
    );
  }
}
