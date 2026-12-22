import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/geo_point.dart';

final recentSearchesStoreProvider =
    Provider<RecentSearchesStore>((ref) => const RecentSearchesStore());

/// Son aramalar yalnızca cihazda tutulur; en yeni kayıt baştadır.
class RecentSearchesStore {
  static const String storageKey = 'recent_searches';
  static const int maxItems = 10;

  const RecentSearchesStore();

  Future<List<GeoPoint>> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return [
        for (final item in prefs.getStringList(storageKey) ?? const <String>[])
          GeoPoint.fromJson(jsonDecode(item) as Map<String, dynamic>),
      ];
    } catch (_) {
      // Okunamayan eski kayıt aramayı engellemez.
      return const [];
    }
  }

  Future<void> add(GeoPoint point) async {
    final items = [
      point,
      for (final item in await load())
        if (!item.isSamePlace(point)) item,
    ];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, [
      for (final item in items.take(maxItems)) jsonEncode(item.toJson()),
    ]);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}
