// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// Açılıp kapanan "Eşleme ayarları" bölümü. Kapalıyken de alanlar formda
/// kalır; böylece doğrulanır ve değerleri kaybolmaz.
class TollMappingSection extends StatefulWidget {
  final bool initiallyOpen;
  final List<Widget> children;

  const TollMappingSection({
    super.key,
    required this.initiallyOpen,
    required this.children,
  });

  @override
  State<TollMappingSection> createState() => TollMappingSectionState();
}

class TollMappingSectionState extends State<TollMappingSection> {
  late bool _open = widget.initiallyOpen;

  void open() {
    if (!_open) setState(() => _open = true);
  }

  bool contains(FormFieldState<Object?> field) =>
      field.context.findAncestorStateOfType<TollMappingSectionState>() == this;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.tollMapping, style: theme.titleMedium),
            trailing: Icon(_open ? Icons.expand_less : Icons.expand_more),
            onTap: () => setState(() => _open = !_open),
          ),
        ),
        ExcludeFocus(
          excluding: !_open,
          child: Offstage(
            offstage: !_open,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.tollMappingHint,
                  style: theme.bodyMedium?.copyWith(color: colors.mutedText),
                ),
                const SizedBox(height: 16),
                ...widget.children,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
