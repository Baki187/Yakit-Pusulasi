import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../../calculation/models/route_cost_result.dart';
import '../../vehicle/providers/user_vehicles_provider.dart';
import '../models/saved_route.dart';
import '../models/saved_route_summary.dart';
import '../services/route_api.dart';
import '../utils/monthly_cost.dart';

/// Rota listesi; anahtar arama metnidir (boşsa tümü). Her arama ayrı
/// provider'dır: eski isteğin sonucu yenisini ezemez.
final savedRoutesProvider = FutureProvider.autoDispose
    .family<List<SavedRouteSummary>, String>((ref, query) {
  // Silinme tarihleri saklama süresinden, araç adları araçlardan gelir.
  ref.watch(routeRetentionProvider);
  ref.watch(signedInUserIdProvider);
  ref.listen(
    userVehiclesProvider.select((vehicles) => vehicles.valueOrNull
        ?.map((v) => '${v.id}:${v.displayName}')
        .join('|')),
    (previous, next) {
      // Araçların ilk yüklenmesi rotaları değiştirmez.
      if (previous != null && next != null) ref.invalidateSelf();
    },
  );
  final cancelToken = CancelToken();
  ref.onDispose(cancelToken.cancel);
  return ref.read(routeApiProvider).list(query, cancelToken: cancelToken);
});

/// Profildeki saklama süresi kodu; oturum yoksa `null`.
final routeRetentionProvider = Provider<String?>((ref) {
  final auth = ref.watch(authControllerProvider);
  return auth is AuthSignedIn ? auth.profile.routeRetention : null;
});

final savedRouteProvider = AsyncNotifierProvider.autoDispose
    .family<SavedRouteNotifier, SavedRoute, int>(SavedRouteNotifier.new);

/// Rota detayı. İstek hataları çağırana iletilir.
class SavedRouteNotifier extends AutoDisposeFamilyAsyncNotifier<SavedRoute, int> {
  @override
  Future<SavedRoute> build(int arg) {
    ref.watch(signedInUserIdProvider);
    return ref.read(routeApiProvider).get(arg);
  }

  /// Değişikliği hemen gösterir; kaydedilemezse önceki değere döner.
  /// [vehicleName] yalnızca araç değişiyorsa verilir.
  Future<void> save(RouteDraft draft, {String? vehicleName}) async {
    final previous = state.requireValue;
    final vehicleChanged = draft.userVehicleId != previous.data.userVehicleId;
    // Ekran kapansa da istek tamamlanır ve liste yenilenir.
    final link = ref.keepAlive();
    state = AsyncData(SavedRoute(
      id: arg,
      data: draft,
      vehicleName: vehicleName ?? previous.vehicleName,
    ));
    try {
      state = AsyncData(await ref.read(routeApiProvider).update(arg, draft));
      // Önceki tutar başka araca aittir.
      if (vehicleChanged) {
        ref.read(routeCalculationsProvider.notifier).remove(arg);
      }
      ref.invalidate(savedRoutesProvider);
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    } finally {
      link.close();
    }
  }

  Future<RouteCostResult> calculate() async {
    final link = ref.keepAlive();
    try {
      final daysPerWeek = state.requireValue.data.daysPerWeek;
      final response = await ref.read(routeApiProvider).calculate(arg);
      ref.read(routeCalculationsProvider.notifier).put(
            arg,
            RouteCalculation(
              totalCostTl: response.result.totalCostTl,
              daysPerWeek: daysPerWeek,
              monthlyCostTl: response.monthlyCostTl,
            ),
          );
      // Son kullanım tarihi ve sıra değişti.
      ref.invalidate(savedRoutesProvider);
      return response.result;
    } finally {
      link.close();
    }
  }
}

/// Rotanın bu oturumdaki son hesaplaması.
class RouteCalculation {
  final double totalCostTl;
  final int? daysPerWeek;

  /// Sunucunun [daysPerWeek] için hesapladığı tutar.
  final double? monthlyCostTl;

  const RouteCalculation({
    required this.totalCostTl,
    this.daysPerWeek,
    this.monthlyCostTl,
  });

  /// Gün hesaplamadan sonra değiştiyse son toplamdan bulunur.
  double monthlyFor(int days) =>
      (days == daysPerWeek ? monthlyCostTl : null) ??
      monthlyCost(totalCostTl, days);
}

/// Rota kimliğine göre son hesaplamalar; oturum değişince temizlenir.
final routeCalculationsProvider =
    NotifierProvider<RouteCalculationsNotifier, Map<int, RouteCalculation>>(
        RouteCalculationsNotifier.new);

class RouteCalculationsNotifier extends Notifier<Map<int, RouteCalculation>> {
  @override
  Map<int, RouteCalculation> build() {
    ref.watch(signedInUserIdProvider);
    return const {};
  }

  void put(int routeId, RouteCalculation calculation) =>
      state = {...state, routeId: calculation};

  void remove(int routeId) => state = {...state}..remove(routeId);
}

final savedRouteActionsProvider =
    Provider<SavedRouteActions>(SavedRouteActions.new);

/// Açık bir detay ekranına bağlı olmayan işlemler; listeyi yeniler.
class SavedRouteActions {
  final Ref _ref;

  SavedRouteActions(this._ref);

  /// [totalCostTl] kaydedilen sonucun toplamıdır; rotanın bu oturumdaki
  /// hesaplaması sayılır.
  Future<SavedRoute> create(
    RouteDraft draft, {
    required double totalCostTl,
  }) async {
    final route = await _ref.read(routeApiProvider).create(draft);
    _ref
        .read(routeCalculationsProvider.notifier)
        .put(route.id, RouteCalculation(totalCostTl: totalCostTl));
    _ref.invalidate(savedRoutesProvider);
    return route;
  }

  Future<void> delete(int id) async {
    await _ref.read(routeApiProvider).delete(id);
    _ref.read(routeCalculationsProvider.notifier).remove(id);
    _ref.invalidate(savedRoutesProvider);
  }
}
