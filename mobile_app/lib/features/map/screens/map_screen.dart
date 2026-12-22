import 'dart:async';
import 'dart:io';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:mobile_app/core/providers/providers.dart';
import 'package:mobile_app/core/theme/app_colors.dart';
import 'package:mobile_app/features/auth/providers/permission_provider.dart';
import 'package:mobile_app/features/auth/widgets/login_required_sheet.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'package:mobile_app/features/vehicle/screens/my_vehicles_screen.dart';
import 'package:mobile_app/features/vehicle/screens/vehicle_selection_screen.dart';
import 'package:mobile_app/l10n/app_localizations.dart';
import 'package:mobile_app/features/fuel/screens/fuel_price_screen.dart';
import 'package:mobile_app/features/map/widgets/address_search_bar.dart';
import 'package:mobile_app/core/services/geocoding_service.dart';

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

  StreamSubscription? _intentDataStreamSubscription;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _initSharingIntent();
  }

  void _initSharingIntent() {
    if (!Platform.isAndroid) return;

    // For sharing images coming from outside the app while the app is in the memory
    _intentDataStreamSubscription = ReceiveSharingIntent.instance.getMediaStream().listen((List<SharedMediaFile> value) {
      if (value.isNotEmpty && value.first.type == SharedMediaType.text) {
        _handleSharedText(value.first.path); // Usually URL comes in path or text depending on plugin version
      }
    }, onError: (err) {
      debugPrint("getIntentDataStream error: $err");
    });

    // For sharing images coming from outside the app while the app is closed
    ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> value) {
      if (value.isNotEmpty && value.first.type == SharedMediaType.text) {
        _handleSharedText(value.first.path);
      }
      ReceiveSharingIntent.instance.reset();
    });
  }

  @override
  void dispose() {
    _intentDataStreamSubscription?.cancel();
    super.dispose();
  }

  Future<void> _handleSharedText(String text) async {
    final urlRegex = RegExp(r'(https?://[^\s]+)');
    final match = urlRegex.firstMatch(text);
    if (match == null) return;
    
    final url = match.group(0)!;
    // Bottom Sheet ile "Çözümleniyor" göster
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      builder: (context) => const Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Konum çözümleniyor..."),
          ],
        ),
      ),
    );

    final service = ref.read(geocodingServiceProvider);
    final result = await service.resolveSharedLink(url);
    // Oturum kapanıp giriş ekranına dönülmüş olabilir.
    if (!mounted) return;
    Navigator.pop(context); // Yükleniyor'u kapat

    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu linkten konum bilgisi alınamadı, lütfen adres aramayı deneyin.')),
      );
      return;
    }

    _showLocationOptions(result);
  }

  void _showLocationOptions(GeocodingResult result) {
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on, size: 40, color: scheme.primary),
                const SizedBox(height: 8),
                Text(
                  "Bu konum paylaşıldı:\n${result.displayName}",
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text("Bunu ne olarak kullanmak istersin?"),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _currentLocation = result.location;
                        });
                        _mapController.move(result.location, 14.0);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.my_location),
                      label: const Text("Başlangıç"),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _destination = result.location;
                        });
                        _mapController.move(result.location, 14.0);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.flag),
                      label: const Text("Hedef"),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("İptal"),
                )
              ],
            ),
          ),
        );
      },
    );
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
        if (!mounted) return;
        setState(() {
          _currentLocation = LatLng(pos.latitude, pos.longitude);
        });
        _mapController.move(_currentLocation!, 12.0);
      }
    } catch (e) {
      // GPS alınamazsa Ankara varsayılan
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Future<void> _openMyVehicles() async {
    if (!await requireSignIn(context, ref) || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MyVehiclesScreen()),
    );
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    setState(() => _destination = point);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
                      child: Icon(Icons.my_location,
                          color: scheme.primary, size: 36),
                    ),
                  if (_destination != null)
                    Marker(
                      point: _destination!,
                      width: 40,
                      height: 40,
                      child: Icon(Icons.location_pin,
                          color: scheme.secondary, size: 40),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AddressSearchBar(
                      currentLocation: _currentLocation,
                      onResultSelected: (result) {
                        setState(() {
                          _destination = result.location;
                        });
                        _mapController.move(result.location, 14.0);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  _IconBtn(
                    icon: Icons.directions_car,
                    tooltip: AppLocalizations.of(context).tabVehicles,
                    onTap: _openMyVehicles,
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


// ─── Icon Button ─────────────────────────────────────────────────────
class _IconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _IconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: scheme.shadow.withValues(alpha: 0.3), blurRadius: 8)
            ],
          ),
          child: Icon(icon, color: colors.mutedText),
        ),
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
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final hasRoute = currentLocation != null && destination != null;
    final canSaveVehicles = hasPermission(ref, AppPermission.vehicleOwnManage);
    // Girişli kullanıcıda da izlenir: ana araç hesaplamadan önce seçilmiş olur.
    final selectedVehicle = ref.watch(selectedVehicleProvider);

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.15),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Misafir aracını katalogdan seçer (kaydedilmez)
          if (!canSaveVehicles)
            Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(Icons.directions_car, color: colors.mutedText),
                title: Text(
                  selectedVehicle?.displayName ??
                      AppLocalizations.of(context).vehicleChoose,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Icon(Icons.chevron_right, color: colors.mutedText),
                onTap: () => _chooseVehicle(context),
              ),
            ),
          // Gidiş-Dönüş toggle
          Row(
            children: [
              Icon(Icons.swap_horiz, color: colors.mutedText, size: 20),
              const SizedBox(width: 8),
              Text('Gidiş-Dönüş',
                  style: TextStyle(color: colors.mutedText, fontSize: 14)),
              const Spacer(),
              Switch(
                value: roundTrip,
                onChanged: onRoundTripChanged,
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
                    foregroundColor: colors.mutedText,
                    side: BorderSide(color: colors.border),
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
                      ? () => _onCalculate(context, ref, canSaveVehicles)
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

  void _chooseVehicle(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const VehicleSelectionScreen()),
      );

  void _onCalculate(BuildContext context, WidgetRef ref, bool canSaveVehicles) {
    final scheme = Theme.of(context).colorScheme;
    final vehicle = ref.read(selectedVehicleProvider);
    if (vehicle == null) {
      if (!canSaveVehicles) {
        _chooseVehicle(context);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Önce bir araç seçin (sağ üstteki araç ikonuna dokunun)'),
          backgroundColor: scheme.primary,
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RouteFuelPriceScreen(
          origin: currentLocation!,
          destination: destination!,
          vehicle: vehicle,
          roundTrip: roundTrip,
        ),
      ),
    );
  }
}
