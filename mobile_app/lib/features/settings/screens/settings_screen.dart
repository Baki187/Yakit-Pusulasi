// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/locale_provider.dart';
import '../../../core/providers/theme_mode_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../app_info/widgets/about_section.dart';
import '../../auth/providers/auth_controller.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/screens/delete_account_screen.dart';
import '../../auth/widgets/auth_form.dart';
import '../../notification/providers/notification_providers.dart';

/// S19 Ayarlar.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /// Sunucu yanıtı beklenirken gösterilen seçim; hata olursa silinir ve
  /// profildeki önceki değere dönülür.
  String? _pendingRetention;

  Future<void> _setLanguage(AppLocale locale) async {
    final signedIn = ref.read(authControllerProvider) is AuthSignedIn;
    await ref.read(localeProvider.notifier).set(locale);
    if (!signedIn || locale == AppLocale.system || !mounted) return;
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateSettings(preferredLanguage: locale.name);
    } on ApiException catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _setRetention(String value) async {
    if (_pendingRetention != null) return;
    setState(() => _pendingRetention = value);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateSettings(routeRetention: value);
    } on ApiException catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _pendingRetention = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ChoiceCard<ThemeMode>(
            title: l10n.settingsTheme,
            value: ref.watch(themeModeProvider),
            options: {
              ThemeMode.system: l10n.themeSystem,
              ThemeMode.light: l10n.themeLight,
              ThemeMode.dark: l10n.themeDark,
            },
            onChanged: ref.read(themeModeProvider.notifier).set,
          ),
          const SizedBox(height: 16),
          _ChoiceCard<AppLocale>(
            title: l10n.settingsLanguage,
            value: ref.watch(localeProvider),
            options: {
              AppLocale.system: l10n.languageSystem,
              AppLocale.tr: l10n.languageTurkish,
              AppLocale.en: l10n.languageEnglish,
            },
            onChanged: _setLanguage,
          ),
          if (hasPermission(ref, AppPermission.notificationOwnRead)) ...[
            const SizedBox(height: 16),
            const _FuelPriceAlertsCard(),
          ],
          if (auth is AuthSignedIn) ...[
            const SizedBox(height: 16),
            _ChoiceCard<String>(
              title: l10n.settingsRetention,
              value: _pendingRetention ?? auth.profile.routeRetention,
              options: {
                '1m': l10n.retention1m,
                '3m': l10n.retention3m,
                '12m': l10n.retention12m,
                'unlimited': l10n.retentionUnlimited,
              },
              onChanged: _setRetention,
            ),
          ],
          const SizedBox(height: 16),
          const AboutSection(),
          if (hasPermission(ref, AppPermission.profileOwnManage)) ...[
            const SizedBox(height: 16),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                iconColor: scheme.error,
                textColor: scheme.error,
                leading: const Icon(Icons.delete_forever_outlined),
                title: Text(l10n.deleteAccount),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const DeleteAccountScreen(),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Yakıt fiyatı bildirimleri anahtarı.
class _FuelPriceAlertsCard extends ConsumerStatefulWidget {
  const _FuelPriceAlertsCard();

  @override
  ConsumerState<_FuelPriceAlertsCard> createState() =>
      _FuelPriceAlertsCardState();
}

class _FuelPriceAlertsCardState extends ConsumerState<_FuelPriceAlertsCard> {
  bool _saving = false;

  Future<void> _set(bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(notificationPreferencesProvider.notifier)
          .setFuelPriceAlerts(value);
    } catch (e) {
      if (mounted) showApiErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final preferences = ref.watch(notificationPreferencesProvider);
    final value = preferences.valueOrNull?.fuelPriceAlerts;
    final title = Text(l10n.settingsFuelAlerts);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: value != null
          ? SwitchListTile(
              title: title,
              subtitle: Text(l10n.settingsFuelAlertsHint),
              value: value,
              onChanged: _set,
            )
          // Değer bilinmeden anahtar gösterilmez.
          : preferences.hasError && !preferences.isLoading
              ? ListTile(
                  title: title,
                  subtitle: Text(apiErrorText(l10n, preferences.error!)),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: l10n.retry,
                    onPressed: () =>
                        ref.invalidate(notificationPreferencesProvider),
                  ),
                )
              : ListTile(
                  title: title,
                  subtitle: Text(l10n.settingsFuelAlertsHint),
                ),
    );
  }
}

class _ChoiceCard<T extends Object> extends StatelessWidget {
  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  const _ChoiceCard({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
            RadioGroup<T>(
              groupValue: value,
              onChanged: (selected) {
                if (selected != null) onChanged(selected);
              },
              child: Column(
                children: [
                  for (final MapEntry(:key, value: label) in options.entries)
                    RadioListTile<T>(value: key, title: Text(label)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
