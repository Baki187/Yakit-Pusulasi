import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config_provider.dart';
import '../../auth/providers/auth_controller.dart';
import '../models/admin_stats.dart';
import '../models/admin_user.dart';
import '../models/app_setting.dart';
import '../models/audit_log.dart';
import '../services/admin_api.dart';

/// Seçilebilen istatistik dönemleri, gün.
const List<int> statsPeriods = [7, 30];

final statsPeriodProvider =
    StateProvider.autoDispose<int>((ref) => statsPeriods.last);

/// Dönem değişince yeni sayılar gelene kadar öncekiler görünür kalır.
final adminStatsProvider = FutureProvider.autoDispose<AdminStats>((ref) {
  ref.watch(signedInUserIdProvider);
  return ref.watch(adminApiProvider).stats(ref.watch(statsPeriodProvider));
});

class PagedList<T> {
  final List<T> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;

  const PagedList({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
  });
}

/// Filtreye ([F]) göre sayfa sayfa yüklenen yönetim listesi.
abstract class _PagedNotifier<T, F>
    extends AutoDisposeFamilyAsyncNotifier<PagedList<T>, F> {
  static const int pageSize = 20;

  /// Liste yenilenince veya ekran kapanınca artar; süren isteğin geç gelen
  /// yanıtı böylece yok sayılır.
  int _generation = 0;

  Future<AdminPage<T>> fetch(int page);

  int idOf(T item);

  @override
  Future<PagedList<T>> build(F arg) async {
    ref.onDispose(() => _generation++);
    ref.watch(signedInUserIdProvider);
    final first = await fetch(0);
    return PagedList(
      items: first.items,
      page: 0,
      hasMore: first.totalPages > 1,
    );
  }

  /// Sonraki sayfayı ekler; hata çağırana iletilir, liste korunur.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    final generation = _generation;
    state = AsyncData(PagedList(
      items: current.items,
      page: current.page,
      hasMore: true,
      loadingMore: true,
    ));
    try {
      final next = await fetch(current.page + 1);
      if (generation != _generation) return;
      // Araya yeni kayıt girdiyse sayfalar kayar; aynı öğe iki kez eklenmez.
      final known = {for (final item in current.items) idOf(item)};
      state = AsyncData(PagedList(
        items: [
          ...current.items,
          for (final item in next.items)
            if (!known.contains(idOf(item))) item,
        ],
        page: next.page,
        hasMore: next.page + 1 < next.totalPages,
      ));
    } catch (_) {
      if (generation != _generation) return;
      state = AsyncData(current);
      rethrow;
    }
  }
}

/// Adlar `status` parametresidir; [all] gönderilmez.
enum UserStatusFilter { all, active, blocked }

typedef UserFilter = ({String query, UserStatusFilter status});

final adminUsersProvider = AsyncNotifierProvider.autoDispose
    .family<AdminUsersNotifier, PagedList<AdminUserSummary>, UserFilter>(
        AdminUsersNotifier.new);

class AdminUsersNotifier extends _PagedNotifier<AdminUserSummary, UserFilter> {
  @override
  Future<AdminPage<AdminUserSummary>> fetch(int page) =>
      ref.read(adminApiProvider).users(
            query: arg.query,
            status: arg.status == UserStatusFilter.all ? null : arg.status.name,
            page: page,
            size: _PagedNotifier.pageSize,
          );

  @override
  int idOf(AdminUserSummary item) => item.id;
}

final adminUserProvider =
    FutureProvider.autoDispose.family<AdminUserDetail, int>((ref, id) {
  ref.watch(signedInUserIdProvider);
  return ref.watch(adminApiProvider).user(id);
});

final adminUserActionsProvider =
    Provider<AdminUserActions>(AdminUserActions.new);

/// Kullanıcı işlemleri; sonrasında detay ve liste yenilenir. Hata çağırana
/// iletilir.
class AdminUserActions {
  final Ref _ref;

  AdminUserActions(this._ref);

  Future<void> setBlocked(int id, bool blocked) async {
    await _ref.read(adminApiProvider).setBlocked(id, blocked);
    _refresh(id);
  }

  Future<void> assignRole(int id, String role) async {
    await _ref.read(adminApiProvider).assignRole(id, role);
    _refresh(id);
  }

  void _refresh(int id) {
    _ref.invalidate(adminUserProvider(id));
    _ref.invalidate(adminUsersProvider);
  }
}

/// `null` alanlar filtrelenmez; tarihlerin ikisi de dahildir.
typedef AuditFilter = ({String? action, DateTime? from, DateTime? to});

final auditLogsProvider = AsyncNotifierProvider.autoDispose
    .family<AuditLogsNotifier, PagedList<AuditLog>, AuditFilter>(
        AuditLogsNotifier.new);

class AuditLogsNotifier extends _PagedNotifier<AuditLog, AuditFilter> {
  @override
  Future<AdminPage<AuditLog>> fetch(int page) =>
      ref.read(adminApiProvider).auditLogs(
            action: arg.action,
            from: arg.from,
            to: arg.to,
            page: page,
            size: _PagedNotifier.pageSize,
          );

  @override
  int idOf(AuditLog item) => item.id;
}

final adminSettingsProvider =
    AsyncNotifierProvider.autoDispose<AdminSettingsNotifier, List<AppSetting>>(
        AdminSettingsNotifier.new);

class AdminSettingsNotifier extends AutoDisposeAsyncNotifier<List<AppSetting>> {
  @override
  Future<List<AppSetting>> build() {
    ref.watch(signedInUserIdProvider);
    return ref.watch(adminApiProvider).settings();
  }

  /// Güncel listeyi döndürür; değişen sınırlar uygulamada hemen geçerli olur.
  /// Hata çağırana iletilir.
  Future<List<AppSetting>> save(Map<String, int> changes) async {
    // Ekran kapansa da istek tamamlanır.
    final link = ref.keepAlive();
    try {
      final settings = await ref.read(adminApiProvider).updateSettings(changes);
      state = AsyncData(settings);
      ref.invalidate(appConfigProvider);
      return settings;
    } finally {
      link.close();
    }
  }
}
