import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/providers/auth_controller.dart';
import '../../features/auth/services/auth_api.dart';
import '../../features/auth/services/token_storage.dart';
import '../config/app_config.dart';
import 'auth_interceptor.dart';

/// Uygulamanın backend istemcisi; token ekleme ve yenileme dahildir.
final dioProvider = Provider<Dio>((ref) {
  final dio = ApiClient.create();
  final refreshDio = ref.watch(refreshDioProvider);
  dio.interceptors.add(AuthInterceptor(
    dio: dio,
    storage: ref.watch(tokenStorageProvider),
    refresh: (token) => AuthApi.refreshWith(refreshDio, token),
    onSessionEnded: (reason) =>
        ref.read(authControllerProvider.notifier).sessionEnded(reason),
  ));
  return dio;
});

/// Yalnızca token yenileme için; interceptor içermez (sonsuz döngü olmasın).
final refreshDioProvider = Provider<Dio>((ref) => ApiClient.create());

/// Backend istemcilerinin ortak ayarları.
class ApiClient {
  ApiClient._();

  static Dio create() => Dio(BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));
}
