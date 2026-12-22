import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/vehicle_format.dart';

/// Form alanının başlangıç değeri; `null` boş metindir.
String tollNumberText(AppLocalizations l10n, double? value, int decimals) =>
    value == null
        ? ''
        : NumberFormat('0.${'#' * decimals}', l10n.localeName).format(value);

/// Arama için küçük harf; Türkçe `İ`, `I`, `ı` harfleri `i` sayılır.
String foldForSearch(String text) =>
    text.replaceAll(RegExp('[İIı]'), 'i').toLowerCase();

/// Alan sınırları docs/modules/toll.md Bölüm 6 ile aynıdır.
class TollValidators {
  TollValidators._();

  static const int maxNameLength = 100;
  static const int maxRoadRefLength = 30;
  static const int maxPatternLength = 100;
  static const int minPatternLength = 3;
  static const int minRadiusM = 50;
  static const int maxRadiusM = 2000;
  static const int defaultRadiusM = 300;
  static const double maxPrice = 100000;
  static const double minLengthKm = 2;
  static const double maxLengthKm = 2000;
  static const double maxLatitude = 90;
  static const double maxLongitude = 180;
  static const int priceDecimals = 2;
  static const int lengthDecimals = 1;
  static const int coordinateDecimals = 6;

  static String? price(AppLocalizations l10n, String? value) =>
      _decimal(l10n, value, min: 0, max: maxPrice, decimals: priceDecimals);

  static String? length(AppLocalizations l10n, String? value) =>
      _decimal(l10n, value,
          min: minLengthKm, max: maxLengthKm, decimals: lengthDecimals);

  /// [limit]: [maxLatitude] veya [maxLongitude].
  static String? coordinate(
    AppLocalizations l10n,
    String? value, {
    required double limit,
    bool required = true,
  }) =>
      _decimal(l10n, value,
          min: -limit,
          max: limit,
          decimals: coordinateDecimals,
          required: required);

  static String? radius(AppLocalizations l10n, String? value) =>
      VehicleValidators.integer(l10n, value,
          min: minRadiusM, max: maxRadiusM, required: true);

  /// Kodlardan veya kalıptan biri zorunludur; yalnızca ayırıcı içeren metin
  /// kod sayılmaz.
  static String? roadRef(
    AppLocalizations l10n,
    String? value, {
    required String namePattern,
  }) {
    final hasCode = (value ?? '')
        .split(RegExp('[;,]'))
        .any((code) => code.trim().isNotEmpty);
    return hasCode || namePattern.trim().isNotEmpty
        ? null
        : l10n.validationTollMatch;
  }

  static String? namePattern(AppLocalizations l10n, String? value) {
    final length = (value ?? '').trim().length;
    return length == 0 || length >= minPatternLength
        ? null
        : l10n.validationMinLength('$minPatternLength');
  }

  /// Alt sınır alanı; iki sınır da girildiyse sırası da denetlenir.
  static String? lowerBound(
    AppLocalizations l10n,
    String? value, {
    required String upper,
    required double limit,
  }) {
    final error = coordinate(l10n, value, limit: limit, required: false);
    if (error != null) return error;
    final min = parseDecimal(value ?? '');
    final max = parseDecimal(upper);
    return min != null && max != null && min >= max
        ? l10n.validationBoundsOrder
        : null;
  }

  static String? _decimal(
    AppLocalizations l10n,
    String? value, {
    required double min,
    required double max,
    required int decimals,
    bool required = true,
  }) {
    final text = textOrNull(value ?? '');
    if (text == null) return required ? l10n.validationRequired : null;
    final number = parseDecimal(text);
    if (number == null || number < min || number > max) {
      return l10n.validationRange(
          formatDecimal(l10n, min), formatDecimal(l10n, max));
    }
    final parts = text.split(RegExp('[.,]'));
    return parts.length > 1 && parts.last.length > decimals
        ? l10n.validationDecimals('$decimals')
        : null;
  }
}
