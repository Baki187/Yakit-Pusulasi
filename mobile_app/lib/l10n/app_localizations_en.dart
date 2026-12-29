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
  String get errorVehicleLimit => 'You have reached the vehicle limit.';

  @override
  String get serverWaking =>
      'The server is waking up, this may take a few minutes…';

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
  String fuelPricesStale(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Prices may be more than $_temp0 old; you can enter your own price when calculating.';
  }

  @override
  String daysAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: 'yesterday',
      zero: 'today',
    );
    return '$_temp0';
  }

  @override
  String fuelPriceUpdatedBy(String name) {
    return 'Updated by: $name';
  }

  @override
  String get fuelPriceConfirm => 'Price is still valid, renew its date';

  @override
  String get adminFuelTitle => 'Update fuel prices';

  @override
  String adminFuelIntro(String days) {
    return 'Users are warned about prices older than $days days. Only the prices you change or confirm are updated.';
  }

  @override
  String get adminFuelSync => 'Update from automatic source';

  @override
  String get errorFuelSyncUnavailable =>
      'The automatic price source is unavailable right now; you can enter prices manually.';

  @override
  String validationDecimals(String max) {
    return 'Enter at most $max decimal places.';
  }

  @override
  String get tripCustomPrice => 'Your own fuel price';

  @override
  String get mapAttribution => 'OpenStreetMap contributors';

  @override
  String get openLinkFailed => 'The link could not be opened.';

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

  @override
  String get errorRouteNotFound => 'No route was found between these points.';

  @override
  String get errorRoutingUnavailable =>
      'The routing service is unavailable right now, try again shortly.';

  @override
  String get errorGeocodingUnavailable =>
      'Address search is not working right now.';

  @override
  String get errorFuelPriceMissing =>
      'No fuel price was found; you can enter a custom price in the vehicle settings.';

  @override
  String get calculate => 'Calculate';

  @override
  String get tripOrigin => 'Start';

  @override
  String tripStop(String number) {
    return 'Stop $number';
  }

  @override
  String get tripDestination => 'Destination';

  @override
  String get tripOriginMark => 'S';

  @override
  String get tripDestinationMark => 'D';

  @override
  String get tripPickPoint => 'Choose a point';

  @override
  String get tripAddStop => 'Add stop';

  @override
  String get tripRemoveStop => 'Remove stop';

  @override
  String get tripReorderStop => 'Drag to reorder';

  @override
  String tripStopLimit(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'You can add up to $max stops.',
      one: 'You can add 1 stop.',
    );
    return '$_temp0';
  }

  @override
  String get tripSwap => 'Swap start and destination';

  @override
  String get tripRoundTrip => 'Round trip';

  @override
  String get tripPassengers => 'Number of people';

  @override
  String get tripPassengersLess => 'Fewer people';

  @override
  String get tripPassengersMore => 'More people';

  @override
  String get mapMakeOrigin => 'Set as start';

  @override
  String get mapMakeDestination => 'Set as destination';

  @override
  String get myLocation => 'My location';

  @override
  String get locationRationale =>
      'Your location is used to pick your starting point automatically. It is not stored.';

  @override
  String get locationDenied =>
      'No location permission; you can search for the point or choose it on the map.';

  @override
  String get locationUnavailable =>
      'Your location could not be found; you can search for the point or choose it on the map.';

  @override
  String get locationOpenSettings => 'Open settings';

  @override
  String get sharedLocationFailed => 'The location could not be read';

  @override
  String get addressSearchHint => 'Search for an address or place';

  @override
  String get pickOnMap => 'Choose on map';

  @override
  String get pickThisPoint => 'Choose this point';

  @override
  String get recentSearches => 'Recent searches';

  @override
  String get resultTitle => 'Result';

  @override
  String get resultTotal => 'Total';

  @override
  String resultPerPerson(String count) {
    return 'Per person ($count people)';
  }

  @override
  String get resultBreakdown => 'Breakdown';

  @override
  String get resultFuel => 'Fuel';

  @override
  String get resultTolls => 'Tolls';

  @override
  String get resultTollsNotIncluded => 'Tolls are not included yet';

  @override
  String get estimated => 'estimated';

  @override
  String get resultDistance => 'Distance';

  @override
  String get resultDuration => 'Duration';

  @override
  String get resultOutbound => 'Outbound (fuel)';

  @override
  String get resultReturn => 'Return (fuel)';

  @override
  String resultRoadShare(String label, String distance, String percent) {
    return '$label: $distance ($percent%)';
  }

  @override
  String get resultVehicle => 'Vehicle';

  @override
  String get resultCo2 => 'CO₂';

  @override
  String get resultNoEmission => 'No tailpipe emissions';

  @override
  String get resultPrice => 'Price used';

  @override
  String get resultPriceCustom => 'Custom price';

  @override
  String get resultPriceNational => 'Current price';

  @override
  String resultPriceNationalDate(String date) {
    return 'Current price · $date';
  }

  @override
  String get resultPriceStale => 'The fuel price may be out of date.';

  @override
  String get share => 'Share';

  @override
  String get openInGoogleMaps => 'Open in Google Maps';

  @override
  String get openInYandexMaps => 'Open in Yandex Maps';

  @override
  String get openMapsFailed => 'The maps app could not be opened.';

  @override
  String get shareFailed => 'Sharing could not be opened.';

  @override
  String durationMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String shareRoundTrip(String route) {
    return '$route (round trip)';
  }

  @override
  String shareDistance(String distance, String duration) {
    return 'Distance: $distance · Duration: $duration';
  }

  @override
  String shareFuel(String amount, String cost) {
    return 'Fuel: $amount · $cost';
  }

  @override
  String get shareTollsNotIncluded => 'Tolls: not included yet';

  @override
  String shareTolls(String cost) {
    return 'Tolls: $cost';
  }

  @override
  String shareTollsEstimated(String cost) {
    return 'Tolls: $cost (estimated)';
  }

  @override
  String shareTotal(String total) {
    return 'Total: $total';
  }

  @override
  String shareTotalPerPerson(String total, String perPerson, String count) {
    return 'Total: $total · Per person: $perPerson ($count people)';
  }

  @override
  String shareVehicle(String name, String fuel) {
    return 'Vehicle: $name ($fuel)';
  }

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get tabRoutes => 'Routes';

  @override
  String get tabFuelLog => 'Fuel log';

  @override
  String get view => 'View';

  @override
  String get errorRouteNameExists =>
      'You already have a saved route with this name.';

  @override
  String get errorRouteLimit => 'You can save up to 50 routes.';

  @override
  String get errorRouteVehicleMissing =>
      'The vehicle of this route was deleted; choose a vehicle to calculate.';

  @override
  String get errorRealConsumptionUnavailable =>
      'There are not enough \'full tank\' entries for real consumption.';

  @override
  String get vehiclesNeeded => 'Add a vehicle first';

  @override
  String get routesTitle => 'Saved routes';

  @override
  String get routesSearchHint => 'Search by route name';

  @override
  String get routesEmpty => 'No saved routes; calculate a route and save it';

  @override
  String get routesSearchEmpty => 'No routes match your search';

  @override
  String routesRetention(String period) {
    return 'Routes not used for $period are deleted';
  }

  @override
  String routeExpiresIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Will be deleted in $days days',
      one: 'Will be deleted in 1 day',
      zero: 'Will be deleted today',
    );
    return '$_temp0';
  }

  @override
  String routeStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stops',
      one: '1 stop',
    );
    return '$_temp0';
  }

  @override
  String routeLastUsed(String date) {
    return 'Last used: $date';
  }

  @override
  String get routeNoVehicle => 'No vehicle selected';

  @override
  String get routeSaveTitle => 'Save route';

  @override
  String get routeLoginMessage => 'Sign in to save your routes.';

  @override
  String get routeName => 'Route name';

  @override
  String get routeDays => 'Days per week';

  @override
  String get routeVehicleNotSaved =>
      'This vehicle is not saved to your account; the route will be saved without a vehicle';

  @override
  String get routeDetailTitle => 'Route details';

  @override
  String get routeRename => 'Rename';

  @override
  String get routeDelete => 'Delete route';

  @override
  String get routeDeleted => 'Route deleted';

  @override
  String get routeVehicleMissing =>
      'This route has no vehicle; choose one to calculate.';

  @override
  String get routeRecalculate => 'Calculate with current price';

  @override
  String get routeOpenInCalculate => 'Open in Calculate';

  @override
  String get monthlyCostTitle => 'Monthly cost';

  @override
  String get monthlyCostPickDays => 'Choose how many days a week you use it';

  @override
  String get monthlyCostCalculate =>
      'Calculate with the current price to see the monthly cost';

  @override
  String monthlyCostBasis(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days a week, based on the last calculation',
      one: '1 day a week, based on the last calculation',
    );
    return '$_temp0';
  }

  @override
  String get fuelLogTitle => 'Fuel log';

  @override
  String get fuelLogEmpty => 'Add your first fill-up';

  @override
  String get fuelLogAdd => 'Add entry';

  @override
  String get fuelLogEdit => 'Edit entry';

  @override
  String get fuelLogDelete => 'Delete entry';

  @override
  String get fuelLogDeleteConfirm => 'Delete this fuel entry?';

  @override
  String get fuelLogDeleted => 'Entry deleted';

  @override
  String get fuelLogDate => 'Date';

  @override
  String get fuelLogAmount => 'Amount';

  @override
  String get fuelLogCost => 'Total cost';

  @override
  String get fuelLogUnitPrice => 'Unit price';

  @override
  String get fuelLogOdometer => 'Odometer';

  @override
  String fuelLogLastOdometer(String distance) {
    return 'Last entry: $distance';
  }

  @override
  String get fuelLogOdometerConflict =>
      'The odometer does not match the previous and next entries';

  @override
  String get fuelLogFullTank => 'Full tank';

  @override
  String get fuelLogFullTankHint =>
      'Real consumption is calculated between \'full tank\' entries.';

  @override
  String get realConsumptionTitle => 'Real consumption';

  @override
  String get realConsumptionInsufficient =>
      'Real consumption needs at least two \'full tank\' entries';

  @override
  String get realConsumptionPhevElectric =>
      'Real consumption is not calculated in electric mode';

  @override
  String realConsumptionBasis(int count, String distance) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count intervals · $distance',
      one: '1 interval · $distance',
    );
    return '$_temp0';
  }

  @override
  String realConsumptionMore(String percent) {
    return '$percent% above the vehicle\'s effective consumption';
  }

  @override
  String realConsumptionLess(String percent) {
    return '$percent% below the vehicle\'s effective consumption';
  }

  @override
  String get realConsumptionSame =>
      'Same as the vehicle\'s effective consumption';

  @override
  String get realConsumptionApply => 'Use this value';

  @override
  String realConsumptionApplyMessage(String oldValue, String newValue) {
    return 'The vehicle\'s average consumption will change from $oldValue to $newValue. Future calculations will use this value.';
  }

  @override
  String get realConsumptionApplied => 'Vehicle consumption updated';

  @override
  String get realConsumptionOutOfRange =>
      'Real consumption is too far from the factory value; check your entries.';

  @override
  String get monthlySpendTitle => 'Monthly fuel spending';

  @override
  String monthlySpendBar(String month, String amount) {
    return '$month: $amount';
  }

  @override
  String get resultTollsNone => 'No tolls on this route';

  @override
  String get resultTollsPartial => 'Tolls may be incomplete';

  @override
  String get resultTollsMayDiffer => 'The toll booth price may differ';

  @override
  String resultTollTimes(String name, String count) {
    return '$name × $count';
  }

  @override
  String tollTariffDateValue(String date) {
    return 'Tariff date: $date';
  }

  @override
  String get shareTollsNone => 'Tolls: none';

  @override
  String get shareTollsUnknown => 'Tolls: could not be calculated';

  @override
  String shareTollsPartial(String cost) {
    return 'Tolls: $cost (estimated, may be incomplete)';
  }

  @override
  String get monthlyCostIncludes => 'Includes fuel and tolls';

  @override
  String get errorTollNameExists => 'A tariff with this name already exists.';

  @override
  String get tollBridge => 'Bridge';

  @override
  String get tollTunnel => 'Tunnel';

  @override
  String get tollHighway => 'Motorway';

  @override
  String get adminTollsTitle => 'Toll tariffs';

  @override
  String get tollsEmpty => 'No tariffs';

  @override
  String get tollsSearchHint => 'Search by tariff name';

  @override
  String get tollPointsSection => 'Bridges and tunnels';

  @override
  String get tollRoadsSection => 'Motorways';

  @override
  String get tollInactive => 'Inactive';

  @override
  String get tollActive => 'Active';

  @override
  String get tollActiveHint => 'Only active tariffs are used in calculations.';

  @override
  String tollActiveOf(String name) {
    return '$name, active';
  }

  @override
  String get tollAdd => 'Add';

  @override
  String get tollPointKind => 'Bridge or tunnel';

  @override
  String get tollPointAdd => 'Add bridge or tunnel';

  @override
  String get tollPointEdit => 'Edit crossing';

  @override
  String get tollRoadAdd => 'Add motorway';

  @override
  String get tollRoadEdit => 'Edit motorway';

  @override
  String get tollName => 'Name';

  @override
  String get tollType => 'Type';

  @override
  String get tollPrice => 'Price';

  @override
  String get tollFullPrice => 'Full length price';

  @override
  String get tollTariffDate => 'Tariff date';

  @override
  String get tollMapping => 'Matching settings';

  @override
  String get tollMappingHint =>
      'These fields are used to find which road the route takes. Do not change them if you are only updating the price.';

  @override
  String get tollLatitude => 'Latitude';

  @override
  String get tollLongitude => 'Longitude';

  @override
  String get tollRadius => 'Detection radius';

  @override
  String get tollRoadRef => 'Road code';

  @override
  String get tollRoadRefHint =>
      'Separate multiple codes with commas (O-21,O-51).';

  @override
  String get tollNamePattern => 'Name pattern';

  @override
  String get tollNamePatternHint =>
      'Searched in the road name if there is no road code.';

  @override
  String get tollLength => 'Length';

  @override
  String get tollMinLat => 'Minimum latitude';

  @override
  String get tollMaxLat => 'Maximum latitude';

  @override
  String get tollMinLng => 'Minimum longitude';

  @override
  String get tollMaxLng => 'Maximum longitude';

  @override
  String get validationTollMatch => 'Enter a road code or a name pattern.';

  @override
  String get validationBoundsOrder =>
      'The lower bound must be less than the upper bound.';

  @override
  String validationMinLength(String min) {
    return 'Type at least $min characters.';
  }

  @override
  String get tollDeactivate => 'Deactivate';

  @override
  String tollDeactivateMessage(String name) {
    return '$name will not be used in calculations. It stays in the list and can be activated again.';
  }

  @override
  String get tollDeactivateUnsaved => 'Your unsaved changes will be lost.';

  @override
  String get tollDeactivated => 'Tariff deactivated';

  @override
  String get undo => 'Undo';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String notificationsUnread(String count) {
    return 'Notifications, $count unread';
  }

  @override
  String get notificationUnread => 'Unread';

  @override
  String get notificationsEmpty => 'You have no new notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all as read';

  @override
  String get notificationDeleted => 'Notification deleted';

  @override
  String get notificationUnknown => 'You have a new notification';

  @override
  String get notificationPetrolIncrease => 'Petrol price went up';

  @override
  String get notificationPetrolDecrease => 'Petrol price dropped';

  @override
  String get notificationDieselIncrease => 'Diesel price went up';

  @override
  String get notificationDieselDecrease => 'Diesel price dropped';

  @override
  String get notificationLpgIncrease => 'LPG price went up';

  @override
  String get notificationLpgDecrease => 'LPG price dropped';

  @override
  String get notificationElectricIncrease => 'Electricity price went up';

  @override
  String get notificationElectricDecrease => 'Electricity price dropped';

  @override
  String notificationFuelBody(String newPrice, String oldPrice, String change) {
    return 'New price $newPrice (was $oldPrice, $change)';
  }

  @override
  String get notificationSuggestionApproved =>
      'Your vehicle suggestion was approved';

  @override
  String notificationSuggestionApprovedBody(String vehicle) {
    return '$vehicle is now in the vehicle list.';
  }

  @override
  String get notificationSuggestionRejected =>
      'Your vehicle suggestion was rejected';

  @override
  String get timeJustNow => 'just now';

  @override
  String timeMinutesAgo(String minutes) {
    return '$minutes min ago';
  }

  @override
  String timeHoursAgo(String hours) {
    return '$hours h ago';
  }

  @override
  String get settingsFuelAlerts => 'Fuel price notifications';

  @override
  String get settingsFuelAlertsHint =>
      'Get notified when the price of the fuel your vehicles use changes.';

  @override
  String vehicleLimit(int max) {
    final intl.NumberFormat maxNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String maxString = maxNumberFormat.format(max);

    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'You can add up to $maxString vehicles.',
      one: 'You can add 1 vehicle.',
    );
    return '$_temp0';
  }

  @override
  String get adminPanelTitle => 'Admin panel';

  @override
  String get adminShortcuts => 'Shortcuts';

  @override
  String get statsTotalUsers => 'Total users';

  @override
  String statsNewUsers(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString new in the last 7 days';
  }

  @override
  String get statsToday => 'Calculations today';

  @override
  String get statsBlocked => 'Blocked users';

  @override
  String get statsPending => 'Pending suggestions';

  @override
  String statsPeriod(int days) {
    final intl.NumberFormat daysNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String daysString = daysNumberFormat.format(days);

    return '$daysString days';
  }

  @override
  String get statsDaily => 'Daily calculations';

  @override
  String statsPeriodTotal(int days, int count) {
    final intl.NumberFormat daysNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String daysString = daysNumberFormat.format(days);
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString calculations',
      one: '1 calculation',
    );
    return '$_temp0 in the last $daysString days';
  }

  @override
  String statsBar(String date, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString calculations',
      one: '1 calculation',
    );
    return '$date: $_temp0';
  }

  @override
  String get statsBarHint => 'Tap a bar to see the count for that day.';

  @override
  String get statsEmpty => 'No data yet';

  @override
  String get statsTopVehicles => 'Most used vehicles';

  @override
  String get adminUsersTitle => 'Users';

  @override
  String get adminUsersSearchHint => 'Search by name or email';

  @override
  String get adminUsersEmpty => 'No users found';

  @override
  String get userStatusActive => 'Active';

  @override
  String get userStatusBlocked => 'Blocked';

  @override
  String get adminUserTitle => 'User details';

  @override
  String get adminUserStatus => 'Status';

  @override
  String get adminUserCreatedAt => 'Signed up on';

  @override
  String get adminUserLastLogin => 'Last sign-in';

  @override
  String get adminUserNeverSignedIn => 'Never signed in';

  @override
  String get adminUserVehicles => 'Number of vehicles';

  @override
  String get adminUserBlock => 'Block';

  @override
  String get adminUserUnblock => 'Unblock';

  @override
  String get adminUserBlockTitle => 'Block user';

  @override
  String adminUserBlockMessage(String name) {
    return '$name: open sessions will be closed and signing in will not be possible.';
  }

  @override
  String adminUserUnblockMessage(String name) {
    return '$name: signing in will be possible again.';
  }

  @override
  String get adminUserBlocked => 'User blocked';

  @override
  String get adminUserUnblocked => 'User unblocked';

  @override
  String get adminUserRoleTitle => 'Change role';

  @override
  String adminUserMakeAdminMessage(String name) {
    return '$name: will become an admin and can manage users, the catalog, prices and tariffs.';
  }

  @override
  String adminUserMakeUserMessage(String name) {
    return '$name: will lose all admin permissions.';
  }

  @override
  String get adminUserRoleChanged => 'Role changed';

  @override
  String get adminUserLockedSelf => 'You cannot manage your own account here.';

  @override
  String get adminUserLockedOwner => 'The owner account cannot be managed.';

  @override
  String get adminUserLockedAdmin =>
      'Only the owner can manage admin accounts.';

  @override
  String get auditTitle => 'Audit log';

  @override
  String get auditEmpty => 'No records';

  @override
  String get auditActionFilter => 'Event type';

  @override
  String get auditFrom => 'Start date';

  @override
  String get auditTo => 'End date';

  @override
  String get auditAnyDate => 'Not selected';

  @override
  String get auditDateOrder => 'The start date cannot be after the end date.';

  @override
  String get auditClearFilters => 'Clear filters';

  @override
  String auditActor(String name) {
    return 'By: $name';
  }

  @override
  String auditTarget(String target) {
    return 'Target: $target';
  }

  @override
  String get auditNoActor => 'System or deleted account';

  @override
  String get auditActionRegister => 'Signed up';

  @override
  String get auditActionLogin => 'Signed in';

  @override
  String get auditActionLoginFailed => 'Failed sign-in attempt';

  @override
  String get auditActionLogout => 'Signed out';

  @override
  String get auditActionPasswordChanged => 'Password changed';

  @override
  String get auditActionAccountDeleted => 'Account deleted';

  @override
  String get auditActionRoleAssigned => 'Role assigned';

  @override
  String get auditActionUserBlocked => 'User blocked';

  @override
  String get auditActionUserUnblocked => 'User unblocked';

  @override
  String get auditActionFuelPriceUpdated => 'Fuel price updated';

  @override
  String get auditActionTollUpdated => 'Toll tariff changed';

  @override
  String get auditActionCatalogChanged => 'Catalog changed';

  @override
  String get auditActionSuggestionApproved => 'Vehicle suggestion approved';

  @override
  String get auditActionSuggestionRejected => 'Vehicle suggestion rejected';

  @override
  String get auditActionSettingChanged => 'App setting changed';

  @override
  String get auditActionTokenReuse => 'Old session key reused';

  @override
  String get auditTargetUser => 'User';

  @override
  String get auditTargetBrand => 'Brand';

  @override
  String get auditTargetModel => 'Model';

  @override
  String get auditTargetTrim => 'Trim';

  @override
  String get auditTargetSuggestion => 'Vehicle suggestion';

  @override
  String get auditTargetFuelPrice => 'Fuel price';

  @override
  String get auditTargetTollPoint => 'Bridge or tunnel';

  @override
  String get auditTargetTollRoad => 'Motorway';

  @override
  String get auditTargetSetting => 'App setting';

  @override
  String get auditOperationCreate => 'Added';

  @override
  String get auditOperationUpdate => 'Updated';

  @override
  String get auditOperationDelete => 'Deleted';

  @override
  String get adminSettingsTitle => 'App settings';

  @override
  String get settingMaxVehicles => 'Vehicle limit';

  @override
  String get settingMaxVehiclesHint =>
      'How many vehicles a user can add. Existing vehicles are kept when the limit is lowered.';

  @override
  String get settingMaxStops => 'Stop limit';

  @override
  String get settingMaxStopsHint => 'How many stops can be added to a route.';

  @override
  String get settingFuelPriceAge => 'Fuel price age limit (days)';

  @override
  String get settingFuelPriceAgeHint =>
      'Older fuel prices are marked as out of date and users are warned.';

  @override
  String get settingStatsRetention => 'Statistics retention (months)';

  @override
  String get settingStatsRetentionHint =>
      'Older calculation statistics are deleted.';

  @override
  String settingRange(String min, String max, String value) {
    return 'Allowed range: $min–$max · Default: $value';
  }

  @override
  String get adminFuelNotifyInfo =>
      'Users of a fuel are notified when its price changes.';

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String privacyUpdated(String date) {
    return 'Updated: $date';
  }

  @override
  String get privacyDataTitle => 'What we store';

  @override
  String get privacyDataBody =>
      'Your name, your email and an irreversible hash of your password; the vehicles you add; the routes you save (with their location points); your fuel logs; your vehicle suggestions; your notifications.';

  @override
  String get privacyLocationTitle => 'Your location';

  @override
  String get privacyLocationBody =>
      'Your device location is read only when you ask for it and is used to calculate the route. No location history is kept. A location is stored only if you save the route.';

  @override
  String get privacyRecordsTitle => 'Statistics and security records';

  @override
  String get privacyRecordsBody =>
      'Calculation statistics (vehicle, distance, cost; no location) are kept at most for the period set in the app settings. Sign-in and administration events are kept for 12 months, notifications for 90 days.';

  @override
  String get privacySharingTitle => 'Who receives data';

  @override
  String get privacySharingBody =>
      'Route points are sent to the OSRM or Stadia Maps routing service, address search text to Geoapify, Nominatim or Photon, and map image requests to OpenStreetMap. These requests do not contain your account details.\n\nData is stored on Render and Neon servers in Frankfurt. There are no ads or tracking tools, and data is not sold.';

  @override
  String get privacyDeletionTitle => 'Deleting your data';

  @override
  String get privacyDeletionBody =>
      'Settings → Delete account: your account, vehicles, routes, fuel logs and notifications are deleted immediately. Your vehicle suggestions, statistics and security records are unlinked from your account.';

  @override
  String get privacyGuestTitle => 'Using the app as a guest';

  @override
  String get privacyGuestBody =>
      'You can calculate without an account; your vehicle choice stays only on your device.';

  @override
  String get privacyContactTitle => 'Contact';

  @override
  String get openEmailFailed => 'The email app could not be opened.';

  @override
  String get signUpPrivacyNotice =>
      'By signing up you confirm that you have read the privacy policy.';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutSources => 'Data sources';

  @override
  String get aboutSourceMap => 'Map: OpenStreetMap contributors (ODbL)';

  @override
  String get aboutSourceRouting =>
      'Routing: OSRM (FOSSGIS server), Stadia Maps (Valhalla)';

  @override
  String get aboutSourceGeocoding =>
      'Address search: Geoapify, Nominatim, Photon (komoot)';

  @override
  String get aboutSourceProvinces => 'Province centers: GeoNames (CC BY 4.0)';

  @override
  String get aboutFixMap => 'Fix the map';

  @override
  String get aboutLicenses => 'Open source licenses';
}
