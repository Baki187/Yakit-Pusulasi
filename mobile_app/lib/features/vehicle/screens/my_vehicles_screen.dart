// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/models/models.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/widgets/auth_form.dart';
import 'vehicle_selection_screen.dart';

class MyVehiclesScreen extends ConsumerWidget {
  /// Araç seçilince çağrılır; verilmezse ekran kapanır. Sekme olarak
  /// kullanıldığında kapatılacak bir ekran yoktur, bu yüzden verilmelidir.
  final VoidCallback? onVehicleSelected;

  const MyVehiclesScreen({super.key, this.onVehicleSelected});

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(userVehiclesProvider);
    } catch (e) {
      if (context.mounted) showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final vehicles = ref.watch(userVehiclesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Araçlarım'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Araç Ekle',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const VehicleSelectionScreen()),
            ),
          ),
        ],
      ),
      body: vehicles.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(userVehiclesProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return _EmptyVehicles(
              onAdd: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const VehicleSelectionScreen()),
              ),
            );
          }
          return Column(
            children: [
              // Limit uyarısı
              if (list.length >= 5)
                Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.onWarningSurface.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: colors.onWarningSurface, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Maksimum 5 araç limitine ulaştınız.',
                            style: TextStyle(color: colors.onWarningSurface, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _VehicleCard(
                    vehicle: list[i],
                    onSetPrimary: () => _update(
                      context,
                      ref,
                      () => ref
                          .read(vehicleRepositoryProvider)
                          .setPrimaryVehicle(list[i].id),
                    ),
                    onDelete: () => _update(
                      context,
                      ref,
                      () => ref
                          .read(vehicleRepositoryProvider)
                          .deleteUserVehicle(list[i].id),
                    ),
                    onSelect: () {
                      ref.read(selectedUserVehicleProvider.notifier).state =
                          list[i];
                      final onSelected = onVehicleSelected;
                      onSelected != null ? onSelected() : Navigator.pop(context);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final UserVehicle vehicle;
  final VoidCallback onSetPrimary;
  final VoidCallback onDelete;
  final VoidCallback onSelect;

  const _VehicleCard({
    required this.vehicle,
    required this.onSetPrimary,
    required this.onDelete,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Ana Araç ikonu
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: vehicle.isPrimary
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.directions_car,
                  color: vehicle.isPrimary
                      ? scheme.primary
                      : colors.mutedText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (vehicle.isPrimary)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('Ana Araç',
                                style: TextStyle(
                                    color: scheme.onPrimaryContainer, fontSize: 10)),
                          ),
                        Flexible(
                          child: Text(
                            vehicle.displayName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fuelLabel(vehicle.activeFuelType)}${vehicle.subDetails.isNotEmpty ? ' • ${vehicle.subDetails}' : ''}',
                      style: TextStyle(
                          color: colors.mutedText, fontSize: 13),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: colors.mutedText),
                color: scheme.surfaceContainerHighest,
                onSelected: (v) {
                  if (v == 'primary') onSetPrimary();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  if (!vehicle.isPrimary)
                    PopupMenuItem(
                      value: 'primary',
                      child: Row(children: [
                        Icon(Icons.star_outline, size: 18, color: colors.mutedText),
                        const SizedBox(width: 8),
                        const Text('Ana Araç Yap'),
                      ]),
                    ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline, size: 18, color: scheme.error),
                      const SizedBox(width: 8),
                      Text('Sil', style: TextStyle(color: scheme.error)),
                    ]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fuelLabel(String t) {
    const map = {'diesel': 'Dizel', 'petrol': 'Benzin', 'lpg': 'LPG', 'electric': 'Elektrik'};
    return map[t] ?? t;
  }
}

class _EmptyVehicles extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyVehicles({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_car_outlined, size: 72, color: colors.border),
          const SizedBox(height: 16),
          Text('Henüz araç eklenmedi',
              style: TextStyle(color: colors.mutedText, fontSize: 16)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Araç Ekle'),
          ),
        ],
      ),
    );
  }
}
