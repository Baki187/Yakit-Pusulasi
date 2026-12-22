import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/brand.dart';
import '../models/car_model.dart';
import '../models/trim.dart';
import '../models/trim_search_result.dart';
import '../services/vehicle_api.dart';

// Katalog yönetimden değişebilir; ekran kapanınca veri bırakılır ve sonraki
// açılışta yeniden okunur.

final brandsProvider = FutureProvider.autoDispose<List<Brand>>(
    (ref) => ref.watch(vehicleApiProvider).brands());

final modelsByBrandProvider = FutureProvider.autoDispose
    .family<List<CarModel>, int>(
        (ref, brandId) => ref.watch(vehicleApiProvider).models(brandId));

final trimsByModelProvider = FutureProvider.autoDispose
    .family<List<Trim>, int>(
        (ref, modelId) => ref.watch(vehicleApiProvider).trims(modelId));

/// Sonuçlar sorguya göre ayrı tutulur; geç gelen eski yanıt yeniyi ezmez.
final trimSearchProvider = FutureProvider.autoDispose
    .family<List<TrimSearchResult>, String>(
        (ref, query) => ref.watch(vehicleApiProvider).search(query));
