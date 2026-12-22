// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/navigation/home_shell.dart';
import 'core/providers/locale_provider.dart';
import 'core/providers/theme_mode_provider.dart';
import 'core/splash_screen.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_controller.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/calculation/services/shared_location_listener.dart';
import 'l10n/app_localizations.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// Paylaşılan konum varış noktası olduysa Hesapla sekmesi görünür kılınır.
  void _onSharedLocation(SharedLocationEvent event) {
    if (event.success) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).sharedLocationFailed),
      ));
  }

  @override
  Widget build(BuildContext context) {
    // Oturum kapanınca açık ekranlar kapanır; kökte giriş ekranı görünür.
    ref.listen(authControllerProvider, (_, next) {
      if (next is AuthSignedOut) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });

    ref.listen(sharedLocationListenerProvider, (_, event) {
      if (event != null) _onSharedLocation(event);
    });

    return MaterialApp(
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider).locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Sistem dili Türkçe veya İngilizce değilse Türkçe açılır.
      localeResolutionCallback: (locale, _) =>
          Locale(locale?.languageCode == 'en' ? 'en' : 'tr'),
      home: const AppRouter(),
    );
  }
}

/// Kök ekranı oturum durumuna göre seçer.
class AppRouter extends ConsumerWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(authControllerProvider)) {
      AuthUnknown() => const SplashScreen(),
      // Misafir giriş yapınca aynı kabuk kalır, harita durumu korunur.
      AuthGuest() || AuthSignedIn() => const HomeShell(),
      AuthSignedOut() => const LoginScreen(isRoot: true),
    };
  }
}
