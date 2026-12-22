// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../models/admin_tolls.dart';
import '../models/toll_point.dart';
import '../models/toll_road.dart';
import '../models/toll_tariff.dart';
import '../providers/toll_providers.dart';
import '../utils/toll_format.dart';
import '../widgets/toll_tile.dart';
import 'toll_point_form_screen.dart';
import 'toll_road_form_screen.dart';

/// S28 Geçiş tarifeleri (`TOLL_EDIT`).
class AdminTollsScreen extends StatelessWidget {
  const AdminTollsScreen({super.key});

  @override
  Widget build(BuildContext context) => _gated(const _TollList());
}

Widget _gated(Widget child) =>
    PermissionGate(permission: AppPermission.tollEdit, child: child);

class _TollList extends ConsumerStatefulWidget {
  const _TollList();

  @override
  ConsumerState<_TollList> createState() => _TollListState();
}

class _TollListState extends ConsumerState<_TollList> {
  final _search = TextEditingController();

  /// İsteği süren satırlar; aynı satır için ikinci istek atılmaz.
  final Set<(Type, int?)> _pending = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Widget form) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => _gated(form)),
      );

  Future<void> _add() async {
    final form = await showModalBottomSheet<Widget>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => const _AddSheet(),
    );
    if (form != null && mounted) _open(form);
  }

  Future<void> _setActive(TollTariff tariff, bool active) async {
    final key = (tariff.runtimeType, tariff.id);
    if (!_pending.add(key)) return;
    try {
      await ref.read(adminTollsProvider.notifier).setActive(tariff, active);
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    } finally {
      _pending.remove(key);
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(adminTollsProvider);
      await ref.read(adminTollsProvider.future);
    } catch (_) {
      // Hata, listenin üstünde şerit olarak gösterilir.
    }
  }

  List<Widget> _section<T extends TollTariff>(
    AppLocalizations l10n,
    String title,
    List<T> tariffs,
    Widget Function(T tariff) form,
  ) {
    final query = foldForSearch(_search.text.trim());
    final visible = [
      for (final tariff in tariffs)
        if (foldForSearch(tariff.name).contains(query)) tariff,
    ];
    if (visible.isEmpty && query.isNotEmpty) return const [];
    final theme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Semantics(
          header: true,
          child: Text(title, style: theme.titleMedium),
        ),
      ),
      if (visible.isEmpty)
        Text(
          l10n.tollsEmpty,
          style: theme.bodyMedium?.copyWith(color: colors.mutedText),
        ),
      for (final tariff in visible)
        TollTile(
          key: ValueKey((T, tariff.id)),
          tariff: tariff,
          onTap: () => _open(form(tariff)),
          onActiveChanged: (active) => _setActive(tariff, active),
        ),
    ];
  }

  Widget _list(AppLocalizations l10n, AdminTolls tolls) {
    final rows = [
      ..._section<TollPoint>(l10n, l10n.tollPointsSection, tolls.points,
          (point) => TollPointFormScreen(point: point)),
      ..._section<TollRoad>(l10n, l10n.tollRoadsSection, tolls.roads,
          (road) => TollRoadFormScreen(road: road)),
    ];
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Altta "Ekle" düğmesinin yeri.
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: tolls.isEmpty
            ? [EmptyView(message: l10n.tollsEmpty)]
            : rows.isEmpty
                ? [EmptyView(message: l10n.searchEmpty)]
                : rows,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminTollsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(l10n.tollAdd),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.tollsSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          tooltip: l10n.clear,
                          onPressed: () => setState(_search.clear),
                        ),
                ),
              ),
            ),
            Expanded(
              child: AsyncStateView<AdminTolls>(
                value: ref.watch(adminTollsProvider),
                onRetry: () => ref.invalidate(adminTollsProvider),
                data: (tolls) => _list(l10n, tolls),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eklenecek tarifenin türü; seçilen form döner.
class _AddSheet extends StatelessWidget {
  const _AddSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (icon, label, form) in <(IconData, String, Widget)>[
            (
              Icons.architecture,
              l10n.tollPointKind,
              const TollPointFormScreen(),
            ),
            (Icons.add_road, l10n.tollHighway, const TollRoadFormScreen()),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(context, form),
            ),
        ],
      ),
    );
  }
}
