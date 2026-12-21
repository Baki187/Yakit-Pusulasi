// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/providers/theme_mode_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Depodaki değerle provider'ı kurar ve ilk okumanın bitmesini bekler.
Future<ProviderContainer> _container(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues(stored);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(themeModeProvider);
  await pumpEventQueue();
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('başlangıç değeri system', () async {
    final container = await _container({});
    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test('kayıtlı seçim açılışta okunur', () async {
    final container = await _container({'theme_mode': 'light'});
    expect(container.read(themeModeProvider), ThemeMode.light);
  });

  test('set hem duruma hem depoya yazar', () async {
    final container = await _container({});
    await container.read(themeModeProvider.notifier).set(ThemeMode.dark);

    expect(container.read(themeModeProvider), ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('okuma sürerken yapılan seçim ezilmez', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'light'});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await pumpEventQueue();
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  test('geçersiz depo değeri system sayılır', () async {
    for (final Object invalid in ['mor', 7]) {
      final container = await _container({'theme_mode': invalid});
      expect(container.read(themeModeProvider), ThemeMode.system);
    }
  });
}
