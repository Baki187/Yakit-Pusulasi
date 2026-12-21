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
    _ => l10n.errorGeneric,
  };
}
