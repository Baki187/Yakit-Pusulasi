import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/providers/selected_vehicle_provider.dart';
import '../models/route_cost_result.dart';
import '../services/calculation_api.dart';
import 'trip_form_provider.dart';

final calculationProvider =
    NotifierProvider<CalculationNotifier, CalculationState>(
        CalculationNotifier.new);

/// Boş, yükleniyor, sonuç veya hata; aynı anda yalnızca biri.
class CalculationState {
  final bool isLoading;

  /// İstek uzun sürdü; ücretsiz sunucu uyanıyor olabilir (NFR-05).
  final bool serverWaking;
  final RouteCostResult? result;
  final Object? error;

  const CalculationState._({
    this.isLoading = false,
    this.serverWaking = false,
    this.result,
    this.error,
  });

  const CalculationState.idle() : this._();
  const CalculationState.loading({bool serverWaking = false})
      : this._(isLoading: true, serverWaking: serverWaking);
  const CalculationState.success(RouteCostResult result)
      : this._(result: result);
  const CalculationState.failure(Object error) : this._(error: error);
}

/// Form veya araç değişince önceki sonuç (ve yoldaki istek) geçersiz olur.
class CalculationNotifier extends Notifier<CalculationState> {
  static const Duration wakingDelay = Duration(seconds: 5);

  int _generation = 0;
  Timer? _wakingTimer;

  @override
  CalculationState build() {
    ref.listen(tripFormProvider, (previous, next) {
      if (previous != null && !next.hasSameInputs(previous)) _reset();
    });
    ref.listen(selectedVehicleProvider, (previous, next) {
      if (!_isSameVehicle(previous, next)) _reset();
    });
    ref.onDispose(() {
      _generation++;
      _wakingTimer?.cancel();
    });
    return const CalculationState.idle();
  }

  /// Sonuç; hata olursa veya istek bu arada geçersizleşirse `null`.
  Future<RouteCostResult?> calculate() async {
    final request = ref.read(routeCostRequestProvider);
    if (request == null || state.isLoading) return null;

    final generation = ++_generation;
    state = const CalculationState.loading();
    final timer = _wakingTimer = Timer(wakingDelay,
        () => state = const CalculationState.loading(serverWaking: true));
    try {
      final result = await ref.read(calculationApiProvider).calculate(request);
      if (generation != _generation) return null;
      state = CalculationState.success(result);
      return result;
    } catch (e) {
      if (generation == _generation) state = CalculationState.failure(e);
      return null;
    } finally {
      timer.cancel();
    }
  }

  void _reset() {
    _generation++;
    _wakingTimer?.cancel();
    state = const CalculationState.idle();
  }

  /// Liste yenilenince aynı araç yeni nesneyle gelir.
  static bool _isSameVehicle(UserVehicle? a, UserVehicle? b) =>
      a?.isSaved == b?.isSaved &&
      a?.id == b?.id &&
      a?.trimId == b?.trimId &&
      a?.activeFuelType == b?.activeFuelType;
}
