import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/providers/user_vehicles_provider.dart';
import '../models/fuel_log.dart';
import '../models/fuel_stats.dart';
import '../services/fuel_log_api.dart';

const int fuelStatsMonths = 6;

/// Yakıt defterinde seçilen aracın kimliği; seçim yoksa `null`.
final fuelLogVehicleIdProvider = StateProvider.autoDispose<int?>((ref) {
  ref.watch(signedInUserIdProvider);
  return null;
});

/// Defteri gösterilen araç: seçilen, yoksa ana araç. Hesaplamada seçili
/// araçtan bağımsızdır.
final fuelLogVehicleProvider = Provider.autoDispose<UserVehicle?>((ref) {
  final vehicles = ref.watch(userVehiclesProvider).valueOrNull ?? const [];
  final id = ref.watch(fuelLogVehicleIdProvider);
  return vehicles.where((v) => v.id == id).firstOrNull ??
      vehicles.where((v) => v.isPrimary).firstOrNull ??
      vehicles.firstOrNull;
});

class FuelLogList {
  final List<FuelLog> items;
  final int page;
  final bool hasMore;
  final bool loadingMore;

  const FuelLogList({
    required this.items,
    required this.page,
    required this.hasMore,
    this.loadingMore = false,
  });

  FuelLogList withLoadingMore(bool value) => FuelLogList(
        items: items,
        page: page,
        hasMore: hasMore,
        loadingMore: value,
      );
}

/// Aracın yakıt kayıtları, yeniden eskiye; anahtar araç kimliğidir.
final fuelLogsProvider = AsyncNotifierProvider.autoDispose
    .family<FuelLogsNotifier, FuelLogList, int>(FuelLogsNotifier.new);

class FuelLogsNotifier
    extends AutoDisposeFamilyAsyncNotifier<FuelLogList, int> {
  static const int pageSize = 20;

  /// Liste yenilenince veya ekran kapanınca artar; süren isteğin geç gelen
  /// yanıtı böylece yok sayılır.
  int _generation = 0;

  @override
  Future<FuelLogList> build(int arg) async {
    ref.onDispose(() => _generation++);
    ref.watch(signedInUserIdProvider);
    final first = await _fetch(0);
    return FuelLogList(
      items: first.items,
      page: 0,
      hasMore: first.totalPages > 1,
    );
  }

  /// Sonraki sayfayı ekler; hata çağırana iletilir, liste korunur.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    final generation = _generation;
    state = AsyncData(current.withLoadingMore(true));
    try {
      final next = await _fetch(current.page + 1);
      if (generation != _generation) return;
      // Başka cihazdan kayıt eklendiyse sayfalar kayar; aynı kayıt iki kez
      // eklenmez.
      final known = {for (final item in current.items) item.id};
      state = AsyncData(FuelLogList(
        items: [
          ...current.items,
          for (final item in next.items)
            if (!known.contains(item.id)) item,
        ],
        page: next.page,
        hasMore: next.page + 1 < next.totalPages,
      ));
    } catch (_) {
      if (generation != _generation) return;
      state = AsyncData(current);
      rethrow;
    }
  }

  Future<FuelLogPage> _fetch(int page) => ref
      .read(fuelLogApiProvider)
      .list(vehicleId: arg, page: page, size: pageSize);
}

/// Gerçek tüketim ve aylık harcama; anahtar araç kimliğidir.
final fuelStatsProvider =
    FutureProvider.autoDispose.family<FuelStats, int>((ref, vehicleId) {
  ref.watch(signedInUserIdProvider);
  // Karşılaştırma aracın aktif yakıtına ve etkin tüketimine bağlıdır.
  ref.watch(userVehiclesProvider.select((vehicles) {
    final vehicle =
        vehicles.valueOrNull?.where((v) => v.id == vehicleId).firstOrNull;
    return (
      vehicle?.activeFuelType,
      vehicle?.effectiveConsumptionCityL100km,
      vehicle?.effectiveConsumptionHighwayL100km,
    );
  }));
  return ref
      .read(fuelLogApiProvider)
      .stats(vehicleId, months: fuelStatsMonths);
});

final fuelLogActionsProvider = Provider<FuelLogActions>(FuelLogActions.new);

/// Kayıt işlemleri; sonrasında liste ve istatistik yenilenir.
class FuelLogActions {
  final Ref _ref;

  FuelLogActions(this._ref);

  FuelLogApi get _api => _ref.read(fuelLogApiProvider);

  /// [id] `null` ise yeni kayıt.
  Future<void> save(int? id, FuelLogDraft draft) async {
    id == null ? await _api.create(draft) : await _api.update(id, draft);
    _refresh();
  }

  Future<void> delete(int id) async {
    await _api.delete(id);
    _refresh();
  }

  /// Gerçek tüketimi aracın tüketimi yapar.
  Future<void> applyRealConsumption(int vehicleId) async {
    await _api.applyRealConsumption(vehicleId);
    _refresh();
    _ref.invalidate(userVehiclesProvider);
  }

  void _refresh() {
    _ref.invalidate(fuelLogsProvider);
    _ref.invalidate(fuelStatsProvider);
  }
}
