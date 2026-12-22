import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_controller.dart';

/// Mobilde kullanılan yetki kodları (docs/06 Bölüm 1.1).
class AppPermission {
  AppPermission._();

  static const String catalogRead = 'CATALOG_READ';
  static const String calcRun = 'CALC_RUN';
  static const String profileOwnManage = 'PROFILE_OWN_MANAGE';
  static const String vehicleOwnManage = 'VEHICLE_OWN_MANAGE';
  static const String routeOwnManage = 'ROUTE_OWN_MANAGE';
  static const String fuelLogOwnManage = 'FUEL_LOG_OWN_MANAGE';
  static const String notificationOwnRead = 'NOTIFICATION_OWN_READ';
  static const String suggestionCreate = 'SUGGESTION_CREATE';
  static const String suggestionReview = 'SUGGESTION_REVIEW';
  static const String catalogManage = 'CATALOG_MANAGE';
  static const String fuelPriceUpdate = 'FUEL_PRICE_UPDATE';
  static const String tollEdit = 'TOLL_EDIT';
}

/// Geçerli yetki kümesi. Yalnızca görünümü belirler; asıl denetim backend'dedir.
final permissionProvider = Provider<Set<String>>((ref) {
  return switch (ref.watch(authControllerProvider)) {
    AuthSignedIn(:final profile) => profile.permissions,
    AuthGuest() => const {AppPermission.catalogRead, AppPermission.calcRun},
    AuthUnknown() || AuthSignedOut() => const {},
  };
});

/// `build` içinde kullanılır: yetki değişince widget yeniden çizilir.
bool hasPermission(WidgetRef ref, String code) =>
    ref.watch(permissionProvider.select((codes) => codes.contains(code)));
