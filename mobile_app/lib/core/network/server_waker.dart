import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_client.dart';

final serverWakerProvider =
    Provider<ServerWaker>((ref) => ServerWaker(ref.watch(refreshDioProvider)));

/// Uyuyan ücretsiz sunucunun ayağa kalkmasını bekler (docs/08 Bölüm 3).
class ServerWaker {
  static const String path = '/api/health/live';
  static const Duration maxWait = Duration(minutes: 4);
  static const Duration retryDelay = Duration(seconds: 3);

  final Dio _dio;

  /// [_dio] interceptor içermez: uyandırma isteği token taşımaz.
  ServerWaker(this._dio);

  /// Sunucu yanıt verince veya internet yoksa döner; internet hatasını sonraki
  /// istek bildirir. [maxWait] dolarsa [TimeoutException] fırlatır.
  Future<void> waitUntilAwake() async {
    final cancel = CancelToken();
    try {
      await _poll(cancel).timeout(maxWait);
    } finally {
      cancel.cancel();
    }
  }

  Future<void> _poll(CancelToken cancel) async {
    while (!cancel.isCancelled) {
      try {
        await _dio.get<dynamic>(path, cancelToken: cancel);
        return;
      } on DioException catch (e) {
        if (!_mayBeWaking(e)) return;
      }
      await Future<void>.delayed(retryDelay);
    }
  }

  static bool _mayBeWaking(DioException error) => switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          true,
        _ => (error.response?.statusCode ?? 0) >= 500,
      };
}
