// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum StatusBannerKind { info, warning, error }

/// Ekran üstü durum şeridi; anlam simge ve metinle birlikte verilir.
class StatusBanner extends StatelessWidget {
  final String message;
  final StatusBannerKind kind;

  const StatusBanner({
    super.key,
    required this.message,
    this.kind = StatusBannerKind.warning,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground, icon) = switch (kind) {
      StatusBannerKind.info => (
          colors.accentSurface,
          colors.onAccentSurface,
          Icons.info_outline,
        ),
      StatusBannerKind.warning => (
          colors.warningSurface,
          colors.onWarningSurface,
          Icons.warning_amber_rounded,
        ),
      StatusBannerKind.error => (
          scheme.error,
          scheme.onError,
          Icons.error_outline,
        ),
    };

    return Container(
      width: double.infinity,
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: foreground),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: TextStyle(color: foreground))),
        ],
      ),
    );
  }
}
