import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../notification/widgets/notification_bell.dart';
import '../../settings/screens/settings_screen.dart';
import '../models/saved_route.dart';
import '../providers/saved_routes_provider.dart';
import '../widgets/route_card.dart';
import 'route_detail_screen.dart';

/// S12 Kayıtlı rotalar.
class SavedRoutesScreen extends ConsumerStatefulWidget {
  const SavedRoutesScreen({super.key});

  @override
  ConsumerState<SavedRoutesScreen> createState() => _SavedRoutesScreenState();
}

class _SavedRoutesScreenState extends ConsumerState<SavedRoutesScreen> {
  static const Duration _debounce = Duration(milliseconds: 400);

  final _searchController = TextEditingController();
  Timer? _debounceTimer;
  String _query = '';

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounceTimer?.cancel();
    final query = text.trim();
    // Temizle düğmesi yazarken de güncellenir.
    setState(() {
      if (query.isEmpty) _query = '';
    });
    if (query.isEmpty) return;
    _debounceTimer = Timer(_debounce, () => setState(() => _query = query));
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(savedRoutesProvider(_query));
      await ref.read(savedRoutesProvider(_query).future);
    } catch (_) {
      // Hata, listenin üstünde şerit olarak gösterilir.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = savedRoutesProvider(_query);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.routesTitle),
        actions: const [NotificationBell()],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(RouteDraft.maxNameLength),
                ],
                decoration: InputDecoration(
                  hintText: l10n.routesSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          tooltip: l10n.clear,
                          onPressed: _clearSearch,
                        ),
                ),
              ),
            ),
            Expanded(
              child: AsyncStateView(
                key: ValueKey(_query),
                value: ref.watch(provider),
                onRetry: () => ref.invalidate(provider),
                data: (routes) => RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      const _RetentionInfo(),
                      if (routes.isEmpty)
                        EmptyView(
                          message: _query.isEmpty
                              ? l10n.routesEmpty
                              : l10n.routesSearchEmpty,
                        ),
                      for (final route in routes)
                        RouteCard(
                          key: ValueKey(route.id),
                          route: route,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RouteDetailScreen(routeId: route.id),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Saklama süresi; dokununca S19. Süre sınırsızsa gösterilmez.
class _RetentionInfo extends ConsumerWidget {
  const _RetentionInfo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final period = switch (ref.watch(routeRetentionProvider)) {
      '1m' => l10n.retention1m,
      '3m' => l10n.retention3m,
      '12m' => l10n.retention12m,
      _ => null,
    };
    if (period == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.accentSurface,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        iconColor: colors.onAccentSurface,
        textColor: colors.onAccentSurface,
        leading: const Icon(Icons.info_outline),
        title: Text(l10n.routesRetention(period)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
        ),
      ),
    );
  }
}
