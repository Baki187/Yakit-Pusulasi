// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../screens/privacy_policy_screen.dart';
import '../utils/app_info.dart';

/// S19'daki gizlilik ve "Hakkında" kartları; misafire de açıktır.
class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    void openLink(Uri uri) =>
        openExternalLink(context, ref, uri, failureText: l10n.openLinkFailed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(l10n.privacyTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => PrivacyPolicyScreen.open(context),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(l10n.aboutTitle, style: titleStyle),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.aboutVersion(AppInfo.appVersion)),
                ),
                ListTile(
                  leading: const Icon(Icons.public),
                  title: Text(l10n.aboutSources),
                  subtitle: Text([
                    l10n.aboutSourceMap,
                    l10n.aboutSourceRouting,
                    l10n.aboutSourceGeocoding,
                    l10n.aboutSourceProvinces,
                  ].join('\n')),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => openLink(AppInfo.mapCopyrightUri),
                ),
                ListTile(
                  leading: const Icon(Icons.edit_location_alt_outlined),
                  title: Text(l10n.aboutFixMap),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => openLink(AppInfo.fixMapUri),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(l10n.aboutLicenses),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: l10n.appTitle,
                    applicationVersion: AppInfo.appVersion,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
