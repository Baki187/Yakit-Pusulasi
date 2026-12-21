import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../services/user_identity_service.dart';

/// Backend REST API ile tüm iletişimi yöneten Dio istemcisi.
/// Her istekte X-User-ID header'ı otomatik eklenir.
class ApiClient {
  static Dio? _instance;

  static Dio get instance {
    _instance ??= _createDio();
    return _instance!;
  }

  static Dio _createDio() {
    final dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Her istekte X-User-ID header'ı ekle
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers['X-User-ID'] = UserIdentityService.userId;
        return handler.next(options);
      },
      onError: (error, handler) {
        return handler.next(error);
      },
    ));

    return dio;
  }
}
