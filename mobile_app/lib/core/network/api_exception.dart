import 'package:dio/dio.dart';

/// Backend'in standart hata yanıtının ve ağ hatalarının mobil karşılığı.
class ApiException implements Exception {
  static const String networkError = 'NETWORK_ERROR';
  static const String unknown = 'UNKNOWN';

  final String code;
  final int? statusCode;
  final List<String> fields;

  const ApiException({
    required this.code,
    this.statusCode,
    this.fields = const [],
  });

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is! DioException) return const ApiException(code: unknown);
    // Interceptor, token yenileme hatasını özgün isteğin hatası içinde iletir.
    final inner = error.error;
    if (inner is ApiException) return inner;

    final statusCode = error.response?.statusCode;
    final data = error.response?.data;
    if (data is Map && data['error'] != null) {
      final fields = data['fields'];
      return ApiException(
        code: data['error'].toString(),
        statusCode: statusCode,
        fields: fields is List
            ? fields.map((field) => field.toString()).toList()
            : const [],
      );
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.connectionError =>
        ApiException(code: networkError, statusCode: statusCode),
      _ => ApiException(code: unknown, statusCode: statusCode),
    };
  }

  @override
  String toString() => 'ApiException($code, statusCode: $statusCode)';
}
