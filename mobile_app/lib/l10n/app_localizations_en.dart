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
  String get errorSuggestionLimit =>
      'You can have up to 5 pending suggestions.';

  @override
  String get errorSuggestionReviewed =>
      'This suggestion has already been reviewed.';

  @override
  String get errorCatalogDuplicate => 'A record with this name already exists.';

  @override
  String get errorCatalogInUse =>
      'This record is used by user vehicles and cannot be deleted.';

  @override
  String get trimFuelInUse =>
      'This trim is used by user vehicles, so its fuel type cannot be changed.';

  @override
  String get fuelPhev => 'Plug-in hybrid';

  @override
  String get fuelHev => 'Hybrid';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String deleteConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String get clear => 'Clear';

  @override
  String get search => 'Search';

  @override
  String get searchEmpty => 'No results found';

  @override
  String get searchMinLength => 'Type at least 2 characters to search.';

  @override
  String get leave => 'Leave';

  @override
  String get saved => 'Saved';

  @override
  String get loadMore => 'Load more';

  @override
  String get moreActions => 'More actions';

  @override
  String get notSpecified => 'Not specified';

  @override
  String optional(String label) {
    return '$label (optional)';
  }

  @override
  String get unitL100km => 'L/100 km';

  @override
  String get unitKwh100km => 'kWh/100 km';

  @override
  String get validationRequired => 'This field is required.';

  @override
  String validationRange(String min, String max) {
    return 'Enter a value between $min and $max.';
  }

  @override
  String validationPositiveMax(String max) {
    return 'Enter a value above 0 and up to $max.';
  }

  @override
  String get validationYearOrder =>
      'The end year cannot be before the start year.';

  @override
  String get vehicleAdd => 'Add vehicle';

  @override
  String get vehicleAdded => 'Vehicle added';

  @override
  String get vehicleDelete => 'Delete vehicle';

  @override
  String get vehicleDeleted => 'Vehicle deleted';

  @override
  String get vehicleEditTitle => 'Edit vehicle';

  @override
  String get vehicleSearchHint => 'Search brand, model or trim';

  @override
  String get vehicleNotListed => 'My vehicle is not listed';

  @override
  String get vehicleFuelQuestion => 'Which fuel do you use?';

  @override
  String get vehiclesEmpty => 'You have not added a vehicle yet';

  @override
  String get vehiclePrimary => 'Primary vehicle';

  @override
  String get vehicleMakePrimary => 'Make primary';

  @override
  String get vehiclePrimaryHint =>
      'This vehicle is selected by default for calculations.';

  @override
  String get vehiclePrimaryLocked =>
      'To change this, make another vehicle primary.';

  @override
  String get vehicleNickname => 'Nickname';

  @override
  String get vehicleActiveFuel => 'Fuel you use';

  @override
  String get vehicleCustomPrice => 'Custom fuel price';

  @override
  String get vehicleCustomPriceHint => 'Leave empty to use the current price.';

  @override
  String get vehicleBrand => 'Brand';

  @override
  String get vehicleModel => 'Model';

  @override
  String get vehicleYear => 'Year';

  @override
  String get vehicleEngineInfo => 'Engine details';

  @override
  String get vehicleFuelType => 'Fuel type';

  @override
  String get modelsEmpty => 'This brand has no models';

  @override
  String get trimsEmpty => 'This model has no trims';

  @override
  String modelYearsOngoing(String start) {
    return '$start–present';
  }

  @override
  String get unsavedChangesTitle => 'Changes not saved';

  @override
  String get unsavedChangesMessage =>
      'If you leave, your changes will be lost.';

  @override
  String get consumptionTitle => 'Consumption';

  @override
  String get consumptionCity => 'City';

  @override
  String get consumptionHighway => 'Highway';

  @override
  String get consumptionElectric => 'Electric consumption';

  @override
  String consumptionCityHighway(String city, String highway, String unit) {
    return 'City $city · Highway $highway $unit';
  }

  @override
  String get consumptionFactory => 'Factory';

  @override
  String get consumptionEffective => 'Effective';

  @override
  String get consumptionModeFactory => 'Factory value';

  @override
  String get consumptionModePercent => 'Percentage difference';

  @override
  String get consumptionModeCustom => 'My own value';

  @override
  String get consumptionPercent => 'Difference from factory value';

  @override
  String get consumptionPercentHint =>
      'Use a positive number (10) if it uses more, negative (-10) if it uses less.';

  @override
  String get consumptionCustomHint =>
      'If you leave one empty, its factory value is used.';

  @override
  String consumptionPhevElectric(String value) {
    return '$value kWh/100 km when driving on electricity (fixed).';
  }

  @override
  String get trimName => 'Trim name';

  @override
  String get trimRange => 'Electric range';

  @override
  String get trimPower => 'Engine power';

  @override
  String get trimDisplacement => 'Engine displacement';

  @override
  String get trimCo2 => 'CO₂ emissions';

  @override
  String get trimAdd => 'Add trim';

  @override
  String get trimEdit => 'Edit trim';

  @override
  String get brandAdd => 'Add brand';

  @override
  String get brandEdit => 'Edit brand';

  @override
  String get brandCountry => 'Country';

  @override
  String get brandCountryHint =>
      'Only used if the brand is not in the catalog yet.';

  @override
  String get modelAdd => 'Add model';

  @override
  String get modelEdit => 'Edit model';

  @override
  String get modelStartYear => 'Start year';

  @override
  String get modelEndYear => 'End year';

  @override
  String get catalogEmpty => 'No records';

  @override
  String get suggestionTitle => 'Suggest a vehicle';

  @override
  String get suggestionIntro =>
      'If your vehicle is not in the catalog, tell us and we will review it.';

  @override
  String get suggestionSend => 'Send suggestion';

  @override
  String get suggestionSent => 'Your suggestion was sent';

  @override
  String get mySuggestions => 'My suggestions';

  @override
  String get suggestionsEmpty => 'You have not sent a suggestion yet';

  @override
  String get suggestionPending => 'Pending';

  @override
  String get suggestionApproved => 'Approved';

  @override
  String get suggestionRejected => 'Rejected';

  @override
  String suggestionNote(String note) {
    return 'Admin note: $note';
  }

  @override
  String get adminSection => 'Administration';

  @override
  String get adminSuggestionsTitle => 'Vehicle suggestions';

  @override
  String get adminSuggestionsEmptyPending => 'No pending suggestions';

  @override
  String get adminSuggestionsEmpty => 'No suggestions';

  @override
  String get adminCatalogTitle => 'Catalog management';

  @override
  String get filterPending => 'Pending';

  @override
  String get filterApproved => 'Approved';

  @override
  String get filterRejected => 'Rejected';

  @override
  String get filterAll => 'All';

  @override
  String get deletedAccount => 'Deleted account';

  @override
  String get suggestionDetailTitle => 'Suggestion details';

  @override
  String get suggestionSubmitter => 'Submitted by';

  @override
  String get suggestionDate => 'Submitted on';

  @override
  String get suggestionReviewer => 'Reviewed by';

  @override
  String get suggestionReviewDate => 'Reviewed on';

  @override
  String get adminNote => 'Admin note';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get approveTitle => 'Approve suggestion';

  @override
  String get rejectTitle => 'Reject suggestion';

  @override
  String get rejectNoteHint =>
      'The user who sent the suggestion will see this note.';

  @override
  String get suggestionApprovedDone =>
      'Suggestion approved, trim added to the catalog';

  @override
  String get suggestionRejectedDone => 'Suggestion rejected';
}
