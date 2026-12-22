import 'dart:math';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../calculation/utils/trip_format.dart';
import '../models/monthly_fuel_summary.dart';

/// Aylık harcama çubukları; her çubukta tutar ve ay yazar.
class MonthlySpendChart extends StatelessWidget {
  static const double _barAreaHeight = 96;

  final List<MonthlyFuelSummary> months;

  const MonthlySpendChart({super.key, required this.months});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final highest =
        months.fold(0.0, (value, month) => max(value, month.totalCostTl));
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.monthlySpendTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final month in months)
                  Expanded(
                    child: _Bar(
                      month: month,
                      height: highest == 0
                          ? 0
                          : month.totalCostTl / highest * _barAreaHeight,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  /// Harcaması olmayan ayda taban çizgisi görünür.
  static const double _minHeight = 2;

  final MonthlyFuelSummary month;
  final double height;

  const _Bar({required this.month, required this.height});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final locale = l10n.localeName;
    // Dar sütunda kuruş yazılmaz; tam tutar ekran okuyucudadır.
    final amount = NumberFormat('#,##0', locale).format(month.totalCostTl);
    return Semantics(
      // Çubuklar tek etikette birleşmesin.
      container: true,
      label: l10n.monthlySpendBar(
        DateFormat.yMMMM(locale).format(month.month),
        formatMoney(l10n, month.totalCostTl),
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(locale == 'tr' ? '$amount ₺' : '₺$amount',
                  style: theme.textTheme.labelMedium),
            ),
            const SizedBox(height: 4),
            Container(
              height: max(height, _minHeight),
              decoration: BoxDecoration(
                color: height == 0
                    ? colors.border
                    : theme.colorScheme.primary,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                DateFormat.MMM(locale).format(month.month),
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: colors.mutedText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
