import 'dart:async';
import 'package:dio/dio.dart';
import '../../features/auth/models/auth_tokens.dart';
import '../../features/auth/providers/auth_controller.dart';
import '../../features/auth/services/token_storage.dart';
import 'api_exception.dart';

/// İsteklere erişim token'ını ekler, süresi dolunca bir kez yeniler.
///
/// Eşzamanlı istekler aynı yenilemeyi bekler; her istek en çok bir kez
/// yinelenir. Ekran açmaz: oturumun düştüğünü [onSessionEnded] ile bildirir.
class AuthInterceptor extends Interceptor {
  static const String _header = 'Authorization';
  static const String _retriedKey = 'retried';
  static const String _authPathPrefix = '/api/auth/';

  final Dio dio;
  final TokenStorage storage;

  /// Interceptor'sız bir istemciyle yenileme yapar; [ApiException] fırlatır.
  final Future<AuthTokens> Function(String refreshToken) refresh;
  final Future<void> Function(SignedOutReason reason) onSessionEnded;

  /// Hata değer olarak taşınır: Dio her isteği ayrı bir hata bölgesinde
  /// (zone) çalıştırır; hatayla biten ortak bir Future, bekleyen diğer isteğe
  /// ulaşmaz ve o istek asılı kalırdı.
  Completer<ApiException?>? _refreshing;

  AuthInterceptor({
    required this.dio,
    required this.storage,
    required this.refresh,
    required this.onSessionEnded,
  });

  static String _bearer(AuthTokens tokens) => 'Bearer ${tokens.accessToken}';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      if (!options.path.startsWith(_authPathPrefix)) {
        final tokens = await storage.read();
        if (tokens != null) options.headers[_header] = _bearer(tokens);
      }
    } catch (e) {
      // Yakalanmazsa istek sonsuza dek beklerdi.
      handler.reject(DioException(requestOptions: options, error: e));
      return;
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final Response<dynamic>? retried;
    try {
      retried = await _recover(err);
    } on DioException catch (e) {
      handler.next(e);
      return;
    } catch (e) {
      handler.next(DioException(requestOptions: err.requestOptions, error: e));
      return;
    }
    retried == null ? handler.next(err) : handler.resolve(retried);
  }

  /// Yinelenen isteğin yanıtını, yinelenecek bir şey yoksa `null` döndürür.
  Future<Response<dynamic>?> _recover(DioException err) async {
    final options = err.requestOptions;
    final sentHeader = options.headers[_header];
    if (sentHeader == null) return null;

    final error = ApiException.from(err);
    final reason = signedOutReasonOf(error);
    if (reason == null) return null;

    final tokens = await storage.read();
    // Oturum bu istek yoldayken zaten kapandı.
    if (tokens == null) return null;
    final isCurrent = _bearer(tokens) == sentHeader;

    if (error.code != 'TOKEN_EXPIRED' || options.extra[_retriedKey] == true) {
      if (isCurrent) await _endSession(reason);
      return null;
    }

    // Token başka bir isteğin yenilemesiyle değiştiyse yeniden yenilenmez.
    if (isCurrent) {
      final refreshError = await _refreshOnce(tokens);
      if (refreshError != null) throw refreshError;
    }
    if (await storage.read() == null) return null;

    options.extra[_retriedKey] = true;
    return dio.fetch<dynamic>(options);
  }

  /// Yenileme başarısızsa hatayı döndürür.
  Future<ApiException?> _refreshOnce(AuthTokens tokens) async {
    final running = _refreshing;
    if (running != null) return running.future;

    final completer = _refreshing = Completer<ApiException?>();
    ApiException? error;
    try {
      await _refresh(tokens);
    } catch (e) {
      error = ApiException.from(e);
    }
    _refreshing = null;
    completer.complete(error);
    return error;
  }

  Future<void> _refresh(AuthTokens old) async {
    try {
      final fresh = await refresh(old.refreshToken);
      if (await _isStored(old)) await storage.save(fresh);
    } on ApiException catch (e) {
      final reason = signedOutReasonOf(e);
      if (reason != null && await _isStored(old)) await _endSession(reason);
      rethrow;
    }
  }

  /// Yenileme sürerken çıkış yapılmış veya başka token yazılmış olabilir.
  Future<bool> _isStored(AuthTokens tokens) async =>
      (await storage.read())?.refreshToken == tokens.refreshToken;

  Future<void> _endSession(SignedOutReason reason) async {
    await storage.clear();
    await onSessionEnded(reason);
  }
}
