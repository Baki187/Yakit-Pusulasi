// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../providers/auth_controller.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';

/// Kayıt gerektiren eylemden önce çağrılır.
///
/// Kullanıcı girişliyse hemen `true` döner; değilse alt sayfayı açar ve
/// giriş veya kayıt tamamlanırsa `true` döner. [message] girişin nedenidir.
Future<bool> requireSignIn(
  BuildContext context,
  WidgetRef ref, {
  String? message,
}) async {
  if (ref.read(authControllerProvider) is AuthSignedIn) return true;

  final screen = await showModalBottomSheet<Widget>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => LoginRequiredSheet(message: message),
  );
  if (screen == null || !context.mounted) return false;

  final signedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => screen),
  );
  return signedIn ?? false;
}

/// Seçilen ekranla (giriş veya kayıt) kapanır; vazgeçilirse `null` döner.
class LoginRequiredSheet extends StatelessWidget {
  final String? message;

  const LoginRequiredSheet({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.loginRequiredTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message ?? l10n.loginRequiredMessage,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () =>
                  Navigator.pop<Widget>(context, const LoginScreen()),
              child: Text(l10n.signIn),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () =>
                  Navigator.pop<Widget>(context, const RegisterScreen()),
              child: Text(l10n.signUp),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}
