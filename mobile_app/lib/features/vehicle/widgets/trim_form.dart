// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../models/trim.dart';
import '../models/vehicle_suggestion.dart';
import '../utils/fuel_type_rules.dart';
import '../utils/vehicle_format.dart';
import 'vehicle_form_field.dart';

/// [TrimForm] alanlarının durumu; oluşturan ekran `dispose` eder.
class TrimFormController {
  final TextEditingController name;
  final TextEditingController year;
  final TextEditingController displacement;
  final TextEditingController power;
  final TextEditingController city;
  final TextEditingController highway;
  final TextEditingController electric;
  final TextEditingController range;
  final TextEditingController co2;
  final ValueNotifier<String?> fuelType;

  TrimFormController._({
    String? name,
    int? year,
    int? displacement,
    int? power,
    String city = '',
    String highway = '',
    String electric = '',
    int? range,
    int? co2,
    String? fuelType,
  })  : name = TextEditingController(text: name),
        year = _integer(year),
        displacement = _integer(displacement),
        power = _integer(power),
        city = TextEditingController(text: city),
        highway = TextEditingController(text: highway),
        electric = TextEditingController(text: electric),
        range = _integer(range),
        co2 = _integer(co2),
        fuelType = ValueNotifier(fuelType);

  /// [trim] `null` ise form boş açılır.
  factory TrimFormController.fromTrim(AppLocalizations l10n, Trim? trim) =>
      TrimFormController._(
        name: trim?.trimName,
        year: trim?.year,
        displacement: trim?.engineDisplacementCc,
        power: trim?.enginePowerHp,
        city: decimalText(l10n, trim?.consumptionCityL100km),
        highway: decimalText(l10n, trim?.consumptionHighwayL100km),
        electric: decimalText(l10n, trim?.consumptionElectricKwh100km),
        range: trim?.electricRangeKm,
        co2: trim?.co2GKm,
        fuelType: trim?.engineFuelType,
      );

  factory TrimFormController.fromSuggestion(
    AppLocalizations l10n,
    VehicleSuggestion suggestion,
  ) =>
      TrimFormController._(
        year: suggestion.year,
        city: decimalText(l10n, suggestion.consumption?.cityL100km),
        highway: decimalText(l10n, suggestion.consumption?.highwayL100km),
        electric: decimalText(l10n, suggestion.consumption?.electricKwh100km),
        fuelType: suggestion.fuelType,
      );

  static TextEditingController _integer(int? value) =>
      TextEditingController(text: value?.toString());

  bool get isPhev => fuelType.value == 'phev';
  bool get isElectric => fuelType.value == 'electric';
  bool get hasRange => isPhev || isElectric;

  /// Form doğrulandıktan sonra çağrılır. Yakıt türünde görünmeyen alan
  /// gönderilmez.
  Trim value() => Trim(
        id: 0,
        trimName: textOrNull(name.text),
        year: int.tryParse(year.text),
        engineDisplacementCc: int.tryParse(displacement.text),
        enginePowerHp: int.tryParse(power.text),
        engineFuelType: fuelType.value!,
        consumptionCityL100km: parseDecimal(city.text),
        consumptionHighwayL100km: parseDecimal(highway.text),
        consumptionElectricKwh100km:
            isPhev ? parseDecimal(electric.text) : null,
        electricRangeKm: hasRange ? int.tryParse(range.text) : null,
        co2GKm: int.tryParse(co2.text),
      );

  void dispose() {
    for (final controller in [
      name,
      year,
      displacement,
      power,
      city,
      highway,
      electric,
      range,
      co2,
    ]) {
      controller.dispose();
    }
    fuelType.dispose();
  }
}

/// Donanım alanları. Zorunlu alanlar yakıt türüne göre değişir
/// (docs/modules/vehicle.md Bölüm 5 kural 8). Bir [Form] içinde kullanılır.
class TrimForm extends StatelessWidget {
  final TrimFormController controller;

  const TrimForm({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: controller.fuelType,
      builder: (context, fuelType, _) {
        final unit = consumptionUnit(l10n, electric: controller.isElectric);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VehicleFormField(
              controller: controller.name,
              label: l10n.trimName,
              maxLength: 200,
            ),
            VehicleFormField(
              controller: controller.year,
              label: l10n.vehicleYear,
              kind: VehicleFieldKind.integer,
              validator: (v) => VehicleValidators.year(l10n, v),
            ),
            FuelTypeField(
              value: fuelType,
              onChanged: (v) => controller.fuelType.value = v,
              isRequired: true,
            ),
            VehicleFormField(
              controller: controller.city,
              label: l10n.consumptionCity,
              suffix: unit,
              kind: VehicleFieldKind.decimal,
              validator: (v) =>
                  VehicleValidators.consumption(l10n, v, required: true),
            ),
            VehicleFormField(
              controller: controller.highway,
              label: l10n.consumptionHighway,
              suffix: unit,
              kind: VehicleFieldKind.decimal,
              validator: (v) =>
                  VehicleValidators.consumption(l10n, v, required: true),
            ),
            if (controller.isPhev)
              VehicleFormField(
                controller: controller.electric,
                label: l10n.consumptionElectric,
                suffix: l10n.unitKwh100km,
                kind: VehicleFieldKind.decimal,
                validator: (v) =>
                    VehicleValidators.consumption(l10n, v, required: true),
              ),
            if (controller.hasRange)
              VehicleFormField(
                controller: controller.range,
                label: l10n.trimRange,
                suffix: 'km',
                kind: VehicleFieldKind.integer,
                validator: (v) => VehicleValidators.integer(l10n, v,
                    min: 1, max: 1500, required: true),
              ),
            VehicleFormField(
              controller: controller.power,
              label: l10n.trimPower,
              suffix: 'hp',
              kind: VehicleFieldKind.integer,
              validator: (v) =>
                  VehicleValidators.integer(l10n, v, min: 1, max: 2000),
            ),
            VehicleFormField(
              controller: controller.displacement,
              label: l10n.trimDisplacement,
              suffix: 'cc',
              kind: VehicleFieldKind.integer,
              validator: (v) =>
                  VehicleValidators.integer(l10n, v, min: 1, max: 10000),
            ),
            VehicleFormField(
              controller: controller.co2,
              label: l10n.trimCo2,
              suffix: 'g/km',
              kind: VehicleFieldKind.integer,
              validator: (v) =>
                  VehicleValidators.integer(l10n, v, min: 0, max: 1000),
            ),
          ],
        );
      },
    );
  }
}

/// Fabrika yakıt türü seçimi; zorunlu değilse "Belirtilmedi" de seçilebilir.
class FuelTypeField extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool isRequired;

  const FuelTypeField({
    super.key,
    required this.value,
    required this.onChanged,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String?>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.vehicleFuelType),
        items: [
          if (!isRequired)
            DropdownMenuItem(value: null, child: Text(l10n.notSpecified)),
          for (final type in engineFuelTypes)
            DropdownMenuItem(value: type, child: Text(fuelTypeLabel(l10n, type))),
        ],
        onChanged: onChanged,
        validator: (v) =>
            isRequired && v == null ? l10n.validationRequired : null,
      ),
    );
  }
}
