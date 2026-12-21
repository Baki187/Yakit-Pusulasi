// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/providers/theme_mode_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/map/screens/map_screen.dart';
import 'l10n/app_localizations.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Sistem dili Türkçe veya İngilizce değilse Türkçe açılır.
      localeResolutionCallback: (locale, _) =>
          Locale(locale?.languageCode == 'en' ? 'en' : 'tr'),
      // İlk açılışta araç kayıtlı değilse VehicleSelection, kayıtlıysa Map göster
      home: const AppRouter(),
    );
  }
}

class AppRouter extends ConsumerWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Şimdilik direkt harita ekranına gidiyoruz
    // İleride araç kontrolü eklenecek
    return const MapScreen();
  }
}
