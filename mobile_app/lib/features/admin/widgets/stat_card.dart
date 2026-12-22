// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Yönetim panelinin tek sayılık kartı.
class StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final String? detail;

  /// Verilirse kart dokunulabilir olur ve ok çıkar.
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = colors.mutedText;
    final locale = AppLocalizations.of(context).localeName;
    final detail = this.detail;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icon, size: 20, color: muted),
                    if (onTap != null)
                      Icon(Icons.chevron_right, size: 20, color: muted),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  NumberFormat.decimalPattern(locale).format(value),
                  style: theme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(label, style: theme.bodyMedium),
                if (detail != null)
                  Text(detail, style: theme.bodySmall?.copyWith(color: muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
