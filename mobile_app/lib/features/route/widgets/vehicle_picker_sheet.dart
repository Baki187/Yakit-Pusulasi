// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/providers/user_vehicles_provider.dart';
import '../../vehicle/screens/vehicle_selection_screen.dart';

/// Kullanıcının kayıtlı araçlarından birini seçtirir.
Future<UserVehicle?> showVehiclePickerSheet(
  BuildContext context, {
  int? selectedId,
}) =>
    showModalBottomSheet<UserVehicle>(
      context: context,
      useSafeArea: true,
      builder: (_) => _VehiclePickerSheet(selectedId: selectedId),
    );

class _VehiclePickerSheet extends ConsumerWidget {
  final int? selectedId;

  const _VehiclePickerSheet({required this.selectedId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.vehicleChoose,
                style: Theme.of(context).textTheme.titleLarge),
          ),
          Expanded(
            child: AsyncStateView(
              value: ref.watch(userVehiclesProvider),
              onRetry: () => ref.invalidate(userVehiclesProvider),
              isEmpty: (vehicles) => vehicles.isEmpty,
              empty: EmptyView(
                message: l10n.vehiclesNeeded,
                actionLabel: l10n.vehicleAdd,
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const VehicleSelectionScreen(),
                  ),
                ),
              ),
              data: (vehicles) => ListView(
                children: [
                  for (final vehicle in vehicles)
                    ListTile(
                      leading: const Icon(Icons.directions_car_outlined),
                      title: Text(vehicle.displayName),
                      subtitle: vehicle.subDetails.isEmpty
                          ? null
                          : Text(vehicle.subDetails),
                      selected: vehicle.id == selectedId,
                      trailing: vehicle.id == selectedId
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(context, vehicle),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
