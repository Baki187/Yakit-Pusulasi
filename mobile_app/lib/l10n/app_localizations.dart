import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr')
  ];

  /// No description provided for @appTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt Pusulası'**
  String get appTitle;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get confirm;

  /// No description provided for @loading.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor…'**
  String get loading;

  /// No description provided for @emptyDefault.
  ///
  /// In tr, this message translates to:
  /// **'Burada henüz bir şey yok.'**
  String get emptyDefault;

  /// No description provided for @errorGeneric.
  ///
  /// In tr, this message translates to:
  /// **'Bir şeyler ters gitti. Tekrar dene.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In tr, this message translates to:
  /// **'İnternet bağlantını kontrol et.'**
  String get errorNetwork;

  /// No description provided for @errorNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Aradığın kayıt bulunamadı.'**
  String get errorNotFound;

  /// No description provided for @errorInvalidRequest.
  ///
  /// In tr, this message translates to:
  /// **'Girdiğin bilgileri kontrol et.'**
  String get errorInvalidRequest;

  /// No description provided for @errorVehicleLimit.
  ///
  /// In tr, this message translates to:
  /// **'En fazla 5 araç ekleyebilirsin.'**
  String get errorVehicleLimit;

  /// No description provided for @serverWaking.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu uyanıyor, birkaç saniye sürebilir…'**
  String get serverWaking;

  /// No description provided for @offlineBanner.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışısın'**
  String get offlineBanner;

  /// No description provided for @themeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get themeDark;

  /// No description provided for @ok.
  ///
  /// In tr, this message translates to:
  /// **'Tamam'**
  String get ok;

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @exitHint.
  ///
  /// In tr, this message translates to:
  /// **'Çıkmak için tekrar geri tuşuna bas.'**
  String get exitHint;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In tr, this message translates to:
  /// **'E-posta veya parola hatalı.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-posta ile zaten bir hesap var.'**
  String get errorEmailExists;

  /// No description provided for @errorAccountBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın erişime kapatılmış.'**
  String get errorAccountBlocked;

  /// No description provided for @errorSessionExpired.
  ///
  /// In tr, this message translates to:
  /// **'Oturumun sona erdi, tekrar giriş yap.'**
  String get errorSessionExpired;

  /// No description provided for @errorForbidden.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem için yetkin yok.'**
  String get errorForbidden;

  /// No description provided for @errorTooManyRequests.
  ///
  /// In tr, this message translates to:
  /// **'Çok fazla istek gönderdin, biraz bekle.'**
  String get errorTooManyRequests;

  /// No description provided for @errorLastSuperAdmin.
  ///
  /// In tr, this message translates to:
  /// **'Son yönetici hesabı üzerinde bu işlem yapılamaz.'**
  String get errorLastSuperAdmin;

  /// No description provided for @accountDeletedBanner.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın silindi.'**
  String get accountDeletedBanner;

  /// No description provided for @tabCalculate.
  ///
  /// In tr, this message translates to:
  /// **'Hesapla'**
  String get tabCalculate;

  /// No description provided for @tabPrices.
  ///
  /// In tr, this message translates to:
  /// **'Fiyatlar'**
  String get tabPrices;

  /// No description provided for @tabVehicles.
  ///
  /// In tr, this message translates to:
  /// **'Araçlarım'**
  String get tabVehicles;

  /// No description provided for @tabGuestAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesap'**
  String get tabGuestAccount;

  /// No description provided for @tabProfile.
  ///
  /// In tr, this message translates to:
  /// **'Hesabım'**
  String get tabProfile;

  /// No description provided for @signIn.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yap'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt ol'**
  String get signUp;

  /// No description provided for @signUpPrompt.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın yok mu? Kayıt ol'**
  String get signUpPrompt;

  /// No description provided for @continueAsGuest.
  ///
  /// In tr, this message translates to:
  /// **'Misafir olarak devam et'**
  String get continueAsGuest;

  /// No description provided for @email.
  ///
  /// In tr, this message translates to:
  /// **'E-posta'**
  String get email;

  /// No description provided for @password.
  ///
  /// In tr, this message translates to:
  /// **'Parola'**
  String get password;

  /// No description provided for @passwordRepeat.
  ///
  /// In tr, this message translates to:
  /// **'Parola tekrar'**
  String get passwordRepeat;

  /// No description provided for @passwordShow.
  ///
  /// In tr, this message translates to:
  /// **'Parolayı göster'**
  String get passwordShow;

  /// No description provided for @passwordHide.
  ///
  /// In tr, this message translates to:
  /// **'Parolayı gizle'**
  String get passwordHide;

  /// No description provided for @displayName.
  ///
  /// In tr, this message translates to:
  /// **'Görünen ad'**
  String get displayName;

  /// No description provided for @passwordRule.
  ///
  /// In tr, this message translates to:
  /// **'8–72 karakter, en az bir harf ve bir rakam.'**
  String get passwordRule;

  /// No description provided for @validationEmail.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta gir.'**
  String get validationEmail;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In tr, this message translates to:
  /// **'Parolanı gir.'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordRule.
  ///
  /// In tr, this message translates to:
  /// **'Parola 8–72 karakter olmalı, en az bir harf ve bir rakam içermeli.'**
  String get validationPasswordRule;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In tr, this message translates to:
  /// **'Parolalar aynı değil.'**
  String get validationPasswordMismatch;

  /// No description provided for @validationPasswordSame.
  ///
  /// In tr, this message translates to:
  /// **'Yeni parola mevcut paroladan farklı olmalı.'**
  String get validationPasswordSame;

  /// No description provided for @validationDisplayName.
  ///
  /// In tr, this message translates to:
  /// **'Görünen ad 2–80 karakter olmalı.'**
  String get validationDisplayName;

  /// No description provided for @loginRequiredTitle.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yap veya kayıt ol'**
  String get loginRequiredTitle;

  /// No description provided for @loginRequiredMessage.
  ///
  /// In tr, this message translates to:
  /// **'Araçlarını kaydetmek ve yönetmek için hesabınla giriş yap.'**
  String get loginRequiredMessage;

  /// No description provided for @guestAccountTitle.
  ///
  /// In tr, this message translates to:
  /// **'Misafir olarak kullanıyorsun'**
  String get guestAccountTitle;

  /// No description provided for @guestAccountMessage.
  ///
  /// In tr, this message translates to:
  /// **'Hesap açarsan araçlarını kaydeder, her hesaplamada yeniden seçmezsin.'**
  String get guestAccountMessage;

  /// No description provided for @role.
  ///
  /// In tr, this message translates to:
  /// **'Rol'**
  String get role;

  /// No description provided for @roleUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı'**
  String get roleUser;

  /// No description provided for @roleAdmin.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici'**
  String get roleAdmin;

  /// No description provided for @roleSuperAdmin.
  ///
  /// In tr, this message translates to:
  /// **'Sistem sahibi'**
  String get roleSuperAdmin;

  /// No description provided for @editDisplayName.
  ///
  /// In tr, this message translates to:
  /// **'Görünen adı düzenle'**
  String get editDisplayName;

  /// No description provided for @changePassword.
  ///
  /// In tr, this message translates to:
  /// **'Parolayı değiştir'**
  String get changePassword;

  /// No description provided for @settings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yap'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Hesabından çıkmak istiyor musun?'**
  String get logoutConfirm;

  /// No description provided for @currentPassword.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut parola'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In tr, this message translates to:
  /// **'Yeni parola'**
  String get newPassword;

  /// No description provided for @newPasswordRepeat.
  ///
  /// In tr, this message translates to:
  /// **'Yeni parola tekrar'**
  String get newPasswordRepeat;

  /// No description provided for @currentPasswordWrong.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut parola hatalı'**
  String get currentPasswordWrong;

  /// No description provided for @passwordWrong.
  ///
  /// In tr, this message translates to:
  /// **'Parola hatalı'**
  String get passwordWrong;

  /// No description provided for @passwordChanged.
  ///
  /// In tr, this message translates to:
  /// **'Parolan değiştirildi, diğer cihazlardaki oturumlar kapatıldı'**
  String get passwordChanged;

  /// No description provided for @settingsTheme.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @settingsLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get languageSystem;

  /// No description provided for @languageTurkish.
  ///
  /// In tr, this message translates to:
  /// **'Türkçe'**
  String get languageTurkish;

  /// No description provided for @languageEnglish.
  ///
  /// In tr, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @settingsRetention.
  ///
  /// In tr, this message translates to:
  /// **'Rota saklama süresi'**
  String get settingsRetention;

  /// No description provided for @retention1m.
  ///
  /// In tr, this message translates to:
  /// **'1 ay'**
  String get retention1m;

  /// No description provided for @retention3m.
  ///
  /// In tr, this message translates to:
  /// **'3 ay'**
  String get retention3m;

  /// No description provided for @retention12m.
  ///
  /// In tr, this message translates to:
  /// **'12 ay'**
  String get retention12m;

  /// No description provided for @retentionUnlimited.
  ///
  /// In tr, this message translates to:
  /// **'Sınırsız'**
  String get retentionUnlimited;

  /// No description provided for @deleteAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabı sil'**
  String get deleteAccount;

  /// No description provided for @deleteAccountInfo.
  ///
  /// In tr, this message translates to:
  /// **'Hesabınla birlikte şunlar silinir:'**
  String get deleteAccountInfo;

  /// No description provided for @deleteItemAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesap bilgilerin'**
  String get deleteItemAccount;

  /// No description provided for @deleteItemVehicles.
  ///
  /// In tr, this message translates to:
  /// **'Araçların'**
  String get deleteItemVehicles;

  /// No description provided for @deleteItemRoutes.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı rotaların'**
  String get deleteItemRoutes;

  /// No description provided for @deleteItemFuelLogs.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt kayıtların'**
  String get deleteItemFuelLogs;

  /// No description provided for @deleteItemNotifications.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimlerin'**
  String get deleteItemNotifications;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem geri alınamaz.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountAcknowledge.
  ///
  /// In tr, this message translates to:
  /// **'Geri alınamayacağını anlıyorum'**
  String get deleteAccountAcknowledge;

  /// No description provided for @fuelPricesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt Fiyatları'**
  String get fuelPricesTitle;

  /// No description provided for @fuelPricesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat verisi yok'**
  String get fuelPricesEmpty;

  /// No description provided for @fuelPricesStale.
  ///
  /// In tr, this message translates to:
  /// **'Bazı fiyatlar güncel olmayabilir.'**
  String get fuelPricesStale;

  /// No description provided for @fuelPriceUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Son güncelleme: {date}'**
  String fuelPriceUpdated(String date);

  /// No description provided for @fuelPetrol.
  ///
  /// In tr, this message translates to:
  /// **'Benzin'**
  String get fuelPetrol;

  /// No description provided for @fuelDiesel.
  ///
  /// In tr, this message translates to:
  /// **'Motorin'**
  String get fuelDiesel;

  /// No description provided for @fuelLpg.
  ///
  /// In tr, this message translates to:
  /// **'LPG'**
  String get fuelLpg;

  /// No description provided for @fuelElectric.
  ///
  /// In tr, this message translates to:
  /// **'Elektrik'**
  String get fuelElectric;

  /// No description provided for @vehicleChoose.
  ///
  /// In tr, this message translates to:
  /// **'Araç seç'**
  String get vehicleChoose;

  /// No description provided for @vehicleUse.
  ///
  /// In tr, this message translates to:
  /// **'Bu aracı kullan'**
  String get vehicleUse;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
