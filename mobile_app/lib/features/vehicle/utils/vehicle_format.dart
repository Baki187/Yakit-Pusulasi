import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../models/car_model.dart';
import '../models/trim.dart';
import '../models/user_vehicle.dart';

String formatDecimal(AppLocalizations l10n, double value) =>
    NumberFormat('0.##', l10n.localeName).format(value);

/// `null` değer boş metindir (form alanlarının başlangıç değeri).
String decimalText(AppLocalizations l10n, double? value) =>
    value == null ? '' : formatDecimal(l10n, value);

/// Virgül ve noktayı ondalık ayırıcı sayar; sayı değilse `null`.
double? parseDecimal(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

/// Boş metin `null` olur.
String? textOrNull(String text) {
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String formatDate(AppLocalizations l10n, DateTime date) =>
    DateFormat.yMMMd(l10n.localeName).format(date);

String consumptionUnit(AppLocalizations l10n, {required bool electric}) =>
    electric ? l10n.unitKwh100km : l10n.unitL100km;

/// Şehir içi ve otoyol tüketimi tek satırda; değer yoksa `null`.
String? consumptionText(
  AppLocalizations l10n, {
  required double? city,
  required double? highway,
  required bool electric,
}) {
  if (city == null && highway == null) return null;
  String text(double? v) => v == null ? '–' : formatDecimal(l10n, v);
  return l10n.consumptionCityHighway(
    text(city),
    text(highway),
    consumptionUnit(l10n, electric: electric),
  );
}

String? trimConsumptionText(AppLocalizations l10n, Trim trim) =>
    consumptionText(
      l10n,
      city: trim.consumptionCityL100km,
      highway: trim.consumptionHighwayL100km,
      electric: trim.engineFuelType == 'electric',
    );

/// Kartta gösterilen etkin tüketim. PHEV elektrik modunda elektrik tüketimi
/// gösterilir; şehir içi ve otoyol değerleri benzine aittir.
String? vehicleConsumptionText(AppLocalizations l10n, UserVehicle vehicle) {
  final trim = vehicle.trim;
  final electricMode = vehicle.activeFuelType == 'electric';
  final phevElectric = trim.consumptionElectricKwh100km;
  if (trim.engineFuelType == 'phev' && electricMode) {
    return phevElectric == null
        ? null
        : '${formatDecimal(l10n, phevElectric)} ${l10n.unitKwh100km}';
  }
  return consumptionText(
    l10n,
    city: vehicle.effectiveConsumptionCityL100km,
    highway: vehicle.effectiveConsumptionHighwayL100km,
    electric: electricMode,
  );
}

String? modelYears(AppLocalizations l10n, CarModel model) {
  final start = model.startYear;
  final end = model.endYear;
  if (start == null) return end == null ? null : '–$end';
  return end == null ? l10n.modelYearsOngoing('$start') : '$start–$end';
}

/// Alan sınırları `vehicle.md` Bölüm 5 kural 8 ve Bölüm 6 ile aynıdır.
class VehicleValidators {
  VehicleValidators._();

  static const double maxConsumption = 60;
  static const double maxFuelPrice = 1000;
  static const int minYear = 1950;
  static int get maxYear => DateTime.now().year + 1;

  static String? requiredText(AppLocalizations l10n, String? value) =>
      textOrNull(value ?? '') == null ? l10n.validationRequired : null;

  static String? integer(
    AppLocalizations l10n,
    String? value, {
    required int min,
    required int max,
    bool required = false,
  }) {
    final text = textOrNull(value ?? '');
    if (text == null) return required ? l10n.validationRequired : null;
    final number = int.tryParse(text);
    return number != null && number >= min && number <= max
        ? null
        : l10n.validationRange('$min', '$max');
  }

  static String? year(AppLocalizations l10n, String? value) =>
      integer(l10n, value, min: minYear, max: maxYear);

  /// 0'dan büyük, en fazla [max]. Sunucu iki ondalığa yuvarladığı için
  /// 0'a yuvarlanan değer de geçersizdir.
  static bool isPositive(double? number, {required double max}) =>
      number != null && number <= max && (number * 100).round() > 0;

  static String? positive(
    AppLocalizations l10n,
    String? value, {
    required double max,
    bool required = false,
  }) {
    final text = textOrNull(value ?? '');
    if (text == null) return required ? l10n.validationRequired : null;
    return isPositive(parseDecimal(text), max: max)
        ? null
        : l10n.validationPositiveMax(formatDecimal(l10n, max));
  }

  static String? consumption(
    AppLocalizations l10n,
    String? value, {
    bool required = false,
  }) =>
      positive(l10n, value, max: maxConsumption, required: required);

  static String? adjustmentPercent(AppLocalizations l10n, String? value) {
    final text = textOrNull(value ?? '');
    if (text == null) return l10n.validationRequired;
    final number = parseDecimal(text);
    return number != null && number >= -50 && number <= 100
        ? null
        : l10n.validationRange('-50', '100');
  }
}
