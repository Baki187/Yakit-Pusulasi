// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';

/// Donanımın fabrika yakıt türleri.
const List<String> engineFuelTypes = [
  'petrol',
  'diesel',
  'hev',
  'phev',
  'electric',
];

/// Fabrika yakıt türüne göre seçilebilen aktif yakıtlar
/// (docs/modules/vehicle.md Bölüm 5 kural 2). İlk değer varsayılandır.
List<String> allowedActiveFuels(String engineFuelType) =>
    switch (engineFuelType) {
      'diesel' => const ['diesel'],
      'electric' => const ['electric'],
      'phev' => const ['petrol', 'electric'],
      'hev' => const ['petrol'],
      _ => const ['petrol', 'lpg'],
    };

String fuelTypeLabel(AppLocalizations l10n, String type) => switch (type) {
      'petrol' => l10n.fuelPetrol,
      'diesel' => l10n.fuelDiesel,
      'lpg' => l10n.fuelLpg,
      'electric' => l10n.fuelElectric,
      'phev' => l10n.fuelPhev,
      'hev' => l10n.fuelHev,
      _ => type,
    };

/// Fiyatın ve miktarın birimi: `L` veya `kWh`.
String fuelUnit(String activeFuelType) =>
    activeFuelType == 'electric' ? 'kWh' : 'L';

IconData fuelTypeIcon(String type) => switch (type) {
      'electric' => Icons.bolt,
      'phev' => Icons.electrical_services,
      'hev' => Icons.eco_outlined,
      'lpg' => Icons.propane_tank_outlined,
      'diesel' => Icons.oil_barrel_outlined,
      _ => Icons.local_gas_station_outlined,
    };
