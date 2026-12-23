// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../utils/app_info.dart';

/// S20 Gizlilik politikası; metin uygulamanın içindedir, internet gerekmez.
class PrivacyPolicyScreen extends ConsumerWidget {
  const PrivacyPolicyScreen({super.key});

  static void open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const PrivacyPolicyScreen()),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final email = ref.watch(contactEmailProvider);
    final sections = [
      (l10n.privacyDataTitle, l10n.privacyDataBody),
      (l10n.privacyLocationTitle, l10n.privacyLocationBody),
      (l10n.privacyRecordsTitle, l10n.privacyRecordsBody),
      (l10n.privacySharingTitle, l10n.privacySharingBody),
      (l10n.privacyDeletionTitle, l10n.privacyDeletionBody),
      (l10n.privacyGuestTitle, l10n.privacyGuestBody),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.privacyUpdated(
                        formatDate(l10n, AppInfo.privacyUpdatedAt)),
                    style: TextStyle(color: colors.mutedText),
                  ),
                  for (final (title, body) in sections) ...[
                    _SectionTitle(title),
                    Text(body),
                  ],
                  if (email.isNotEmpty) ...[
                    _SectionTitle(l10n.privacyContactTitle),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        icon: const Icon(Icons.mail_outline),
                        label: Text(email),
                        onPressed: () => openExternalLink(
                          context,
                          ref,
                          Uri(scheme: 'mailto', path: email),
                          failureText: l10n.openEmailFailed,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}
