import 'package:intl/intl.dart';
import '../../../l10n/app_localizations.dart';
import '../models/fuel_usage.dart';
import '../models/route_cost_result.dart';

String _number(AppLocalizations l10n, String pattern, double value) =>
    NumberFormat(pattern, l10n.localeName).format(value);

/// `1.871,03 ₺` (TR), `₺1,871.03` (EN).
String formatMoney(AppLocalizations l10n, double value) {
  final amount = _number(l10n, '#,##0.00', value);
  return l10n.localeName == 'tr' ? '$amount ₺' : '₺$amount';
}

/// `55,125 ₺/L` (TR), `₺55.125/L` (EN); üçüncü ondalık yalnızca varsa yazılır.
String formatUnitPrice(AppLocalizations l10n, double value, String unit) {
  final amount = _number(l10n, '#,##0.00#', value);
  return l10n.localeName == 'tr' ? '$amount ₺/$unit' : '₺$amount/$unit';
}

String formatKm(AppLocalizations l10n, double km) =>
    '${_number(l10n, '#,##0.0', km)} km';

/// [unit]: `L` veya `kWh`.
String formatFuelAmount(AppLocalizations l10n, double amount, String unit) =>
    '${_number(l10n, '#,##0.00', amount)} $unit';

String formatCo2(AppLocalizations l10n, double kg) =>
    '${_number(l10n, '#,##0.0', kg)} kg';

/// `1 Ocak 2026` (TR), `January 1, 2026` (EN).
String formatTariffDate(AppLocalizations l10n, DateTime date) =>
    DateFormat.yMMMMd(l10n.localeName).format(date);

String formatDuration(AppLocalizations l10n, double minutes) {
  final total = minutes.round();
  final hours = total ~/ 60;
  return hours == 0
      ? l10n.durationMinutes('$total')
      : l10n.durationHours('$hours', '${total % 60}');
}

/// Kullanılan miktarlar; PHEV elektrik modunda iki değer (kWh ve L).
List<({String fuelType, String amount})> fuelAmounts(
  AppLocalizations l10n,
  FuelUsage fuel,
) {
  final electricKwh = fuel.electricKwh;
  final petrolL = fuel.petrolL;
  if (electricKwh == null || petrolL == null) {
    return [
      (
        fuelType: fuel.activeFuelType,
        amount: formatFuelAmount(l10n, fuel.amount, fuel.unit),
      ),
    ];
  }
  return [
    (
      fuelType: 'electric',
      amount: formatFuelAmount(l10n, electricKwh, 'kWh'),
    ),
    (fuelType: 'petrol', amount: formatFuelAmount(l10n, petrolL, 'L')),
  ];
}

bool hasEstimatedToll(RouteCostResult result) =>
    result.tolls.any((toll) => toll.estimated);
