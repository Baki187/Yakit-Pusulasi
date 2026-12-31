// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';

/// Kimlik formlarının ortak doğrulama kuralları (authentication.md Bölüm 3).
class AuthValidators {
  AuthValidators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _digit = RegExp(r'\d');

  static String? email(AppLocalizations l10n, String? value) {
    final text = value?.trim() ?? '';
    final valid = text.length <= 254 && _email.hasMatch(text);
    return valid ? null : l10n.validationEmail;
  }

  static String? displayName(AppLocalizations l10n, String? value) {
    final length = value?.trim().length ?? 0;
    return length >= 2 && length <= 80 ? null : l10n.validationDisplayName;
  }

  static String? passwordRequired(AppLocalizations l10n, String? value) =>
      (value ?? '').isEmpty ? l10n.validationPasswordRequired : null;

  static String? newPassword(AppLocalizations l10n, String? value) {
    final text = value ?? '';
    final valid = text.length >= 8 &&
        text.length <= 72 &&
        _letter.hasMatch(text) &&
        _digit.hasMatch(text);
    return valid ? null : l10n.validationPasswordRule;
  }
}

/// Form ekranlarının kaydırılabilir, geniş ekranda ortalanan gövdesi.
class AuthFormBody extends StatelessWidget {
  final List<Widget> children;

  const AuthFormBody({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Göster/gizle düğmeli parola alanı.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? helperText;

  /// Sunucudan gelen alan hatası; doğrulama mesajının önüne geçer.
  final String? serverError;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final bool isNew;

  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helperText,
    this.serverError,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.isNew = false,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onSubmitted = widget.onSubmitted;
    return TextFormField(
      controller: widget.controller,
      obscureText: !_visible,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      textInputAction:
          onSubmitted == null ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      onChanged: widget.onChanged,
      validator: widget.validator,
      forceErrorText: widget.serverError,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        helperMaxLines: 3,
        errorMaxLines: 3,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _visible ? l10n.passwordHide : l10n.passwordShow,
          icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
    );
  }
}

/// Gönderim sürerken devre dışı kalan ve gösterge çıkaran düğme.
class SubmitButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final bool destructive;

  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      style: destructive
          ? FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            )
          : null,
      onPressed: busy ? null : onPressed,
      child: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: AppLocalizations.of(context).loading,
              ),
            )
          : Text(label),
    );
  }
}

/// Hatayı snackbar'da gösterir; ağ hatasında "Tekrar dene" düğmesi çıkar.
void showApiErrorSnackBar(
  BuildContext context,
  Object error, {
  VoidCallback? onRetry,
}) {
  final l10n = AppLocalizations.of(context);
  final canRetry = onRetry != null &&
      ApiException.from(error).code == ApiException.networkError;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(apiErrorText(l10n, error)),
      persist: false,
      action: canRetry
          ? SnackBarAction(label: l10n.retry, onPressed: onRetry)
          : null,
    ));
}
