// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../calculation/utils/trip_format.dart';
import '../providers/saved_routes_provider.dart';

/// Haftalık kullanıma göre aylık tutar; gün veya hesaplama yoksa ne
/// yapılacağını yazar.
class MonthlyCostCard extends StatelessWidget {
  final int? daysPerWeek;

  /// Rotanın bu oturumdaki son hesaplaması.
  final RouteCalculation? calculation;

  const MonthlyCostCard({
    super.key,
    required this.daysPerWeek,
    required this.calculation,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final days = daysPerWeek;
    final calculation = this.calculation;
    final amount =
        days == null || calculation == null ? null : calculation.monthlyFor(days);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.monthlyCostTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (amount != null)
              Text(
                formatMoney(l10n, amount),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            Text(
              days == null
                  ? l10n.monthlyCostPickDays
                  : amount == null
                      ? l10n.monthlyCostCalculate
                      : l10n.monthlyCostBasis(days),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colors.mutedText),
            ),
            if (amount != null)
              Text(
                l10n.monthlyCostIncludes,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.mutedText),
              ),
          ],
        ),
      ),
    );
  }
}
