// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../providers/notification_providers.dart';
import '../screens/notifications_screen.dart';

/// Okunmamış sayısını gösteren zil; dokununca S16. Yetki yoksa görünmez.
class NotificationBell extends ConsumerWidget {
  static const int _maxShown = 9;

  /// Harita üstünde okunur kalması için yuvarlak zeminle çizilir.
  final bool onMap;

  const NotificationBell({super.key, this.onMap = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!hasPermission(ref, AppPermission.notificationOwnRead)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final count = ref.watch(unreadCountProvider);
    final bell = Tooltip(
      message: l10n.notificationsTitle,
      // Etiketi, sayıyla birlikte simge verir.
      excludeFromSemantics: true,
      child: IconButton(
        icon: Badge(
          isLabelVisible: count > 0,
          backgroundColor: scheme.error,
          textColor: scheme.onError,
          label: ExcludeSemantics(
            child: Text(
              count > _maxShown ? '$_maxShown+' : '$count',
              textScaler: TextScaler.noScaling,
            ),
          ),
          child: Icon(
            Icons.notifications_outlined,
            semanticLabel: count > 0
                ? l10n.notificationsUnread('$count')
                : l10n.notificationsTitle,
          ),
        ),
        onPressed: () => NotificationsScreen.open(context),
      ),
    );
    if (!onMap) return bell;
    return Material(
      color: scheme.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: bell,
    );
  }
}
