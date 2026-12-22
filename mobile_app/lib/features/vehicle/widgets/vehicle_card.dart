// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/user_vehicle.dart';
import '../utils/vehicle_format.dart';
import 'fuel_type_chip.dart';

class VehicleCard extends StatelessWidget {
  final UserVehicle vehicle;
  final VoidCallback? onTap;
  final Widget? menu;

  const VehicleCard({super.key, required this.vehicle, this.onTap, this.menu});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    final muted =
        theme.textTheme.bodySmall?.copyWith(color: colors.mutedText);
    final consumption = vehicleConsumptionText(l10n, vehicle);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.displayName,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (vehicle.subDetails.isNotEmpty)
                      Text(vehicle.subDetails, style: muted),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FuelTypeChip(fuelType: vehicle.activeFuelType),
                        if (vehicle.isPrimary) const _PrimaryBadge(),
                      ],
                    ),
                    if (consumption != null) ...[
                      const SizedBox(height: 8),
                      Text(consumption, style: muted),
                    ],
                  ],
                ),
              ),
              if (menu != null) menu!,
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryBadge extends StatelessWidget {
  const _PrimaryBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, size: 16, color: scheme.onPrimaryContainer),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              AppLocalizations.of(context).vehiclePrimary,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: scheme.onPrimaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
