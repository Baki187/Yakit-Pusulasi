import '../../l10n/app_localizations.dart';
import 'api_exception.dart';

/// Hata kodunu kullanıcıya gösterilecek metne çevirir.
/// Backend'in `message` metni hiçbir zaman gösterilmez.
String apiErrorText(AppLocalizations l10n, Object error) {
  return switch (ApiException.from(error).code) {
    ApiException.networkError => l10n.errorNetwork,
    'RESOURCE_NOT_FOUND' => l10n.errorNotFound,
    'INVALID_REQUEST' => l10n.errorInvalidRequest,
    'MAX_VEHICLE_LIMIT_REACHED' => l10n.errorVehicleLimit,
    'INVALID_CREDENTIALS' => l10n.errorInvalidCredentials,
    'EMAIL_ALREADY_EXISTS' => l10n.errorEmailExists,
    'ACCOUNT_BLOCKED' => l10n.errorAccountBlocked,
    'TOKEN_EXPIRED' || 'REFRESH_TOKEN_INVALID' => l10n.errorSessionExpired,
    'FORBIDDEN' => l10n.errorForbidden,
    'TOO_MANY_REQUESTS' => l10n.errorTooManyRequests,
    'LAST_SUPER_ADMIN' => l10n.errorLastSuperAdmin,
    'SUGGESTION_LIMIT_REACHED' => l10n.errorSuggestionLimit,
    'SUGGESTION_ALREADY_REVIEWED' => l10n.errorSuggestionReviewed,
    'CATALOG_DUPLICATE' => l10n.errorCatalogDuplicate,
    'CATALOG_IN_USE' => l10n.errorCatalogInUse,
    'ROUTE_NOT_FOUND' => l10n.errorRouteNotFound,
    'ROUTING_UNAVAILABLE' => l10n.errorRoutingUnavailable,
    'GEOCODING_UNAVAILABLE' => l10n.errorGeocodingUnavailable,
    'FUEL_PRICE_MISSING' => l10n.errorFuelPriceMissing,
    'FUEL_SYNC_UNAVAILABLE' => l10n.errorFuelSyncUnavailable,
    'ROUTE_NAME_EXISTS' => l10n.errorRouteNameExists,
    'ROUTE_LIMIT_REACHED' => l10n.errorRouteLimit,
    'TOLL_NAME_EXISTS' => l10n.errorTollNameExists,
    'ROUTE_VEHICLE_MISSING' => l10n.errorRouteVehicleMissing,
    'REAL_CONSUMPTION_UNAVAILABLE' => l10n.errorRealConsumptionUnavailable,
    'INTERNAL_ERROR' => l10n.errorGeneric,
    _ => l10n.errorGeneric,
  };
}
