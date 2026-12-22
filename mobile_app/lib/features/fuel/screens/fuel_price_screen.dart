// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';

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
