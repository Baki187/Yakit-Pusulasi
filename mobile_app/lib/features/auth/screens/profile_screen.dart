// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/admin_shortcuts.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../../notification/widgets/notification_bell.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/auth_controller.dart';
import '../providers/permission_provider.dart';
import '../widgets/auth_form.dart';
import 'change_password_screen.dart';

/// S17 Profil.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _refresh() async {
    try {
      await ref.read(authControllerProvider.notifier).refreshProfile();
    } on ApiException catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.logout,
      message: l10n.logoutConfirm,
      confirmLabel: l10n.logout,
    );
    if (!confirmed || !mounted) return;
    setState(() => _loggingOut = true);
    try {
      await ref.read(authControllerProvider.notifier).logout();
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  void _open(Widget screen) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final auth = ref.watch(authControllerProvider);
    if (auth is! AuthSignedIn) return const SizedBox();
    final profile = auth.profile;
    final shortcuts = adminShortcutsFor(ref.watch(permissionProvider));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabProfile),
        actions: const [NotificationBell()],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(l10n.displayName),
                    subtitle: Text(profile.displayName),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: l10n.editDisplayName,
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => _EditDisplayNameDialog(
                          initialValue: profile.displayName,
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.mail_outline),
                    title: Text(l10n.email),
                    subtitle: Text(profile.email),
                  ),
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: Text(l10n.role),
                    subtitle: Text(_roleLabel(l10n, profile.role)),
                  ),
                ],
              ),
            ),
            if (shortcuts.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.adminSection,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final shortcut in shortcuts)
                      ListTile(
                        leading: Icon(shortcut.icon),
                        title: Text(shortcut.label(l10n)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open(shortcut.screen(context)),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: Text(l10n.changePassword),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(const ChangePasswordScreen()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: Text(l10n.settings),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(const SettingsScreen()),
                  ),
                  ListTile(
                    enabled: !_loggingOut,
                    iconColor: scheme.error,
                    textColor: scheme.error,
                    leading: const Icon(Icons.logout),
                    title: Text(l10n.logout),
                    trailing: _loggingOut
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onTap: _logout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Rol adı yalnızca burada, gösterim için kullanılır.
  String _roleLabel(AppLocalizations l10n, String role) => switch (role) {
        'SUPER_ADMIN' => l10n.roleSuperAdmin,
        'ADMIN' => l10n.roleAdmin,
        _ => l10n.roleUser,
      };
}

class _EditDisplayNameDialog extends ConsumerStatefulWidget {
  final String initialValue;

  const _EditDisplayNameDialog({required this.initialValue});

  @override
  ConsumerState<_EditDisplayNameDialog> createState() =>
      _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState
    extends ConsumerState<_EditDisplayNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialValue);
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(_controller.text.trim());
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    return AlertDialog(
      title: Text(l10n.editDisplayName),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Form(
            key: _formKey,
            child: TextFormField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.displayName,
                errorMaxLines: 3,
              ),
              validator: (v) => AuthValidators.displayName(l10n, v),
              onFieldSubmitted: (_) => _save(),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              apiErrorText(l10n, error),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        SubmitButton(label: l10n.save, busy: _busy, onPressed: _save),
      ],
    );
  }
}
