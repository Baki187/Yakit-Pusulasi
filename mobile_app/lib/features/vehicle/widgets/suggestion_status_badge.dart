// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/vehicle_suggestion.dart';

/// Öneri durumu: simge ve metin birlikte.
class SuggestionStatusBadge extends StatelessWidget {
  final String status;

  const SuggestionStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final (label, icon, color) = switch (status) {
      VehicleSuggestion.approved => (
          l10n.suggestionApproved,
          Icons.check_circle_outline,
          colors.success,
        ),
      VehicleSuggestion.rejected => (
          l10n.suggestionRejected,
          Icons.cancel_outlined,
          scheme.error,
        ),
      _ => (l10n.suggestionPending, Icons.schedule, scheme.primary),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.labelMedium),
        ),
      ],
    );
  }
}
