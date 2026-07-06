import 'package:dio/dio.dart';
import '../services/user_identity_service.dart';

/// Backend REST API ile tüm iletişimi yöneten Dio istemcisi.
/// Her istekte X-User-ID header'ı otomatik eklenir.
class ApiClient {
  static const String _baseUrl = 'http://192.168.1.107:8080'; // Gerçek cihaz → PC yerel IP
  // Emülatör için: http://10.0.2.2:8080
  // Production için: https://your-railway-url.railway.app

  static Dio? _instance;

  static Dio get instance {
    _instance ??= _createDio();
    return _instance!;
  }

  static Dio _createDio() {
    final dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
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
        // TODO: Global hata yönetimi (toast, snackbar)
        return handler.next(error);
      },
    ));

    return dio;
  }

  /// Geliştirme sırasında base URL'yi güncelle (gerçek cihaz için)
  static void updateBaseUrl(String url) {
    instance.options.baseUrl = url;
  }
}
