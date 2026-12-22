// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/route_cost_result.dart';
import '../utils/trip_format.dart';
import 'value_row.dart';

/// Yakıt, geçiş ücretleri ve toplam.
class CostBreakdownCard extends StatelessWidget {
  final RouteCostResult result;

  const CostBreakdownCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.resultBreakdown, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ValueRow(
              label: l10n.resultFuel,
              value: formatMoney(l10n, result.fuelCostTl),
            ),
            if (!result.tollsIncluded)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 20, color: colors.mutedText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.resultTollsNotIncluded,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: colors.mutedText),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              ValueRow(
                label: l10n.resultTolls,
                value: formatMoney(l10n, result.tollCostTl),
                estimated: hasEstimatedToll(result),
              ),
              for (final toll in result.tolls)
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: ValueRow(
                    label: toll.name,
                    value: formatMoney(l10n, toll.amountTl),
                    estimated: toll.estimated,
                  ),
                ),
            ],
            const Divider(),
            ValueRow(
              label: l10n.resultTotal,
              value: formatMoney(l10n, result.totalCostTl),
              emphasized: true,
            ),
          ],
        ),
      ),
    );
  }
}
