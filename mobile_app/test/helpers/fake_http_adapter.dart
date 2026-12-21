import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';

/// Ağa çıkmadan yanıt üreten adaptör; gelen istekleri kaydeder.
class FakeHttpAdapter implements HttpClientAdapter {
  FutureOr<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  /// İstek anındaki başlık; yineleme aynı `RequestOptions`'ı değiştirir.
  final List<String?> authorizations = [];

  FakeHttpAdapter(this.handler);

  /// `METOT /yol` biçiminde istek sayısı.
  int count(String request) =>
      requests.where((r) => '${r.method} ${r.path}' == request).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    authorizations.add(options.headers['Authorization'] as String?);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, [Object? body]) => ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

ResponseBody errorResponse(int status, String code, {List<String>? fields}) =>
    jsonResponse(status, {
      'error': code,
      'message': 'sunucu metni',
      if (fields != null) 'fields': fields,
    });

Never networkError(RequestOptions options) => throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
