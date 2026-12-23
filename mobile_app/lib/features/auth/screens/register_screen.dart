// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_info/screens/privacy_policy_screen.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_form.dart';

/// S03 Kayıt; başarıda oturum açılır ve ekran `true` ile kapanır.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordRepeat = TextEditingController();
  bool _busy = false;

  /// Alan adı → sunucunun reddettiği alanın altında gösterilecek metin.
  Map<String, String> _serverErrors = const {};

  @override
  void dispose() {
    _displayName.dispose();
    _email.dispose();
    _password.dispose();
    _passwordRepeat.dispose();
    super.dispose();
  }

  void _clearServerError(String field) {
    if (!_serverErrors.containsKey(field)) return;
    setState(() => _serverErrors = {..._serverErrors}..remove(field));
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).register(
            email: _email.text.trim(),
            password: _password.text,
            displayName: _displayName.text.trim(),
          );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      final fieldErrors = _fieldErrors(e);
      if (fieldErrors.isEmpty) {
        showApiErrorSnackBar(context, e, onRetry: _retry);
      } else {
        setState(() => _serverErrors = fieldErrors);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _retry() {
    if (mounted) _submit();
  }

  Map<String, String> _fieldErrors(ApiException error) {
    final l10n = AppLocalizations.of(context);
    if (error.code == 'EMAIL_ALREADY_EXISTS') {
      return {'email': l10n.errorEmailExists};
    }
    return {
      if (error.fields.contains('email')) 'email': l10n.validationEmail,
      if (error.fields.contains('password'))
        'password': l10n.validationPasswordRule,
      if (error.fields.contains('displayName'))
        'displayName': l10n.validationDisplayName,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signUp)),
      body: AuthFormBody(
        children: [
          Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUnfocus,
            child: AutofillGroup(
              child: Column(
                children: [
                  TextFormField(
                    controller: _displayName,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: InputDecoration(
                      labelText: l10n.displayName,
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    forceErrorText: _serverErrors['displayName'],
                    onChanged: (_) => _clearServerError('displayName'),
                    validator: (v) => AuthValidators.displayName(l10n, v),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(
                      labelText: l10n.email,
                      errorMaxLines: 3,
                      prefixIcon: const Icon(Icons.mail_outline),
                    ),
                    forceErrorText: _serverErrors['email'],
                    onChanged: (_) => _clearServerError('email'),
                    validator: (v) => AuthValidators.email(l10n, v),
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _password,
                    label: l10n.password,
                    isNew: true,
                    serverError: _serverErrors['password'],
                    onChanged: (_) => _clearServerError('password'),
                    validator: (v) => AuthValidators.newPassword(l10n, v),
                  ),
                  const SizedBox(height: 8),
                  // `helperText` hata çıkınca kaybolur; ipucu hep görünmeli.
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l10n.passwordRule,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _passwordRepeat,
                    label: l10n.passwordRepeat,
                    isNew: true,
                    validator: (v) => v == _password.text
                        ? null
                        : l10n.validationPasswordMismatch,
                    onSubmitted: _submit,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SubmitButton(label: l10n.signUp, busy: _busy, onPressed: _submit),
          const SizedBox(height: 16),
          Text(
            l10n.signUpPrivacyNotice,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          TextButton(
            // Kayıt sürerken açılırsa başarıda bu ekran yerine o kapanırdı.
            onPressed: _busy ? null : () => PrivacyPolicyScreen.open(context),
            child: Text(l10n.privacyTitle),
          ),
        ],
      ),
    );
  }
}
