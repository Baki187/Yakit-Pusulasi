// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/geo_point.dart';
import '../models/route_leg.dart';
import '../models/trip_form.dart';
import '../services/share_service.dart';

/// Nokta seçilmemişken gösterilen bölge (Türkiye).
const LatLng defaultMapCenter = LatLng(39.0, 35.2);
const double defaultMapZoom = 5;

const InteractionOptions mapInteraction = InteractionOptions(
  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
);

/// Karo kaynağı üreticisi; testte ağa çıkmayan bir kaynak verilir.
final mapTileProviderFactory =
    Provider<TileProvider Function()>((ref) => NetworkTileProvider.new);

/// OSM karo katmanı.
class MapTiles extends ConsumerStatefulWidget {
  const MapTiles({super.key});

  @override
  ConsumerState<MapTiles> createState() => _MapTilesState();
}

class _MapTilesState extends ConsumerState<MapTiles> {
  // Katman kapanırken kaynağı da kapatır; bu yüzden her katmanın kendisinindir.
  late final TileProvider _provider = ref.read(mapTileProviderFactory)();

  @override
  Widget build(BuildContext context) => TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.yolhesaplayici.mobile_app',
        tileProvider: _provider,
      );
}

/// Sağ altta OpenStreetMap kaynak gösterimi; dokununca telif sayfası açılır.
/// [MapTiles] kullanan her haritanın son katmanıdır.
class MapAttribution extends ConsumerWidget {
  const MapAttribution({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.bottomRight,
      // Büyük metinde dar haritadan taşmaz.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.labelSmall,
          child: SimpleAttributionWidget(
            // Widget metnin başına "©" ekler.
            source: Text(l10n.mapAttribution),
            onTap: () async {
              final opened =
                  await ref.read(shareServiceProvider).openMapCopyright();
              if (opened || !context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.openLinkFailed)));
            },
          ),
        ),
      ),
    );
  }
}

/// Seçili noktaları ve varsa hesaplanan rotayı gösterir; ikisi de değişince
/// görünümü sığdırır.
class RouteMap extends StatefulWidget {
  final TripForm trip;
  final List<RouteLeg> legs;
  final ValueChanged<GeoPoint>? onLongPress;

  const RouteMap({
    super.key,
    required this.trip,
    this.legs = const [],
    this.onLongPress,
  });

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  final _controller = MapController();
  bool _ready = false;

  static List<LatLng> _coordinates(RouteMap map) => [
        for (final point in map.trip.points) point.latLng,
        for (final leg in map.legs) ...leg.geometry,
      ];

  @override
  void didUpdateWidget(RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final samePoints = _sameList(
      [for (final p in oldWidget.trip.points) p.latLng],
      [for (final p in widget.trip.points) p.latLng],
    );
    if (!samePoints ||
        (widget.legs.isNotEmpty && !identical(oldWidget.legs, widget.legs))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static bool _sameList(List<LatLng> a, List<LatLng> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _fit() {
    if (!mounted || !_ready) return;
    final coordinates = _coordinates(widget);
    if (coordinates.isEmpty) return;
    _controller.fitCamera(CameraFit.coordinates(
      coordinates: coordinates,
      padding: const EdgeInsets.all(40),
      maxZoom: 13,
      minZoom: 2,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final l10n = AppLocalizations.of(context);
    final trip = widget.trip;
    final onLongPress = widget.onLongPress;
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: defaultMapCenter,
        initialZoom: defaultMapZoom,
        interactionOptions: mapInteraction,
        onMapReady: () {
          _ready = true;
          WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
        },
        onLongPress: onLongPress == null
            ? null
            : (_, point) => onLongPress(GeoPoint.fromLatLng(point)),
      ),
      children: [
        const MapTiles(),
        PolylineLayer(
          polylines: [
            for (final leg in widget.legs)
              if (leg.geometry.isNotEmpty)
                Polyline(
                  points: leg.geometry,
                  color: leg.isReturn ? colors.chart2 : scheme.primary,
                  strokeWidth: leg.isReturn ? 3.5 : 4.5,
                  // Dönüş gidişin üstüne binince ikisi de görünür kalır.
                  pattern: leg.isReturn
                      ? StrokePattern.dashed(segments: const [10, 8])
                      : const StrokePattern.solid(),
                ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final (i, stop) in trip.stops.indexed)
              _marker(stop, '${i + 1}', l10n.tripStop('${i + 1}'),
                  end: false),
            if (trip.origin != null)
              _marker(trip.origin!, l10n.tripOriginMark, l10n.tripOrigin),
            if (trip.destination != null)
              _marker(trip.destination!, l10n.tripDestinationMark,
                  l10n.tripDestination),
          ],
        ),
        const MapAttribution(),
      ],
    );
  }

  static Marker _marker(
    GeoPoint point,
    String mark,
    String semanticLabel, {
    bool end = true,
  }) =>
      Marker(
        point: point.latLng,
        width: 32,
        height: 32,
        child: PointMark(mark: mark, semanticLabel: semanticLabel, end: end),
      );
}

/// Noktanın harfi veya sırası; haritada ve formda aynı görünür.
class PointMark extends StatelessWidget {
  final String mark;
  final String? semanticLabel;

  /// Başlangıç veya varış.
  final bool end;

  const PointMark({
    super.key,
    required this.mark,
    this.semanticLabel,
    this.end = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = end ? scheme.onPrimary : scheme.onSecondary;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: end ? scheme.primary : scheme.secondary,
          border: Border.all(color: foreground, width: 2),
        ),
        child: Text(
          mark,
          textScaler: TextScaler.noScaling,
          style: TextStyle(color: foreground, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
