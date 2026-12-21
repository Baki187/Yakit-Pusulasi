// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_form.dart';

/// S18 Parola değiştir.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  bool _currentWrong = false;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(_current.text, _newPassword.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).passwordChanged),
      ));
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'INVALID_REQUEST' && e.fields.contains('currentPassword')) {
        setState(() => _currentWrong = true);
      } else {
        showApiErrorSnackBar(context, e, onRetry: _retry);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retry() {
    if (mounted) _submit();
  }

  String? _validateNew(AppLocalizations l10n, String? value) {
    final error = AuthValidators.newPassword(l10n, value);
    if (error != null) return error;
    return value == _current.text ? l10n.validationPasswordSame : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePassword)),
      body: AuthFormBody(
        children: [
          Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUnfocus,
            child: Column(
              children: [
                PasswordField(
                  controller: _current,
                  label: l10n.currentPassword,
                  serverError: _currentWrong ? l10n.currentPasswordWrong : null,
                  onChanged: (_) {
                    if (_currentWrong) setState(() => _currentWrong = false);
                  },
                  validator: (v) => AuthValidators.passwordRequired(l10n, v),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _newPassword,
                  label: l10n.newPassword,
                  helperText: l10n.passwordRule,
                  isNew: true,
                  validator: (v) => _validateNew(l10n, v),
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _repeat,
                  label: l10n.newPasswordRepeat,
                  isNew: true,
                  validator: (v) => v == _newPassword.text
                      ? null
                      : l10n.validationPasswordMismatch,
                  onSubmitted: _submit,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SubmitButton(
            label: l10n.changePassword,
            busy: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
