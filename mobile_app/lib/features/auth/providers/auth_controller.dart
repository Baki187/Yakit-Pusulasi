import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_exception.dart';
import '../models/auth_tokens.dart';
import '../models/user_profile.dart';
import '../services/auth_api.dart';
import '../services/token_storage.dart';

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Giriş yapan kullanıcının kimliği; misafirde ve çıkışta `null`.
final signedInUserIdProvider = Provider<int?>((ref) {
  final auth = ref.watch(authControllerProvider);
  return auth is AuthSignedIn ? auth.profile.id : null;
});

enum SignedOutReason { none, sessionExpired, accountBlocked, accountDeleted }

/// Hata oturumu düşürüyorsa nedenini, düşürmüyorsa `null` döndürür.
SignedOutReason? signedOutReasonOf(ApiException error) {
  if (error.statusCode == 401) return SignedOutReason.sessionExpired;
  if (error.statusCode == 403 && error.code == 'ACCOUNT_BLOCKED') {
    return SignedOutReason.accountBlocked;
  }
  return null;
}

sealed class AuthState {
  const AuthState();
}

/// Açılış: oturum henüz denetlenmedi.
class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthGuest extends AuthState {
  const AuthGuest();
}

class AuthSignedIn extends AuthState {
  final UserProfile profile;
  const AuthSignedIn(this.profile);
}

class AuthSignedOut extends AuthState {
  final SignedOutReason reason;
  const AuthSignedOut(this.reason);
}

/// Oturum durumu. İstek hataları [ApiException] olarak çağırana iletilir.
class AuthController extends Notifier<AuthState> {
  static const String guestModeKey = 'guest_mode';

  /// Sunucu uykudan uyanıyor olabilir.
  static const Duration bootstrapTimeout = Duration(seconds: 60);

  @override
  AuthState build() => const AuthUnknown();

  // `watch` değil `read`: dioProvider oturum sonunu bu denetleyiciye bildirir.
  AuthApi get _api => ref.read(authApiProvider);
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  /// Açılış denetimi. Ağ veya sunucu hatasında token'lar korunur, hata
  /// fırlatılır ve durum [AuthUnknown] kalır; ekran yeniden deneyebilir.
  Future<void> bootstrap() async {
    final tokens = await _storage.read();
    if (tokens == null) {
      state = await _startState(SignedOutReason.none);
      return;
    }
    try {
      final fresh =
          await _api.refresh(tokens.refreshToken, timeout: bootstrapTimeout);
      await _storage.save(fresh);
      state = AuthSignedIn(await _api.getMe(timeout: bootstrapTimeout));
    } on ApiException catch (e) {
      final reason = signedOutReasonOf(e);
      if (reason == null) rethrow;
      await _storage.clear();
      state = await _startState(reason);
    }
  }

  Future<void> login({required String email, required String password}) async {
    await _signIn(await _api.login(email: email, password: password));
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    await _signIn(await _api.register(
      email: email,
      password: password,
      displayName: displayName,
    ));
  }

  Future<void> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(guestModeKey, true);
    state = const AuthGuest();
  }

  /// Sunucuya ulaşılamasa da cihazdaki oturum kapanır.
  Future<void> logout() async {
    final tokens = await _storage.read();
    if (tokens != null) {
      try {
        await _api.logout(tokens.refreshToken);
      } on ApiException {
        // Yenileme token'ı sunucuda süresi dolunca geçersizleşir.
      }
    }
    await _signOut(SignedOutReason.none);
  }

  Future<void> refreshProfile() async => _setProfile(await _api.getMe());

  Future<void> updateProfile(String displayName) async =>
      _setProfile(await _api.updateProfile(displayName));

  Future<void> changePassword(String current, String newPassword) async =>
      _storage.save(await _api.changePassword(current, newPassword));

  Future<void> updateSettings({
    String? preferredLanguage,
    String? routeRetention,
  }) async {
    _setProfile(await _api.updateSettings(
      preferredLanguage: preferredLanguage,
      routeRetention: routeRetention,
    ));
  }

  Future<void> deleteAccount(String password) async {
    await _api.deleteAccount(password);
    await _signOut(SignedOutReason.accountDeleted);
  }

  /// Interceptor bildirir: sunucu oturumu artık kabul etmiyor.
  Future<void> sessionEnded(SignedOutReason reason) async {
    await _storage.clear();
    // Eşzamanlı isteklerin sonraki bildirimleri ilk nedeni ezmez.
    if (state is! AuthSignedOut) state = AuthSignedOut(reason);
  }

  Future<void> _signIn(AuthTokens tokens) async {
    await _storage.save(tokens);
    final UserProfile profile;
    try {
      profile = await _api.getMe();
    } catch (_) {
      // Yarım kalan giriş, misafir isteklerine token eklenmesine yol açmasın.
      await _storage.clear();
      rethrow;
    }
    await _clearGuestMode();
    state = AuthSignedIn(profile);
  }

  Future<void> _signOut(SignedOutReason reason) async {
    await _storage.clear();
    await _clearGuestMode();
    state = AuthSignedOut(reason);
  }

  /// İstek sürerken oturum kapandıysa geç gelen yanıt oturumu geri açmaz.
  void _setProfile(UserProfile profile) {
    if (state is AuthSignedIn) state = AuthSignedIn(profile);
  }

  Future<AuthState> _startState(SignedOutReason reason) async {
    final prefs = await SharedPreferences.getInstance();
    final isGuest = prefs.getBool(guestModeKey) ?? false;
    return isGuest ? const AuthGuest() : AuthSignedOut(reason);
  }

  Future<void> _clearGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(guestModeKey);
  }
}
