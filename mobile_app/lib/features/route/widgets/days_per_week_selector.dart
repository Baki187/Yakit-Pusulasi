// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';

/// Haftada kaç gün: belirtilmedi veya 1–7.
class DaysPerWeekSelector extends StatelessWidget {
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;

  const DaysPerWeekSelector({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final days in [null, 1, 2, 3, 4, 5, 6, 7])
              ChoiceChip(
                label: Text(days == null ? l10n.notSpecified : '$days'),
                selected: value == days,
                onSelected: (_) {
                  if (value != days) onChanged(days);
                },
              ),
          ],
        ),
      ],
    );
  }
}
