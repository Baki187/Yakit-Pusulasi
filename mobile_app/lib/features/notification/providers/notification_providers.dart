import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_controller.dart';
import '../../auth/providers/permission_provider.dart';
import '../models/app_notification.dart';
import '../models/notification_preferences.dart';
import '../services/notification_api.dart';

/// Şimdiki zaman; testte sabitlenir.
final notificationClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);

/// Okunmamış bildirim sayısı. Girişte kendiliğinden istenir; yetki yoksa istek
/// atılmaz. Sayı alınamazsa 0 olur, hata gösterilmez.
final unreadCountProvider =
    NotifierProvider<UnreadCountNotifier, int>(UnreadCountNotifier.new);

class UnreadCountNotifier extends Notifier<int> {
  static const Duration minInterval = Duration(seconds: 60);

  bool _allowed = false;
  DateTime? _lastFetch;

  /// Oturum değişince artar; önceki oturumun geç gelen yanıtı yok sayılır.
  int _generation = 0;

  @override
  int build() {
    _generation++;
    _lastFetch = null;
    final userId = ref.watch(signedInUserIdProvider);
    _allowed = userId != null &&
        ref.watch(permissionProvider.select(
            (codes) => codes.contains(AppPermission.notificationOwnRead)));
    if (_allowed) Future.microtask(refresh);
    return 0;
  }

  /// Son istekten [minInterval] geçmediyse bir şey yapmaz.
  Future<void> refreshIfStale() async {
    final last = _lastFetch;
    final now = ref.read(notificationClockProvider)();
    if (last != null && now.difference(last).abs() < minInterval) return;
    await refresh();
  }

  Future<void> refresh() async {
    if (!_allowed) return;
    final generation = ++_generation;
    _lastFetch = ref.read(notificationClockProvider)();
    int count;
    try {
      count = await ref.read(notificationApiProvider).unreadCount();
    } catch (_) {
      count = 0;
      // Sonraki tetikleyici beklemeden yeniden denesin.
      if (generation == _generation) _lastFetch = null;
    }
    if (generation == _generation) state = count;
  }

  /// Listedeki işlemi yeni istek atmadan rozete yansıtır.
  void adjust(int delta) {
    final next = state + delta;
    state = next < 0 ? 0 : next;
  }
}

class NotificationList {
  final List<AppNotification> items;
  final bool hasMore;
  final bool loadingMore;

  const NotificationList({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
  });

  NotificationList copyWith({
    List<AppNotification>? items,
    bool? hasMore,
    bool? loadingMore,
  }) =>
      NotificationList(
        items: items ?? this.items,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
      );
}

/// Bildirimler, yeniden eskiye.
final notificationsProvider =
    AsyncNotifierProvider.autoDispose<NotificationsNotifier, NotificationList>(
        NotificationsNotifier.new);

class NotificationsNotifier extends AutoDisposeAsyncNotifier<NotificationList> {
  static const int pageSize = 20;

  /// Liste yenilenince veya ekran kapanınca artar; süren isteğin geç gelen
  /// yanıtı böylece yok sayılır.
  int _generation = 0;

  int? _userId;

  /// Listeden kalkan ama sunucudan henüz silinmeyen öğeler. Provider, silme
  /// bitene kadar ekran kapansa da yaşar.
  final Map<int, ({AppNotification item, KeepAliveLink link})> _removed = {};

  /// Silme isteği gönderilmiş öğeler; istek iki kez gitmez.
  final Set<int> _deleting = {};

  UnreadCountNotifier get _unread => ref.read(unreadCountProvider.notifier);

  @override
  Future<NotificationList> build() async {
    ref.onDispose(() => _generation++);
    final userId = ref.watch(signedInUserIdProvider);
    if (userId != _userId) {
      for (final removed in _removed.values) {
        removed.link.close();
      }
      _removed.clear();
      _deleting.clear();
      _userId = userId;
    }
    if (userId == null) {
      return const NotificationList(items: [], hasMore: false);
    }
    final first = await _fetch(0);
    return NotificationList(
      items: _visible(first.items),
      hasMore: first.totalPages > 1,
    );
  }

  List<AppNotification> _visible(List<AppNotification> items) => [
        for (final item in items)
          if (!_removed.containsKey(item.id)) item,
      ];

