// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/app_notification.dart';
import '../utils/notification_text.dart';

/// Bildirim satırı; kaydırınca silinir. Okunmamış, nokta ve kalın başlıkla
/// belirtilir.
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.now,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.appColors;
    final text = notificationText(l10n, notification);
    final body = text.body;
    final unread = !notification.isRead;
    final (icon, color) = _icon(scheme, colors);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(notification.id),
        onDismissed: (_) => onDelete(),
        background: const _DeleteBackground(alignment: Alignment.centerLeft),
        secondaryBackground:
            const _DeleteBackground(alignment: Alignment.centerRight),
        child: Semantics(
          // Kaydıramayan ekran okuyucu kullanıcısı için.
          customSemanticsActions: {
            CustomSemanticsAction(label: l10n.delete): onDelete,
          },
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: onTap,
              leading: Icon(icon, color: color),
              title: Text(
                text.title,
                style: TextStyle(
                    fontWeight: unread ? FontWeight.w700 : FontWeight.w400),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (body != null) Text(body),
                  const SizedBox(height: 4),
                  Text(
                    notificationTimeText(l10n, notification.createdAt, now),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colors.mutedText),
                  ),
                ],
              ),
              trailing: unread
                  ? Icon(Icons.circle,
                      size: 10,
                      color: scheme.error,
                      semanticLabel: l10n.notificationUnread)
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  (IconData, Color) _icon(ColorScheme scheme, AppColors colors) {
    final payload = notification.payload;
    return switch (notification.type) {
      AppNotification.fuelPriceChange
          when (payload.newPrice ?? 0) < (payload.oldPrice ?? 0) =>
        (Icons.trending_down, colors.success),
      AppNotification.fuelPriceChange => (Icons.trending_up, scheme.primary),
      AppNotification.suggestionApproved => (
          Icons.check_circle_outline,
          colors.success
        ),
      AppNotification.suggestionRejected => (
          Icons.cancel_outlined,
          scheme.error
        ),
      _ => (Icons.notifications_outlined, colors.mutedText),
    };
  }
}

class _DeleteBackground extends StatelessWidget {
  final Alignment alignment;

  const _DeleteBackground({required this.alignment});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: scheme.error,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(Icons.delete_outline, color: scheme.onError),
    );
  }
}
