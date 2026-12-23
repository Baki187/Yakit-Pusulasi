// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_info/widgets/road_scene.dart';
import '../providers/auth_controller.dart';
import '../widgets/auth_form.dart';
import 'register_screen.dart';

/// S02 Giriş.
///
/// [isRoot] ise ana ekrana geçişi uygulama kökü yapar; değilse ekran
/// başarıda `true` ile kapanır ve kullanıcı kaldığı yere döner.
class LoginScreen extends ConsumerStatefulWidget {
  final bool isRoot;

  const LoginScreen({super.key, this.isRoot = false});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _blocked = false;
  bool _wrongCredentials = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _blocked = false;
      _wrongCredentials = false;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(email: _email.text.trim(), password: _password.text);
      if (mounted && !widget.isRoot) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      switch (e.code) {
        case 'INVALID_CREDENTIALS':
          setState(() => _wrongCredentials = true);
        case 'ACCOUNT_BLOCKED':
          setState(() => _blocked = true);
        default:
          showApiErrorSnackBar(context, e, onRetry: _retry);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Snackbar, ekran kapandıktan sonra da görünür kalabilir.
  void _retry() {
    if (mounted) _submit();
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    if (registered == true && mounted && !widget.isRoot) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final banner = _banner(l10n);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.signIn)),
      body: Column(
        children: [
          if (banner != null) banner,
          Expanded(
            child: AuthFormBody(
              children: [
                const RoadScene(),
                Text(
                  l10n.appTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 24),
                Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                  child: AutofillGroup(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: l10n.email,
                            prefixIcon: const Icon(Icons.mail_outline),
                          ),
                          validator: (v) => AuthValidators.email(l10n, v),
                        ),
                        const SizedBox(height: 16),
                        PasswordField(
                          controller: _password,
                          label: l10n.password,
                          validator: (v) =>
                              AuthValidators.passwordRequired(l10n, v),
                          onSubmitted: _submit,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_wrongCredentials) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.error_outline, color: theme.colorScheme.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.errorInvalidCredentials,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                SubmitButton(
                  label: l10n.signIn,
                  busy: _busy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _openRegister,
                  child: Text(l10n.signUpPrompt, textAlign: TextAlign.center),
                ),
                if (widget.isRoot) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : ref
                            .read(authControllerProvider.notifier)
                            .continueAsGuest,
                    child: Text(
                      l10n.continueAsGuest,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Girişin neden istendiğini (oturum bitti, hesap engelli/silindi) söyler.
  Widget? _banner(AppLocalizations l10n) {
    final auth = ref.watch(authControllerProvider);
    final reason = _blocked
        ? SignedOutReason.accountBlocked
        : auth is AuthSignedOut
            ? auth.reason
            : SignedOutReason.none;
    return switch (reason) {
      SignedOutReason.none => null,
      SignedOutReason.sessionExpired =>
        StatusBanner(message: l10n.errorSessionExpired),
      SignedOutReason.accountBlocked => StatusBanner(
          message: l10n.errorAccountBlocked,
          kind: StatusBannerKind.error,
        ),
      SignedOutReason.accountDeleted => StatusBanner(
          message: l10n.accountDeletedBanner,
          kind: StatusBannerKind.info,
        ),
    };
  }
}
