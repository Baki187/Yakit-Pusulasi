import 'dart:math';
import 'package:flutter/widgets.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../models/fuel_price.dart';

/// Fiyatlardan biri eskiyse sarı şerit, değilse boş.
class StalePriceBanner extends StatelessWidget {
  final List<FuelPrice> prices;

  const StalePriceBanner({super.key, required this.prices});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final ages = [
      for (final price in prices)
        if (price.stale) now.difference(price.updatedAt).inDays,
    ];
    if (ages.isEmpty) return const SizedBox.shrink();
    // Eskime süresi bu yanıtta yoktur; eskiyen fiyatların en yenisinin yaşı
    // hepsi için doğrudur.
    final days = max(1, ages.reduce(min));
    return StatusBanner(
      message: AppLocalizations.of(context).fuelPricesStale(days),
    );
  }
}
