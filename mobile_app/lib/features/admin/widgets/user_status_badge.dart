// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/admin_user.dart';

/// Hesap durumu: simge ve metin birlikte.
class UserStatusBadge extends StatelessWidget {
  final String status;

  const UserStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final (label, icon, color) = status == AdminUserDetail.blocked
        ? (
            l10n.userStatusBlocked,
            Icons.block,
            Theme.of(context).colorScheme.error,
          )
        : (
            l10n.userStatusActive,
            Icons.check_circle_outline,
            colors.success,
          );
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
