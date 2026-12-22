// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/trim.dart';
import '../utils/consumption_preview.dart';
import '../utils/vehicle_format.dart';
import 'vehicle_form_field.dart';

enum ConsumptionMode { factory, percent, custom }

/// Kişisel tüketim seçimi. Fabrika değeri ile kaydedilince geçerli olacak
/// etkin değer yan yana gösterilir.
class ConsumptionEditor extends StatelessWidget {
  final Trim trim;
  final ConsumptionMode mode;
  final ValueChanged<ConsumptionMode> onModeChanged;
  final TextEditingController percent;
  final TextEditingController city;
  final TextEditingController highway;
  final Set<String> invalidFields;

  const ConsumptionEditor({
    super.key,
    required this.trim,
    required this.mode,
    required this.onModeChanged,
    required this.percent,
    required this.city,
    required this.highway,
    this.invalidFields = const {},
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final phevElectric = trim.consumptionElectricKwh100km;
    // PHEV'de düzenlenen değerler elektrik modunda da benzine aittir.
    final unit =
        consumptionUnit(l10n, electric: trim.engineFuelType == 'electric');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<ConsumptionMode>(
          groupValue: mode,
          onChanged: (value) {
            if (value != null) onModeChanged(value);
          },
          child: Column(
            children: [
              for (final option in ConsumptionMode.values)
                RadioListTile<ConsumptionMode>(
                  contentPadding: EdgeInsets.zero,
                  value: option,
                  title: Text(switch (option) {
                    ConsumptionMode.factory => l10n.consumptionModeFactory,
                    ConsumptionMode.percent => l10n.consumptionModePercent,
                    ConsumptionMode.custom => l10n.consumptionModeCustom,
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (mode == ConsumptionMode.percent)
          VehicleFormField(
            key: const ValueKey('percent'),
            controller: percent,
            label: l10n.consumptionPercent,
            helper: l10n.consumptionPercentHint,
            suffix: '%',
            kind: VehicleFieldKind.signedDecimal,
            serverError: serverFieldError(
                l10n, invalidFields, 'consumptionAdjustmentPercent'),
            validator: (v) => VehicleValidators.adjustmentPercent(l10n, v),
          ),
        if (mode == ConsumptionMode.custom) ...[
          VehicleFormField(
            key: const ValueKey('city'),
            controller: city,
            label: l10n.consumptionCity,
            suffix: unit,
            kind: VehicleFieldKind.decimal,
            serverError: serverFieldError(
                l10n, invalidFields, 'customConsumptionCityL100km'),
            // En az bir değer girilmeli; boş olan fabrika değerinden gelir.
            validator: (v) => VehicleValidators.consumption(l10n, v,
                required: textOrNull(highway.text) == null),
          ),
          VehicleFormField(
            key: const ValueKey('highway'),
            controller: highway,
            label: l10n.consumptionHighway,
            helper: l10n.consumptionCustomHint,
            suffix: unit,
            kind: VehicleFieldKind.decimal,
            serverError: serverFieldError(
                l10n, invalidFields, 'customConsumptionHighwayL100km'),
            validator: (v) => VehicleValidators.consumption(l10n, v),
          ),
        ],
        ListenableBuilder(
          listenable: Listenable.merge([percent, city, highway]),
          builder: (context, _) {
            final effective = _preview(l10n);
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _ValueRow(
                    label: unit,
                    factoryValue: l10n.consumptionFactory,
                    effectiveValue: l10n.consumptionEffective,
                    isHeader: true,
                  ),
                  _ValueRow(
                    label: l10n.consumptionCity,
                    factoryValue: _text(l10n, trim.consumptionCityL100km),
                    effectiveValue: _text(l10n, effective.city),
                  ),
                  _ValueRow(
                    label: l10n.consumptionHighway,
                    factoryValue: _text(l10n, trim.consumptionHighwayL100km),
                    effectiveValue: _text(l10n, effective.highway),
                  ),
                ],
              ),
            );
          },
        ),
        if (trim.engineFuelType == 'phev' && phevElectric != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.consumptionPhevElectric(formatDecimal(l10n, phevElectric)),
              style: TextStyle(color: colors.mutedText),
            ),
          ),
      ],
    );
  }

  static String _text(AppLocalizations l10n, double? value) =>
      value == null ? '–' : formatDecimal(l10n, value);

  /// Geçersiz giriş varken yanlış bir değer yerine tire gösterilir.
  ConsumptionPair _preview(AppLocalizations l10n) {
    double? percentValue;
    double? cityValue;
    double? highwayValue;
    switch (mode) {
      case ConsumptionMode.factory:
        break;
      case ConsumptionMode.percent:
        if (VehicleValidators.adjustmentPercent(l10n, percent.text) != null) {
          return (city: null, highway: null);
        }
        percentValue = parseDecimal(percent.text);
      case ConsumptionMode.custom:
        if (VehicleValidators.consumption(l10n, city.text) == null &&
            VehicleValidators.consumption(l10n, highway.text) == null) {
          cityValue = parseDecimal(city.text);
          highwayValue = parseDecimal(highway.text);
        } else {
          return (city: null, highway: null);
        }
    }
    return previewConsumption(
      factoryCity: trim.consumptionCityL100km,
      factoryHighway: trim.consumptionHighwayL100km,
      adjustmentPercent: percentValue,
      customCity: cityValue,
      customHighway: highwayValue,
    );
  }
}

class _ValueRow extends StatelessWidget {
  final String label;
  final String factoryValue;
  final String effectiveValue;
  final bool isHeader;

  const _ValueRow({
    required this.label,
    required this.factoryValue,
    required this.effectiveValue,
    this.isHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final muted = TextStyle(color: colors.mutedText);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: muted)),
          Expanded(
            child: Text(factoryValue, textAlign: TextAlign.end, style: muted),
          ),
          Expanded(
            child: Text(
              effectiveValue,
              textAlign: TextAlign.end,
              style: isHeader
                  ? muted
                  : const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
