// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/route_cost_result.dart';
import '../models/toll_item.dart';
import '../utils/toll_lines.dart';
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
    final tariffDate = oldestTariffDate(result.tolls);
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
              _Note(text: l10n.resultTollsNotIncluded)
            else ...[
              if (tariffDate == null) ...[
                // Veri eksikken geçiş olmadığı söylenemez.
                if (!result.tollsPartial) _Note(text: l10n.resultTollsNone),
              ] else ...[
                ValueRow(
                  label: l10n.resultTolls,
                  value: formatMoney(l10n, result.tollCostTl),
                  estimated: hasEstimatedToll(result),
                ),
                for (final line in tollLines(result.tolls))
                  _TollRow(line: line),
                _Note(
                  text: '${l10n.tollTariffDateValue(
                    formatTariffDate(l10n, tariffDate),
                  )}\n${l10n.resultTollsMayDiffer}',
                ),
              ],
              if (result.tollsPartial)
                _Note(text: l10n.resultTollsPartial, warning: true),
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

/// Bir geçiş: tür simgesi, ad, tutar; otoyolda gidilen mesafe.
class _TollRow extends StatelessWidget {
  final TollLine line;

  const _TollRow({required this.line});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final distance = line.distanceKm;
    final (icon, type) = switch (line.type) {
      TollItem.bridge => (Icons.architecture, l10n.tollBridge),
      TollItem.tunnel => (Icons.subway_outlined, l10n.tollTunnel),
      _ => (Icons.add_road, l10n.tollHighway),
    };
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: colors.mutedText,
          semanticLabel: type,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ValueRow(
            label: line.times > 1
                ? l10n.resultTollTimes(line.name, '${line.times}')
                : line.name,
            value: formatMoney(l10n, line.amountTl),
            detail: distance == null ? null : formatKm(l10n, distance),
          ),
        ),
      ],
    );
  }
}

/// Simgeli açıklama; [warning] ise uyarı renginde.
class _Note extends StatelessWidget {
  final String text;
  final bool warning;

  const _Note({required this.text, this.warning = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final color = warning ? colors.onWarningSurface : colors.mutedText;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: warning ? const EdgeInsets.all(12) : null,
      decoration: warning
          ? BoxDecoration(
              color: colors.warningSurface,
              borderRadius: BorderRadius.circular(12),
            )
          : null,
      child: Row(
        children: [
          Icon(
            warning ? Icons.warning_amber_rounded : Icons.info_outline,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
