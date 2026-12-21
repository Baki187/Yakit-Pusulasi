import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `system` seçiliyken dili cihaz belirler ([locale] `null`).
enum AppLocale {
  system,
  tr,
  en;

  Locale? get locale => this == system ? null : Locale(name);
}

/// Kullanıcının dil seçimi (Sistem / Türkçe / English); cihazda saklanır.
final localeProvider = StateNotifierProvider<LocaleNotifier, AppLocale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<AppLocale> {
  static const String storageKey = 'app_locale';

  bool _changedByUser = false;

  LocaleNotifier() : super(AppLocale.system) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    // Okuma sürerken yapılan seçim, eski depo değeriyle ezilmez.
    if (!mounted || _changedByUser) return;
    final stored = prefs.get(storageKey);
    state = AppLocale.values.firstWhere(
      (locale) => locale.name == stored,
      orElse: () => AppLocale.system,
    );
  }

  Future<void> set(AppLocale locale) async {
    _changedByUser = true;
    state = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, locale.name);
  }
}
