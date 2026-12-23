/// Derleme zamanı yapılandırması.
///
/// Varsayılan adres, Android emülatöründen bilgisayardaki backend'e erişim
/// adresidir. Gerçek cihaz ve üretim için `--dart-define=API_BASE_URL=...`
/// verilir.
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  /// Zaman aşımları (docs/03 Bölüm 3.2): ücretsiz sunucunun uyanması uzun
  /// sürebilir.
  static const Duration connectTimeout = Duration(seconds: 60);
  static const Duration receiveTimeout = Duration(seconds: 120);
}
