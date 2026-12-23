import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/api_client.dart';
import 'package:mobile_app/core/network/api_error_text.dart';
import 'package:mobile_app/core/network/api_exception.dart';
import 'package:mobile_app/l10n/app_localizations_en.dart';
import 'package:mobile_app/l10n/app_localizations_tr.dart';

DioException _dioError(
  DioExceptionType type, {
  int? statusCode,
  Object? body,
}) {
  final options = RequestOptions(path: '/test');
  return DioException(
    requestOptions: options,
    type: type,
    response: statusCode == null
        ? null
        : Response(
            requestOptions: options,
            statusCode: statusCode,
            data: body,
          ),
  );
}

void main() {
  group('ApiException.from', () {
    test('standart hata yanıtından kod, durum ve alanları okur', () {
      final e = ApiException.from(_dioError(
        DioExceptionType.badResponse,
        statusCode: 400,
        body: {
          'error': 'INVALID_REQUEST',
          'fields': ['name'],
        },
      ));

      expect(e.code, 'INVALID_REQUEST');
      expect(e.statusCode, 400);
      expect(e.fields, ['name']);
    });

    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.connectionError,
    ]) {
      test('${type.name} -> NETWORK_ERROR', () {
        expect(ApiException.from(_dioError(type)).code, 'NETWORK_ERROR');
      });
    }

    test('yanıtsız bilinmeyen hata -> UNKNOWN', () {
      final e = ApiException.from(_dioError(DioExceptionType.unknown));
      expect(e.code, 'UNKNOWN');
      expect(e.fields, isEmpty);
    });

    test('error anahtarı olmayan yanıt -> UNKNOWN', () {
      for (final body in ['<html>', {'message': 'x'}, null]) {
        final e = ApiException.from(_dioError(
          DioExceptionType.badResponse,
          statusCode: 502,
          body: body,
        ));
        expect(e.code, 'UNKNOWN');
        expect(e.statusCode, 502);
      }
    });

    test('ApiException olduğu gibi, diğer hatalar UNKNOWN döner', () {
      const original = ApiException(code: 'X');
      expect(ApiException.from(original), same(original));
      expect(ApiException.from(StateError('x')).code, 'UNKNOWN');
    });
  });

  test('apiErrorText her bilinen kod için TR ve EN ayrı metin döndürür', () {
    final tr = AppLocalizationsTr();
    final en = AppLocalizationsEn();
    const codes = [
      'NETWORK_ERROR',
      'RESOURCE_NOT_FOUND',
      'INVALID_REQUEST',
      'MAX_VEHICLE_LIMIT_REACHED',
      'INVALID_CREDENTIALS',
      'EMAIL_ALREADY_EXISTS',
      'ACCOUNT_BLOCKED',
      'TOKEN_EXPIRED',
      'FORBIDDEN',
      'TOO_MANY_REQUESTS',
      'LAST_SUPER_ADMIN',
      'FUEL_SYNC_UNAVAILABLE',
      'UNKNOWN',
    ];

    final trTexts = <String>{};
    for (final code in codes) {
      final trText = apiErrorText(tr, ApiException(code: code));
      final enText = apiErrorText(en, ApiException(code: code));
      expect(trText, isNotEmpty);
      expect(enText, isNotEmpty);
      expect(trText, isNot(enText));
      trTexts.add(trText);
    }
    expect(trTexts, hasLength(codes.length));
  });

  test('zaman aşımları AppConfig değerleridir', () {
    final options = ApiClient.create().options;
    expect(options.connectTimeout, const Duration(seconds: 60));
    expect(options.receiveTimeout, const Duration(seconds: 120));
  });

  test('aynı metni paylaşan kodlar', () {
    final tr = AppLocalizationsTr();
    String text(String code) => apiErrorText(tr, ApiException(code: code));
    expect(text('REFRESH_TOKEN_INVALID'), text('TOKEN_EXPIRED'));
    expect(text('INTERNAL_ERROR'), text('UNKNOWN'));
  });
}
