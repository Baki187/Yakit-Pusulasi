// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/providers.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../vehicle/models/user_vehicle.dart';
import 'route_result_screen.dart';

/// S11 Yakıt fiyatları: sistemdeki güncel fiyat listesi.
class FuelPriceScreen extends ConsumerWidget {
  const FuelPriceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fuelPricesTitle)),
      body: AsyncStateView<List<FuelPrice>>(
        value: ref.watch(fuelPricesProvider),
        isEmpty: (prices) => prices.isEmpty,
        empty: EmptyView(message: l10n.fuelPricesEmpty),
        onRetry: () => ref.invalidate(fuelPricesProvider),
        data: (prices) => Column(
          children: [
            if (prices.any((p) => p.stale))
              StatusBanner(message: l10n.fuelPricesStale),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(fuelPricesProvider);
                  try {
                    await ref.read(fuelPricesProvider.future);
                  } catch (_) {
                    // Hata, listenin üstünde şerit olarak gösterilir.
                  }
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: prices.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _FuelPriceCard(price: prices[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FuelPriceCard extends StatelessWidget {
  final FuelPrice price;

  const _FuelPriceCard({required this.price});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final updatedAt = price.updatedAt;
    final name = switch (price.fuelType) {
      'petrol' => l10n.fuelPetrol,
      'diesel' => l10n.fuelDiesel,
      'lpg' => l10n.fuelLpg,
      'electric' => l10n.fuelElectric,
      final other => other,
    };
    return Card(
      child: ListTile(
        leading: Icon(
          price.fuelType == 'electric'
              ? Icons.ev_station_outlined
              : Icons.local_gas_station_outlined,
          color: theme.colorScheme.primary,
        ),
        title: Text(name),
        subtitle: updatedAt == null
            ? null
            : Text(l10n.fuelPriceUpdated(formatTrDate(updatedAt))),
        trailing: Text(
          '${price.priceTl.toStringAsFixed(2)} ${price.unit}',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Yakıt fiyatı onay/düzenleme ekranı.
/// Hesaplama isteği göndermeden önce kullanıcı yakıt fiyatını
/// API'dan gelen değerle bırakabilir veya özel fiyat girebilir.
class RouteFuelPriceScreen extends ConsumerStatefulWidget {
  final LatLng origin;
  final LatLng destination;
  final UserVehicle vehicle;
  final bool roundTrip;

  const RouteFuelPriceScreen({
    super.key,
    required this.origin,
    required this.destination,
    required this.vehicle,
    required this.roundTrip,
  });

  @override
  ConsumerState<RouteFuelPriceScreen> createState() => _RouteFuelPriceScreenState();
}

class _RouteFuelPriceScreenState extends ConsumerState<RouteFuelPriceScreen> {
  final _priceController = TextEditingController();
  bool _useCustomPrice = false;
  bool _calculating = false;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Yakıt Fiyatı')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bilgi kartı
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rota Bilgisi',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _InfoRow(Icons.my_location, 'Kalkış',
                      '${widget.origin.latitude.toStringAsFixed(4)}, ${widget.origin.longitude.toStringAsFixed(4)}'),
                  _InfoRow(Icons.location_pin, 'Varış',
                      '${widget.destination.latitude.toStringAsFixed(4)}, ${widget.destination.longitude.toStringAsFixed(4)}'),
                  _InfoRow(Icons.swap_horiz, 'Tip',
                      widget.roundTrip ? 'Gidiş-Dönüş' : 'Tek Yön'),
                  _InfoRow(Icons.local_gas_station, 'Araç',
                      widget.vehicle.displayName),
                  _InfoRow(Icons.local_gas_station, 'Yakıt',
                      _fuelLabel(widget.vehicle.activeFuelType)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Sistemdeki güncel fiyat ve tarihi
            _buildSystemPrice(),
            const SizedBox(height: 16),

            // Özel fiyat seçeneği
            SwitchListTile(
              title: const Text('Özel Yakıt Fiyatı Gir'),
              subtitle: const Text('Kapalıysa yukarıdaki sistem fiyatı kullanılır'),
              value: _useCustomPrice,
              onChanged: (v) => setState(() => _useCustomPrice = v),
              contentPadding: EdgeInsets.zero,
            ),
            if (_useCustomPrice) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _priceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Fiyat (₺)',
                  suffixText: widget.vehicle.activeFuelType == 'electric'
                      ? '₺/kWh'
                      : '₺/L',
                  prefixIcon:
                      Icon(Icons.attach_money, color: colors.mutedText),
                ),
              ),
            ],

            const Spacer(),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _calculating ? null : _calculate,
                icon: _calculating
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: scheme.onSurface))
                    : const Icon(Icons.calculate_outlined),
                label:
                    Text(_calculating ? 'Hesaplanıyor...' : 'Maliyeti Hesapla'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _calculate() async {
    setState(() => _calculating = true);
    try {
      final customPriceText = _priceController.text.trim();
      double? customPrice;
      if (_useCustomPrice && customPriceText.isNotEmpty) {
        customPrice = double.tryParse(customPriceText.replaceAll(',', '.'));
      }

      final request = RouteCostRequest(
        originLat: widget.origin.latitude,
        originLon: widget.origin.longitude,
        destinationLat: widget.destination.latitude,
        destinationLon: widget.destination.longitude,
        trimId: widget.vehicle.trimId,
        activeFuelType: widget.vehicle.activeFuelType,
        customFuelPrice: customPrice,
        roundTrip: widget.roundTrip,
      );

      final repo = ref.read(calculationRepositoryProvider);
      final response = await repo.calculateRouteCost(request);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => RouteResultScreen(
              result: response,
              brandAndModel: widget.vehicle.displayName,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showApiErrorSnackBar(context, e, onRetry: () {
          if (mounted) _calculate();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _calculating = false);
      }
    }
  }

  /// Seçili yakıt türü için sistemdeki fiyatı, güncellenme tarihini
  /// ve fiyat eskiyse uyarıyı gösterir.
  Widget _buildSystemPrice() {
    final colors = context.appColors;
    final pricesAsync = ref.watch(fuelPricesProvider);
    final fuelType = widget.vehicle.activeFuelType;

    return pricesAsync.when(
      loading: () => const LinearProgressIndicator(minHeight: 2),
      error: (_, __) => Text(
        'Sistem fiyatı alınamadı. Özel fiyat girebilirsiniz.',
        style: TextStyle(color: colors.onWarningSurface),
      ),
      data: (prices) {
        final matches = prices.where((p) => p.fuelType == fuelType);
        if (matches.isEmpty) {
          return Text(
            'Bu yakıt türü için sistemde fiyat yok. Lütfen özel fiyat girin.',
            style: TextStyle(color: colors.onWarningSurface),
          );
        }
        final price = matches.first;
        final dateText = price.updatedAt != null
            ? formatTrDate(price.updatedAt!)
            : 'bilinmiyor';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sistem fiyatı: ${price.priceTl.toStringAsFixed(2)} ${price.unit}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text('Son güncelleme: $dateText',
                style: TextStyle(color: colors.mutedText)),
            if (price.stale) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.warningSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.onWarningSurface),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: colors.onWarningSurface),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Bu fiyat güncel olmayabilir. Doğru sonuç için güncel '
                        'pompa fiyatını "Özel Yakıt Fiyatı" ile girin.',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  String _fuelLabel(String t) {
    const map = {
      'diesel': 'Dizel',
      'petrol': 'Benzin',
      'lpg': 'LPG',
      'electric': 'Elektrik'
    };
    return map[t] ?? t;
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 8),
          Text('$label: ',
              style: TextStyle(color: colors.mutedText, fontSize: 13)),
          Expanded(
            child: Text(value,
                style:
                    TextStyle(color: scheme.onSurface, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
