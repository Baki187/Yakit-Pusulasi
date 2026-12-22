// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'estimated_badge.dart';

/// Solda etiket, sağda kalın değer; sonuç kartlarının satırı.
class ValueRow extends StatelessWidget {
  final String label;
  final String value;
  final String? detail;
  final bool estimated;
  final bool emphasized;

  /// Verilirse satır dokunulabilir olur ve sağında ok çıkar.
  final VoidCallback? onTap;

  const ValueRow({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    this.estimated = false,
    this.emphasized = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final muted = colors.mutedText;
    final detail = this.detail;
    final style = emphasized ? theme.titleMedium : theme.bodyLarge;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(label, style: style),
                    if (estimated) const EstimatedBadge(),
                  ],
                ),
                if (detail != null)
                  Text(detail, style: theme.bodySmall?.copyWith(color: muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: style?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (onTap != null) Icon(Icons.chevron_right, color: muted),
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}
