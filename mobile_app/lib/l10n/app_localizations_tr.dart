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
}
