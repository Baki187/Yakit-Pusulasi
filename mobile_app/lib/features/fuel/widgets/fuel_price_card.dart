// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../calculation/utils/trip_format.dart';
import '../../vehicle/widgets/fuel_type_chip.dart';
import '../models/fuel_price.dart';

/// "Son güncelleme: 3 gün önce". Takvim gününe göredir; cihaz saati geriyse
/// "bugün" yazar.
String fuelPriceUpdatedText(AppLocalizations l10n, DateTime updatedAt) {
  final now = DateTime.now();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(
          DateTime.utc(updatedAt.year, updatedAt.month, updatedAt.day))
      .inDays;
  return l10n.fuelPriceUpdated(l10n.daysAgo(days < 0 ? 0 : days));
}

/// Yakıt rozeti, fiyat ve son güncelleme.
class FuelPriceCard extends StatelessWidget {
  final FuelPrice price;

  const FuelPriceCard({super.key, required this.price});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                FuelTypeChip(fuelType: price.fuelType),
                Text(
                  formatUnitPrice(l10n, price.priceTl, price.unit),
                  style: theme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              fuelPriceUpdatedText(l10n, price.updatedAt),
              style: theme.bodySmall?.copyWith(color: colors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}
