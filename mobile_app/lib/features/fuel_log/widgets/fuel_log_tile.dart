// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../calculation/utils/trip_format.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/fuel_type_chip.dart';
import '../models/fuel_log.dart';
import '../utils/fuel_log_format.dart';

class FuelLogTile extends StatelessWidget {
  final FuelLog log;
  final VoidCallback onTap;

  const FuelLogTile({super.key, required this.log, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = theme.bodySmall?.copyWith(color: colors.mutedText);
    final data = log.data;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(formatDate(l10n, data.fueledAt),
                        style: theme.titleSmall),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      formatMoney(l10n, data.totalCostTl),
                      textAlign: TextAlign.end,
                      style: theme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FuelTypeChip(fuelType: data.fuelType),
                  if (data.isFullTank) const _FullTankMark(),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                [
                  formatFuelAmount(l10n, data.liters, log.unit),
                  formatUnitPrice(l10n, log.unitPriceTl, log.unit),
                  formatOdometer(l10n, data.odometerKm),
                ].join(' · '),
                style: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullTankMark extends StatelessWidget {
  const _FullTankMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle_outline, size: 16, color: colors.success),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            AppLocalizations.of(context).fuelLogFullTank,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
      ],
    );
  }
}
