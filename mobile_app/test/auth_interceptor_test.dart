import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/api_exception.dart';
import 'package:mobile_app/core/network/auth_interceptor.dart';
import 'package:mobile_app/features/auth/models/auth_tokens.dart';
import 'package:mobile_app/features/auth/providers/auth_controller.dart';
import 'package:mobile_app/features/auth/services/auth_api.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';
import 'helpers/in_memory_token_storage.dart';

class _Setup {
  final InMemoryTokenStorage storage;
  final FakeHttpAdapter server;
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://test.invalid'));
  final List<SignedOutReason> ended = [];

  _Setup(
    FutureOr<ResponseBody> Function(RequestOptions) handler, {
    AuthTokens? tokens = oldTokens,
  })  : storage = InMemoryTokenStorage(tokens),
        server = FakeHttpAdapter(handler) {
    final refreshDio = Dio(BaseOptions(baseUrl: 'http://test.invalid'))
      ..httpClientAdapter = server;
    dio
      ..httpClientAdapter = server
      ..interceptors.add(AuthInterceptor(
        dio: dio,
        storage: storage,
        refresh: (token) => AuthApi.refreshWith(refreshDio, token),
        onSessionEnded: (reason) async => ended.add(reason),
      ));
  }

  int get refreshCount => server.count('POST /api/auth/refresh');
}

/// Yalnızca `a2` token'ını kabul eden sunucu; yenileme [onRefresh]'e gider.
FutureOr<ResponseBody> Function(RequestOptions) _expiredServer(
  FutureOr<ResponseBody> Function(RequestOptions) onRefresh,
) {
  return (o) {
    if (o.path == '/api/auth/refresh') return onRefresh(o);
    return o.headers['Authorization'] == 'Bearer a2'
        ? jsonResponse(200, {'path': o.path})
        : errorResponse(401, 'TOKEN_EXPIRED');
  };
}

Future<ApiException> _errorOf(Future<Object?> request) async {
  try {
    await request;
  } catch (e) {
    return ApiException.from(e);
  }
  fail('hata bekleniyordu');
}

void main() {
  test('kimlik uçlarına token eklenmez, diğer yollara eklenir', () async {
    final s = _Setup((_) => jsonResponse(200, {}));
    await s.dio.post('/api/auth/login', data: {});
    await s.dio.get('/api/me');
    expect(s.server.authorizations, [null, 'Bearer a1']);
  });

  test('token yoksa başlık eklenmez ve 401 oturum olayı üretmez', () async {
    final s = _Setup((_) => errorResponse(401, 'UNAUTHORIZED'), tokens: null);
    final error = await _errorOf(s.dio.get('/api/me'));
    expect(error.code, 'UNAUTHORIZED');
    expect(s.server.authorizations, [null]);
    expect(s.ended, isEmpty);
  });

  test('eşzamanlı iki istek tek yenilemeyi bekler ve yinelenir', () async {
    final s = _Setup(_expiredServer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return jsonResponse(200, authJson('a2', 'r2'));
    }));

    final responses = await Future.wait([
      s.dio.get<dynamic>('/api/one'),
      s.dio.post<dynamic>('/api/two', data: {'x': 1}),
    ]);

    expect(responses.map((r) => r.data['path']), ['/api/one', '/api/two']);
    expect(s.refreshCount, 1);
    expect(s.server.count('GET /api/one'), 2);
    expect(s.server.count('POST /api/two'), 2);
    expect(s.server.requests.last.data, {'x': 1});
    expect(s.storage.tokens?.refreshToken, 'r2');
    expect(s.ended, isEmpty);
  });

  test('yenileme bittikten sonra gelen eski 401 yeniden yenilemez', () async {
    final slow = Completer<void>();
    final refresh = _expiredServer(
        (_) => jsonResponse(200, authJson('a2', 'r2')));
    final s = _Setup((o) async {
      final response = await refresh(o);
      if (o.path == '/api/slow' && !slow.isCompleted) await slow.future;
      return response;
    });

    final slowRequest = s.dio.get<dynamic>('/api/slow');
    await pumpEventQueue();
    await s.dio.get<dynamic>('/api/fast');
    slow.complete();

    expect((await slowRequest).statusCode, 200);
    expect(s.refreshCount, 1);
  });

  test('yinelenen istek yine 401 alırsa oturum düşer', () async {
    final s = _Setup((o) => o.path == '/api/auth/refresh'
        ? jsonResponse(200, authJson('a2', 'r2'))
        : errorResponse(401, 'TOKEN_EXPIRED'));

    await _errorOf(s.dio.get('/api/me'));

    expect(s.server.count('GET /api/me'), 2);
    expect(s.refreshCount, 1);
    expect(s.storage.tokens, isNull);
    expect(s.ended, [SignedOutReason.sessionExpired]);
  });

  test('REFRESH_TOKEN_INVALID oturumu düşürür', () async {
    final s = _Setup(
        _expiredServer((_) => errorResponse(401, 'REFRESH_TOKEN_INVALID')));

    final errors = await Future.wait(
        [_errorOf(s.dio.get('/api/one')), _errorOf(s.dio.get('/api/two'))]);

    expect(errors.map((e) => e.code).toSet(), {'REFRESH_TOKEN_INVALID'});
    expect(s.storage.tokens, isNull);
    expect(s.ended, [SignedOutReason.sessionExpired]);
  });

  test('TOKEN_EXPIRED dışındaki 401 yenilemeden oturumu düşürür', () async {
    final s = _Setup((_) => errorResponse(401, 'UNAUTHORIZED'));
    await _errorOf(s.dio.get('/api/me'));
    expect(s.refreshCount, 0);
    expect(s.storage.tokens, isNull);
    expect(s.ended, [SignedOutReason.sessionExpired]);
  });

  test('ACCOUNT_BLOCKED istekte ve yenilemede engelli nedeniyle düşürür',
      () async {
    final direct = _Setup((_) => errorResponse(403, 'ACCOUNT_BLOCKED'));
    final onRefresh =
        _Setup(_expiredServer((_) => errorResponse(403, 'ACCOUNT_BLOCKED')));

    for (final s in [direct, onRefresh]) {
      await _errorOf(s.dio.get('/api/me'));
      expect(s.storage.tokens, isNull);
      expect(s.ended, [SignedOutReason.accountBlocked]);
    }
  });

  test('403 FORBIDDEN oturumu düşürmez', () async {
    final s = _Setup((_) => errorResponse(403, 'FORBIDDEN'));
    await _errorOf(s.dio.get('/api/me'));
    expect(s.storage.tokens, isNotNull);
    expect(s.ended, isEmpty);
  });

  test('yenilemede ağ hatası token\'ları silmez, hata ekrana iletilir',
      () async {
    final s = _Setup(_expiredServer(networkError));
    final error = await _errorOf(s.dio.get('/api/me'));
    expect(error.code, ApiException.networkError);
    expect(s.storage.tokens, same(oldTokens));
    expect(s.ended, isEmpty);
  });

  test('yenileme sürerken çıkış yapılırsa yeni token depoya yazılmaz',
      () async {
    late final _Setup s;
    s = _Setup(_expiredServer((_) {
      s.storage.tokens = null;
      return jsonResponse(200, authJson('a2', 'r2'));
    }));
    await _errorOf(s.dio.get('/api/me'));
    expect(s.storage.tokens, isNull);
    expect(s.server.count('GET /api/me'), 1);
  });
}
