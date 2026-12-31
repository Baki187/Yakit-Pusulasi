// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/permission_gate.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/auth_controller.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/utils/role_label.dart';
import '../../auth/widgets/auth_form.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../models/admin_user.dart';
import '../providers/admin_providers.dart';
import '../widgets/user_status_badge.dart';

/// S24 Kullanıcı detayı (`USER_VIEW`).
class AdminUserDetailScreen extends ConsumerWidget {
  final int userId;

  const AdminUserDetailScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PermissionGate(
        permission: AppPermission.userView,
        child: Consumer(builder: (context, ref, _) {
          final provider = adminUserProvider(userId);
          return Scaffold(
            appBar:
                AppBar(title: Text(AppLocalizations.of(context).adminUserTitle)),
            body: AsyncStateView<AdminUserDetail>(
              value: ref.watch(provider),
              onRetry: () => ref.invalidate(provider),
              data: (user) => AuthFormBody(
                children: [
                  _UserInfo(user: user),
                  const SizedBox(height: 8),
                  _UserActions(user: user),
                ],
              ),
            ),
          );
        }),
      );
}

class _UserInfo extends StatelessWidget {
  final AdminUserDetail user;

  const _UserInfo({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final createdAt = user.createdAt;
    final lastLoginAt = user.lastLoginAt;
    final rows = <(String, Widget)>[
      (l10n.displayName, Text(user.displayName)),
      (l10n.email, Text(user.email)),
      (l10n.role, Text(roleLabel(l10n, user.role))),
      (l10n.adminUserStatus, UserStatusBadge(status: user.status)),
      if (createdAt != null)
        (l10n.adminUserCreatedAt, Text(formatDate(l10n, createdAt))),
      (
        l10n.adminUserLastLogin,
        Text(lastLoginAt == null
            ? l10n.adminUserNeverSignedIn
            : formatDate(l10n, lastLoginAt)),
      ),
      (
        l10n.adminUserVehicles,
        Text(NumberFormat.decimalPattern(l10n.localeName)
            .format(user.vehicleCount)),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(color: colors.mutedText)),
                  value,
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Yetkiye göre engelleme ve rol seçimi; yönetilemeyen hedefte açıklama.
class _UserActions extends ConsumerStatefulWidget {
  final AdminUserDetail user;

  const _UserActions({required this.user});

  @override
  ConsumerState<_UserActions> createState() => _UserActionsState();
}

class _UserActionsState extends ConsumerState<_UserActions> {
  bool _busy = false;

  /// Hedef yönetilemiyorsa nedeni (authorization.md Bölüm 1.3). Hedefin rolü veridir;
  /// oturumdaki kullanıcı için yalnızca yetkiye bakılır.
  String? _lockedReason(AppLocalizations l10n, {required bool canAssignRole}) {
    final user = widget.user;
    if (user.id == ref.watch(signedInUserIdProvider)) {
      return l10n.adminUserLockedSelf;
    }
    if (user.role == AdminUserDetail.roleSuperAdmin) {
      return l10n.adminUserLockedOwner;
    }
    if (user.role != AdminUserDetail.roleUser && !canAssignRole) {
      return l10n.adminUserLockedAdmin;
    }
    return null;
  }

  Future<void> _run({
    required String title,
    required String message,
    required String confirmLabel,
    required String doneMessage,
    bool destructive = false,
    required Future<void> Function(AdminUserActions actions) action,
  }) async {
    if (_busy) return;
    final confirmed = await showConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      destructive: destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await action(ref.read(adminUserActionsProvider));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(doneMessage)));
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toggleBlocked(AppLocalizations l10n) {
    final user = widget.user;
    final block = !user.isBlocked;
    _run(
      title: block ? l10n.adminUserBlockTitle : l10n.adminUserUnblock,
      message: block
          ? l10n.adminUserBlockMessage(user.displayName)
          : l10n.adminUserUnblockMessage(user.displayName),
      confirmLabel: block ? l10n.adminUserBlock : l10n.adminUserUnblock,
      doneMessage: block ? l10n.adminUserBlocked : l10n.adminUserUnblocked,
      destructive: block,
      action: (actions) => actions.setBlocked(user.id, block),
    );
  }

  void _assignRole(AppLocalizations l10n, String role) {
    final user = widget.user;
    _run(
      title: l10n.adminUserRoleTitle,
      message: role == AdminUserDetail.roleAdmin
          ? l10n.adminUserMakeAdminMessage(user.displayName)
          : l10n.adminUserMakeUserMessage(user.displayName),
      confirmLabel: l10n.adminUserRoleTitle,
      doneMessage: l10n.adminUserRoleChanged,
      action: (actions) => actions.assignRole(user.id, role),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final user = widget.user;
    final canBlock = hasPermission(ref, AppPermission.userBlock);
    final canAssignRole = hasPermission(ref, AppPermission.roleAssign);
    if (!canBlock && !canAssignRole) return const SizedBox.shrink();

    final lockedReason = _lockedReason(l10n, canAssignRole: canAssignRole);
    if (lockedReason != null) {
      return Row(
        children: [
          Icon(Icons.lock_outline, color: colors.mutedText),
          const SizedBox(width: 12),
          Expanded(child: Text(lockedReason)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canAssignRole) ...[
          SegmentedButton<String>(
            segments: [
              for (final role in const [
                AdminUserDetail.roleUser,
                AdminUserDetail.roleAdmin,
              ])
                ButtonSegment(value: role, label: Text(roleLabel(l10n, role))),
            ],
            // Onaylanıp kaydedilene kadar mevcut rol seçili kalır.
            selected: {user.role},
            onSelectionChanged:
                _busy ? null : (roles) => _assignRole(l10n, roles.single),
          ),
          const SizedBox(height: 16),
        ],
        if (canBlock)
          OutlinedButton.icon(
            style: user.isBlocked
                ? null
                : OutlinedButton.styleFrom(foregroundColor: scheme.error),
            onPressed: _busy ? null : () => _toggleBlocked(l10n),
            icon: Icon(user.isBlocked ? Icons.lock_open : Icons.block),
            label: Text(
                user.isBlocked ? l10n.adminUserUnblock : l10n.adminUserBlock),
          ),
      ],
    );
  }
}
