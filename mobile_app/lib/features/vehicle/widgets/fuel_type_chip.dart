// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../utils/fuel_type_rules.dart';

/// Yakıt türü rozeti: renk, simge ve etiket birlikte.
class FuelTypeChip extends StatelessWidget {
  final String fuelType;

  const FuelTypeChip({super.key, required this.fuelType});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final color = switch (fuelType) {
      'diesel' => colors.chart2,
      'lpg' => colors.chart3,
      'electric' || 'phev' || 'hev' => colors.success,
      _ => scheme.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(fuelTypeIcon(fuelType), size: 16, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              fuelTypeLabel(AppLocalizations.of(context), fuelType),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ],
      ),
    );
  }
}
