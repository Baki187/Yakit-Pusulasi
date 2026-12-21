// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Yakıt Pusulası';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get confirm => 'Onayla';

  @override
  String get loading => 'Yükleniyor…';

  @override
  String get emptyDefault => 'Burada henüz bir şey yok.';

  @override
  String get errorGeneric => 'Bir şeyler ters gitti. Tekrar dene.';

  @override
  String get errorNetwork => 'İnternet bağlantını kontrol et.';

  @override
  String get errorNotFound => 'Aradığın kayıt bulunamadı.';

  @override
  String get errorInvalidRequest => 'Girdiğin bilgileri kontrol et.';

  @override
  String get errorVehicleLimit => 'En fazla 5 araç ekleyebilirsin.';

  @override
  String get serverWaking => 'Sunucu uyanıyor, birkaç saniye sürebilir…';

  @override
  String get offlineBanner => 'Çevrimdışısın';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get ok => 'Tamam';

  @override
  String get save => 'Kaydet';

  @override
  String get exitHint => 'Çıkmak için tekrar geri tuşuna bas.';

  @override
  String get errorInvalidCredentials => 'E-posta veya parola hatalı.';

  @override
  String get errorEmailExists => 'Bu e-posta ile zaten bir hesap var.';

  @override
  String get errorAccountBlocked => 'Hesabın erişime kapatılmış.';

  @override
  String get errorSessionExpired => 'Oturumun sona erdi, tekrar giriş yap.';

  @override
  String get errorForbidden => 'Bu işlem için yetkin yok.';

  @override
  String get errorTooManyRequests => 'Çok fazla istek gönderdin, biraz bekle.';

  @override
  String get errorLastSuperAdmin =>
      'Son yönetici hesabı üzerinde bu işlem yapılamaz.';

  @override
  String get accountDeletedBanner => 'Hesabın silindi.';

  @override
  String get tabCalculate => 'Hesapla';

  @override
  String get tabPrices => 'Fiyatlar';

  @override
  String get tabVehicles => 'Araçlarım';

  @override
  String get tabGuestAccount => 'Hesap';

  @override
  String get tabProfile => 'Hesabım';

  @override
  String get signIn => 'Giriş yap';

  @override
  String get signUp => 'Kayıt ol';

  @override
  String get signUpPrompt => 'Hesabın yok mu? Kayıt ol';

  @override
  String get continueAsGuest => 'Misafir olarak devam et';

  @override
  String get email => 'E-posta';

  @override
  String get password => 'Parola';

  @override
  String get passwordRepeat => 'Parola tekrar';

  @override
  String get passwordShow => 'Parolayı göster';

  @override
  String get passwordHide => 'Parolayı gizle';

  @override
  String get displayName => 'Görünen ad';

  @override
  String get passwordRule => '8–72 karakter, en az bir harf ve bir rakam.';

  @override
  String get validationEmail => 'Geçerli bir e-posta gir.';

  @override
  String get validationPasswordRequired => 'Parolanı gir.';

  @override
  String get validationPasswordRule =>
      'Parola 8–72 karakter olmalı, en az bir harf ve bir rakam içermeli.';

  @override
  String get validationPasswordMismatch => 'Parolalar aynı değil.';

  @override
  String get validationPasswordSame =>
      'Yeni parola mevcut paroladan farklı olmalı.';

  @override
  String get validationDisplayName => 'Görünen ad 2–80 karakter olmalı.';

  @override
  String get loginRequiredTitle => 'Giriş yap veya kayıt ol';

  @override
  String get loginRequiredMessage =>
      'Araçlarını kaydetmek ve yönetmek için hesabınla giriş yap.';

  @override
  String get guestAccountTitle => 'Misafir olarak kullanıyorsun';

  @override
  String get guestAccountMessage =>
      'Hesap açarsan araçlarını kaydeder, her hesaplamada yeniden seçmezsin.';

  @override
  String get role => 'Rol';

  @override
  String get roleUser => 'Kullanıcı';

  @override
  String get roleAdmin => 'Yönetici';

  @override
  String get roleSuperAdmin => 'Sistem sahibi';

  @override
  String get editDisplayName => 'Görünen adı düzenle';

  @override
  String get changePassword => 'Parolayı değiştir';

  @override
  String get settings => 'Ayarlar';

  @override
  String get logout => 'Çıkış yap';

  @override
  String get logoutConfirm => 'Hesabından çıkmak istiyor musun?';

  @override
  String get currentPassword => 'Mevcut parola';

  @override
  String get newPassword => 'Yeni parola';

  @override
  String get newPasswordRepeat => 'Yeni parola tekrar';

  @override
  String get currentPasswordWrong => 'Mevcut parola hatalı';

  @override
  String get passwordWrong => 'Parola hatalı';

  @override
  String get passwordChanged =>
      'Parolan değiştirildi, diğer cihazlardaki oturumlar kapatıldı';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get languageSystem => 'Sistem';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsRetention => 'Rota saklama süresi';

  @override
  String get retention1m => '1 ay';

  @override
  String get retention3m => '3 ay';

  @override
  String get retention12m => '12 ay';

  @override
  String get retentionUnlimited => 'Sınırsız';

  @override
  String get deleteAccount => 'Hesabı sil';

  @override
  String get deleteAccountInfo => 'Hesabınla birlikte şunlar silinir:';

  @override
  String get deleteItemAccount => 'Hesap bilgilerin';

  @override
  String get deleteItemVehicles => 'Araçların';

  @override
  String get deleteItemRoutes => 'Kayıtlı rotaların';

  @override
  String get deleteItemFuelLogs => 'Yakıt kayıtların';

  @override
  String get deleteItemNotifications => 'Bildirimlerin';

  @override
  String get deleteAccountWarning => 'Bu işlem geri alınamaz.';

  @override
  String get deleteAccountAcknowledge => 'Geri alınamayacağını anlıyorum';

  @override
  String get fuelPricesTitle => 'Yakıt Fiyatları';

  @override
  String get fuelPricesEmpty => 'Fiyat verisi yok';

  @override
  String get fuelPricesStale => 'Bazı fiyatlar güncel olmayabilir.';

  @override
  String fuelPriceUpdated(String date) {
    return 'Son güncelleme: $date';
  }

  @override
  String get fuelPetrol => 'Benzin';

  @override
  String get fuelDiesel => 'Motorin';

  @override
  String get fuelLpg => 'LPG';

  @override
  String get fuelElectric => 'Elektrik';

  @override
  String get vehicleChoose => 'Araç seç';

  @override
  String get vehicleUse => 'Bu aracı kullan';
}
