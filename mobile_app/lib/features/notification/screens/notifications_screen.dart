import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../../fuel/providers/fuel_price_providers.dart';
import '../../fuel/screens/fuel_prices_screen.dart';
import '../../vehicle/screens/vehicle_selection_screen.dart';
import '../../vehicle/screens/vehicle_suggestion_screen.dart';
import '../models/app_notification.dart';
import '../providers/notification_providers.dart';
import '../widgets/notification_tile.dart';

/// S16 Bildirimler.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
      );

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  static const Duration _undoWindow = Duration(seconds: 4);

  // Ekran kapanırken `ref` ve `context` kullanılamaz; silme o zaman da biter.
  late final NotificationsNotifier _list;
  late final UnreadCountNotifier _unread;
  late ScaffoldMessengerState _messenger;
  late AppLocalizations _l10n;

  /// Geri alma süresi dolmamış silmeler.
  final Map<int, ScaffoldFeatureController<SnackBar, SnackBarClosedReason>>
      _undoable = {};
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _list = ref.read(notificationsProvider.notifier);
    _unread = ref.read(unreadCountProvider.notifier);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
    _l10n = AppLocalizations.of(context);
  }

  @override
  void dispose() {
    // Ekran geri dönmeden de kapanabilir (ör. oturum bitince). Widget ağacı
    // kapanırken provider değiştirilemediği için iş ertelenir.
    if (_undoable.isNotEmpty) Future.microtask(_commitAll);
    super.dispose();
  }

  /// Ekrandan çıkınca geri alma süresi beklenmez.
  Future<void> _commitAll() async {
    final pending = Map.of(_undoable);
    _undoable.clear();
    if (_messenger.mounted) {
      for (final snackBar in pending.values) {
        snackBar.close();
      }
    }
    await Future.wait([for (final id in pending.keys) _commit(id)]);
  }

  /// Rozet, silmeler bittikten sonraki sayıyı gösterir.
  Future<void> _onLeave() async {
    await _commitAll();
    await _unread.refresh();
  }

  Future<void> _refresh() async {
    unawaited(_unread.refresh());
    try {
      ref.invalidate(notificationsProvider);
      await ref.read(notificationsProvider.future);
    } catch (_) {
      // Hata, listenin üstünde şerit olarak gösterilir.
    }
  }

  Future<void> _loadMore() async {
    try {
      await _list.loadMore();
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _markAllRead() async {
    setState(() => _markingAll = true);
    try {
      await _list.markAllRead();
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _delete(AppNotification notification) {
    final id = notification.id;
    _list.remove(notification);
    _messenger.hideCurrentSnackBar();
    final snackBar = _messenger.showSnackBar(SnackBar(
      content: Text(_l10n.notificationDeleted),
      duration: _undoWindow,
      persist: false,
      action: SnackBarAction(
        label: _l10n.undo,
        onPressed: () {
          if (_undoable.remove(id) != null) _list.undoRemove(id);
        },
      ),
    ));
    _undoable[id] = snackBar;
    // Süre doldu ya da yerine başka bir bilgi geldi: artık geri alınamaz.
    snackBar.closed.then((_) {
      if (_undoable.remove(id) != null) _commit(id);
    });
  }

  Future<void> _commit(int id) async {
    try {
      await _list.commitRemove(id);
    } catch (e) {
      if (!_messenger.mounted) return;
      _messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(apiErrorText(_l10n, e))));
    }
  }

  void _open(AppNotification notification) {
    unawaited(_list.markRead(notification));
    switch (notification.type) {
      case AppNotification.fuelPriceChange:
        // Bellekteki fiyat, bildirilen değişiklikten eski olabilir.
        ref.invalidate(fuelPricesProvider);
        FuelPricesScreen.open(context);
      case AppNotification.suggestionApproved:
        _push(VehicleSelectionScreen(
            initialQuery: notification.payload.vehicleName));
      case AppNotification.suggestionRejected:
        _push(const VehicleSuggestionScreen());
    }
  }

  void _push(Widget screen) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notifications = ref.watch(notificationsProvider);
    final items = notifications.valueOrNull?.items ?? const [];
    // Okunmamışlar henüz yüklenmeyen sayfalarda da olabilir.
    final hasUnread =
        items.any((item) => !item.isRead) || ref.watch(unreadCountProvider) > 0;
    final now = ref.watch(notificationClockProvider)();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_onLeave());
      },
      child: _scaffold(l10n, notifications, hasUnread: hasUnread, now: now),
    );
  }

  Widget _scaffold(
    AppLocalizations l10n,
    AsyncValue<NotificationList> notifications, {
    required bool hasUnread,
    required DateTime now,
  }) {
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: l10n.notificationsMarkAllRead,
            onPressed: hasUnread && !_markingAll ? _markAllRead : null,
          ),
        ],
      ),
      body: SafeArea(
        child: AsyncStateView(
          value: notifications,
          onRetry: () => ref.invalidate(notificationsProvider),
          data: (list) => RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                if (list.items.isEmpty && !list.hasMore)
                  EmptyView(message: l10n.notificationsEmpty),
                for (final item in list.items)
                  NotificationTile(
                    key: ValueKey(item.id),
                    notification: item,
                    now: now,
                    onTap: () => _open(item),
                    onDelete: () => _delete(item),
                  ),
                if (list.hasMore)
                  OutlinedButton(
                    onPressed: list.loadingMore ? null : _loadMore,
                    child:
                        Text(list.loadingMore ? l10n.loading : l10n.loadMore),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
