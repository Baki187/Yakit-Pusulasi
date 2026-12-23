import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/network/api_exception.dart';
import 'package:mobile_app/features/auth/providers/auth_controller.dart';
import 'package:mobile_app/features/auth/providers/permission_provider.dart';
import 'package:mobile_app/features/vehicle/models/trim.dart';
import 'package:mobile_app/features/vehicle/models/user_vehicle.dart';
import 'package:mobile_app/features/vehicle/providers/selected_vehicle_provider.dart';
import 'package:mobile_app/features/vehicle/providers/user_vehicles_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/auth_test_kit.dart';
import 'helpers/fake_http_adapter.dart';

Matcher _signedOut(SignedOutReason reason) =>
    isA<AuthSignedOut>().having((s) => s.reason, 'reason', reason);

Matcher _throwsCode(String code) =>
    throwsA(isA<ApiException>().having((e) => e.code, 'code', code));

Future<bool?> _guestMode() async =>
    (await SharedPreferences.getInstance()).getBool('guest_mode');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('bootstrap', () {
    test('token ve misafir seçimi yoksa giriş istenir', () async {
      final kit = AuthTestKit();
      await kit.auth.bootstrap();
      expect(kit.state, _signedOut(SignedOutReason.none));
      expect(kit.server.requests, isEmpty);
    });

    test('token yok, misafir modu hatırlanmış', () async {
      final kit = AuthTestKit(prefs: {'guest_mode': true});
      await kit.auth.bootstrap();
      expect(kit.state, isA<AuthGuest>());
      expect(kit.container.read(permissionProvider),
          {'CATALOG_READ', 'CALC_RUN'});
    });

    test('geçerli yenileme token\'ı oturumu açar', () async {
      final kit = AuthTestKit(tokens: oldTokens);
      await kit.auth.bootstrap();
      expect(kit.state, isA<AuthSignedIn>());
      expect(kit.storage.tokens?.refreshToken, 'r2');
      expect(kit.server.authorizations.last, 'Bearer a2');
      expect(kit.server.requests.map((r) => r.receiveTimeout).toSet(),
          {const Duration(seconds: 120)});
    });

    test('geçersiz yenileme token\'ı', () async {
      final kit = AuthTestKit(
        tokens: oldTokens,
        handler: (_) => errorResponse(401, 'REFRESH_TOKEN_INVALID'),
      );
      await kit.auth.bootstrap();
      expect(kit.state, _signedOut(SignedOutReason.sessionExpired));
      expect(kit.storage.tokens, isNull);
    });

    test('ağ hatasında token korunur, yeniden denenebilir', () async {
      final kit = AuthTestKit(tokens: oldTokens, handler: networkError);
      await expectLater(kit.auth.bootstrap(), _throwsCode('NETWORK_ERROR'));
      expect(kit.state, isA<AuthUnknown>());
      expect(kit.storage.tokens, same(oldTokens));

      kit.server.handler = happyServer;
      await kit.auth.bootstrap();
      expect(kit.state, isA<AuthSignedIn>());
    });
  });

  test('giriş token\'ı saklar ve misafir seçimini siler', () async {
    final kit = AuthTestKit();
    await kit.auth.continueAsGuest();
    expect(await _guestMode(), isTrue);

    await kit.auth.login(email: 'a@b.co', password: 'parola123');
    expect(kit.state, isA<AuthSignedIn>());
    expect(kit.storage.tokens?.accessToken, 'a2');
    expect(await _guestMode(), isNull);
  });

  test('girişten sonra profil alınamazsa token kalmaz', () async {
    final kit = AuthTestKit(
      handler: (o) => o.path == '/api/me' ? networkError(o) : happyServer(o),
    );
    await kit.auth.continueAsGuest();
    await expectLater(kit.auth.login(email: 'a@b.co', password: 'x'),
        _throwsCode('NETWORK_ERROR'));
    expect(kit.storage.tokens, isNull);
    expect(kit.state, isA<AuthGuest>());
  });

  test('çıkış ağ hatasında da token\'ları siler', () async {
    final kit = AuthTestKit(tokens: oldTokens);
    await kit.auth.bootstrap();
    kit.server.handler = networkError;
    await kit.auth.logout();
    expect(kit.server.count('POST /api/auth/logout'), 1);
    expect(kit.storage.tokens, isNull);
    expect(kit.state, _signedOut(SignedOutReason.none));
  });

  test('parola değişince yeni çift saklanır, oturum sürer', () async {
    final kit = AuthTestKit(tokens: oldTokens);
    await kit.auth.bootstrap();
    kit.server.handler = (_) => jsonResponse(200, authJson('a3', 'r3'));
    await kit.auth.changePassword('eski1234', 'yeni1234');
    expect(kit.storage.tokens?.refreshToken, 'r3');
    expect(kit.state, isA<AuthSignedIn>());
  });

  test('hesap silme oturumu kapatır; yanlış parola kapatmaz', () async {
    final kit = AuthTestKit(tokens: oldTokens);
    await kit.auth.bootstrap();
    kit.server.handler =
        (_) => errorResponse(400, 'INVALID_REQUEST', fields: ['password']);
    await expectLater(
        kit.auth.deleteAccount('yanlis'), _throwsCode('INVALID_REQUEST'));
    expect(kit.state, isA<AuthSignedIn>());

    kit.server.handler = happyServer;
    await kit.auth.deleteAccount('dogru123');
    expect(kit.server.requests.last.data, {'password': 'dogru123'});
    expect(kit.storage.tokens, isNull);
    expect(kit.state, _signedOut(SignedOutReason.accountDeleted));
  });

  test('sunucu oturumu reddedince dioProvider denetleyiciye bildirir',
      () async {
    final kit = AuthTestKit(tokens: oldTokens);
    await kit.auth.bootstrap();
    kit.server.handler = (_) => errorResponse(403, 'ACCOUNT_BLOCKED');
    await expectLater(kit.dio.get<dynamic>('/api/me/vehicles'), throwsA(anything));
    expect(kit.state, _signedOut(SignedOutReason.accountBlocked));
  });

  group('araçlar', () {
    final unsaved = UserVehicle.unsaved(
      trim: const Trim(id: 5, engineFuelType: 'petrol'),
      activeFuelType: 'petrol',
    );

    test('misafirde istek atılmaz, girişte /api/me/vehicles çağrılır',
        () async {
      final kit = AuthTestKit();
      kit.container.listen(userVehiclesProvider, (_, __) {});
      await kit.auth.continueAsGuest();
      expect(await kit.container.read(userVehiclesProvider.future), isEmpty);
      expect(kit.server.requests, isEmpty);

      await kit.auth.login(email: 'a@b.co', password: 'parola123');
      await kit.container.read(userVehiclesProvider.future);
      expect(kit.server.count('GET /api/me/vehicles'), 1);
    });

    test('misafir seçimi girişte korunur, çıkışta silinir', () async {
      final kit = AuthTestKit();
      kit.container.listen(selectedVehicleProvider, (_, __) {});
      await kit.auth.continueAsGuest();
      kit.container.read(selectedVehicleProvider.notifier).select(unsaved);
      expect(unsaved.isSaved, isFalse);

      await kit.auth.login(email: 'a@b.co', password: 'parola123');
      expect(kit.container.read(selectedVehicleProvider), same(unsaved));

      await kit.auth.logout();
      expect(kit.container.read(selectedVehicleProvider), isNull);
    });
  });
}
