import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/geo_point.dart';
import '../models/geocode_result.dart';
import '../services/geocoding_api.dart';
import '../services/recent_searches_store.dart';

const int minAddressQueryLength = 2;
const Duration addressSearchDelay = Duration(milliseconds: 500);

typedef AddressQuery = ({String text, String lang});

/// Adres araması. Her sorgu ayrı provider'dır: metin değişince eskisi kapanır,
/// bekliyorsa hiç gönderilmez, yoldaysa iptal edilir; sonucu yenisini ezemez.
final addressSearchProvider = FutureProvider.autoDispose
    .family<List<GeocodeResult>, AddressQuery>((ref, query) async {
  final cancelToken = CancelToken();
  final delay = Completer<void>();
  final timer = Timer(addressSearchDelay, delay.complete);
  ref.onDispose(() {
    timer.cancel();
    cancelToken.cancel();
  });
  await delay.future;
  return ref
      .read(geocodingApiProvider)
      .search(query.text, query.lang, cancelToken: cancelToken);
});

final recentSearchesProvider =
    AsyncNotifierProvider.autoDispose<RecentSearchesNotifier, List<GeoPoint>>(
        RecentSearchesNotifier.new);

class RecentSearchesNotifier extends AutoDisposeAsyncNotifier<List<GeoPoint>> {
  RecentSearchesStore get _store => ref.read(recentSearchesStoreProvider);

  @override
  Future<List<GeoPoint>> build() => _store.load();

  Future<void> add(GeoPoint point) => _store.add(point);

  Future<void> clear() async {
    state = const AsyncData([]);
    await _store.clear();
  }
}