  /// Sonraki öğeleri ekler; hata çağırana iletilir, liste korunur.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    final generation = _generation;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      // Silinen öğeler sonraki sayfaları öne kaydırır; sayfa, sunucuda kalan
      // öğe sayısından bulunur ve tekrar gelen öğeler atlanır.
      final loaded = current.items.length + _removed.length;
      final next = await _fetch(loaded ~/ pageSize);
      if (generation != _generation) return;
      final items = state.requireValue.items;
      final known = {for (final item in items) item.id};
      state = AsyncData(NotificationList(
        items: [
          ...items,
          for (final item in _visible(next.items))
            if (!known.contains(item.id)) item,
        ],
        hasMore: next.page + 1 < next.totalPages,
      ));
    } catch (_) {
      if (generation != _generation) return;
      state = AsyncData(state.requireValue.copyWith(loadingMore: false));
      rethrow;
    }
  }

  /// Hemen okundu gösterir. İstek başarısız olursa öğe sessizce okunmamışa
  /// döner: kullanıcı o sırada başka bir ekrana geçmiştir.
  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    _setRead(notification.id, true);
    _unread.adjust(-1);
    final generation = _generation;
    try {
      await ref.read(notificationApiProvider).markRead(notification.id);
    } catch (_) {
      if (generation != _generation) return;
      _setRead(notification.id, false);
      _unread.adjust(1);
    }
  }

  /// Hata çağırana iletilir.
  Future<void> markAllRead() async {
    final generation = _generation;
    await ref.read(notificationApiProvider).markAllRead();
    if (generation == _generation) {
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(current.copyWith(
            items: [for (final item in current.items) item.withRead(true)]));
      }
      // Geri alınan öğe de okunmuş döner.
      for (final MapEntry(:key, :value) in _removed.entries.toList()) {
        _removed[key] = (item: value.item.withRead(true), link: value.link);
      }
    }
    await _unread.refresh();
  }

  /// Öğeyi yalnızca listeden kaldırır; ardından [undoRemove] veya
  /// [commitRemove] çağrılır.
  void remove(AppNotification notification) {
    final current = state.valueOrNull;
    if (current == null || _removed.containsKey(notification.id)) return;
    _removed[notification.id] = (item: notification, link: ref.keepAlive());
    state = AsyncData(current.copyWith(items: _visible(current.items)));
    if (!notification.isRead) _unread.adjust(-1);
  }

  void undoRemove(int id) {
    if (!_deleting.contains(id)) _restore(id);
  }

  /// Sunucudan siler. İstek başarısız olursa öğe geri gelir ve hata çağırana
  /// iletilir; öğe sunucuda zaten yoksa silinmiş sayılır.
  Future<void> commitRemove(int id) async {
    if (!_removed.containsKey(id) || !_deleting.add(id)) return;
    try {
      await ref.read(notificationApiProvider).delete(id);
      _removed.remove(id)?.link.close();
    } catch (e) {
      if (ApiException.from(e).statusCode == 404) {
        _removed.remove(id)?.link.close();
        return;
      }
      _restore(id);
      rethrow;
    } finally {
      _deleting.remove(id);
    }
  }

  void _restore(int id) {
    final removed = _removed.remove(id);
    if (removed == null) return;
    final item = removed.item;
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.copyWith(
        items: [
          for (final other in current.items)
            if (other.id != id) other,
          item,
        ]..sort((a, b) {
            final byDate = b.createdAt.compareTo(a.createdAt);
            return byDate != 0 ? byDate : b.id.compareTo(a.id);
          }),
      ));
    }
    if (!item.isRead) _unread.adjust(1);
    removed.link.close();
  }

  void _setRead(int id, bool value) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(items: [
      for (final item in current.items)
        item.id == id ? item.withRead(value) : item,
    ]));
  }

  Future<NotificationPage> _fetch(int page) =>
      ref.read(notificationApiProvider).list(page: page, size: pageSize);
}

final notificationPreferencesProvider = AsyncNotifierProvider.autoDispose<
    NotificationPreferencesNotifier,
    NotificationPreferences>(NotificationPreferencesNotifier.new);

class NotificationPreferencesNotifier
    extends AutoDisposeAsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() {
    ref.watch(signedInUserIdProvider);
    return ref.read(notificationApiProvider).preferences();
  }

  /// Değişikliği hemen gösterir; kaydedilemezse önceki değere döner ve hata
  /// çağırana iletilir.
  Future<void> setFuelPriceAlerts(bool value) async {
    final previous = state.requireValue;
    final next = NotificationPreferences(fuelPriceAlerts: value);
    // Ekran kapansa da istek tamamlanır.
    final link = ref.keepAlive();
    state = AsyncData(next);
    try {
      state = AsyncData(
          await ref.read(notificationApiProvider).updatePreferences(next));
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    } finally {
      link.close();
    }
  }
}
