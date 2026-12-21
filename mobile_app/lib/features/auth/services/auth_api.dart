import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/auth_tokens.dart';
import '../models/user_profile.dart';

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(
    dio: ref.watch(dioProvider),
    refreshDio: ref.watch(refreshDioProvider),
  );
});

/// Kimlik ve hesap uçları; hatalar [ApiException] olarak fırlatılır.
class AuthApi {
  final Dio _dio;
  final Dio _refreshDio;

  AuthApi({required Dio dio, required Dio refreshDio})
      : _dio = dio,
        _refreshDio = refreshDio;

  Future<AuthTokens> register({
    required String email,
    required String password,
    required String displayName,
  }) {
    return _guard(() async {
      final res = await _dio.post('/api/auth/register', data: {
        'email': email,
        'password': password,
        'displayName': displayName,
      });
      return AuthTokens.fromJson(res.data);
    });
  }

  Future<AuthTokens> login({required String email, required String password}) {
    return _guard(() async {
      final res = await _dio.post(
        '/api/auth/login',
        data: {'email': email, 'password': password},
      );
      return AuthTokens.fromJson(res.data);
    });
  }

  Future<AuthTokens> refresh(String refreshToken, {Duration? timeout}) =>
      refreshWith(_refreshDio, refreshToken, timeout: timeout);

  /// Interceptor'ın da kullandığı yenileme; [plainDio] interceptor içermez.
  static Future<AuthTokens> refreshWith(
    Dio plainDio,
    String refreshToken, {
    Duration? timeout,
  }) {
    return _guard(() async {
      final res = await plainDio.post(
        '/api/auth/refresh',
        data: {'refreshToken': refreshToken},
        options: _timeoutOptions(timeout),
      );
      return AuthTokens.fromJson(res.data);
    });
  }

  Future<void> logout(String refreshToken) {
    return _guard(() async {
      await _dio.post('/api/auth/logout', data: {'refreshToken': refreshToken});
    });
  }

  Future<UserProfile> getMe({Duration? timeout}) {
    return _guard(() async {
      final res = await _dio.get('/api/me', options: _timeoutOptions(timeout));
      return UserProfile.fromJson(res.data);
    });
  }

  Future<UserProfile> updateProfile(String displayName) {
    return _guard(() async {
      final res = await _dio.put('/api/me', data: {'displayName': displayName});
      return UserProfile.fromJson(res.data);
    });
  }

  /// Diğer oturumlar kapanır; bu cihaz dönen yeni token çiftiyle sürer.
  Future<AuthTokens> changePassword(String current, String newPassword) {
    return _guard(() async {
      final res = await _dio.put('/api/me/password', data: {
        'currentPassword': current,
        'newPassword': newPassword,
      });
      return AuthTokens.fromJson(res.data);
    });
  }

  Future<UserProfile> updateSettings({
    String? preferredLanguage,
    String? routeRetention,
  }) {
    return _guard(() async {
      final res = await _dio.put('/api/me/settings', data: {
        if (preferredLanguage != null) 'preferredLanguage': preferredLanguage,
        if (routeRetention != null) 'routeRetention': routeRetention,
      });
      return UserProfile.fromJson(res.data);
    });
  }

  Future<void> deleteAccount(String password) {
    return _guard(() async {
      await _dio.delete('/api/me', data: {'password': password});
    });
  }

  static Options? _timeoutOptions(Duration? timeout) => timeout == null
      ? null
      : Options(connectTimeout: timeout, receiveTimeout: timeout);

  static Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
