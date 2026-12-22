import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/vehicle_format.dart';

/// `10.600 km` (TR), `10,600 km` (EN).
String formatOdometer(AppLocalizations l10n, int km) =>
    '${NumberFormat('#,##0', l10n.localeName).format(km)} km';

/// Alan sınırları docs/modules/fuel-log.md Bölüm 5 kural 1 ile aynıdır.
class FuelLogValidators {
  FuelLogValidators._();

  static const double maxAmount = 200;
  static const double maxCost = 100000;
  static const int maxOdometerKm = 2000000;
  static const int _maxDecimals = 2;
  static final DateTime minDate = DateTime(2000);

  static String? amount(AppLocalizations l10n, String? value) =>
      VehicleValidators.positive(l10n, value, max: maxAmount, required: true) ??
      _decimals(l10n, value!);

  /// Tutar 0 olabilir (ör. hediye yakıt).
  static String? cost(AppLocalizations l10n, String? value) {
    final error = VehicleValidators.requiredText(l10n, value);
    if (error != null) return error;
    final number = parseDecimal(value!);
    if (number == null || number < 0 || number > maxCost) {
      return l10n.validationRange('0', formatDecimal(l10n, maxCost));
    }
    return _decimals(l10n, value);
  }

  static String? odometer(AppLocalizations l10n, String? value) =>
      VehicleValidators.integer(l10n, value,
          min: 0, max: maxOdometerKm, required: true);

  static String? _decimals(AppLocalizations l10n, String value) {
    final parts = value.trim().split(RegExp('[.,]'));
    return parts.length > 1 && parts.last.length > _maxDecimals
        ? l10n.validationDecimals('$_maxDecimals')
        : null;
  }
}
