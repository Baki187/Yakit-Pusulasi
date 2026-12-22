// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../calculation/utils/trip_format.dart';
import '../models/toll_point.dart';
import '../models/toll_tariff.dart';

/// Tarife satırı; pasif kayıt soluk yazılır ve "Pasif" etiketi taşır.
class TollTile extends StatelessWidget {
  final TollTariff tariff;
  final VoidCallback onTap;
  final ValueChanged<bool> onActiveChanged;

  const TollTile({
    super.key,
    required this.tariff,
    required this.onTap,
    required this.onActiveChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final tariff = this.tariff;
    final faded = tariff.active ? null : colors.mutedText;
    final (icon, type) = switch (tariff) {
      TollPoint(type: TollPoint.tunnel) => (
          Icons.subway_outlined,
          l10n.tollTunnel,
        ),
      TollPoint() => (Icons.architecture, l10n.tollBridge),
      _ => (Icons.add_road, l10n.tollHighway),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        leading: Icon(icon, color: faded, semanticLabel: type),
        title: Text(tariff.name, style: TextStyle(color: faded)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formatMoney(l10n, tariff.priceTl),
                  style: theme.titleMedium?.copyWith(color: faded),
                ),
                if (!tariff.active) const _InactiveBadge(),
              ],
            ),
            Text(
              l10n.tollTariffDateValue(
                  formatTariffDate(l10n, tariff.tariffDate)),
              style: theme.bodySmall?.copyWith(color: colors.mutedText),
            ),
          ],
        ),
        trailing: Semantics(
          label: l10n.tollActiveOf(tariff.name),
          child: Switch(value: tariff.active, onChanged: onActiveChanged),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _InactiveBadge extends StatelessWidget {
  const _InactiveBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        AppLocalizations.of(context).tollInactive,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}
