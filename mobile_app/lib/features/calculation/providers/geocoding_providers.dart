import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/geo_point.dart';
import '../models/geocode_result.dart';
import '../services/geocoding_api.dart';
import '../services/recent_searches_store.dart';

const int minAddressQueryLength = 2;

typedef AddressQuery = ({String text, String lang});

/// Adres araması; yalnızca kullanıcı aramayı başlatınca izlenir. Her sorgu ayrı
/// provider'dır: metin değişince eskisi kapanır, yoldaysa iptal edilir.
final addressSearchProvider = FutureProvider.autoDispose
    .family<List<GeocodeResult>, AddressQuery>((ref, query) {
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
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
