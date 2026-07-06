import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Cihaz bazlı anonim UUID kimlik servisi.
/// İlk açılışta UUID üretir ve flutter_secure_storage'a şifreli kaydeder.
/// Sonraki açılışlarda aynı UUID okunur.
///
/// Bu UUID tüm backend isteklerinde X-User-ID header'ı olarak kullanılır.
/// Firebase Auth'a geçişte yalnızca bu ID'nin kaynağı değişir, şema değişmez.
class UserIdentityService {
  static const _storage = FlutterSecureStorage();
  static const _uuidKey = 'user_uuid';

  static String? _userId;

  /// Uygulamanın UUID'sini döner. [init] çağrılmadan kullanılamaz.
  static String get userId {
    assert(_userId != null, 'UserIdentityService.init() çağrılmadı!');
    return _userId!;
  }

  /// main() içinde WidgetsFlutterBinding.ensureInitialized() sonrası çağrılmalı.
  static Future<void> init() async {
    String? stored = await _storage.read(key: _uuidKey);
    if (stored == null || stored.isEmpty) {
      stored = const Uuid().v4();
      await _storage.write(key: _uuidKey, value: stored);
    }
    _userId = stored;
  }
}
