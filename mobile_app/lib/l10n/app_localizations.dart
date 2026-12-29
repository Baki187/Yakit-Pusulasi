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
  /// **'Araç sınırına ulaştın.'**
  String get errorVehicleLimit;

  /// No description provided for @serverWaking.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu uyanıyor, birkaç dakika sürebilir…'**
  String get serverWaking;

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
  /// **'Fiyatlar {days} günden eski olabilir; hesaplamada kendi fiyatını girebilirsin.'**
  String fuelPricesStale(int days);

  /// No description provided for @daysAgo.
  ///
  /// In tr, this message translates to:
  /// **'{days, plural, =0{bugün} =1{dün} other{{days} gün önce}}'**
  String daysAgo(int days);

  /// No description provided for @fuelPriceUpdatedBy.
  ///
  /// In tr, this message translates to:
  /// **'Güncelleyen: {name}'**
  String fuelPriceUpdatedBy(String name);

  /// No description provided for @fuelPriceConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat hâlâ geçerli, tarihini yenile'**
  String get fuelPriceConfirm;

  /// No description provided for @adminFuelTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt fiyatı güncelle'**
  String get adminFuelTitle;

  /// No description provided for @adminFuelIntro.
  ///
  /// In tr, this message translates to:
  /// **'{days} günden eski fiyatlar için kullanıcılar uyarılır. Yalnızca değiştirdiğin ve geçerli olduğunu onayladığın fiyatlar güncellenir.'**
  String adminFuelIntro(String days);

  /// No description provided for @adminFuelSync.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik kaynaktan güncelle'**
  String get adminFuelSync;

  /// No description provided for @errorFuelSyncUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik fiyat kaynağına şu an ulaşılamıyor; fiyatları elle girebilirsin.'**
  String get errorFuelSyncUnavailable;

  /// No description provided for @validationDecimals.
  ///
  /// In tr, this message translates to:
  /// **'En fazla {max} ondalık basamak gir.'**
  String validationDecimals(String max);

  /// No description provided for @tripCustomPrice.
  ///
  /// In tr, this message translates to:
  /// **'Kendi yakıt fiyatın'**
  String get tripCustomPrice;

  /// No description provided for @mapAttribution.
  ///
  /// In tr, this message translates to:
  /// **'OpenStreetMap katkıda bulunanlar'**
  String get mapAttribution;

  /// No description provided for @openLinkFailed.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı açılamadı.'**
  String get openLinkFailed;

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

  /// No description provided for @errorSuggestionLimit.
  ///
  /// In tr, this message translates to:
  /// **'En fazla 5 bekleyen önerin olabilir.'**
  String get errorSuggestionLimit;

  /// No description provided for @errorSuggestionReviewed.
  ///
  /// In tr, this message translates to:
  /// **'Bu öneri zaten incelenmiş.'**
  String get errorSuggestionReviewed;

  /// No description provided for @errorCatalogDuplicate.
  ///
  /// In tr, this message translates to:
  /// **'Bu adla bir kayıt zaten var.'**
  String get errorCatalogDuplicate;

  /// No description provided for @errorCatalogInUse.
  ///
  /// In tr, this message translates to:
  /// **'Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez.'**
  String get errorCatalogInUse;

  /// No description provided for @trimFuelInUse.
  ///
  /// In tr, this message translates to:
  /// **'Bu donanım kullanıcı araçlarında kullanıldığı için yakıt türü değiştirilemez.'**
  String get trimFuelInUse;

  /// No description provided for @fuelPhev.
  ///
  /// In tr, this message translates to:
  /// **'Şarjlı hibrit'**
  String get fuelPhev;

  /// No description provided for @fuelHev.
  ///
  /// In tr, this message translates to:
  /// **'Hibrit'**
  String get fuelHev;

  /// No description provided for @edit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @deleteConfirm.
  ///
  /// In tr, this message translates to:
  /// **'{name} silinsin mi?'**
  String deleteConfirm(String name);

  /// No description provided for @clear.
  ///
  /// In tr, this message translates to:
  /// **'Temizle'**
  String get clear;

  /// No description provided for @search.
  ///
  /// In tr, this message translates to:
  /// **'Ara'**
  String get search;

  /// No description provided for @searchEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç bulunamadı'**
  String get searchEmpty;

  /// No description provided for @searchMinLength.
  ///
  /// In tr, this message translates to:
  /// **'Aramak için en az 2 karakter yaz.'**
  String get searchMinLength;

  /// No description provided for @leave.
  ///
  /// In tr, this message translates to:
  /// **'Çık'**
  String get leave;

  /// No description provided for @saved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedildi'**
  String get saved;

  /// No description provided for @loadMore.
  ///
  /// In tr, this message translates to:
  /// **'Daha fazla yükle'**
  String get loadMore;

  /// No description provided for @moreActions.
  ///
  /// In tr, this message translates to:
  /// **'Diğer işlemler'**
  String get moreActions;

  /// No description provided for @notSpecified.
  ///
  /// In tr, this message translates to:
  /// **'Belirtilmedi'**
  String get notSpecified;

  /// No description provided for @optional.
  ///
  /// In tr, this message translates to:
  /// **'{label} (isteğe bağlı)'**
  String optional(String label);

  /// No description provided for @unitL100km.
  ///
  /// In tr, this message translates to:
  /// **'L/100 km'**
  String get unitL100km;

  /// No description provided for @unitKwh100km.
  ///
  /// In tr, this message translates to:
  /// **'kWh/100 km'**
  String get unitKwh100km;

  /// No description provided for @validationRequired.
  ///
  /// In tr, this message translates to:
  /// **'Bu alan zorunlu.'**
  String get validationRequired;

  /// No description provided for @validationRange.
  ///
  /// In tr, this message translates to:
  /// **'{min} ile {max} arasında bir değer gir.'**
  String validationRange(String min, String max);

  /// No description provided for @validationPositiveMax.
  ///
  /// In tr, this message translates to:
  /// **'0\'dan büyük, en fazla {max} olan bir değer gir.'**
  String validationPositiveMax(String max);

  /// No description provided for @validationYearOrder.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş yılı başlangıç yılından önce olamaz.'**
  String get validationYearOrder;

  /// No description provided for @vehicleAdd.
  ///
  /// In tr, this message translates to:
  /// **'Araç ekle'**
  String get vehicleAdd;

  /// No description provided for @vehicleAdded.
  ///
  /// In tr, this message translates to:
  /// **'Araç eklendi'**
  String get vehicleAdded;

  /// No description provided for @vehicleDelete.
  ///
  /// In tr, this message translates to:
  /// **'Aracı sil'**
  String get vehicleDelete;

  /// No description provided for @vehicleDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Araç silindi'**
  String get vehicleDeleted;

  /// No description provided for @vehicleEditTitle.
  ///
  /// In tr, this message translates to:
  /// **'Araç düzenle'**
  String get vehicleEditTitle;

  /// No description provided for @vehicleSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Marka, model veya donanım ara'**
  String get vehicleSearchHint;

  /// No description provided for @vehicleNotListed.
  ///
  /// In tr, this message translates to:
  /// **'Aracım listede yok'**
  String get vehicleNotListed;

  /// No description provided for @vehicleFuelQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Hangi yakıtı kullanıyorsun?'**
  String get vehicleFuelQuestion;

  /// No description provided for @vehiclesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz araç eklemedin'**
  String get vehiclesEmpty;

  /// No description provided for @vehiclePrimary.
  ///
  /// In tr, this message translates to:
  /// **'Ana araç'**
  String get vehiclePrimary;

  /// No description provided for @vehicleMakePrimary.
  ///
  /// In tr, this message translates to:
  /// **'Ana araç yap'**
  String get vehicleMakePrimary;

  /// No description provided for @vehiclePrimaryHint.
  ///
  /// In tr, this message translates to:
  /// **'Hesaplamalarda varsayılan olarak bu araç seçilir.'**
  String get vehiclePrimaryHint;

  /// No description provided for @vehiclePrimaryLocked.
  ///
  /// In tr, this message translates to:
  /// **'Değiştirmek için başka bir aracı ana araç yap.'**
  String get vehiclePrimaryLocked;

  /// No description provided for @vehicleNickname.
  ///
  /// In tr, this message translates to:
  /// **'Takma ad'**
  String get vehicleNickname;

  /// No description provided for @vehicleActiveFuel.
  ///
  /// In tr, this message translates to:
  /// **'Kullandığın yakıt'**
  String get vehicleActiveFuel;

  /// No description provided for @vehicleCustomPrice.
  ///
  /// In tr, this message translates to:
  /// **'Özel yakıt fiyatı'**
  String get vehicleCustomPrice;

  /// No description provided for @vehicleCustomPriceHint.
  ///
  /// In tr, this message translates to:
  /// **'Boş bırakırsan güncel fiyat kullanılır.'**
  String get vehicleCustomPriceHint;

  /// No description provided for @vehicleBrand.
  ///
  /// In tr, this message translates to:
  /// **'Marka'**
  String get vehicleBrand;

  /// No description provided for @vehicleModel.
  ///
  /// In tr, this message translates to:
  /// **'Model'**
  String get vehicleModel;

  /// No description provided for @vehicleYear.
  ///
  /// In tr, this message translates to:
  /// **'Yıl'**
  String get vehicleYear;

  /// No description provided for @vehicleEngineInfo.
  ///
  /// In tr, this message translates to:
  /// **'Motor bilgisi'**
  String get vehicleEngineInfo;

  /// No description provided for @vehicleFuelType.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt türü'**
  String get vehicleFuelType;

  /// No description provided for @modelsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bu markada model yok'**
  String get modelsEmpty;

  /// No description provided for @trimsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bu modelde donanım yok'**
  String get trimsEmpty;

  /// No description provided for @modelYearsOngoing.
  ///
  /// In tr, this message translates to:
  /// **'{start}–günümüz'**
  String modelYearsOngoing(String start);

  /// No description provided for @unsavedChangesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Değişiklikler kaydedilmedi'**
  String get unsavedChangesTitle;

  /// No description provided for @unsavedChangesMessage.
  ///
  /// In tr, this message translates to:
  /// **'Çıkarsan yaptığın değişiklikler kaybolur.'**
  String get unsavedChangesMessage;

  /// No description provided for @consumptionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tüketim'**
  String get consumptionTitle;

  /// No description provided for @consumptionCity.
  ///
  /// In tr, this message translates to:
  /// **'Şehir içi'**
  String get consumptionCity;

  /// No description provided for @consumptionHighway.
  ///
  /// In tr, this message translates to:
  /// **'Otoyol'**
  String get consumptionHighway;

  /// No description provided for @consumptionElectric.
  ///
  /// In tr, this message translates to:
  /// **'Elektrik tüketimi'**
  String get consumptionElectric;

  /// No description provided for @consumptionCityHighway.
  ///
  /// In tr, this message translates to:
  /// **'Şehir içi {city} · Otoyol {highway} {unit}'**
  String consumptionCityHighway(String city, String highway, String unit);

  /// No description provided for @consumptionFactory.
  ///
  /// In tr, this message translates to:
  /// **'Fabrika'**
  String get consumptionFactory;

  /// No description provided for @consumptionEffective.
  ///
  /// In tr, this message translates to:
  /// **'Etkin'**
  String get consumptionEffective;

  /// No description provided for @consumptionModeFactory.
  ///
  /// In tr, this message translates to:
  /// **'Fabrika değeri'**
  String get consumptionModeFactory;

  /// No description provided for @consumptionModePercent.
  ///
  /// In tr, this message translates to:
  /// **'Yüzde fark'**
  String get consumptionModePercent;

  /// No description provided for @consumptionModeCustom.
  ///
  /// In tr, this message translates to:
  /// **'Kendi değerim'**
  String get consumptionModeCustom;

  /// No description provided for @consumptionPercent.
  ///
  /// In tr, this message translates to:
  /// **'Fabrika değerine göre fark'**
  String get consumptionPercent;

  /// No description provided for @consumptionPercentHint.
  ///
  /// In tr, this message translates to:
  /// **'Daha çok yakıyorsa artı (10), daha az yakıyorsa eksi (-10) yaz.'**
  String get consumptionPercentHint;

  /// No description provided for @consumptionCustomHint.
  ///
  /// In tr, this message translates to:
  /// **'Birini boş bırakırsan onun için fabrika değeri kullanılır.'**
  String get consumptionCustomHint;

  /// No description provided for @consumptionPhevElectric.
  ///
  /// In tr, this message translates to:
  /// **'Elektrikle sürüşte {value} kWh/100 km (değişmez).'**
  String consumptionPhevElectric(String value);

  /// No description provided for @trimName.
  ///
  /// In tr, this message translates to:
  /// **'Donanım adı'**
  String get trimName;

  /// No description provided for @trimRange.
  ///
  /// In tr, this message translates to:
  /// **'Elektrikli menzil'**
  String get trimRange;

  /// No description provided for @trimPower.
  ///
  /// In tr, this message translates to:
  /// **'Motor gücü'**
  String get trimPower;

  /// No description provided for @trimDisplacement.
  ///
  /// In tr, this message translates to:
  /// **'Silindir hacmi'**
  String get trimDisplacement;

  /// No description provided for @trimCo2.
  ///
  /// In tr, this message translates to:
  /// **'CO₂ salımı'**
  String get trimCo2;

  /// No description provided for @trimAdd.
  ///
  /// In tr, this message translates to:
  /// **'Donanım ekle'**
  String get trimAdd;

  /// No description provided for @trimEdit.
  ///
  /// In tr, this message translates to:
  /// **'Donanımı düzenle'**
  String get trimEdit;

  /// No description provided for @brandAdd.
  ///
  /// In tr, this message translates to:
  /// **'Marka ekle'**
  String get brandAdd;

  /// No description provided for @brandEdit.
  ///
  /// In tr, this message translates to:
  /// **'Markayı düzenle'**
  String get brandEdit;

  /// No description provided for @brandCountry.
  ///
  /// In tr, this message translates to:
  /// **'Ülke'**
  String get brandCountry;

  /// No description provided for @brandCountryHint.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca marka katalogda yoksa kullanılır.'**
  String get brandCountryHint;

  /// No description provided for @modelAdd.
  ///
  /// In tr, this message translates to:
  /// **'Model ekle'**
  String get modelAdd;

  /// No description provided for @modelEdit.
  ///
  /// In tr, this message translates to:
  /// **'Modeli düzenle'**
  String get modelEdit;

  /// No description provided for @modelStartYear.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç yılı'**
  String get modelStartYear;

  /// No description provided for @modelEndYear.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş yılı'**
  String get modelEndYear;

  /// No description provided for @catalogEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt yok'**
  String get catalogEmpty;

  /// No description provided for @suggestionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Araç öner'**
  String get suggestionTitle;

  /// No description provided for @suggestionIntro.
  ///
  /// In tr, this message translates to:
  /// **'Aracını katalogda bulamadıysan bildir, inceleyip ekleyelim.'**
  String get suggestionIntro;

  /// No description provided for @suggestionSend.
  ///
  /// In tr, this message translates to:
  /// **'Öneriyi gönder'**
  String get suggestionSend;

  /// No description provided for @suggestionSent.
  ///
  /// In tr, this message translates to:
  /// **'Önerin gönderildi'**
  String get suggestionSent;

  /// No description provided for @mySuggestions.
  ///
  /// In tr, this message translates to:
  /// **'Önerilerim'**
  String get mySuggestions;

  /// No description provided for @suggestionsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz öneri göndermedin'**
  String get suggestionsEmpty;

  /// No description provided for @suggestionPending.
  ///
  /// In tr, this message translates to:
  /// **'Bekliyor'**
  String get suggestionPending;

  /// No description provided for @suggestionApproved.
  ///
  /// In tr, this message translates to:
  /// **'Onaylandı'**
  String get suggestionApproved;

  /// No description provided for @suggestionRejected.
  ///
  /// In tr, this message translates to:
  /// **'Reddedildi'**
  String get suggestionRejected;

  /// No description provided for @suggestionNote.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici notu: {note}'**
  String suggestionNote(String note);

  /// No description provided for @adminSection.
  ///
  /// In tr, this message translates to:
  /// **'Yönetim'**
  String get adminSection;

  /// No description provided for @adminSuggestionsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Araç önerileri'**
  String get adminSuggestionsTitle;

  /// No description provided for @adminSuggestionsEmptyPending.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen öneri yok'**
  String get adminSuggestionsEmptyPending;

  /// No description provided for @adminSuggestionsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Öneri yok'**
  String get adminSuggestionsEmpty;

  /// No description provided for @adminCatalogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Katalog yönetimi'**
  String get adminCatalogTitle;

  /// No description provided for @filterPending.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen'**
  String get filterPending;

  /// No description provided for @filterApproved.
  ///
  /// In tr, this message translates to:
  /// **'Onaylanan'**
  String get filterApproved;

  /// No description provided for @filterRejected.
  ///
  /// In tr, this message translates to:
  /// **'Reddedilen'**
  String get filterRejected;

  /// No description provided for @filterAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get filterAll;

  /// No description provided for @deletedAccount.
  ///
  /// In tr, this message translates to:
  /// **'Silinmiş hesap'**
  String get deletedAccount;

  /// No description provided for @suggestionDetailTitle.
  ///
  /// In tr, this message translates to:
  /// **'Öneri detayı'**
  String get suggestionDetailTitle;

  /// No description provided for @suggestionSubmitter.
  ///
  /// In tr, this message translates to:
  /// **'Gönderen'**
  String get suggestionSubmitter;

  /// No description provided for @suggestionDate.
  ///
  /// In tr, this message translates to:
  /// **'Gönderim tarihi'**
  String get suggestionDate;

  /// No description provided for @suggestionReviewer.
  ///
  /// In tr, this message translates to:
  /// **'İnceleyen'**
  String get suggestionReviewer;

  /// No description provided for @suggestionReviewDate.
  ///
  /// In tr, this message translates to:
  /// **'İnceleme tarihi'**
  String get suggestionReviewDate;

  /// No description provided for @adminNote.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici notu'**
  String get adminNote;

  /// No description provided for @approve.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get reject;

  /// No description provided for @approveTitle.
  ///
  /// In tr, this message translates to:
  /// **'Öneriyi onayla'**
  String get approveTitle;

  /// No description provided for @rejectTitle.
  ///
  /// In tr, this message translates to:
  /// **'Öneriyi reddet'**
  String get rejectTitle;

  /// No description provided for @rejectNoteHint.
  ///
  /// In tr, this message translates to:
  /// **'Not, öneriyi gönderen kullanıcıya gösterilir.'**
  String get rejectNoteHint;

  /// No description provided for @suggestionApprovedDone.
  ///
  /// In tr, this message translates to:
  /// **'Öneri onaylandı, donanım kataloğa eklendi'**
  String get suggestionApprovedDone;

  /// No description provided for @suggestionRejectedDone.
  ///
  /// In tr, this message translates to:
  /// **'Öneri reddedildi'**
  String get suggestionRejectedDone;

  /// No description provided for @errorRouteNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu noktalar arasında rota bulunamadı.'**
  String get errorRouteNotFound;

  /// No description provided for @errorRoutingUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Rota servisine şu an ulaşılamıyor, birazdan tekrar dene.'**
  String get errorRoutingUnavailable;

  /// No description provided for @errorGeocodingUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Adres arama şu an çalışmıyor.'**
  String get errorGeocodingUnavailable;

  /// No description provided for @errorFuelPriceMissing.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt fiyatı bulunamadı; araç ayarlarından özel fiyat girebilirsin.'**
  String get errorFuelPriceMissing;

  /// No description provided for @calculate.
  ///
  /// In tr, this message translates to:
  /// **'Hesapla'**
  String get calculate;

  /// No description provided for @tripOrigin.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç'**
  String get tripOrigin;

  /// No description provided for @tripStop.
  ///
  /// In tr, this message translates to:
  /// **'Durak {number}'**
  String tripStop(String number);

  /// No description provided for @tripDestination.
  ///
  /// In tr, this message translates to:
  /// **'Varış'**
  String get tripDestination;

  /// No description provided for @tripOriginMark.
  ///
  /// In tr, this message translates to:
  /// **'B'**
  String get tripOriginMark;

  /// No description provided for @tripDestinationMark.
  ///
  /// In tr, this message translates to:
  /// **'V'**
  String get tripDestinationMark;

  /// No description provided for @tripPickPoint.
  ///
  /// In tr, this message translates to:
  /// **'Nokta seç'**
  String get tripPickPoint;

  /// No description provided for @tripAddStop.
  ///
  /// In tr, this message translates to:
  /// **'Durak ekle'**
  String get tripAddStop;

  /// No description provided for @tripRemoveStop.
  ///
  /// In tr, this message translates to:
  /// **'Durağı sil'**
  String get tripRemoveStop;

  /// No description provided for @tripReorderStop.
  ///
  /// In tr, this message translates to:
  /// **'Sırayı değiştirmek için sürükle'**
  String get tripReorderStop;

  /// No description provided for @tripStopLimit.
  ///
  /// In tr, this message translates to:
  /// **'En fazla {max} durak ekleyebilirsin.'**
  String tripStopLimit(int max);

  /// No description provided for @tripSwap.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç ile varışı değiştir'**
  String get tripSwap;

  /// No description provided for @tripRoundTrip.
  ///
  /// In tr, this message translates to:
  /// **'Gidiş-dönüş'**
  String get tripRoundTrip;

  /// No description provided for @tripPassengers.
  ///
  /// In tr, this message translates to:
  /// **'Kişi sayısı'**
  String get tripPassengers;

  /// No description provided for @tripPassengersLess.
  ///
  /// In tr, this message translates to:
  /// **'Kişi azalt'**
  String get tripPassengersLess;

  /// No description provided for @tripPassengersMore.
  ///
  /// In tr, this message translates to:
  /// **'Kişi artır'**
  String get tripPassengersMore;

  /// No description provided for @mapMakeOrigin.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç yap'**
  String get mapMakeOrigin;

  /// No description provided for @mapMakeDestination.
  ///
  /// In tr, this message translates to:
  /// **'Varış yap'**
  String get mapMakeDestination;

  /// No description provided for @myLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumum'**
  String get myLocation;

  /// No description provided for @locationRationale.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç noktanı otomatik seçmek için konumun kullanılır. Konumun saklanmaz.'**
  String get locationRationale;

  /// No description provided for @locationDenied.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni yok; noktayı aramayla veya haritadan seçebilirsin.'**
  String get locationDenied;

  /// No description provided for @locationUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Konumun alınamadı; noktayı aramayla veya haritadan seçebilirsin.'**
  String get locationUnavailable;

  /// No description provided for @locationOpenSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarları aç'**
  String get locationOpenSettings;

  /// No description provided for @sharedLocationFailed.
  ///
  /// In tr, this message translates to:
  /// **'Konum okunamadı'**
  String get sharedLocationFailed;

  /// No description provided for @addressSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Adres veya yer ara'**
  String get addressSearchHint;

  /// No description provided for @pickOnMap.
  ///
  /// In tr, this message translates to:
  /// **'Haritadan seç'**
  String get pickOnMap;

  /// No description provided for @pickThisPoint.
  ///
  /// In tr, this message translates to:
  /// **'Bu noktayı seç'**
  String get pickThisPoint;

  /// No description provided for @recentSearches.
  ///
  /// In tr, this message translates to:
  /// **'Son aramalar'**
  String get recentSearches;

  /// No description provided for @resultTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç'**
  String get resultTitle;

  /// No description provided for @resultTotal.
  ///
  /// In tr, this message translates to:
  /// **'Toplam'**
  String get resultTotal;

  /// No description provided for @resultPerPerson.
  ///
  /// In tr, this message translates to:
  /// **'Kişi başı ({count} kişi)'**
  String resultPerPerson(String count);

  /// No description provided for @resultBreakdown.
  ///
  /// In tr, this message translates to:
  /// **'Döküm'**
  String get resultBreakdown;

  /// No description provided for @resultFuel.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt'**
  String get resultFuel;

  /// No description provided for @resultTolls.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri'**
  String get resultTolls;

  /// No description provided for @resultTollsNotIncluded.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri henüz hesaba dahil değil'**
  String get resultTollsNotIncluded;

  /// No description provided for @estimated.
  ///
  /// In tr, this message translates to:
  /// **'tahmini'**
  String get estimated;

  /// No description provided for @resultDistance.
  ///
  /// In tr, this message translates to:
  /// **'Mesafe'**
  String get resultDistance;

  /// No description provided for @resultDuration.
  ///
  /// In tr, this message translates to:
  /// **'Süre'**
  String get resultDuration;

  /// No description provided for @resultOutbound.
  ///
  /// In tr, this message translates to:
  /// **'Gidiş (yakıt)'**
  String get resultOutbound;

  /// No description provided for @resultReturn.
  ///
  /// In tr, this message translates to:
  /// **'Dönüş (yakıt)'**
  String get resultReturn;

  /// No description provided for @resultRoadShare.
  ///
  /// In tr, this message translates to:
  /// **'{label}: {distance} (%{percent})'**
  String resultRoadShare(String label, String distance, String percent);

  /// No description provided for @resultVehicle.
  ///
  /// In tr, this message translates to:
  /// **'Araç'**
  String get resultVehicle;

  /// No description provided for @resultCo2.
  ///
  /// In tr, this message translates to:
  /// **'CO₂'**
  String get resultCo2;

  /// No description provided for @resultNoEmission.
  ///
  /// In tr, this message translates to:
  /// **'Egzoz salınımı yok'**
  String get resultNoEmission;

  /// No description provided for @resultPrice.
  ///
  /// In tr, this message translates to:
  /// **'Kullanılan fiyat'**
  String get resultPrice;

  /// No description provided for @resultPriceCustom.
  ///
  /// In tr, this message translates to:
  /// **'Özel fiyat'**
  String get resultPriceCustom;

  /// No description provided for @resultPriceNational.
  ///
  /// In tr, this message translates to:
  /// **'Güncel fiyat'**
  String get resultPriceNational;

  /// No description provided for @resultPriceNationalDate.
  ///
  /// In tr, this message translates to:
  /// **'Güncel fiyat · {date}'**
  String resultPriceNationalDate(String date);

  /// No description provided for @resultPriceStale.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt fiyatı güncel olmayabilir.'**
  String get resultPriceStale;

  /// No description provided for @share.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get share;

  /// No description provided for @openInGoogleMaps.
  ///
  /// In tr, this message translates to:
  /// **'Google Maps\'te aç'**
  String get openInGoogleMaps;

  /// No description provided for @openInYandexMaps.
  ///
  /// In tr, this message translates to:
  /// **'Yandex Haritalar\'da aç'**
  String get openInYandexMaps;

  /// No description provided for @openMapsFailed.
  ///
  /// In tr, this message translates to:
  /// **'Harita uygulaması açılamadı.'**
  String get openMapsFailed;

  /// No description provided for @shareFailed.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşım açılamadı.'**
  String get shareFailed;

  /// No description provided for @durationMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String durationMinutes(String minutes);

  /// No description provided for @durationHours.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa {minutes} dk'**
  String durationHours(String hours, String minutes);

  /// No description provided for @shareRoundTrip.
  ///
  /// In tr, this message translates to:
  /// **'{route} (gidiş-dönüş)'**
  String shareRoundTrip(String route);

  /// No description provided for @shareDistance.
  ///
  /// In tr, this message translates to:
  /// **'Mesafe: {distance} · Süre: {duration}'**
  String shareDistance(String distance, String duration);

  /// No description provided for @shareFuel.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt: {amount} · {cost}'**
  String shareFuel(String amount, String cost);

  /// No description provided for @shareTollsNotIncluded.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri: henüz dahil değil'**
  String get shareTollsNotIncluded;

  /// No description provided for @shareTolls.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri: {cost}'**
  String shareTolls(String cost);

  /// No description provided for @shareTollsEstimated.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri: {cost} (tahmini)'**
  String shareTollsEstimated(String cost);

  /// No description provided for @shareTotal.
  ///
  /// In tr, this message translates to:
  /// **'Toplam: {total}'**
  String shareTotal(String total);

  /// No description provided for @shareTotalPerPerson.
  ///
  /// In tr, this message translates to:
  /// **'Toplam: {total} · Kişi başı: {perPerson} ({count} kişi)'**
  String shareTotalPerPerson(String total, String perPerson, String count);

  /// No description provided for @shareVehicle.
  ///
  /// In tr, this message translates to:
  /// **'Araç: {name} ({fuel})'**
  String shareVehicle(String name, String fuel);

  /// No description provided for @yes.
  ///
  /// In tr, this message translates to:
  /// **'Evet'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In tr, this message translates to:
  /// **'Hayır'**
  String get no;

  /// No description provided for @tabRoutes.
  ///
  /// In tr, this message translates to:
  /// **'Rotalar'**
  String get tabRoutes;

  /// No description provided for @tabFuelLog.
  ///
  /// In tr, this message translates to:
  /// **'Defter'**
  String get tabFuelLog;

  /// No description provided for @view.
  ///
  /// In tr, this message translates to:
  /// **'Görüntüle'**
  String get view;

  /// No description provided for @errorRouteNameExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu adla kayıtlı bir rotan var.'**
  String get errorRouteNameExists;

  /// No description provided for @errorRouteLimit.
  ///
  /// In tr, this message translates to:
  /// **'En fazla 50 rota kaydedebilirsin.'**
  String get errorRouteLimit;

  /// No description provided for @errorRouteVehicleMissing.
  ///
  /// In tr, this message translates to:
  /// **'Bu rotanın aracı silinmiş; hesaplamak için bir araç seç.'**
  String get errorRouteVehicleMissing;

  /// No description provided for @errorRealConsumptionUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek tüketim için yeterli \'depo doldu\' kaydı yok.'**
  String get errorRealConsumptionUnavailable;

  /// No description provided for @vehiclesNeeded.
  ///
  /// In tr, this message translates to:
  /// **'Önce bir araç ekle'**
  String get vehiclesNeeded;

  /// No description provided for @routesTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı rotalar'**
  String get routesTitle;

  /// No description provided for @routesSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Rota adı ara'**
  String get routesSearchHint;

  /// No description provided for @routesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı rota yok; bir rota hesaplayıp kaydet'**
  String get routesEmpty;

  /// No description provided for @routesSearchEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Aramanla eşleşen rota yok'**
  String get routesSearchEmpty;

  /// No description provided for @routesRetention.
  ///
  /// In tr, this message translates to:
  /// **'Rotaların {period} kullanılmazsa silinir'**
  String routesRetention(String period);

  /// No description provided for @routeExpiresIn.
  ///
  /// In tr, this message translates to:
  /// **'{days, plural, =0{Bugün silinecek} other{{days} gün sonra silinecek}}'**
  String routeExpiresIn(int days);

  /// No description provided for @routeStopCount.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, other{{count} durak}}'**
  String routeStopCount(int count);

  /// No description provided for @routeLastUsed.
  ///
  /// In tr, this message translates to:
  /// **'Son kullanım: {date}'**
  String routeLastUsed(String date);

  /// No description provided for @routeNoVehicle.
  ///
  /// In tr, this message translates to:
  /// **'Araç seçilmemiş'**
  String get routeNoVehicle;

  /// No description provided for @routeSaveTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rotayı kaydet'**
  String get routeSaveTitle;

  /// No description provided for @routeLoginMessage.
  ///
  /// In tr, this message translates to:
  /// **'Rotalarını kaydetmek için giriş yap.'**
  String get routeLoginMessage;

  /// No description provided for @routeName.
  ///
  /// In tr, this message translates to:
  /// **'Rota adı'**
  String get routeName;

  /// No description provided for @routeDays.
  ///
  /// In tr, this message translates to:
  /// **'Haftada kaç gün'**
  String get routeDays;

  /// No description provided for @routeVehicleNotSaved.
  ///
  /// In tr, this message translates to:
  /// **'Bu araç hesabına kayıtlı değil; rota araçsız kaydedilecek'**
  String get routeVehicleNotSaved;

  /// No description provided for @routeDetailTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rota detayı'**
  String get routeDetailTitle;

  /// No description provided for @routeRename.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden adlandır'**
  String get routeRename;

  /// No description provided for @routeDelete.
  ///
  /// In tr, this message translates to:
  /// **'Rotayı sil'**
  String get routeDelete;

  /// No description provided for @routeDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Rota silindi'**
  String get routeDeleted;

  /// No description provided for @routeVehicleMissing.
  ///
  /// In tr, this message translates to:
  /// **'Bu rotanın aracı yok; hesaplamak için bir araç seç.'**
  String get routeVehicleMissing;

  /// No description provided for @routeRecalculate.
  ///
  /// In tr, this message translates to:
  /// **'Güncel fiyatla hesapla'**
  String get routeRecalculate;

  /// No description provided for @routeOpenInCalculate.
  ///
  /// In tr, this message translates to:
  /// **'Hesapla ekranında aç'**
  String get routeOpenInCalculate;

  /// No description provided for @monthlyCostTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aylık maliyet'**
  String get monthlyCostTitle;

  /// No description provided for @monthlyCostPickDays.
  ///
  /// In tr, this message translates to:
  /// **'Haftada kaç gün kullandığını seç'**
  String get monthlyCostPickDays;

  /// No description provided for @monthlyCostCalculate.
  ///
  /// In tr, this message translates to:
  /// **'Aylık tutarı görmek için güncel fiyatla hesapla'**
  String get monthlyCostCalculate;

  /// No description provided for @monthlyCostBasis.
  ///
  /// In tr, this message translates to:
  /// **'{days, plural, other{Haftada {days} gün, son hesaplanan tutara göre}}'**
  String monthlyCostBasis(int days);

  /// No description provided for @fuelLogTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt defteri'**
  String get fuelLogTitle;

  /// No description provided for @fuelLogEmpty.
  ///
  /// In tr, this message translates to:
  /// **'İlk yakıt alımını ekle'**
  String get fuelLogEmpty;

  /// No description provided for @fuelLogAdd.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt ekle'**
  String get fuelLogAdd;

  /// No description provided for @fuelLogEdit.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı düzenle'**
  String get fuelLogEdit;

  /// No description provided for @fuelLogDelete.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı sil'**
  String get fuelLogDelete;

  /// No description provided for @fuelLogDeleteConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Bu yakıt kaydı silinsin mi?'**
  String get fuelLogDeleteConfirm;

  /// No description provided for @fuelLogDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt silindi'**
  String get fuelLogDeleted;

  /// No description provided for @fuelLogDate.
  ///
  /// In tr, this message translates to:
  /// **'Tarih'**
  String get fuelLogDate;

  /// No description provided for @fuelLogAmount.
  ///
  /// In tr, this message translates to:
  /// **'Miktar'**
  String get fuelLogAmount;

  /// No description provided for @fuelLogCost.
  ///
  /// In tr, this message translates to:
  /// **'Tutar'**
  String get fuelLogCost;

  /// No description provided for @fuelLogUnitPrice.
  ///
  /// In tr, this message translates to:
  /// **'Birim fiyat'**
  String get fuelLogUnitPrice;

  /// No description provided for @fuelLogOdometer.
  ///
  /// In tr, this message translates to:
  /// **'Kilometre sayacı'**
  String get fuelLogOdometer;

  /// No description provided for @fuelLogLastOdometer.
  ///
  /// In tr, this message translates to:
  /// **'Son kayıt: {distance}'**
  String fuelLogLastOdometer(String distance);

  /// No description provided for @fuelLogOdometerConflict.
  ///
  /// In tr, this message translates to:
  /// **'Kilometre, önceki ve sonraki kayıtlarla uyumlu değil'**
  String get fuelLogOdometerConflict;

  /// No description provided for @fuelLogFullTank.
  ///
  /// In tr, this message translates to:
  /// **'Depo doldu'**
  String get fuelLogFullTank;

  /// No description provided for @fuelLogFullTankHint.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek tüketim, \'depo doldu\' kayıtları arasında hesaplanır.'**
  String get fuelLogFullTankHint;

  /// No description provided for @realConsumptionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek tüketim'**
  String get realConsumptionTitle;

  /// No description provided for @realConsumptionInsufficient.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek tüketim için en az iki \'depo doldu\' kaydı gerekir'**
  String get realConsumptionInsufficient;

  /// No description provided for @realConsumptionPhevElectric.
  ///
  /// In tr, this message translates to:
  /// **'Elektrik modunda gerçek tüketim hesaplanmaz'**
  String get realConsumptionPhevElectric;

  /// No description provided for @realConsumptionBasis.
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, other{{count} aralık · {distance}}}'**
  String realConsumptionBasis(int count, String distance);

  /// No description provided for @realConsumptionMore.
  ///
  /// In tr, this message translates to:
  /// **'Aracın etkin tüketiminden %{percent} fazla'**
  String realConsumptionMore(String percent);

  /// No description provided for @realConsumptionLess.
  ///
  /// In tr, this message translates to:
  /// **'Aracın etkin tüketiminden %{percent} az'**
  String realConsumptionLess(String percent);

  /// No description provided for @realConsumptionSame.
  ///
  /// In tr, this message translates to:
  /// **'Aracın etkin tüketimiyle aynı'**
  String get realConsumptionSame;

  /// No description provided for @realConsumptionApply.
  ///
  /// In tr, this message translates to:
  /// **'Bu değeri kullan'**
  String get realConsumptionApply;

  /// No description provided for @realConsumptionApplyMessage.
  ///
  /// In tr, this message translates to:
  /// **'Aracın ortalama tüketimi {oldValue} yerine {newValue} olacak. Sonraki hesaplamalarda bu değer kullanılır.'**
  String realConsumptionApplyMessage(String oldValue, String newValue);

  /// No description provided for @realConsumptionApplied.
  ///
  /// In tr, this message translates to:
  /// **'Aracın tüketimi güncellendi'**
  String get realConsumptionApplied;

  /// No description provided for @realConsumptionOutOfRange.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek tüketim fabrika değerinden çok farklı; kayıtlarını kontrol et.'**
  String get realConsumptionOutOfRange;

  /// No description provided for @monthlySpendTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aylık yakıt harcaması'**
  String get monthlySpendTitle;

  /// No description provided for @monthlySpendBar.
  ///
  /// In tr, this message translates to:
  /// **'{month}: {amount}'**
  String monthlySpendBar(String month, String amount);

  /// No description provided for @resultTollsNone.
  ///
  /// In tr, this message translates to:
  /// **'Bu rotada ücretli geçiş yok'**
  String get resultTollsNone;

  /// No description provided for @resultTollsPartial.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri eksik olabilir'**
  String get resultTollsPartial;

  /// No description provided for @resultTollsMayDiffer.
  ///
  /// In tr, this message translates to:
  /// **'Gişe ücreti farklı olabilir'**
  String get resultTollsMayDiffer;

  /// No description provided for @resultTollTimes.
  ///
  /// In tr, this message translates to:
  /// **'{name} × {count}'**
  String resultTollTimes(String name, String count);

  /// No description provided for @tollTariffDateValue.
  ///
  /// In tr, this message translates to:
  /// **'Tarife tarihi: {date}'**
  String tollTariffDateValue(String date);

  /// No description provided for @shareTollsNone.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri: yok'**
  String get shareTollsNone;

  /// No description provided for @shareTollsUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri: hesaplanamadı'**
  String get shareTollsUnknown;

  /// No description provided for @shareTollsPartial.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş ücretleri: {cost} (tahmini, eksik olabilir)'**
  String shareTollsPartial(String cost);

  /// No description provided for @monthlyCostIncludes.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt ve geçiş ücretleri dahil'**
  String get monthlyCostIncludes;

  /// No description provided for @errorTollNameExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu adla bir tarife zaten var.'**
  String get errorTollNameExists;

  /// No description provided for @tollBridge.
  ///
  /// In tr, this message translates to:
  /// **'Köprü'**
  String get tollBridge;

  /// No description provided for @tollTunnel.
  ///
  /// In tr, this message translates to:
  /// **'Tünel'**
  String get tollTunnel;

  /// No description provided for @tollHighway.
  ///
  /// In tr, this message translates to:
  /// **'Otoyol'**
  String get tollHighway;

  /// No description provided for @adminTollsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş tarifeleri'**
  String get adminTollsTitle;

  /// No description provided for @tollsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Tarife yok'**
  String get tollsEmpty;

  /// No description provided for @tollsSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Tarife adı ara'**
  String get tollsSearchHint;

  /// No description provided for @tollPointsSection.
  ///
  /// In tr, this message translates to:
  /// **'Köprü ve tüneller'**
  String get tollPointsSection;

  /// No description provided for @tollRoadsSection.
  ///
  /// In tr, this message translates to:
  /// **'Otoyollar'**
  String get tollRoadsSection;

  /// No description provided for @tollInactive.
  ///
  /// In tr, this message translates to:
  /// **'Pasif'**
  String get tollInactive;

  /// No description provided for @tollActive.
  ///
  /// In tr, this message translates to:
  /// **'Aktif'**
  String get tollActive;

  /// No description provided for @tollActiveHint.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca aktif tarifeler hesaplamada kullanılır.'**
  String get tollActiveHint;

  /// No description provided for @tollActiveOf.
  ///
  /// In tr, this message translates to:
  /// **'{name}, aktif'**
  String tollActiveOf(String name);

  /// No description provided for @tollAdd.
  ///
  /// In tr, this message translates to:
  /// **'Ekle'**
  String get tollAdd;

  /// No description provided for @tollPointKind.
  ///
  /// In tr, this message translates to:
  /// **'Köprü veya tünel'**
  String get tollPointKind;

  /// No description provided for @tollPointAdd.
  ///
  /// In tr, this message translates to:
  /// **'Köprü veya tünel ekle'**
  String get tollPointAdd;

  /// No description provided for @tollPointEdit.
  ///
  /// In tr, this message translates to:
  /// **'Geçişi düzenle'**
  String get tollPointEdit;

  /// No description provided for @tollRoadAdd.
  ///
  /// In tr, this message translates to:
  /// **'Otoyol ekle'**
  String get tollRoadAdd;

  /// No description provided for @tollRoadEdit.
  ///
  /// In tr, this message translates to:
  /// **'Otoyolu düzenle'**
  String get tollRoadEdit;

  /// No description provided for @tollName.
  ///
  /// In tr, this message translates to:
  /// **'Ad'**
  String get tollName;

  /// No description provided for @tollType.
  ///
  /// In tr, this message translates to:
  /// **'Tür'**
  String get tollType;

  /// No description provided for @tollPrice.
  ///
  /// In tr, this message translates to:
  /// **'Ücret'**
  String get tollPrice;

  /// No description provided for @tollFullPrice.
  ///
  /// In tr, this message translates to:
  /// **'Tam parkur ücreti'**
  String get tollFullPrice;

  /// No description provided for @tollTariffDate.
  ///
  /// In tr, this message translates to:
  /// **'Tarife tarihi'**
  String get tollTariffDate;

  /// No description provided for @tollMapping.
  ///
  /// In tr, this message translates to:
  /// **'Eşleme ayarları'**
  String get tollMapping;

  /// No description provided for @tollMappingHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu alanlar rotanın hangi yoldan geçtiğini bulmak için kullanılır. Yalnızca ücret güncelliyorsan değiştirme.'**
  String get tollMappingHint;

  /// No description provided for @tollLatitude.
  ///
  /// In tr, this message translates to:
  /// **'Enlem'**
  String get tollLatitude;

  /// No description provided for @tollLongitude.
  ///
  /// In tr, this message translates to:
  /// **'Boylam'**
  String get tollLongitude;

  /// No description provided for @tollRadius.
  ///
  /// In tr, this message translates to:
  /// **'Tespit yarıçapı'**
  String get tollRadius;

  /// No description provided for @tollRoadRef.
  ///
  /// In tr, this message translates to:
  /// **'Yol kodu'**
  String get tollRoadRef;

  /// No description provided for @tollRoadRefHint.
  ///
  /// In tr, this message translates to:
  /// **'Birden fazlaysa virgülle ayır (O-21,O-51).'**
  String get tollRoadRefHint;

  /// No description provided for @tollNamePattern.
  ///
  /// In tr, this message translates to:
  /// **'Ad kalıbı'**
  String get tollNamePattern;

  /// No description provided for @tollNamePatternHint.
  ///
  /// In tr, this message translates to:
  /// **'Yol kodu boşsa yol adında aranır.'**
  String get tollNamePatternHint;

  /// No description provided for @tollLength.
  ///
  /// In tr, this message translates to:
  /// **'Uzunluk'**
  String get tollLength;

  /// No description provided for @tollMinLat.
  ///
  /// In tr, this message translates to:
  /// **'En düşük enlem'**
  String get tollMinLat;

  /// No description provided for @tollMaxLat.
  ///
  /// In tr, this message translates to:
  /// **'En yüksek enlem'**
  String get tollMaxLat;

  /// No description provided for @tollMinLng.
  ///
  /// In tr, this message translates to:
  /// **'En düşük boylam'**
  String get tollMinLng;

  /// No description provided for @tollMaxLng.
  ///
  /// In tr, this message translates to:
  /// **'En yüksek boylam'**
  String get tollMaxLng;

  /// No description provided for @validationTollMatch.
  ///
  /// In tr, this message translates to:
  /// **'Yol kodu veya ad kalıbı gir.'**
  String get validationTollMatch;

  /// No description provided for @validationBoundsOrder.
  ///
  /// In tr, this message translates to:
  /// **'Alt sınır üst sınırdan küçük olmalı.'**
  String get validationBoundsOrder;

  /// No description provided for @validationMinLength.
  ///
  /// In tr, this message translates to:
  /// **'En az {min} karakter yaz.'**
  String validationMinLength(String min);

  /// No description provided for @tollDeactivate.
  ///
  /// In tr, this message translates to:
  /// **'Pasif yap'**
  String get tollDeactivate;

  /// No description provided for @tollDeactivateMessage.
  ///
  /// In tr, this message translates to:
  /// **'{name} hesaplamalarda kullanılmaz. Kayıt listede kalır ve yeniden açılabilir.'**
  String tollDeactivateMessage(String name);

  /// No description provided for @tollDeactivateUnsaved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydetmediğin değişiklikler kaybolur.'**
  String get tollDeactivateUnsaved;

  /// No description provided for @tollDeactivated.
  ///
  /// In tr, this message translates to:
  /// **'Tarife pasif yapıldı'**
  String get tollDeactivated;

  /// No description provided for @undo.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get undo;

  /// No description provided for @notificationsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler'**
  String get notificationsTitle;

  /// No description provided for @notificationsUnread.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler, {count} okunmamış'**
  String notificationsUnread(String count);

  /// No description provided for @notificationUnread.
  ///
  /// In tr, this message translates to:
  /// **'Okunmamış'**
  String get notificationUnread;

  /// No description provided for @notificationsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bildirimin yok'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In tr, this message translates to:
  /// **'Tümünü okundu işaretle'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Bildirim silindi'**
  String get notificationDeleted;

  /// No description provided for @notificationUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir bildirimin var'**
  String get notificationUnknown;

  /// No description provided for @notificationPetrolIncrease.
  ///
  /// In tr, this message translates to:
  /// **'Benzine zam geldi'**
  String get notificationPetrolIncrease;

  /// No description provided for @notificationPetrolDecrease.
  ///
  /// In tr, this message translates to:
  /// **'Benzinde indirim'**
  String get notificationPetrolDecrease;

  /// No description provided for @notificationDieselIncrease.
  ///
  /// In tr, this message translates to:
  /// **'Motorine zam geldi'**
  String get notificationDieselIncrease;

  /// No description provided for @notificationDieselDecrease.
  ///
  /// In tr, this message translates to:
  /// **'Motorinde indirim'**
  String get notificationDieselDecrease;

  /// No description provided for @notificationLpgIncrease.
  ///
  /// In tr, this message translates to:
  /// **'LPG\'ye zam geldi'**
  String get notificationLpgIncrease;

  /// No description provided for @notificationLpgDecrease.
  ///
  /// In tr, this message translates to:
  /// **'LPG\'de indirim'**
  String get notificationLpgDecrease;

  /// No description provided for @notificationElectricIncrease.
  ///
  /// In tr, this message translates to:
  /// **'Elektriğe zam geldi'**
  String get notificationElectricIncrease;

  /// No description provided for @notificationElectricDecrease.
  ///
  /// In tr, this message translates to:
  /// **'Elektrikte indirim'**
  String get notificationElectricDecrease;

  /// No description provided for @notificationFuelBody.
  ///
  /// In tr, this message translates to:
  /// **'Yeni fiyat {newPrice} (önceki {oldPrice}, {change})'**
  String notificationFuelBody(String newPrice, String oldPrice, String change);

  /// No description provided for @notificationSuggestionApproved.
  ///
  /// In tr, this message translates to:
  /// **'Araç önerin onaylandı'**
  String get notificationSuggestionApproved;

  /// No description provided for @notificationSuggestionApprovedBody.
  ///
  /// In tr, this message translates to:
  /// **'{vehicle} artık araç listesinde.'**
  String notificationSuggestionApprovedBody(String vehicle);

  /// No description provided for @notificationSuggestionRejected.
  ///
  /// In tr, this message translates to:
  /// **'Araç önerin reddedildi'**
  String get notificationSuggestionRejected;

  /// No description provided for @timeJustNow.
  ///
  /// In tr, this message translates to:
  /// **'az önce'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk önce'**
  String timeMinutesAgo(String minutes);

  /// No description provided for @timeHoursAgo.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa önce'**
  String timeHoursAgo(String hours);

  /// No description provided for @settingsFuelAlerts.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt fiyatı bildirimleri'**
  String get settingsFuelAlerts;

  /// No description provided for @settingsFuelAlertsHint.
  ///
  /// In tr, this message translates to:
  /// **'Araçlarının kullandığı yakıtın fiyatı değişince bildirim al.'**
  String get settingsFuelAlertsHint;

  /// No description provided for @vehicleLimit.
  ///
  /// In tr, this message translates to:
  /// **'En fazla {max} araç ekleyebilirsin.'**
  String vehicleLimit(int max);

  /// No description provided for @adminPanelTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yönetim paneli'**
  String get adminPanelTitle;

  /// No description provided for @adminShortcuts.
  ///
  /// In tr, this message translates to:
  /// **'Kısayollar'**
  String get adminShortcuts;

  /// No description provided for @statsTotalUsers.
  ///
  /// In tr, this message translates to:
  /// **'Toplam kullanıcı'**
  String get statsTotalUsers;

  /// No description provided for @statsNewUsers.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 günde {count} yeni'**
  String statsNewUsers(int count);

  /// No description provided for @statsToday.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü hesaplama'**
  String get statsToday;

  /// No description provided for @statsBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Engelli kullanıcı'**
  String get statsBlocked;

  /// No description provided for @statsPending.
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen öneri'**
  String get statsPending;

  /// No description provided for @statsPeriod.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün'**
  String statsPeriod(int days);

  /// No description provided for @statsDaily.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hesaplama'**
  String get statsDaily;

  /// No description provided for @statsPeriodTotal.
  ///
  /// In tr, this message translates to:
  /// **'Son {days} günde {count} hesaplama'**
  String statsPeriodTotal(int days, int count);

  /// No description provided for @statsBar.
  ///
  /// In tr, this message translates to:
  /// **'{date}: {count} hesaplama'**
  String statsBar(String date, int count);

  /// No description provided for @statsBarHint.
  ///
  /// In tr, this message translates to:
  /// **'Günün sayısını görmek için çubuğa dokun.'**
  String get statsBarHint;

  /// No description provided for @statsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz veri yok'**
  String get statsEmpty;

  /// No description provided for @statsTopVehicles.
  ///
  /// In tr, this message translates to:
  /// **'En çok kullanılan araçlar'**
  String get statsTopVehicles;

  /// No description provided for @adminUsersTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcılar'**
  String get adminUsersTitle;

  /// No description provided for @adminUsersSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Ad veya e-posta ara'**
  String get adminUsersSearchHint;

  /// No description provided for @adminUsersEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı bulunamadı'**
  String get adminUsersEmpty;

  /// No description provided for @userStatusActive.
  ///
  /// In tr, this message translates to:
  /// **'Etkin'**
  String get userStatusActive;

  /// No description provided for @userStatusBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Engelli'**
  String get userStatusBlocked;

  /// No description provided for @adminUserTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı detayı'**
  String get adminUserTitle;

  /// No description provided for @adminUserStatus.
  ///
  /// In tr, this message translates to:
  /// **'Durum'**
  String get adminUserStatus;

  /// No description provided for @adminUserCreatedAt.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt tarihi'**
  String get adminUserCreatedAt;

  /// No description provided for @adminUserLastLogin.
  ///
  /// In tr, this message translates to:
  /// **'Son giriş'**
  String get adminUserLastLogin;

  /// No description provided for @adminUserNeverSignedIn.
  ///
  /// In tr, this message translates to:
  /// **'Henüz giriş yapmadı'**
  String get adminUserNeverSignedIn;

  /// No description provided for @adminUserVehicles.
  ///
  /// In tr, this message translates to:
  /// **'Araç sayısı'**
  String get adminUserVehicles;

  /// No description provided for @adminUserBlock.
  ///
  /// In tr, this message translates to:
  /// **'Engelle'**
  String get adminUserBlock;

  /// No description provided for @adminUserUnblock.
  ///
  /// In tr, this message translates to:
  /// **'Engeli kaldır'**
  String get adminUserUnblock;

  /// No description provided for @adminUserBlockTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcıyı engelle'**
  String get adminUserBlockTitle;

  /// No description provided for @adminUserBlockMessage.
  ///
  /// In tr, this message translates to:
  /// **'{name}: açık oturumları kapanır ve yeniden giriş yapamaz.'**
  String adminUserBlockMessage(String name);

  /// No description provided for @adminUserUnblockMessage.
  ///
  /// In tr, this message translates to:
  /// **'{name}: yeniden giriş yapabilir.'**
  String adminUserUnblockMessage(String name);

  /// No description provided for @adminUserBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı engellendi'**
  String get adminUserBlocked;

  /// No description provided for @adminUserUnblocked.
  ///
  /// In tr, this message translates to:
  /// **'Engel kaldırıldı'**
  String get adminUserUnblocked;

  /// No description provided for @adminUserRoleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rolü değiştir'**
  String get adminUserRoleTitle;

  /// No description provided for @adminUserMakeAdminMessage.
  ///
  /// In tr, this message translates to:
  /// **'{name}: yönetici olur; kullanıcıları, kataloğu, fiyatları ve tarifeleri yönetebilir.'**
  String adminUserMakeAdminMessage(String name);

  /// No description provided for @adminUserMakeUserMessage.
  ///
  /// In tr, this message translates to:
  /// **'{name}: yönetim yetkilerini kaybeder.'**
  String adminUserMakeUserMessage(String name);

  /// No description provided for @adminUserRoleChanged.
  ///
  /// In tr, this message translates to:
  /// **'Rol değiştirildi'**
  String get adminUserRoleChanged;

  /// No description provided for @adminUserLockedSelf.
  ///
  /// In tr, this message translates to:
  /// **'Kendi hesabını buradan yönetemezsin.'**
  String get adminUserLockedSelf;

  /// No description provided for @adminUserLockedOwner.
  ///
  /// In tr, this message translates to:
  /// **'Sistem sahibi hesabı yönetilemez.'**
  String get adminUserLockedOwner;

  /// No description provided for @adminUserLockedAdmin.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici hesaplarını yalnızca sistem sahibi yönetebilir.'**
  String get adminUserLockedAdmin;

  /// No description provided for @auditTitle.
  ///
  /// In tr, this message translates to:
  /// **'Denetim kaydı'**
  String get auditTitle;

  /// No description provided for @auditEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt yok'**
  String get auditEmpty;

  /// No description provided for @auditActionFilter.
  ///
  /// In tr, this message translates to:
  /// **'Olay türü'**
  String get auditActionFilter;

  /// No description provided for @auditFrom.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç tarihi'**
  String get auditFrom;

  /// No description provided for @auditTo.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş tarihi'**
  String get auditTo;

  /// No description provided for @auditAnyDate.
  ///
  /// In tr, this message translates to:
  /// **'Seçilmedi'**
  String get auditAnyDate;

  /// No description provided for @auditDateOrder.
  ///
  /// In tr, this message translates to:
  /// **'Başlangıç tarihi bitişten sonra olamaz.'**
  String get auditDateOrder;

  /// No description provided for @auditClearFilters.
  ///
  /// In tr, this message translates to:
  /// **'Filtreleri temizle'**
  String get auditClearFilters;

  /// No description provided for @auditActor.
  ///
  /// In tr, this message translates to:
  /// **'Yapan: {name}'**
  String auditActor(String name);

  /// No description provided for @auditTarget.
  ///
  /// In tr, this message translates to:
  /// **'Hedef: {target}'**
  String auditTarget(String target);

  /// No description provided for @auditNoActor.
  ///
  /// In tr, this message translates to:
  /// **'Sistem veya silinmiş hesap'**
  String get auditNoActor;

  /// No description provided for @auditActionRegister.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt olundu'**
  String get auditActionRegister;

  /// No description provided for @auditActionLogin.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yapıldı'**
  String get auditActionLogin;

  /// No description provided for @auditActionLoginFailed.
  ///
  /// In tr, this message translates to:
  /// **'Hatalı giriş denemesi'**
  String get auditActionLoginFailed;

  /// No description provided for @auditActionLogout.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yapıldı'**
  String get auditActionLogout;

  /// No description provided for @auditActionPasswordChanged.
  ///
  /// In tr, this message translates to:
  /// **'Parola değiştirildi'**
  String get auditActionPasswordChanged;

  /// No description provided for @auditActionAccountDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Hesap silindi'**
  String get auditActionAccountDeleted;

  /// No description provided for @auditActionRoleAssigned.
  ///
  /// In tr, this message translates to:
  /// **'Rol atandı'**
  String get auditActionRoleAssigned;

  /// No description provided for @auditActionUserBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı engellendi'**
  String get auditActionUserBlocked;

  /// No description provided for @auditActionUserUnblocked.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcının engeli kaldırıldı'**
  String get auditActionUserUnblocked;

  /// No description provided for @auditActionFuelPriceUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt fiyatı güncellendi'**
  String get auditActionFuelPriceUpdated;

  /// No description provided for @auditActionTollUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Geçiş tarifesi değişti'**
  String get auditActionTollUpdated;

  /// No description provided for @auditActionCatalogChanged.
  ///
  /// In tr, this message translates to:
  /// **'Katalog değişti'**
  String get auditActionCatalogChanged;

  /// No description provided for @auditActionSuggestionApproved.
  ///
  /// In tr, this message translates to:
  /// **'Araç önerisi onaylandı'**
  String get auditActionSuggestionApproved;

  /// No description provided for @auditActionSuggestionRejected.
  ///
  /// In tr, this message translates to:
  /// **'Araç önerisi reddedildi'**
  String get auditActionSuggestionRejected;

  /// No description provided for @auditActionSettingChanged.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama ayarı değişti'**
  String get auditActionSettingChanged;

  /// No description provided for @auditActionTokenReuse.
  ///
  /// In tr, this message translates to:
  /// **'Eski oturum anahtarı yeniden kullanıldı'**
  String get auditActionTokenReuse;

  /// No description provided for @auditTargetUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı'**
  String get auditTargetUser;

  /// No description provided for @auditTargetBrand.
  ///
  /// In tr, this message translates to:
  /// **'Marka'**
  String get auditTargetBrand;

  /// No description provided for @auditTargetModel.
  ///
  /// In tr, this message translates to:
  /// **'Model'**
  String get auditTargetModel;

  /// No description provided for @auditTargetTrim.
  ///
  /// In tr, this message translates to:
  /// **'Donanım'**
  String get auditTargetTrim;

  /// No description provided for @auditTargetSuggestion.
  ///
  /// In tr, this message translates to:
  /// **'Araç önerisi'**
  String get auditTargetSuggestion;

  /// No description provided for @auditTargetFuelPrice.
  ///
  /// In tr, this message translates to:
  /// **'Yakıt fiyatı'**
  String get auditTargetFuelPrice;

  /// No description provided for @auditTargetTollPoint.
  ///
  /// In tr, this message translates to:
  /// **'Köprü veya tünel'**
  String get auditTargetTollPoint;

  /// No description provided for @auditTargetTollRoad.
  ///
  /// In tr, this message translates to:
  /// **'Otoyol'**
  String get auditTargetTollRoad;

  /// No description provided for @auditTargetSetting.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama ayarı'**
  String get auditTargetSetting;

  /// No description provided for @auditOperationCreate.
  ///
  /// In tr, this message translates to:
  /// **'Eklendi'**
  String get auditOperationCreate;

  /// No description provided for @auditOperationUpdate.
  ///
  /// In tr, this message translates to:
  /// **'Güncellendi'**
  String get auditOperationUpdate;

  /// No description provided for @auditOperationDelete.
  ///
  /// In tr, this message translates to:
  /// **'Silindi'**
  String get auditOperationDelete;

  /// No description provided for @adminSettingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama ayarları'**
  String get adminSettingsTitle;

  /// No description provided for @settingMaxVehicles.
  ///
  /// In tr, this message translates to:
  /// **'Araç sınırı'**
  String get settingMaxVehicles;

  /// No description provided for @settingMaxVehiclesHint.
  ///
  /// In tr, this message translates to:
  /// **'Bir kullanıcının ekleyebileceği araç sayısı. Sınır düşünce mevcut araçlar silinmez.'**
  String get settingMaxVehiclesHint;

  /// No description provided for @settingMaxStops.
  ///
  /// In tr, this message translates to:
  /// **'Durak sınırı'**
  String get settingMaxStops;

  /// No description provided for @settingMaxStopsHint.
  ///
  /// In tr, this message translates to:
  /// **'Bir rotaya eklenebilecek ara durak sayısı.'**
  String get settingMaxStopsHint;

  /// No description provided for @settingFuelPriceAge.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat eskime süresi (gün)'**
  String get settingFuelPriceAge;

  /// No description provided for @settingFuelPriceAgeHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu süreden eski yakıt fiyatı güncel değil sayılır ve kullanıcı uyarılır.'**
  String get settingFuelPriceAgeHint;

  /// No description provided for @settingStatsRetention.
  ///
  /// In tr, this message translates to:
  /// **'İstatistik saklama süresi (ay)'**
  String get settingStatsRetention;

  /// No description provided for @settingStatsRetentionHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu süreden eski hesaplama istatistikleri silinir.'**
  String get settingStatsRetentionHint;

  /// No description provided for @settingRange.
  ///
  /// In tr, this message translates to:
  /// **'İzin verilen aralık: {min}–{max} · Varsayılan: {value}'**
  String settingRange(String min, String max, String value);

  /// No description provided for @adminFuelNotifyInfo.
  ///
  /// In tr, this message translates to:
  /// **'Fiyatı değişen yakıtı kullananlara bildirim gönderilir.'**
  String get adminFuelNotifyInfo;

  /// No description provided for @privacyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik politikası'**
  String get privacyTitle;

  /// No description provided for @privacyUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Güncelleme: {date}'**
  String privacyUpdated(String date);

  /// No description provided for @privacyDataTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hangi bilgileri tutuyoruz'**
  String get privacyDataTitle;

  /// No description provided for @privacyDataBody.
  ///
  /// In tr, this message translates to:
  /// **'Adın, e-postan ve parolanın geri çevrilemez özeti; eklediğin araçlar; kaydettiğin rotalar (konum noktalarıyla); yakıt kayıtların; araç önerilerin; bildirimlerin.'**
  String get privacyDataBody;

  /// No description provided for @privacyLocationTitle.
  ///
  /// In tr, this message translates to:
  /// **'Konumun'**
  String get privacyLocationTitle;

  /// No description provided for @privacyLocationBody.
  ///
  /// In tr, this message translates to:
  /// **'Cihazının konumu yalnızca sen istediğinde okunur ve rota hesabı için kullanılır. Konum geçmişi tutulmaz. Bir konum yalnızca sen rotayı kaydedersen saklanır.'**
  String get privacyLocationBody;

  /// No description provided for @privacyRecordsTitle.
  ///
  /// In tr, this message translates to:
  /// **'İstatistik ve güvenlik kayıtları'**
  String get privacyRecordsTitle;

  /// No description provided for @privacyRecordsBody.
  ///
  /// In tr, this message translates to:
  /// **'Hesaplama istatistiği (araç, mesafe, tutar; konum içermez) en çok uygulama ayarlarında belirlenen süre kadar tutulur. Giriş ve yönetim olayları 12 ay, bildirimler 90 gün saklanır.'**
  String get privacyRecordsBody;

  /// No description provided for @privacySharingTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kimlerle paylaşılıyor'**
  String get privacySharingTitle;

  /// No description provided for @privacySharingBody.
  ///
  /// In tr, this message translates to:
  /// **'Rota için noktalar OSRM veya Stadia Maps rota servisine, adres arama metni Geoapify, Nominatim veya Photon\'a, harita görüntüsü isteği OpenStreetMap\'e gider. Bu istekler hesap bilgini içermez.\n\nVeriler Render ve Neon\'un Frankfurt\'taki sunucularında durur. Reklam veya izleme aracı yoktur, veri satılmaz.'**
  String get privacySharingBody;

  /// No description provided for @privacyDeletionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Verilerini silme'**
  String get privacyDeletionTitle;

  /// No description provided for @privacyDeletionBody.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar → Hesabı sil: hesabın, araçların, rotaların, yakıt kayıtların ve bildirimlerin hemen silinir. Araç önerilerinin, istatistik ve güvenlik kayıtlarının hesabınla bağı kaldırılır.'**
  String get privacyDeletionBody;

  /// No description provided for @privacyGuestTitle.
  ///
  /// In tr, this message translates to:
  /// **'Misafir kullanım'**
  String get privacyGuestTitle;

  /// No description provided for @privacyGuestBody.
  ///
  /// In tr, this message translates to:
  /// **'Hesap açmadan hesaplama yapabilirsin; araç seçimin yalnızca cihazında durur.'**
  String get privacyGuestBody;

  /// No description provided for @privacyContactTitle.
  ///
  /// In tr, this message translates to:
  /// **'İletişim'**
  String get privacyContactTitle;

  /// No description provided for @openEmailFailed.
  ///
  /// In tr, this message translates to:
  /// **'E-posta uygulaması açılamadı.'**
  String get openEmailFailed;

  /// No description provided for @signUpPrivacyNotice.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt olarak gizlilik politikasını okuduğunu belirtirsin.'**
  String get signUpPrivacyNotice;

  /// No description provided for @aboutTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutSources.
  ///
  /// In tr, this message translates to:
  /// **'Veri kaynakları'**
  String get aboutSources;

  /// No description provided for @aboutSourceMap.
  ///
  /// In tr, this message translates to:
  /// **'Harita: OpenStreetMap katkıda bulunanlar (ODbL)'**
  String get aboutSourceMap;

  /// No description provided for @aboutSourceRouting.
  ///
  /// In tr, this message translates to:
  /// **'Rota: OSRM (FOSSGIS sunucusu), Stadia Maps (Valhalla)'**
  String get aboutSourceRouting;

  /// No description provided for @aboutSourceGeocoding.
  ///
  /// In tr, this message translates to:
  /// **'Adres arama: Geoapify, Nominatim, Photon (komoot)'**
  String get aboutSourceGeocoding;

  /// No description provided for @aboutSourceProvinces.
  ///
  /// In tr, this message translates to:
  /// **'İl merkezleri: GeoNames (CC BY 4.0)'**
  String get aboutSourceProvinces;

  /// No description provided for @aboutFixMap.
  ///
  /// In tr, this message translates to:
  /// **'Haritayı düzelt'**
  String get aboutFixMap;

  /// No description provided for @aboutLicenses.
  ///
  /// In tr, this message translates to:
  /// **'Açık kaynak lisansları'**
  String get aboutLicenses;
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
