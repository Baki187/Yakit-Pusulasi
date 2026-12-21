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
}
