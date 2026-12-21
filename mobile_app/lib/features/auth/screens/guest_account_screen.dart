// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/screens/settings_screen.dart';
import '../widgets/auth_form.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Misafirin Hesap sekmesi.
class GuestAccountScreen extends StatelessWidget {
  const GuestAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;
    void open(Widget screen) => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => screen),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tabGuestAccount)),
      body: AuthFormBody(
        children: [
          Icon(
            Icons.account_circle_outlined,
            size: 72,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.guestAccountTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.guestAccountMessage,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.mutedText),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => open(const LoginScreen()),
            child: Text(l10n.signIn),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => open(const RegisterScreen()),
            child: Text(l10n.signUp),
          ),
          const SizedBox(height: 24),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.settings),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
