// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../models/fuel_stats.dart';
import '../utils/fuel_log_format.dart';

/// `7,20 L/100 km`
String formatConsumption(
  AppLocalizations l10n,
  double value,
  String activeFuelType,
) =>
    '${formatDecimal(l10n, value)} '
    '${consumptionUnit(l10n, electric: activeFuelType == 'electric')}';

/// Gerçek tüketim: elektrik modundaki PHEV, veri yetersiz, değer ve öneri.
class RealConsumptionCard extends StatelessWidget {
  final UserVehicle vehicle;
  final FuelStats stats;

  /// Öneriyi araca uygular; yetki yoksa `null`, düğme çıkmaz.
  final VoidCallback? onApply;
  final bool applying;

  const RealConsumptionCard({
    super.key,
    required this.vehicle,
    required this.stats,
    this.onApply,
    this.applying = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.realConsumptionTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._content(context, l10n, theme),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final colors = context.appColors;
    final muted =
        theme.textTheme.bodyMedium?.copyWith(color: colors.mutedText);
    if (vehicle.trim.engineFuelType == 'phev' &&
        stats.activeFuelType == 'electric') {
      return [Text(l10n.realConsumptionPhevElectric, style: muted)];
    }
    final real = stats.realConsumption;
    if (real == null) {
      return [Text(l10n.realConsumptionInsufficient, style: muted)];
    }
    final difference = stats.differencePercent;
    return [
      Text(
        formatConsumption(l10n, real, stats.activeFuelType),
        style: theme.textTheme.headlineSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        l10n.realConsumptionBasis(
          stats.intervalCount,
          formatOdometer(l10n, stats.intervalDistanceKm),
        ),
        style: muted,
      ),
      if (difference != null) Text(_differenceText(l10n, difference)),
      if (stats.suggestApply && onApply != null) ...[
        const SizedBox(height: 12),
        FilledButton(
          onPressed: applying ? null : onApply,
          child: Text(l10n.realConsumptionApply),
        ),
      ],
    ];
  }

  static String _differenceText(AppLocalizations l10n, double difference) {
    if (difference == 0) return l10n.realConsumptionSame;
    final percent = formatDecimal(l10n, difference.abs());
    return difference > 0
        ? l10n.realConsumptionMore(percent)
        : l10n.realConsumptionLess(percent);
  }
}
