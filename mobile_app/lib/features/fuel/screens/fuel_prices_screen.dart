// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../models/fuel_price.dart';
import '../providers/fuel_price_providers.dart';
import '../widgets/fuel_price_card.dart';
import '../widgets/stale_price_banner.dart';

/// S11 Yakıt fiyatları. Misafirde sekme; S04 ve S06'dan sayfa olarak açılır.
class FuelPricesScreen extends ConsumerWidget {
  const FuelPricesScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const FuelPricesScreen()),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fuelPricesTitle)),
      body: SafeArea(
        child: AsyncStateView<List<FuelPrice>>(
          value: ref.watch(fuelPricesProvider),
          isEmpty: (prices) => prices.isEmpty,
          empty: EmptyView(message: l10n.fuelPricesEmpty),
          onRetry: () => ref.invalidate(fuelPricesProvider),
          data: (prices) => Column(
            children: [
              StalePriceBanner(prices: prices),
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
                    itemBuilder: (_, i) => FuelPriceCard(price: prices[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
