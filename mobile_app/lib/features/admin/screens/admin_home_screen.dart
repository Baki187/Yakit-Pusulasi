// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/admin_shortcuts.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../vehicle/screens/admin_suggestions_screen.dart';
import '../models/admin_stats.dart';
import '../providers/admin_providers.dart';
import '../widgets/daily_calculations_chart.dart';
import '../widgets/stat_card.dart';
import '../widgets/top_vehicles_list.dart';

/// S22 Yönetim paneli: istatistikler (`STATS_VIEW`) ve yetkiye göre kısayollar.
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(adminStatsProvider);
      await ref.read(adminStatsProvider.future);
    } catch (_) {
      // Hata, istatistiklerin üstünde şerit olarak gösterilir.
    }
  }

  /// Açılan ekran sayıları değiştirmiş olabilir (ör. engelleme, öneri onayı).
  Future<void> _open(BuildContext context, WidgetRef ref, Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (context.mounted) ref.invalidate(adminStatsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final permissions = ref.watch(permissionProvider);
    if (!canOpenAdminPanel(permissions)) {
      return Scaffold(
        appBar: AppBar(),
        body: const ErrorView(error: ApiException(code: 'FORBIDDEN')),
      );
    }
    final canSeeStats = permissions.contains(AppPermission.statsView);
    final shortcuts = adminShortcutsFor(permissions);
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (canSeeStats) ...[
          _StatsSection(
            onOpenSuggestions:
                permissions.contains(AppPermission.suggestionReview)
                    ? () => _open(context, ref, const AdminSuggestionsScreen())
                    : null,
          ),
          const SizedBox(height: 24),
        ],
        if (shortcuts.isNotEmpty) ...[
          Text(l10n.adminShortcuts,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final shortcut in shortcuts)
                  ListTile(
                    leading: Icon(shortcut.icon),
                    title: Text(shortcut.label(l10n)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(context, ref, shortcut.screen(context)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminPanelTitle)),
      body: SafeArea(
        child: canSeeStats
            ? RefreshIndicator(onRefresh: () => _refresh(ref), child: list)
            : list,
      ),
    );
  }
}

class _StatsSection extends ConsumerWidget {
  /// Yer tutucunun yüksekliği; liste içinde sınırlı alan gerekir.
  static const double _loadingHeight = 260;

  final VoidCallback? onOpenSuggestions;

  const _StatsSection({required this.onOpenSuggestions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(adminStatsProvider);
    final stats = value.valueOrNull;
    final error = value.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hata kısayolları ekran dışına itmesin diye şerit olarak gösterilir.
        if (error != null && !value.isLoading)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: StatusBanner(
              message: apiErrorText(l10n, error),
              kind: StatusBannerKind.error,
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(adminStatsProvider),
            ),
          ),
        if (stats != null)
          _content(context, ref, l10n, stats, loading: value.isLoading)
        else if (value.isLoading)
          SizedBox(
            height: _loadingHeight,
            // Kaydırma hareketi dıştaki listeye gider.
            child: IgnorePointer(
              child: AsyncStateView<AdminStats>(
                value: const AsyncLoading(),
                data: (_) => const SizedBox.shrink(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    AdminStats stats, {
    required bool loading,
  }) {
    final period = ref.watch(statsPeriodProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardRow(
          StatCard(
            icon: Icons.group_outlined,
            label: l10n.statsTotalUsers,
            value: stats.totalUsers,
            detail: l10n.statsNewUsers(stats.newUsersLast7Days),
          ),
          StatCard(
            icon: Icons.calculate_outlined,
            label: l10n.statsToday,
            value: stats.calculationsToday,
          ),
        ),
        const SizedBox(height: 12),
        _CardRow(
          StatCard(
            icon: Icons.block,
            label: l10n.statsBlocked,
            value: stats.blockedUsers,
          ),
          StatCard(
            icon: Icons.rate_review_outlined,
            label: l10n.statsPending,
            value: stats.pendingSuggestions,
            onTap: onOpenSuggestions,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            for (final days in statsPeriods)
              ChoiceChip(
                label: Text(l10n.statsPeriod(days)),
                selected: period == days,
                onSelected: (_) =>
                    ref.read(statsPeriodProvider.notifier).state = days,
              ),
          ],
        ),
        // Yer hep ayrılır ki içerik kaymasın.
        SizedBox(
          height: 8,
          child: loading ? const Center(child: LinearProgressIndicator()) : null,
        ),
        _Section(
          title: l10n.statsDaily,
          // Dönem yüklenen veriden yazılır; seçim henüz gelmemiş olabilir.
          subtitle:
              l10n.statsPeriodTotal(stats.days, stats.calculationsInPeriod),
          child: DailyCalculationsChart(days: stats.dailyCalculations),
        ),
        const SizedBox(height: 12),
        _Section(
          title: l10n.statsTopVehicles,
          child: TopVehiclesList(vehicles: stats.topVehicles),
        ),
      ],
    );
  }
}

/// Yan yana, aynı yükseklikte iki kart.
class _CardRow extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _CardRow(this.first, this.second);

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        ),
      );
}

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _Section({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.titleMedium),
            if (subtitle != null) Text(subtitle, style: theme.bodyMedium),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
