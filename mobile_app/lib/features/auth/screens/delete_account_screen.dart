// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_form.dart';

/// S21 Hesabı sil; başarıda uygulama kökü giriş ekranını açar.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _acknowledged = false;
  bool _busy = false;
  bool _passwordWrong = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .deleteAccount(_password.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'INVALID_REQUEST' && e.fields.contains('password')) {
        setState(() => _passwordWrong = true);
      } else if (e.code == 'LAST_SUPER_ADMIN') {
        await _showLastSuperAdminDialog();
      } else {
        // Yıkıcı eylem: snackbar'dan tek dokunuşla yinelenmez.
        showApiErrorSnackBar(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showLastSuperAdminDialog() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(l10n.deleteAccount),
          content: Text(l10n.errorLastSuperAdmin),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.ok),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteAccount)),
      body: AuthFormBody(
        children: [
          Text(l10n.deleteAccountInfo, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final item in [
            l10n.deleteItemAccount,
            l10n.deleteItemVehicles,
            l10n.deleteItemRoutes,
            l10n.deleteItemFuelLogs,
            l10n.deleteItemNotifications,
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('• $item'),
            ),
          const SizedBox(height: 16),
          StatusBanner(message: l10n.deleteAccountWarning),
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            child: PasswordField(
              controller: _password,
              label: l10n.password,
              serverError: _passwordWrong ? l10n.passwordWrong : null,
              onChanged: (_) {
                if (_passwordWrong) setState(() => _passwordWrong = false);
              },
              validator: (v) => AuthValidators.passwordRequired(l10n, v),
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l10n.deleteAccountAcknowledge),
            value: _acknowledged,
            onChanged: _busy
                ? null
                : (value) => setState(() => _acknowledged = value ?? false),
          ),
          const SizedBox(height: 16),
          SubmitButton(
            label: l10n.deleteAccount,
            busy: _busy,
            destructive: true,
            onPressed: _acknowledged ? _submit : null,
          ),
        ],
      ),
    );
  }
}
