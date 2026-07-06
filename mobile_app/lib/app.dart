import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/map/screens/map_screen.dart';

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Yol Hesaplayıcı',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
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
