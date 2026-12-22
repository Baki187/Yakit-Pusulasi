import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../models/vehicle_suggestion.dart';
import '../services/suggestion_api.dart';

final mySuggestionsProvider =
    FutureProvider.autoDispose<List<VehicleSuggestion>>((ref) {
  ref.watch(signedInUserIdProvider);
  return ref.watch(suggestionApiProvider).mySuggestions();
});

/// Yönetici listesinin durum filtresi; adlar `status` parametresidir.
enum SuggestionFilter { pending, approved, rejected, all }

class AdminSuggestionList {
  final List<VehicleSuggestion> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;

  const AdminSuggestionList({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
  });

  AdminSuggestionList withLoadingMore(bool value) => AdminSuggestionList(
        items: items,
        page: page,
        hasMore: hasMore,
        loadingMore: value,
      );
}

final adminSuggestionsProvider = AsyncNotifierProvider.autoDispose
    .family<AdminSuggestionsNotifier, AdminSuggestionList, SuggestionFilter>(
        AdminSuggestionsNotifier.new);

class AdminSuggestionsNotifier extends AutoDisposeFamilyAsyncNotifier<
    AdminSuggestionList, SuggestionFilter> {
  static const int pageSize = 20;

  /// Liste yenilenince veya ekran kapanınca artar; süren isteğin geç gelen
  /// yanıtı böylece yok sayılır.
  int _generation = 0;

  @override
  Future<AdminSuggestionList> build(SuggestionFilter arg) async {
    ref.onDispose(() => _generation++);
    ref.watch(signedInUserIdProvider);
    final first = await _fetch(0);
    return AdminSuggestionList(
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
    state = AsyncData(current.withLoadingMore(true));
    try {
      final next = await _fetch(current.page + 1);
      if (generation != _generation) return;
      // Araya yeni öneri girdiyse sayfalar kayar; aynı öneri iki kez eklenmez.
      final known = {for (final item in current.items) item.id};
      state = AsyncData(AdminSuggestionList(
        items: [
          ...current.items,
          for (final item in next.items)
            if (!known.contains(item.id)) item,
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

  Future<SuggestionPage> _fetch(int page) => ref
      .read(suggestionApiProvider)
      .list(status: arg.name, page: page, size: pageSize);
}
