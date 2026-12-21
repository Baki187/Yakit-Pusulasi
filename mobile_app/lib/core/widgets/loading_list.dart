import 'package:flutter/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';

/// Liste ekranlarının yükleniyor görünümü: iskelet satırlar.
class LoadingList extends StatelessWidget {
  final int itemCount;

  const LoadingList({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => Container(
          height: 72,
          decoration: BoxDecoration(
            color: colors.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}
