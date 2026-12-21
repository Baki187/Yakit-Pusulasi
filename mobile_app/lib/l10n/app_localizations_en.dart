// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Fuel Compass';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get loading => 'Loading…';

  @override
  String get emptyDefault => 'Nothing here yet.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get errorNetwork => 'Check your internet connection.';

  @override
  String get errorNotFound => 'The record you are looking for was not found.';

  @override
  String get errorInvalidRequest => 'Check the information you entered.';

  @override
  String get errorVehicleLimit => 'You can add up to 5 vehicles.';

  @override
  String get serverWaking =>
      'The server is waking up, this may take a few seconds…';

  @override
  String get offlineBanner => 'You are offline';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';
}
