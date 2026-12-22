// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/admin_stats.dart';

/// En çok kullanılan araçlar, sıra numarası ve hesaplama sayısıyla.
class TopVehiclesList extends StatelessWidget {
  final List<TopVehicle> vehicles;

  const TopVehiclesList({super.key, required this.vehicles});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = theme.bodySmall?.copyWith(color: colors.mutedText);
    if (vehicles.isEmpty) return Text(l10n.statsEmpty, style: muted);
    final format = NumberFormat.decimalPattern(l10n.localeName);
    return Column(
      children: [
        for (final (i, vehicle) in vehicles.indexed)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text('${i + 1}.', style: theme.titleSmall),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(vehicle.title, style: theme.bodyLarge),
                        if (vehicle.detail.isNotEmpty)
                          Text(vehicle.detail, style: muted),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(format.format(vehicle.count), style: theme.titleMedium),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
