// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/widgets/auth_form.dart';
import '../providers/admin_providers.dart';

/// Filtreli yönetim listesi. Filtreler listeyle birlikte kayar; klavye açıkken
/// veya yatay ekranda listeye yer kalır.
class PagedListView<T> extends StatelessWidget {
  final Widget filters;

  /// Uygulanan filtre; değişince liste baştan gösterilir.
  final Object filterKey;
  final AsyncValue<PagedList<T>> value;
  final String emptyMessage;
  final Widget Function(T item) itemBuilder;
  final VoidCallback onRetry;

  /// Hatası burada yakalanır; listenin üstünde şerit olarak gösterilir.
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLoadMore;

  const PagedListView({
    super.key,
    required this.filters,
    required this.filterKey,
    required this.value,
    required this.emptyMessage,
    required this.itemBuilder,
    required this.onRetry,
    required this.onRefresh,
    required this.onLoadMore,
  });

  Future<void> _refresh() async {
    try {
      await onRefresh();
    } catch (_) {
      // Bkz. [onRefresh].
    }
  }

  Future<void> _loadMore(BuildContext context) async {
    try {
      await onLoadMore();
    } catch (e) {
      if (context.mounted) showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return NestedScrollView(
      headerSliverBuilder: (_, __) => [SliverToBoxAdapter(child: filters)],
      body: AsyncStateView(
        key: ValueKey(filterKey),
        value: value,
        isEmpty: (list) => list.items.isEmpty,
        empty: EmptyView(message: emptyMessage),
        onRetry: onRetry,
        data: (list) => RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: list.items.length + (list.hasMore ? 1 : 0),
            itemBuilder: (_, i) => i < list.items.length
                ? itemBuilder(list.items[i])
                : OutlinedButton(
                    onPressed:
                        list.loadingMore ? null : () => _loadMore(context),
                    child:
                        Text(list.loadingMore ? l10n.loading : l10n.loadMore),
                  ),
          ),
        ),
      ),
    );
  }
}
