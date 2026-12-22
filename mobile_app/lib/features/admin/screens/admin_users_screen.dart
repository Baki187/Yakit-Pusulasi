import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/utils/role_label.dart';
import '../models/admin_user.dart';
import '../providers/admin_providers.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/user_status_badge.dart';
import 'admin_user_detail_screen.dart';

/// S23 Kullanıcılar (`USER_VIEW`).
class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) => const PermissionGate(
        permission: AppPermission.userView,
        child: _UserListScreen(),
      );
}

class _UserListScreen extends ConsumerStatefulWidget {
  const _UserListScreen();

  @override
  ConsumerState<_UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends ConsumerState<_UserListScreen> {
  static const int _maxQueryLength = 100;
  static const Duration _debounce = Duration(milliseconds: 400);

  final _search = TextEditingController();
  Timer? _debounceTimer;
  UserFilter _filter = (query: '', status: UserStatusFilter.all);

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _debounceTimer?.cancel();
    // Temizle düğmesi yazarken de güncellenir.
    setState(() {});
    _debounceTimer = Timer(_debounce, () => _applyQuery(text));
  }

  void _applyQuery(String text) => setState(
      () => _filter = (query: text.trim(), status: _filter.status));

  void _clearSearch() {
    _debounceTimer?.cancel();
    _search.clear();
    _applyQuery('');
  }

  Widget _filters(AppLocalizations l10n) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              inputFormatters: [
                LengthLimitingTextInputFormatter(_maxQueryLength),
              ],
              decoration: InputDecoration(
                hintText: l10n.adminUsersSearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: l10n.clear,
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final status in UserStatusFilter.values)
                  ChoiceChip(
                    label: Text(switch (status) {
                      UserStatusFilter.all => l10n.filterAll,
                      UserStatusFilter.active => l10n.userStatusActive,
                      UserStatusFilter.blocked => l10n.userStatusBlocked,
                    }),
                    selected: _filter.status == status,
                    onSelected: (_) => setState(() =>
                        _filter = (query: _filter.query, status: status)),
                  ),
              ],
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = adminUsersProvider(_filter);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminUsersTitle)),
      body: SafeArea(
        child: PagedListView<AdminUserSummary>(
          filters: _filters(l10n),
          filterKey: _filter,
          value: ref.watch(provider),
          emptyMessage: l10n.adminUsersEmpty,
          onRetry: () => ref.invalidate(provider),
          onRefresh: () => ref.refresh(provider.future),
          onLoadMore: () => ref.read(provider.notifier).loadMore(),
          itemBuilder: (user) => _UserTile(user: user),
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final AdminUserSummary user;

  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(user.displayName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              children: [
                Text(roleLabel(l10n, user.role),
                    style: Theme.of(context).textTheme.labelMedium),
                UserStatusBadge(status: user.status),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => AdminUserDetailScreen(userId: user.id),
          ),
        ),
      ),
    );
  }
}
