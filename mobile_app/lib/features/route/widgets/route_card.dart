// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../models/saved_route_summary.dart';

class RouteCard extends StatelessWidget {
  final SavedRouteSummary route;
  final VoidCallback onTap;

  const RouteCard({super.key, required this.route, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = theme.bodySmall?.copyWith(color: colors.mutedText);
    final lastUsedAt = route.lastUsedAt;
    final expiresIn = route.daysUntilExpiry(DateTime.now());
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
                      route.name,
                      style: theme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${route.originLabel} → ${route.destinationLabel}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (route.stopCount > 0)
                          l10n.routeStopCount(route.stopCount),
                        route.vehicleName ?? l10n.routeNoVehicle,
                      ].join(' · '),
                      style: muted,
                    ),
                    if (lastUsedAt != null)
                      Text(l10n.routeLastUsed(formatDate(l10n, lastUsedAt)),
                          style: muted),
                    if (expiresIn != null) _ExpiryWarning(days: expiresIn),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpiryWarning extends StatelessWidget {
  final int days;

  const _ExpiryWarning({required this.days});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final foreground = colors.onWarningSurface;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule, size: 16, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              AppLocalizations.of(context).routeExpiresIn(days),
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
