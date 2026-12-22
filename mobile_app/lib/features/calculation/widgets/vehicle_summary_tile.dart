// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../vehicle/providers/selected_vehicle_provider.dart';
import '../../vehicle/screens/my_vehicles_screen.dart';
import '../../vehicle/screens/vehicle_selection_screen.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/fuel_type_chip.dart';

/// Hesaplamada kullanılacak araç; dokununca S07 açılır.
class VehicleSummaryTile extends ConsumerWidget {
  const VehicleSummaryTile({super.key});

  static void _open(BuildContext context, Widget screen) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final muted = colors.mutedText;
    final vehicle = ref.watch(selectedVehicleProvider);
    final consumption =
        vehicle == null ? null : vehicleConsumptionText(l10n, vehicle);
    final canManage = hasPermission(ref, AppPermission.vehicleOwnManage);
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.directions_car_outlined),
            title: Text(vehicle?.displayName ?? l10n.vehicleChoose),
            subtitle: vehicle == null
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      FuelTypeChip(fuelType: vehicle.activeFuelType),
                      if (consumption != null) ...[
                        const SizedBox(height: 4),
                        Text(consumption),
                      ],
                    ],
                  ),
            trailing: Icon(Icons.chevron_right, color: muted),
            onTap: () => _open(context, const VehicleSelectionScreen()),
          ),
          if (canManage)
            TextButton.icon(
              onPressed: () => _open(context, const MyVehiclesScreen()),
              icon: const Icon(Icons.garage_outlined),
              label: Text(l10n.tabVehicles),
            ),
        ],
      ),
    );
  }
}
