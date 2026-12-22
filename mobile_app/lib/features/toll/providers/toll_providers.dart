import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_controller.dart';
import '../models/admin_tolls.dart';
import '../models/toll_tariff.dart';
import '../services/toll_api.dart';

final adminTollsProvider =
    AsyncNotifierProvider.autoDispose<AdminTollsNotifier, AdminTolls>(
        AdminTollsNotifier.new);

/// Tarife listesi. İstek hataları çağırana iletilir.
class AdminTollsNotifier extends AutoDisposeAsyncNotifier<AdminTolls> {
  @override
  Future<AdminTolls> build() {
    ref.watch(signedInUserIdProvider);
    return ref.watch(tollApiProvider).list();
  }

  void _show(TollTariff tariff) {
    final tolls = state.valueOrNull;
    if (tolls != null) state = AsyncData(tolls.replace(tariff));
  }

  /// Değişikliği hemen gösterir; kaydedilemezse önceki değere döner.
  Future<void> setActive(TollTariff tariff, bool active) async {
    // Ekran kapansa da istek tamamlanır.
    final link = ref.keepAlive();
    final changed = tariff.withActive(active);
    _show(changed);
    try {
      _show(await ref.read(tollApiProvider).save(changed));
    } catch (_) {
      _show(tariff);
      rethrow;
    } finally {
      link.close();
    }
  }
}

final tollActionsProvider = Provider<TollActions>(TollActions.new);

/// Formların yazma işlemleri; ad ve sıra değişebileceği için liste yenilenir.
class TollActions {
  final Ref _ref;

  TollActions(this._ref);

  Future<void> save(TollTariff tariff) async {
    await _ref.read(tollApiProvider).save(tariff);
    _ref.invalidate(adminTollsProvider);
  }

  Future<void> deactivate(TollTariff tariff) async {
    await _ref.read(tollApiProvider).deactivate(tariff);
    _ref.invalidate(adminTollsProvider);
  }
}
