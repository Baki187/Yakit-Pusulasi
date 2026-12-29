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
  String get errorVehicleLimit => 'Araç sınırına ulaştın.';

  @override
  String get serverWaking => 'Sunucu uyanıyor, birkaç dakika sürebilir…';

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
  String fuelPricesStale(int days) {
    return 'Fiyatlar $days günden eski olabilir; hesaplamada kendi fiyatını girebilirsin.';
  }

  @override
  String daysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days gün önce',
      one: 'dün',
      zero: 'bugün',
    );
    return '$_temp0';
  }

  @override
  String fuelPriceUpdatedBy(String name) {
    return 'Güncelleyen: $name';
  }

  @override
  String get fuelPriceConfirm => 'Fiyat hâlâ geçerli, tarihini yenile';

  @override
  String get adminFuelTitle => 'Yakıt fiyatı güncelle';

  @override
  String adminFuelIntro(String days) {
    return '$days günden eski fiyatlar için kullanıcılar uyarılır. Yalnızca değiştirdiğin ve geçerli olduğunu onayladığın fiyatlar güncellenir.';
  }

  @override
  String get adminFuelSync => 'Otomatik kaynaktan güncelle';

  @override
  String get errorFuelSyncUnavailable =>
      'Otomatik fiyat kaynağına şu an ulaşılamıyor; fiyatları elle girebilirsin.';

  @override
  String validationDecimals(String max) {
    return 'En fazla $max ondalık basamak gir.';
  }

  @override
  String get tripCustomPrice => 'Kendi yakıt fiyatın';

  @override
  String get mapAttribution => 'OpenStreetMap katkıda bulunanlar';

  @override
  String get openLinkFailed => 'Bağlantı açılamadı.';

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
  String get errorSuggestionLimit => 'En fazla 5 bekleyen önerin olabilir.';

  @override
  String get errorSuggestionReviewed => 'Bu öneri zaten incelenmiş.';

  @override
  String get errorCatalogDuplicate => 'Bu adla bir kayıt zaten var.';

  @override
  String get errorCatalogInUse =>
      'Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez.';

  @override
  String get trimFuelInUse =>
      'Bu donanım kullanıcı araçlarında kullanıldığı için yakıt türü değiştirilemez.';

  @override
  String get fuelPhev => 'Şarjlı hibrit';

  @override
  String get fuelHev => 'Hibrit';

  @override
  String get edit => 'Düzenle';

  @override
  String get delete => 'Sil';

  @override
  String deleteConfirm(String name) {
    return '$name silinsin mi?';
  }

  @override
  String get clear => 'Temizle';

  @override
  String get search => 'Ara';

  @override
  String get searchEmpty => 'Sonuç bulunamadı';

  @override
  String get searchMinLength => 'Aramak için en az 2 karakter yaz.';

  @override
  String get leave => 'Çık';

  @override
  String get saved => 'Kaydedildi';

  @override
  String get loadMore => 'Daha fazla yükle';

  @override
  String get moreActions => 'Diğer işlemler';

  @override
  String get notSpecified => 'Belirtilmedi';

  @override
  String optional(String label) {
    return '$label (isteğe bağlı)';
  }

  @override
  String get unitL100km => 'L/100 km';

  @override
  String get unitKwh100km => 'kWh/100 km';

  @override
  String get validationRequired => 'Bu alan zorunlu.';

  @override
  String validationRange(String min, String max) {
    return '$min ile $max arasında bir değer gir.';
  }

  @override
  String validationPositiveMax(String max) {
    return '0\'dan büyük, en fazla $max olan bir değer gir.';
  }

  @override
  String get validationYearOrder =>
      'Bitiş yılı başlangıç yılından önce olamaz.';

  @override
  String get vehicleAdd => 'Araç ekle';

  @override
  String get vehicleAdded => 'Araç eklendi';

  @override
  String get vehicleDelete => 'Aracı sil';

  @override
  String get vehicleDeleted => 'Araç silindi';

  @override
  String get vehicleEditTitle => 'Araç düzenle';

  @override
  String get vehicleSearchHint => 'Marka, model veya donanım ara';

  @override
  String get vehicleNotListed => 'Aracım listede yok';

  @override
  String get vehicleFuelQuestion => 'Hangi yakıtı kullanıyorsun?';

  @override
  String get vehiclesEmpty => 'Henüz araç eklemedin';

  @override
  String get vehiclePrimary => 'Ana araç';

  @override
  String get vehicleMakePrimary => 'Ana araç yap';

  @override
  String get vehiclePrimaryHint =>
      'Hesaplamalarda varsayılan olarak bu araç seçilir.';

  @override
  String get vehiclePrimaryLocked =>
      'Değiştirmek için başka bir aracı ana araç yap.';

  @override
  String get vehicleNickname => 'Takma ad';

  @override
  String get vehicleActiveFuel => 'Kullandığın yakıt';

  @override
  String get vehicleCustomPrice => 'Özel yakıt fiyatı';

  @override
  String get vehicleCustomPriceHint =>
      'Boş bırakırsan güncel fiyat kullanılır.';

  @override
  String get vehicleBrand => 'Marka';

  @override
  String get vehicleModel => 'Model';

  @override
  String get vehicleYear => 'Yıl';

  @override
  String get vehicleEngineInfo => 'Motor bilgisi';

  @override
  String get vehicleFuelType => 'Yakıt türü';

  @override
  String get modelsEmpty => 'Bu markada model yok';

  @override
  String get trimsEmpty => 'Bu modelde donanım yok';

  @override
  String modelYearsOngoing(String start) {
    return '$start–günümüz';
  }

  @override
  String get unsavedChangesTitle => 'Değişiklikler kaydedilmedi';

  @override
  String get unsavedChangesMessage =>
      'Çıkarsan yaptığın değişiklikler kaybolur.';

  @override
  String get consumptionTitle => 'Tüketim';

  @override
  String get consumptionCity => 'Şehir içi';

  @override
  String get consumptionHighway => 'Otoyol';

  @override
  String get consumptionElectric => 'Elektrik tüketimi';

  @override
  String consumptionCityHighway(String city, String highway, String unit) {
    return 'Şehir içi $city · Otoyol $highway $unit';
  }

  @override
  String get consumptionFactory => 'Fabrika';

  @override
  String get consumptionEffective => 'Etkin';

  @override
  String get consumptionModeFactory => 'Fabrika değeri';

  @override
  String get consumptionModePercent => 'Yüzde fark';

  @override
  String get consumptionModeCustom => 'Kendi değerim';

  @override
  String get consumptionPercent => 'Fabrika değerine göre fark';

  @override
  String get consumptionPercentHint =>
      'Daha çok yakıyorsa artı (10), daha az yakıyorsa eksi (-10) yaz.';

  @override
  String get consumptionCustomHint =>
      'Birini boş bırakırsan onun için fabrika değeri kullanılır.';

  @override
  String consumptionPhevElectric(String value) {
    return 'Elektrikle sürüşte $value kWh/100 km (değişmez).';
  }

  @override
  String get trimName => 'Donanım adı';

  @override
  String get trimRange => 'Elektrikli menzil';

  @override
  String get trimPower => 'Motor gücü';

  @override
  String get trimDisplacement => 'Silindir hacmi';

  @override
  String get trimCo2 => 'CO₂ salımı';

  @override
  String get trimAdd => 'Donanım ekle';

  @override
  String get trimEdit => 'Donanımı düzenle';

  @override
  String get brandAdd => 'Marka ekle';

  @override
  String get brandEdit => 'Markayı düzenle';

  @override
  String get brandCountry => 'Ülke';

  @override
  String get brandCountryHint => 'Yalnızca marka katalogda yoksa kullanılır.';

  @override
  String get modelAdd => 'Model ekle';

  @override
  String get modelEdit => 'Modeli düzenle';

  @override
  String get modelStartYear => 'Başlangıç yılı';

  @override
  String get modelEndYear => 'Bitiş yılı';

  @override
  String get catalogEmpty => 'Kayıt yok';

  @override
  String get suggestionTitle => 'Araç öner';

  @override
  String get suggestionIntro =>
      'Aracını katalogda bulamadıysan bildir, inceleyip ekleyelim.';

  @override
  String get suggestionSend => 'Öneriyi gönder';

  @override
  String get suggestionSent => 'Önerin gönderildi';

  @override
  String get mySuggestions => 'Önerilerim';

  @override
  String get suggestionsEmpty => 'Henüz öneri göndermedin';

  @override
  String get suggestionPending => 'Bekliyor';

  @override
  String get suggestionApproved => 'Onaylandı';

  @override
  String get suggestionRejected => 'Reddedildi';

  @override
  String suggestionNote(String note) {
    return 'Yönetici notu: $note';
  }

  @override
  String get adminSection => 'Yönetim';

  @override
  String get adminSuggestionsTitle => 'Araç önerileri';

  @override
  String get adminSuggestionsEmptyPending => 'Bekleyen öneri yok';

  @override
  String get adminSuggestionsEmpty => 'Öneri yok';

  @override
  String get adminCatalogTitle => 'Katalog yönetimi';

  @override
  String get filterPending => 'Bekleyen';

  @override
  String get filterApproved => 'Onaylanan';

  @override
  String get filterRejected => 'Reddedilen';

  @override
  String get filterAll => 'Tümü';

  @override
  String get deletedAccount => 'Silinmiş hesap';

  @override
  String get suggestionDetailTitle => 'Öneri detayı';

  @override
  String get suggestionSubmitter => 'Gönderen';

  @override
  String get suggestionDate => 'Gönderim tarihi';

  @override
  String get suggestionReviewer => 'İnceleyen';

  @override
  String get suggestionReviewDate => 'İnceleme tarihi';

  @override
  String get adminNote => 'Yönetici notu';

  @override
  String get approve => 'Onayla';

  @override
  String get reject => 'Reddet';

  @override
  String get approveTitle => 'Öneriyi onayla';

  @override
  String get rejectTitle => 'Öneriyi reddet';

  @override
  String get rejectNoteHint => 'Not, öneriyi gönderen kullanıcıya gösterilir.';

  @override
  String get suggestionApprovedDone =>
      'Öneri onaylandı, donanım kataloğa eklendi';

  @override
  String get suggestionRejectedDone => 'Öneri reddedildi';

  @override
  String get errorRouteNotFound => 'Bu noktalar arasında rota bulunamadı.';

  @override
  String get errorRoutingUnavailable =>
      'Rota servisine şu an ulaşılamıyor, birazdan tekrar dene.';

  @override
  String get errorGeocodingUnavailable => 'Adres arama şu an çalışmıyor.';

  @override
  String get errorFuelPriceMissing =>
      'Yakıt fiyatı bulunamadı; araç ayarlarından özel fiyat girebilirsin.';

  @override
  String get calculate => 'Hesapla';

  @override
  String get tripOrigin => 'Başlangıç';

  @override
  String tripStop(String number) {
    return 'Durak $number';
  }

  @override
  String get tripDestination => 'Varış';

  @override
  String get tripOriginMark => 'B';

  @override
  String get tripDestinationMark => 'V';

  @override
  String get tripPickPoint => 'Nokta seç';

  @override
  String get tripAddStop => 'Durak ekle';

  @override
  String get tripRemoveStop => 'Durağı sil';

  @override
  String get tripReorderStop => 'Sırayı değiştirmek için sürükle';

  @override
  String tripStopLimit(int max) {
    return 'En fazla $max durak ekleyebilirsin.';
  }

  @override
  String get tripSwap => 'Başlangıç ile varışı değiştir';

  @override
  String get tripRoundTrip => 'Gidiş-dönüş';

  @override
  String get tripPassengers => 'Kişi sayısı';

  @override
  String get tripPassengersLess => 'Kişi azalt';

  @override
  String get tripPassengersMore => 'Kişi artır';

  @override
  String get mapMakeOrigin => 'Başlangıç yap';

  @override
  String get mapMakeDestination => 'Varış yap';

  @override
  String get myLocation => 'Konumum';

  @override
  String get locationRationale =>
      'Başlangıç noktanı otomatik seçmek için konumun kullanılır. Konumun saklanmaz.';

  @override
  String get locationDenied =>
      'Konum izni yok; noktayı aramayla veya haritadan seçebilirsin.';

  @override
  String get locationUnavailable =>
      'Konumun alınamadı; noktayı aramayla veya haritadan seçebilirsin.';

  @override
  String get locationOpenSettings => 'Ayarları aç';

  @override
  String get sharedLocationFailed => 'Konum okunamadı';

  @override
  String get addressSearchHint => 'Adres veya yer ara';

  @override
  String get pickOnMap => 'Haritadan seç';

  @override
  String get pickThisPoint => 'Bu noktayı seç';

  @override
  String get recentSearches => 'Son aramalar';

  @override
  String get resultTitle => 'Sonuç';

  @override
  String get resultTotal => 'Toplam';

  @override
  String resultPerPerson(String count) {
    return 'Kişi başı ($count kişi)';
  }

  @override
  String get resultBreakdown => 'Döküm';

  @override
  String get resultFuel => 'Yakıt';

  @override
  String get resultTolls => 'Geçiş ücretleri';

  @override
  String get resultTollsNotIncluded =>
      'Geçiş ücretleri henüz hesaba dahil değil';

  @override
  String get estimated => 'tahmini';

  @override
  String get resultDistance => 'Mesafe';

  @override
  String get resultDuration => 'Süre';

  @override
  String get resultOutbound => 'Gidiş (yakıt)';

  @override
  String get resultReturn => 'Dönüş (yakıt)';

  @override
  String resultRoadShare(String label, String distance, String percent) {
    return '$label: $distance (%$percent)';
  }

  @override
  String get resultVehicle => 'Araç';

  @override
  String get resultCo2 => 'CO₂';

  @override
  String get resultNoEmission => 'Egzoz salınımı yok';

  @override
  String get resultPrice => 'Kullanılan fiyat';

  @override
  String get resultPriceCustom => 'Özel fiyat';

  @override
  String get resultPriceNational => 'Güncel fiyat';

  @override
  String resultPriceNationalDate(String date) {
    return 'Güncel fiyat · $date';
  }

  @override
  String get resultPriceStale => 'Yakıt fiyatı güncel olmayabilir.';

  @override
  String get share => 'Paylaş';

  @override
  String get openInGoogleMaps => 'Google Maps\'te aç';

  @override
  String get openInYandexMaps => 'Yandex Haritalar\'da aç';

  @override
  String get openMapsFailed => 'Harita uygulaması açılamadı.';

  @override
  String get shareFailed => 'Paylaşım açılamadı.';

  @override
  String durationMinutes(String minutes) {
    return '$minutes dk';
  }

  @override
  String durationHours(String hours, String minutes) {
    return '$hours sa $minutes dk';
  }

  @override
  String shareRoundTrip(String route) {
    return '$route (gidiş-dönüş)';
  }

  @override
  String shareDistance(String distance, String duration) {
    return 'Mesafe: $distance · Süre: $duration';
  }

  @override
  String shareFuel(String amount, String cost) {
    return 'Yakıt: $amount · $cost';
  }

  @override
  String get shareTollsNotIncluded => 'Geçiş ücretleri: henüz dahil değil';

  @override
  String shareTolls(String cost) {
    return 'Geçiş ücretleri: $cost';
  }

  @override
  String shareTollsEstimated(String cost) {
    return 'Geçiş ücretleri: $cost (tahmini)';
  }

  @override
  String shareTotal(String total) {
    return 'Toplam: $total';
  }

  @override
  String shareTotalPerPerson(String total, String perPerson, String count) {
    return 'Toplam: $total · Kişi başı: $perPerson ($count kişi)';
  }

  @override
  String shareVehicle(String name, String fuel) {
    return 'Araç: $name ($fuel)';
  }

  @override
  String get yes => 'Evet';

  @override
  String get no => 'Hayır';

  @override
  String get tabRoutes => 'Rotalar';

  @override
  String get tabFuelLog => 'Defter';

  @override
  String get view => 'Görüntüle';

  @override
  String get errorRouteNameExists => 'Bu adla kayıtlı bir rotan var.';

  @override
  String get errorRouteLimit => 'En fazla 50 rota kaydedebilirsin.';

  @override
  String get errorRouteVehicleMissing =>
      'Bu rotanın aracı silinmiş; hesaplamak için bir araç seç.';

  @override
  String get errorRealConsumptionUnavailable =>
      'Gerçek tüketim için yeterli \'depo doldu\' kaydı yok.';

  @override
  String get vehiclesNeeded => 'Önce bir araç ekle';

  @override
  String get routesTitle => 'Kayıtlı rotalar';

  @override
  String get routesSearchHint => 'Rota adı ara';

  @override
  String get routesEmpty => 'Kayıtlı rota yok; bir rota hesaplayıp kaydet';

  @override
  String get routesSearchEmpty => 'Aramanla eşleşen rota yok';

  @override
  String routesRetention(String period) {
    return 'Rotaların $period kullanılmazsa silinir';
  }

  @override
  String routeExpiresIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days gün sonra silinecek',
      zero: 'Bugün silinecek',
    );
    return '$_temp0';
  }

  @override
  String routeStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count durak',
    );
    return '$_temp0';
  }

  @override
  String routeLastUsed(String date) {
    return 'Son kullanım: $date';
  }

  @override
  String get routeNoVehicle => 'Araç seçilmemiş';

  @override
  String get routeSaveTitle => 'Rotayı kaydet';

  @override
  String get routeLoginMessage => 'Rotalarını kaydetmek için giriş yap.';

  @override
  String get routeName => 'Rota adı';

  @override
  String get routeDays => 'Haftada kaç gün';

  @override
  String get routeVehicleNotSaved =>
      'Bu araç hesabına kayıtlı değil; rota araçsız kaydedilecek';

  @override
  String get routeDetailTitle => 'Rota detayı';

  @override
  String get routeRename => 'Yeniden adlandır';

  @override
  String get routeDelete => 'Rotayı sil';

  @override
  String get routeDeleted => 'Rota silindi';

  @override
  String get routeVehicleMissing =>
      'Bu rotanın aracı yok; hesaplamak için bir araç seç.';

  @override
  String get routeRecalculate => 'Güncel fiyatla hesapla';

  @override
  String get routeOpenInCalculate => 'Hesapla ekranında aç';

  @override
  String get monthlyCostTitle => 'Aylık maliyet';

  @override
  String get monthlyCostPickDays => 'Haftada kaç gün kullandığını seç';

  @override
  String get monthlyCostCalculate =>
      'Aylık tutarı görmek için güncel fiyatla hesapla';

  @override
  String monthlyCostBasis(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Haftada $days gün, son hesaplanan tutara göre',
    );
    return '$_temp0';
  }

  @override
  String get fuelLogTitle => 'Yakıt defteri';

  @override
  String get fuelLogEmpty => 'İlk yakıt alımını ekle';

  @override
  String get fuelLogAdd => 'Kayıt ekle';

  @override
  String get fuelLogEdit => 'Kaydı düzenle';

  @override
  String get fuelLogDelete => 'Kaydı sil';

  @override
  String get fuelLogDeleteConfirm => 'Bu yakıt kaydı silinsin mi?';

  @override
  String get fuelLogDeleted => 'Kayıt silindi';

  @override
  String get fuelLogDate => 'Tarih';

  @override
  String get fuelLogAmount => 'Miktar';

  @override
  String get fuelLogCost => 'Tutar';

  @override
  String get fuelLogUnitPrice => 'Birim fiyat';

  @override
  String get fuelLogOdometer => 'Kilometre sayacı';

  @override
  String fuelLogLastOdometer(String distance) {
    return 'Son kayıt: $distance';
  }

  @override
  String get fuelLogOdometerConflict =>
      'Kilometre, önceki ve sonraki kayıtlarla uyumlu değil';

  @override
  String get fuelLogFullTank => 'Depo doldu';

  @override
  String get fuelLogFullTankHint =>
      'Gerçek tüketim, \'depo doldu\' kayıtları arasında hesaplanır.';

  @override
  String get realConsumptionTitle => 'Gerçek tüketim';

  @override
  String get realConsumptionInsufficient =>
      'Gerçek tüketim için en az iki \'depo doldu\' kaydı gerekir';

  @override
  String get realConsumptionPhevElectric =>
      'Elektrik modunda gerçek tüketim hesaplanmaz';

  @override
  String realConsumptionBasis(int count, String distance) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aralık · $distance',
    );
    return '$_temp0';
  }

  @override
  String realConsumptionMore(String percent) {
    return 'Aracın etkin tüketiminden %$percent fazla';
  }

  @override
  String realConsumptionLess(String percent) {
    return 'Aracın etkin tüketiminden %$percent az';
  }

  @override
  String get realConsumptionSame => 'Aracın etkin tüketimiyle aynı';

  @override
  String get realConsumptionApply => 'Bu değeri kullan';

  @override
  String realConsumptionApplyMessage(String oldValue, String newValue) {
    return 'Aracın ortalama tüketimi $oldValue yerine $newValue olacak. Sonraki hesaplamalarda bu değer kullanılır.';
  }

  @override
  String get realConsumptionApplied => 'Aracın tüketimi güncellendi';

  @override
  String get realConsumptionOutOfRange =>
      'Gerçek tüketim fabrika değerinden çok farklı; kayıtlarını kontrol et.';

  @override
  String get monthlySpendTitle => 'Aylık yakıt harcaması';

  @override
  String monthlySpendBar(String month, String amount) {
    return '$month: $amount';
  }

  @override
  String get resultTollsNone => 'Bu rotada ücretli geçiş yok';

  @override
  String get resultTollsPartial => 'Geçiş ücretleri eksik olabilir';

  @override
  String get resultTollsMayDiffer => 'Gişe ücreti farklı olabilir';

  @override
  String resultTollTimes(String name, String count) {
    return '$name × $count';
  }

  @override
  String tollTariffDateValue(String date) {
    return 'Tarife tarihi: $date';
  }

  @override
  String get shareTollsNone => 'Geçiş ücretleri: yok';

  @override
  String get shareTollsUnknown => 'Geçiş ücretleri: hesaplanamadı';

  @override
  String shareTollsPartial(String cost) {
    return 'Geçiş ücretleri: $cost (tahmini, eksik olabilir)';
  }

  @override
  String get monthlyCostIncludes => 'Yakıt ve geçiş ücretleri dahil';

  @override
  String get errorTollNameExists => 'Bu adla bir tarife zaten var.';

  @override
  String get tollBridge => 'Köprü';

  @override
  String get tollTunnel => 'Tünel';

  @override
  String get tollHighway => 'Otoyol';

  @override
  String get adminTollsTitle => 'Geçiş tarifeleri';

  @override
  String get tollsEmpty => 'Tarife yok';

  @override
  String get tollsSearchHint => 'Tarife adı ara';

  @override
  String get tollPointsSection => 'Köprü ve tüneller';

  @override
  String get tollRoadsSection => 'Otoyollar';

  @override
  String get tollInactive => 'Pasif';

  @override
  String get tollActive => 'Aktif';

  @override
  String get tollActiveHint =>
      'Yalnızca aktif tarifeler hesaplamada kullanılır.';

  @override
  String tollActiveOf(String name) {
    return '$name, aktif';
  }

  @override
  String get tollAdd => 'Ekle';

  @override
  String get tollPointKind => 'Köprü veya tünel';

  @override
  String get tollPointAdd => 'Köprü veya tünel ekle';

  @override
  String get tollPointEdit => 'Geçişi düzenle';

  @override
  String get tollRoadAdd => 'Otoyol ekle';

  @override
  String get tollRoadEdit => 'Otoyolu düzenle';

  @override
  String get tollName => 'Ad';

  @override
  String get tollType => 'Tür';

  @override
  String get tollPrice => 'Ücret';

  @override
  String get tollFullPrice => 'Tam parkur ücreti';

  @override
  String get tollTariffDate => 'Tarife tarihi';

  @override
  String get tollMapping => 'Eşleme ayarları';

  @override
  String get tollMappingHint =>
      'Bu alanlar rotanın hangi yoldan geçtiğini bulmak için kullanılır. Yalnızca ücret güncelliyorsan değiştirme.';

  @override
  String get tollLatitude => 'Enlem';

  @override
  String get tollLongitude => 'Boylam';

  @override
  String get tollRadius => 'Tespit yarıçapı';

  @override
  String get tollRoadRef => 'Yol kodu';

  @override
  String get tollRoadRefHint => 'Birden fazlaysa virgülle ayır (O-21,O-51).';

  @override
  String get tollNamePattern => 'Ad kalıbı';

  @override
  String get tollNamePatternHint => 'Yol kodu boşsa yol adında aranır.';

  @override
  String get tollLength => 'Uzunluk';

  @override
  String get tollMinLat => 'En düşük enlem';

  @override
  String get tollMaxLat => 'En yüksek enlem';

  @override
  String get tollMinLng => 'En düşük boylam';

  @override
  String get tollMaxLng => 'En yüksek boylam';

  @override
  String get validationTollMatch => 'Yol kodu veya ad kalıbı gir.';

  @override
  String get validationBoundsOrder => 'Alt sınır üst sınırdan küçük olmalı.';

  @override
  String validationMinLength(String min) {
    return 'En az $min karakter yaz.';
  }

  @override
  String get tollDeactivate => 'Pasif yap';

  @override
  String tollDeactivateMessage(String name) {
    return '$name hesaplamalarda kullanılmaz. Kayıt listede kalır ve yeniden açılabilir.';
  }

  @override
  String get tollDeactivateUnsaved => 'Kaydetmediğin değişiklikler kaybolur.';

  @override
  String get tollDeactivated => 'Tarife pasif yapıldı';

  @override
  String get undo => 'Geri al';

  @override
  String get notificationsTitle => 'Bildirimler';

  @override
  String notificationsUnread(String count) {
    return 'Bildirimler, $count okunmamış';
  }

  @override
  String get notificationUnread => 'Okunmamış';

  @override
  String get notificationsEmpty => 'Yeni bildirimin yok';

  @override
  String get notificationsMarkAllRead => 'Tümünü okundu işaretle';

  @override
  String get notificationDeleted => 'Bildirim silindi';

  @override
  String get notificationUnknown => 'Yeni bir bildirimin var';

  @override
  String get notificationPetrolIncrease => 'Benzine zam geldi';

  @override
  String get notificationPetrolDecrease => 'Benzinde indirim';

  @override
  String get notificationDieselIncrease => 'Motorine zam geldi';

  @override
  String get notificationDieselDecrease => 'Motorinde indirim';

  @override
  String get notificationLpgIncrease => 'LPG\'ye zam geldi';

  @override
  String get notificationLpgDecrease => 'LPG\'de indirim';

  @override
  String get notificationElectricIncrease => 'Elektriğe zam geldi';

  @override
  String get notificationElectricDecrease => 'Elektrikte indirim';

  @override
  String notificationFuelBody(String newPrice, String oldPrice, String change) {
    return 'Yeni fiyat $newPrice (önceki $oldPrice, $change)';
  }

  @override
  String get notificationSuggestionApproved => 'Araç önerin onaylandı';

  @override
  String notificationSuggestionApprovedBody(String vehicle) {
    return '$vehicle artık araç listesinde.';
  }

  @override
  String get notificationSuggestionRejected => 'Araç önerin reddedildi';

  @override
  String get timeJustNow => 'az önce';

  @override
  String timeMinutesAgo(String minutes) {
    return '$minutes dk önce';
  }

  @override
  String timeHoursAgo(String hours) {
    return '$hours sa önce';
  }

  @override
  String get settingsFuelAlerts => 'Yakıt fiyatı bildirimleri';

  @override
  String get settingsFuelAlertsHint =>
      'Araçlarının kullandığı yakıtın fiyatı değişince bildirim al.';

  @override
  String vehicleLimit(int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    return 'En fazla $maxString araç ekleyebilirsin.';
  }

  @override
  String get adminPanelTitle => 'Yönetim paneli';

  @override
  String get adminShortcuts => 'Kısayollar';

  @override
  String get statsTotalUsers => 'Toplam kullanıcı';

  @override
  String statsNewUsers(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Son 7 günde $countString yeni';
  }

  @override
  String get statsToday => 'Bugünkü hesaplama';

  @override
  String get statsBlocked => 'Engelli kullanıcı';

  @override
  String get statsPending => 'Bekleyen öneri';

  @override
  String statsPeriod(int days) {
    final intl.NumberFormat daysNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String daysString = daysNumberFormat.format(days);

    return '$daysString gün';
  }

  @override
  String get statsDaily => 'Günlük hesaplama';

  @override
  String statsPeriodTotal(int days, int count) {
    final intl.NumberFormat daysNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String daysString = daysNumberFormat.format(days);
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Son $daysString günde $countString hesaplama';
  }

  @override
  String statsBar(String date, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$date: $countString hesaplama';
  }

  @override
  String get statsBarHint => 'Günün sayısını görmek için çubuğa dokun.';

  @override
  String get statsEmpty => 'Henüz veri yok';

  @override
  String get statsTopVehicles => 'En çok kullanılan araçlar';

  @override
  String get adminUsersTitle => 'Kullanıcılar';

  @override
  String get adminUsersSearchHint => 'Ad veya e-posta ara';

  @override
  String get adminUsersEmpty => 'Kullanıcı bulunamadı';

  @override
  String get userStatusActive => 'Etkin';

  @override
  String get userStatusBlocked => 'Engelli';

  @override
  String get adminUserTitle => 'Kullanıcı detayı';

  @override
  String get adminUserStatus => 'Durum';

  @override
  String get adminUserCreatedAt => 'Kayıt tarihi';

  @override
  String get adminUserLastLogin => 'Son giriş';

  @override
  String get adminUserNeverSignedIn => 'Henüz giriş yapmadı';

  @override
  String get adminUserVehicles => 'Araç sayısı';

  @override
  String get adminUserBlock => 'Engelle';

  @override
  String get adminUserUnblock => 'Engeli kaldır';

  @override
  String get adminUserBlockTitle => 'Kullanıcıyı engelle';

  @override
  String adminUserBlockMessage(String name) {
    return '$name: açık oturumları kapanır ve yeniden giriş yapamaz.';
  }

  @override
  String adminUserUnblockMessage(String name) {
    return '$name: yeniden giriş yapabilir.';
  }

  @override
  String get adminUserBlocked => 'Kullanıcı engellendi';

  @override
  String get adminUserUnblocked => 'Engel kaldırıldı';

  @override
  String get adminUserRoleTitle => 'Rolü değiştir';

  @override
  String adminUserMakeAdminMessage(String name) {
    return '$name: yönetici olur; kullanıcıları, kataloğu, fiyatları ve tarifeleri yönetebilir.';
  }

  @override
  String adminUserMakeUserMessage(String name) {
    return '$name: yönetim yetkilerini kaybeder.';
  }

  @override
  String get adminUserRoleChanged => 'Rol değiştirildi';

  @override
  String get adminUserLockedSelf => 'Kendi hesabını buradan yönetemezsin.';

  @override
  String get adminUserLockedOwner => 'Sistem sahibi hesabı yönetilemez.';

  @override
  String get adminUserLockedAdmin =>
      'Yönetici hesaplarını yalnızca sistem sahibi yönetebilir.';

  @override
  String get auditTitle => 'Denetim kaydı';

  @override
  String get auditEmpty => 'Kayıt yok';

  @override
  String get auditActionFilter => 'Olay türü';

  @override
  String get auditFrom => 'Başlangıç tarihi';

  @override
  String get auditTo => 'Bitiş tarihi';

  @override
  String get auditAnyDate => 'Seçilmedi';

  @override
  String get auditDateOrder => 'Başlangıç tarihi bitişten sonra olamaz.';

  @override
  String get auditClearFilters => 'Filtreleri temizle';

  @override
  String auditActor(String name) {
    return 'Yapan: $name';
  }

  @override
  String auditTarget(String target) {
    return 'Hedef: $target';
  }

  @override
  String get auditNoActor => 'Sistem veya silinmiş hesap';

  @override
  String get auditActionRegister => 'Kayıt olundu';

  @override
  String get auditActionLogin => 'Giriş yapıldı';

  @override
  String get auditActionLoginFailed => 'Hatalı giriş denemesi';

  @override
  String get auditActionLogout => 'Çıkış yapıldı';

  @override
  String get auditActionPasswordChanged => 'Parola değiştirildi';

  @override
  String get auditActionAccountDeleted => 'Hesap silindi';

  @override
  String get auditActionRoleAssigned => 'Rol atandı';

  @override
  String get auditActionUserBlocked => 'Kullanıcı engellendi';

  @override
  String get auditActionUserUnblocked => 'Kullanıcının engeli kaldırıldı';

  @override
  String get auditActionFuelPriceUpdated => 'Yakıt fiyatı güncellendi';

  @override
  String get auditActionTollUpdated => 'Geçiş tarifesi değişti';

  @override
  String get auditActionCatalogChanged => 'Katalog değişti';

  @override
  String get auditActionSuggestionApproved => 'Araç önerisi onaylandı';

  @override
  String get auditActionSuggestionRejected => 'Araç önerisi reddedildi';

  @override
  String get auditActionSettingChanged => 'Uygulama ayarı değişti';

  @override
  String get auditActionTokenReuse => 'Eski oturum anahtarı yeniden kullanıldı';

  @override
  String get auditTargetUser => 'Kullanıcı';

  @override
  String get auditTargetBrand => 'Marka';

  @override
  String get auditTargetModel => 'Model';

  @override
  String get auditTargetTrim => 'Donanım';

  @override
  String get auditTargetSuggestion => 'Araç önerisi';

  @override
  String get auditTargetFuelPrice => 'Yakıt fiyatı';

  @override
  String get auditTargetTollPoint => 'Köprü veya tünel';

  @override
  String get auditTargetTollRoad => 'Otoyol';

  @override
  String get auditTargetSetting => 'Uygulama ayarı';

  @override
  String get auditOperationCreate => 'Eklendi';

  @override
  String get auditOperationUpdate => 'Güncellendi';

  @override
  String get auditOperationDelete => 'Silindi';

  @override
  String get adminSettingsTitle => 'Uygulama ayarları';

  @override
  String get settingMaxVehicles => 'Araç sınırı';

  @override
  String get settingMaxVehiclesHint =>
      'Bir kullanıcının ekleyebileceği araç sayısı. Sınır düşünce mevcut araçlar silinmez.';

  @override
  String get settingMaxStops => 'Durak sınırı';

  @override
  String get settingMaxStopsHint =>
      'Bir rotaya eklenebilecek ara durak sayısı.';

  @override
  String get settingFuelPriceAge => 'Fiyat eskime süresi (gün)';

  @override
  String get settingFuelPriceAgeHint =>
      'Bu süreden eski yakıt fiyatı güncel değil sayılır ve kullanıcı uyarılır.';

  @override
  String get settingStatsRetention => 'İstatistik saklama süresi (ay)';

  @override
  String get settingStatsRetentionHint =>
      'Bu süreden eski hesaplama istatistikleri silinir.';

  @override
  String settingRange(String min, String max, String value) {
    return 'İzin verilen aralık: $min–$max · Varsayılan: $value';
  }

  @override
  String get adminFuelNotifyInfo =>
      'Fiyatı değişen yakıtı kullananlara bildirim gönderilir.';

  @override
  String get privacyTitle => 'Gizlilik politikası';

  @override
  String privacyUpdated(String date) {
    return 'Güncelleme: $date';
  }

  @override
  String get privacyDataTitle => 'Hangi bilgileri tutuyoruz';

  @override
  String get privacyDataBody =>
      'Adın, e-postan ve parolanın geri çevrilemez özeti; eklediğin araçlar; kaydettiğin rotalar (konum noktalarıyla); yakıt kayıtların; araç önerilerin; bildirimlerin.';

  @override
  String get privacyLocationTitle => 'Konumun';

  @override
  String get privacyLocationBody =>
      'Cihazının konumu yalnızca sen istediğinde okunur ve rota hesabı için kullanılır. Konum geçmişi tutulmaz. Bir konum yalnızca sen rotayı kaydedersen saklanır.';

  @override
  String get privacyRecordsTitle => 'İstatistik ve güvenlik kayıtları';

  @override
  String get privacyRecordsBody =>
      'Hesaplama istatistiği (araç, mesafe, tutar; konum içermez) en çok uygulama ayarlarında belirlenen süre kadar tutulur. Giriş ve yönetim olayları 12 ay, bildirimler 90 gün saklanır.';

  @override
  String get privacySharingTitle => 'Kimlerle paylaşılıyor';

  @override
  String get privacySharingBody =>
      'Rota için noktalar OSRM veya Stadia Maps rota servisine, adres arama metni Geoapify, Nominatim veya Photon\'a, harita görüntüsü isteği OpenStreetMap\'e gider. Bu istekler hesap bilgini içermez.\n\nVeriler Render ve Neon\'un Frankfurt\'taki sunucularında durur. Reklam veya izleme aracı yoktur, veri satılmaz.';

  @override
  String get privacyDeletionTitle => 'Verilerini silme';

  @override
  String get privacyDeletionBody =>
      'Ayarlar → Hesabı sil: hesabın, araçların, rotaların, yakıt kayıtların ve bildirimlerin hemen silinir. Araç önerilerinin, istatistik ve güvenlik kayıtlarının hesabınla bağı kaldırılır.';

  @override
  String get privacyGuestTitle => 'Misafir kullanım';

  @override
  String get privacyGuestBody =>
      'Hesap açmadan hesaplama yapabilirsin; araç seçimin yalnızca cihazında durur.';

  @override
  String get privacyContactTitle => 'İletişim';

  @override
  String get openEmailFailed => 'E-posta uygulaması açılamadı.';

  @override
  String get signUpPrivacyNotice =>
      'Kayıt olarak gizlilik politikasını okuduğunu belirtirsin.';

  @override
  String get aboutTitle => 'Hakkında';

  @override
  String aboutVersion(String version) {
    return 'Sürüm $version';
  }

  @override
  String get aboutSources => 'Veri kaynakları';

  @override
  String get aboutSourceMap =>
      'Harita: OpenStreetMap katkıda bulunanlar (ODbL)';

  @override
  String get aboutSourceRouting =>
      'Rota: OSRM (FOSSGIS sunucusu), Stadia Maps (Valhalla)';

  @override
  String get aboutSourceGeocoding =>
      'Adres arama: Geoapify, Nominatim, Photon (komoot)';

  @override
  String get aboutSourceProvinces => 'İl merkezleri: GeoNames (CC BY 4.0)';

  @override
  String get aboutFixMap => 'Haritayı düzelt';

  @override
  String get aboutLicenses => 'Açık kaynak lisansları';
}
