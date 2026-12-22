import 'dart:math';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/admin_stats.dart';

/// Gün başına bir çubuk; dokunulan günün tarihi ve sayısı üstte yazar.
class DailyCalculationsChart extends StatefulWidget {
  /// Eskiden yeniye.
  final List<DailyCount> days;

  const DailyCalculationsChart({super.key, required this.days});

  @override
  State<DailyCalculationsChart> createState() => _DailyCalculationsChartState();
}

class _DailyCalculationsChartState extends State<DailyCalculationsChart> {
  static const double _barAreaHeight = 120;

  /// Hesaplaması olmayan günde taban çizgisi görünür.
  static const double _minHeight = 2;

  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: colors.mutedText);
    final days = widget.days;
    final highest = days.fold(0, (value, day) => max(value, day.count));
    if (highest == 0) return Text(l10n.statsEmpty, style: muted);

    String text(DailyCount day) => l10n.statsBar(
        DateFormat.MMMMd(l10n.localeName).format(day.date), day.count);
    // Dönem değişince seçilen gün listede olmayabilir.
    final selected = days.where((day) => day.date == _selected).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Aynı bilgi çubukların kendi etiketindedir.
        ExcludeSemantics(
          child: selected == null
              ? Text(l10n.statsBarHint, style: muted)
              : Text(text(selected), style: theme.textTheme.titleSmall),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: _barAreaHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final day in days)
                Expanded(
                  child: Semantics(
                    // Çubuklar tek etikette birleşmesin.
                    container: true,
                    label: text(day),
                    child: GestureDetector(
                      key: ValueKey(day.date),
                      // Kısa çubukta da sütunun tamamına dokunulabilir.
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selected = day.date),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: max(
                              day.count / highest * _barAreaHeight, _minHeight),
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: day == selected
                                ? theme.colorScheme.secondary
                                : day.count == 0
                                    ? colors.border
                                    : theme.colorScheme.primary,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(3)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in {
                days.first,
                days[days.length ~/ 2],
                days.last,
              })
                Flexible(
                  child: Text(
                    DateFormat.MMMd(l10n.localeName).format(day.date),
                    style: muted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
