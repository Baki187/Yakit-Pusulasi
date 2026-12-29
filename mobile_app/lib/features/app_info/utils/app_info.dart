// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../calculation/services/share_service.dart';

/// Uygulamanın kendisi hakkındaki sabit bilgiler.
class AppInfo {
  AppInfo._();

  /// `pubspec.yaml` sürümüyle aynıdır (testle korunur).
  static const String appVersion = '1.0.2';

  /// Gizlilik metni değişince aynı değişiklikte güncellenir.
  static final DateTime privacyUpdatedAt = DateTime(2026, 12, 28);

  static final Uri mapCopyrightUri = ShareService.mapCopyrightUri;
  static final Uri geoapifyUri = Uri.parse('https://www.geoapify.com/');
  static final Uri fixMapUri =
      Uri.parse('https://www.openstreetmap.org/fixthemap');
}

/// `--dart-define=CONTACT_EMAIL=...`; verilmezse boştur ve iletişim bölümü
/// gösterilmez.
final contactEmailProvider =
    Provider<String>((ref) => const String.fromEnvironment('CONTACT_EMAIL'));

/// Uygulama dışındaki bağlantıyı açar; açılamazsa [failureText] gösterir.
Future<void> openExternalLink(
  BuildContext context,
  WidgetRef ref,
  Uri uri, {
  required String failureText,
}) async {
  final opened = await ref.read(shareServiceProvider).openLink(uri);
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(failureText)));
}
