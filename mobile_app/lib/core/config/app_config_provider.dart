import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_controller.dart';
import '../network/api_client.dart';

/// Yöneticinin değiştirebildiği sınırlar (`GET /api/app-config`). Yalnızca
/// görünümü belirler; asıl denetim backend'dedir.
class AppLimits {
  /// `app-config` alınamazsa kullanılır (docs/modules/admin.md Bölüm 3).
  static const AppLimits defaults =
      AppLimits(maxVehiclesPerUser: 5, maxRouteStops: 8);

  final int maxVehiclesPerUser;
  final int maxRouteStops;

  const AppLimits({
    required this.maxVehiclesPerUser,
    required this.maxRouteStops,
  });

  factory AppLimits.fromJson(Map<String, dynamic> json) => AppLimits(
        maxVehiclesPerUser: json['maxVehiclesPerUser'] as int,
        maxRouteStops: json['maxRouteStops'] as int,
      );
}

/// Sunucudaki sınırlar; oturum değişince yeniden okunur. Ekranlar bunu değil
/// [appLimitsProvider]'ı kullanır.
final appConfigProvider = FutureProvider<AppLimits>((ref) async {
  ref.watch(signedInUserIdProvider);
  final res = await ref.watch(dioProvider).get('/api/app-config');
  return AppLimits.fromJson(res.data as Map<String, dynamic>);
});

/// Geçerli sınırlar. Yanıt gelene kadar ve hatada son bilinen değer, o da
/// yoksa varsayılan geçerlidir; hata gösterilmez.
final appLimitsProvider = Provider<AppLimits>(
    (ref) => ref.watch(appConfigProvider).valueOrNull ?? AppLimits.defaults);
