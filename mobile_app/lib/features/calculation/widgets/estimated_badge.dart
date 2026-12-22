// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Kesin olmayan değerin yanındaki "tahmini" rozeti.
class EstimatedBadge extends StatelessWidget {
  const EstimatedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.warningSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        AppLocalizations.of(context).estimated,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: colors.onWarningSurface),
      ),
    );
  }
}
