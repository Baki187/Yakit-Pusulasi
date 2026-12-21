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

  @override
  String get ok => 'OK';

  @override
  String get save => 'Save';

  @override
  String get exitHint => 'Press back again to exit.';

  @override
  String get errorInvalidCredentials => 'Incorrect email or password.';

  @override
  String get errorEmailExists => 'An account with this email already exists.';

  @override
  String get errorAccountBlocked => 'Your account has been blocked.';

  @override
  String get errorSessionExpired =>
      'Your session has ended, please sign in again.';

  @override
  String get errorForbidden => 'You are not allowed to do this.';

  @override
  String get errorTooManyRequests => 'Too many requests, please wait a while.';

  @override
  String get errorLastSuperAdmin =>
      'This cannot be done on the last owner account.';

  @override
  String get accountDeletedBanner => 'Your account has been deleted.';

  @override
  String get tabCalculate => 'Calculate';

  @override
  String get tabPrices => 'Prices';

  @override
  String get tabVehicles => 'My vehicles';

  @override
  String get tabGuestAccount => 'Account';

  @override
  String get tabProfile => 'My account';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Sign up';

  @override
  String get signUpPrompt => 'No account? Sign up';

  @override
  String get continueAsGuest => 'Continue as guest';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get passwordRepeat => 'Repeat password';

  @override
  String get passwordShow => 'Show password';

  @override
  String get passwordHide => 'Hide password';

  @override
  String get displayName => 'Display name';

  @override
  String get passwordRule =>
      '8–72 characters, at least one letter and one digit.';

  @override
  String get validationEmail => 'Enter a valid email.';

  @override
  String get validationPasswordRequired => 'Enter your password.';

  @override
  String get validationPasswordRule =>
      'The password must be 8–72 characters with at least one letter and one digit.';

  @override
  String get validationPasswordMismatch => 'The passwords do not match.';

  @override
  String get validationPasswordSame =>
      'The new password must differ from the current one.';

  @override
  String get validationDisplayName =>
      'The display name must be 2–80 characters.';

  @override
  String get loginRequiredTitle => 'Sign in or sign up';

  @override
  String get loginRequiredMessage =>
      'Sign in to save and manage your vehicles.';

  @override
  String get guestAccountTitle => 'You are using the app as a guest';

  @override
  String get guestAccountMessage =>
      'With an account you can save your vehicles instead of choosing one every time.';

  @override
  String get role => 'Role';

  @override
  String get roleUser => 'User';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleSuperAdmin => 'Owner';

  @override
  String get editDisplayName => 'Edit display name';

  @override
  String get changePassword => 'Change password';

  @override
  String get settings => 'Settings';

  @override
  String get logout => 'Sign out';

  @override
  String get logoutConfirm => 'Do you want to sign out of your account?';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get newPasswordRepeat => 'Repeat new password';

  @override
  String get currentPasswordWrong => 'The current password is incorrect';

  @override
  String get passwordWrong => 'Incorrect password';

  @override
  String get passwordChanged =>
      'Your password was changed and other devices were signed out';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsRetention => 'Route retention period';

  @override
  String get retention1m => '1 month';

  @override
  String get retention3m => '3 months';

  @override
  String get retention12m => '12 months';

  @override
  String get retentionUnlimited => 'Unlimited';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountInfo =>
      'The following will be deleted with your account:';

  @override
  String get deleteItemAccount => 'Your account details';

  @override
  String get deleteItemVehicles => 'Your vehicles';

  @override
  String get deleteItemRoutes => 'Your saved routes';

  @override
  String get deleteItemFuelLogs => 'Your fuel logs';

  @override
  String get deleteItemNotifications => 'Your notifications';

  @override
  String get deleteAccountWarning => 'This action cannot be undone.';

  @override
  String get deleteAccountAcknowledge =>
      'I understand that this cannot be undone';

  @override
  String get fuelPricesTitle => 'Fuel Prices';

  @override
  String get fuelPricesEmpty => 'No price data';

  @override
  String get fuelPricesStale => 'Some prices may be out of date.';

  @override
  String fuelPriceUpdated(String date) {
    return 'Last updated: $date';
  }

  @override
  String get fuelPetrol => 'Petrol';

  @override
  String get fuelDiesel => 'Diesel';

  @override
  String get fuelLpg => 'LPG';

  @override
  String get fuelElectric => 'Electricity';

  @override
  String get vehicleChoose => 'Choose a vehicle';

  @override
  String get vehicleUse => 'Use this vehicle';
}
