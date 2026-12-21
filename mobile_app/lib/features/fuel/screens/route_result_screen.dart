// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_colors.dart';

class RouteResultScreen extends StatelessWidget {
  final RouteCostResponse result;
  final String brandAndModel;

  const RouteResultScreen({
    super.key,
    required this.result,
    required this.brandAndModel,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final hasRoundTrip = result.returnLeg != null && result.combined != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maliyet Detayları'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Prominent Cost Header Card
            _buildCostHeader(context, hasRoundTrip),
            const SizedBox(height: 20),

            // Rota Haritası (Polyline)
            _RouteMiniMap(
              outboundGeometry: result.outbound.routeGeometry,
              returnGeometry: result.returnLeg?.routeGeometry ?? [],
            ),
            const SizedBox(height: 20),

            // Vehicle and Fuel rate Details
            _buildDetailsCard(context),
            const SizedBox(height: 24),

            if (hasRoundTrip) ...[
              // Gidiş-Dönüş Kırılımları
              DefaultTabController(
                length: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Güzergah Detayları',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.mutedText,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TabBar(
                        indicator: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        labelColor: scheme.onPrimary,
                        unselectedLabelColor: colors.mutedText,
                        dividerColor: Colors.transparent,
                        tabs: const [
                          Tab(text: 'Toplam'),
                          Tab(text: 'Gidiş'),
                          Tab(text: 'Dönüş'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 280,
                      child: TabBarView(
                        children: [
                          _buildLegCostDetails(
                            context,
                            distanceKm: result.combined!.totalDistanceKm,
                            estimatedFuel: result.combined!.estimatedFuelL,
                            electricKwh: result.combined!.electricKwh,
                            petrolL: result.combined!.petrolL,
                            totalCost: result.combined!.totalCostTL,
                            cityKm: result.outbound.cityKm + result.returnLeg!.cityKm,
                            highwayKm: result.outbound.highwayKm + result.returnLeg!.highwayKm,
                          ),
                          _buildLegCostDetails(
                            context,
                            distanceKm: result.outbound.totalDistanceKm,
                            estimatedFuel: result.outbound.estimatedFuelL,
                            electricKwh: result.outbound.electricKwh,
                            petrolL: result.outbound.petrolL,
                            totalCost: result.outbound.totalCostTL,
                            cityKm: result.outbound.cityKm,
                            highwayKm: result.outbound.highwayKm,
                          ),
                          _buildLegCostDetails(
                            context,
                            distanceKm: result.returnLeg!.totalDistanceKm,
                            estimatedFuel: result.returnLeg!.estimatedFuelL,
                            electricKwh: result.returnLeg!.electricKwh,
                            petrolL: result.returnLeg!.petrolL,
                            totalCost: result.returnLeg!.totalCostTL,
                            cityKm: result.returnLeg!.cityKm,
                            highwayKm: result.returnLeg!.highwayKm,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Tek Yön Detayları
              Text(
                'Güzergah Detayları',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.mutedText,
                    ),
              ),
              const SizedBox(height: 12),
              _buildLegCostDetails(
                context,
                distanceKm: result.outbound.totalDistanceKm,
                estimatedFuel: result.outbound.estimatedFuelL,
                electricKwh: result.outbound.electricKwh,
                petrolL: result.outbound.petrolL,
                totalCost: result.outbound.totalCostTL,
                cityKm: result.outbound.cityKm,
                highwayKm: result.outbound.highwayKm,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCostHeader(BuildContext context, bool hasRoundTrip) {
    final scheme = Theme.of(context).colorScheme;
    final totalCost = hasRoundTrip ? result.combined!.totalCostTL : result.outbound.totalCostTL;
    final totalDistance = hasRoundTrip ? result.combined!.totalDistanceKm : result.outbound.totalDistanceKm;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.25),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'TAHMİNİ YOL MALİYETİ',
            style: TextStyle(color: scheme.onPrimary, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),
          const SizedBox(height: 10),
          Text(
            '₺${totalCost.toStringAsFixed(2)}',
            style: TextStyle(color: scheme.onPrimary, fontSize: 42, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.shadow.withValues(alpha: 0.26),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Toplam Mesafe: ${totalDistance.toStringAsFixed(1)} km',
              style: TextStyle(color: scheme.onPrimary, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          _buildDetailRow(
            context,
            icon: Icons.directions_car,
            label: 'Araç Bilgisi',
            value: brandAndModel,
          ),
          Divider(color: colors.border, height: 24),
          _buildDetailRow(
            context,
            icon: Icons.local_gas_station,
            label: 'Yakıt Birim Fiyatı',
            value: result.petrolPriceUsed != null
                ? 'Elektrik ₺${result.fuelPriceUsed.toStringAsFixed(2)}/kWh · Benzin ₺${result.petrolPriceUsed!.toStringAsFixed(2)}/L'
                : '₺${result.fuelPriceUsed.toStringAsFixed(2)} / L (veya kWh)',
          ),
          Divider(color: colors.border, height: 24),
          _buildDetailRow(
            context,
            icon: Icons.info_outline,
            label: 'Fiyat Kaynağı',
            value: result.fuelPriceSource == 'custom'
                ? 'Kullanıcı Girişi'
                : result.fuelPriceUpdatedAt != null
                    ? 'Sistem (${formatTrDate(result.fuelPriceUpdatedAt!)})'
                    : 'Sistem',
          ),
          if (result.fuelPriceStale) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: colors.onWarningSurface, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Kullanılan yakıt fiyatı güncel değil; tutar gerçek maliyetten farklı olabilir.',
                    style: TextStyle(color: colors.onWarningSurface, fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLegCostDetails(
    BuildContext context, {
    required double distanceKm,
    required double estimatedFuel,
    double? electricKwh,
    double? petrolL,
    required double totalCost,
    required double cityKm,
    required double highwayKm,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final cityRatio = distanceKm > 0 ? (cityKm / distanceKm) : 0.0;
    final highwayRatio = distanceKm > 0 ? (highwayKm / distanceKm) : 0.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stat Items Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                context,
                'Tüketim',
                electricKwh != null
                    // PHEV elektrik modu: menzil bitince benzine geçer
                    ? '${electricKwh.toStringAsFixed(1)} kWh'
                        '${(petrolL ?? 0) > 0 ? ' + ${petrolL!.toStringAsFixed(1)} L' : ''}'
                    : '${estimatedFuel.toStringAsFixed(1)} L/kWh',
              ),
              _buildStatItem(context, 'Mesafe', '${distanceKm.toStringAsFixed(1)} km'),
              _buildStatItem(context, 'Maliyet', '₺${totalCost.toStringAsFixed(2)}'),
            ],
          ),
          const SizedBox(height: 24),

          // Visual Segment Ratio Bar
          Text(
            'Yol Dağılım Oranı',
            style: TextStyle(color: colors.mutedText, fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (cityKm > 0)
                    Expanded(
                      flex: (cityKm * 1000).round(),
                      child: Container(color: scheme.secondary),
                    ),
                  if (highwayKm > 0)
                    Expanded(
                      flex: (highwayKm * 1000).round(),
                      child: Container(color: scheme.primary),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Ratio Legends
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: scheme.secondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Şehir İçi: ${cityKm.toStringAsFixed(1)} km (%${(cityRatio * 100).toStringAsFixed(0)})',
                    style: TextStyle(color: colors.mutedText, fontSize: 12),
                  ),
                ],
              ),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Şehir Dışı: ${highwayKm.toStringAsFixed(1)} km (%${(highwayRatio * 100).toStringAsFixed(0)})',
                    style: TextStyle(color: colors.mutedText, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Column(
      children: [
        Text(label, style: TextStyle(color: colors.mutedText, fontSize: 12)),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(color: scheme.onSurface, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Row(
      children: [
        Icon(icon, size: 20, color: scheme.primary),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: colors.mutedText, fontSize: 14)),
        const Spacer(),
        Text(value, style: TextStyle(color: scheme.onSurface, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _RouteMiniMap extends StatelessWidget {
  final List<LatLng> outboundGeometry;
  final List<LatLng> returnGeometry;

  const _RouteMiniMap({
    required this.outboundGeometry,
    required this.returnGeometry,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final allPoints = [...outboundGeometry, ...returnGeometry];
    if (allPoints.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.26),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: allPoints,
              padding: const EdgeInsets.all(32),
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.yolhesaplayici.mobile_app',
            ),
            PolylineLayer(
              polylines: [
                if (outboundGeometry.isNotEmpty)
                  Polyline(
                    points: outboundGeometry,
                    color: scheme.primary,
                    strokeWidth: 4.5,
                  ),
                if (returnGeometry.isNotEmpty)
                  Polyline(
                    points: returnGeometry,
                    color: scheme.secondary,
                    strokeWidth: 3.5,
                    pattern: StrokePattern.dashed(segments: const [10, 8]),
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                if (outboundGeometry.isNotEmpty)
                  Marker(
                    point: outboundGeometry.first,
                    width: 30,
                    height: 30,
                    child: Icon(Icons.my_location, color: scheme.primary, size: 24),
                  ),
                if (outboundGeometry.isNotEmpty)
                  Marker(
                    point: outboundGeometry.last,
                    width: 30,
                    height: 30,
                    child: Icon(Icons.location_pin, color: scheme.secondary, size: 28),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
