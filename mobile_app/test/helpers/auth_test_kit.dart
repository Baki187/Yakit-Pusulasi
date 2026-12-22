import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/api_client.dart';
import 'package:mobile_app/core/theme/app_theme.dart';
import 'package:mobile_app/features/auth/models/auth_tokens.dart';
import 'package:mobile_app/features/auth/providers/auth_controller.dart';
import 'package:mobile_app/features/auth/services/token_storage.dart';
import 'package:mobile_app/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'calculation_test_kit.dart';
import 'fake_http_adapter.dart';
import 'in_memory_token_storage.dart';

const oldTokens = AuthTokens(accessToken: 'a1', refreshToken: 'r1');

const userPermissions = [
  'CATALOG_READ',
  'CALC_RUN',
  'PROFILE_OWN_MANAGE',
  'VEHICLE_OWN_MANAGE',
  'SUGGESTION_CREATE',
  'ROUTE_OWN_MANAGE',
  'FUEL_LOG_OWN_MANAGE',
  'NOTIFICATION_OWN_READ',
];

Map<String, Object> authJson(String access, String refresh) =>
    {'accessToken': access, 'refreshToken': refresh};

Map<String, Object> meJson({
  String role = 'USER',
  List<String> permissions = userPermissions,
  String displayName = 'Deneme Kullanıcı',
  String routeRetention = '3m',
}) =>
    {
      'id': 7,
      'email': 'deneme@example.com',
      'displayName': displayName,
      'preferredLanguage': 'tr',
      'routeRetention': routeRetention,
      'role': role,
      'permissions': permissions,
    };

/// Girişli kullanıcının sorunsuz çalışan sunucusu.
ResponseBody happyServer(RequestOptions o) => switch (o.path) {
      '/api/auth/login' ||
      '/api/auth/register' ||
      '/api/auth/refresh' ||
      '/api/me/password' =>
        jsonResponse(200, authJson('a2', 'r2')),
      '/api/auth/logout' => jsonResponse(204),
      '/api/me' when o.method == 'DELETE' => jsonResponse(204),
      '/api/me' || '/api/me/settings' => jsonResponse(200, meJson()),
      '/api/me/notifications/unread-count' => jsonResponse(200, {'count': 0}),
      '/api/me/notification-preferences' =>
        jsonResponse(200, {'fuelPriceAlerts': true}),
      _ => jsonResponse(200, const <Object>[]),
    };

/// Gerçek provider ağacı; yalnızca depo, HTTP adaptörü ve cihaz hizmetleri
/// (konum, paylaşım, bağlantı, harita karosu) sahtedir.
class AuthTestKit {
  final InMemoryTokenStorage storage;
  final FakeHttpAdapter server;
  final ProviderContainer container;

  AuthTestKit._(this.storage, this.server, this.container);

  factory AuthTestKit({
    AuthTokens? tokens,
    FutureOr<ResponseBody> Function(RequestOptions) handler = happyServer,
    Map<String, Object> prefs = const {},
    List<Override>? device,
  }) {
    SharedPreferences.setMockInitialValues(prefs);
    final storage = InMemoryTokenStorage(tokens);
    final server = FakeHttpAdapter(handler);
    final container = ProviderContainer(
      overrides: [
        tokenStorageProvider.overrideWithValue(storage),
        ...device ?? fakeDevice(),
      ],
    );
    addTearDown(container.dispose);
    container.read(dioProvider).httpClientAdapter = server;
    container.read(refreshDioProvider).httpClientAdapter = server;
    return AuthTestKit._(storage, server, container);
  }

  AuthController get auth => container.read(authControllerProvider.notifier);
  AuthState get state => container.read(authControllerProvider);
  Dio get dio => container.read(dioProvider);

  /// Ekranı verilen dil ve boyutta çizer.
  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(360, 640),
    String lang = 'tr',
    bool dark = false,
  }) async {
    setSize(tester, size);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: Locale(lang),
        theme: dark ? AppTheme.dark : AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ));
  }

  static void setSize(WidgetTester tester, Size size) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
  }
}
