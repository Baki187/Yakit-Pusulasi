// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_state_view.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/providers/permission_provider.dart';
import '../../auth/widgets/auth_form.dart';
import '../../notification/widgets/notification_bell.dart';
import '../models/user_vehicle.dart';
import '../providers/selected_vehicle_provider.dart';
import '../providers/user_vehicles_provider.dart';
import '../widgets/vehicle_card.dart';
import 'vehicle_edit_screen.dart';
import 'vehicle_selection_screen.dart';
import 'vehicle_suggestion_screen.dart';

enum _VehicleAction { setPrimary, edit, delete }

/// S08 Araçlarım. Karta dokununca araç hesaplama için seçilir.
class MyVehiclesScreen extends ConsumerWidget {
  /// Araç seçilince çağrılır; verilmezse ekran kapanır. Sekme olarak
  /// kullanıldığında kapatılacak bir ekran yoktur, bu yüzden verilmelidir.
  final VoidCallback? onVehicleSelected;

  const MyVehiclesScreen({super.key, this.onVehicleSelected});

  void _open(BuildContext context, Widget screen) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => screen),
      );

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(userVehiclesProvider);
      await ref.read(userVehiclesProvider.future);
    } catch (_) {
      // Hata, listenin üstünde şerit olarak gösterilir.
    }
  }

  void _select(BuildContext context, WidgetRef ref, UserVehicle vehicle) {
    ref.read(selectedVehicleProvider.notifier).select(vehicle);
    final onSelected = onVehicleSelected;
    onSelected != null ? onSelected() : Navigator.pop(context);
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    UserVehicle vehicle,
    _VehicleAction action,
  ) async {
    final notifier = ref.read(userVehiclesProvider.notifier);
    try {
      switch (action) {
        case _VehicleAction.edit:
          _open(context, VehicleEditScreen(vehicle: vehicle));
        case _VehicleAction.setPrimary:
          await notifier.setPrimary(vehicle.id);
        case _VehicleAction.delete:
          final l10n = AppLocalizations.of(context);
          final confirmed = await showConfirmDialog(
            context,
            title: l10n.vehicleDelete,
            message: l10n.deleteConfirm(vehicle.displayName),
            confirmLabel: l10n.delete,
            destructive: true,
          );
          if (confirmed) await notifier.delete(vehicle.id);
      }
    } catch (e) {
      if (context.mounted) showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final maxVehicles = ref.watch(appLimitsProvider).maxVehiclesPerUser;
    void add() => _open(context, const VehicleSelectionScreen());

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabVehicles),
        actions: [
          if (hasPermission(ref, AppPermission.suggestionCreate))
            IconButton(
              icon: const Icon(Icons.outbox_outlined),
              tooltip: l10n.mySuggestions,
              onPressed: () => _open(context, const VehicleSuggestionScreen()),
            ),
          const NotificationBell(),
        ],
      ),
      body: AsyncStateView(
        value: ref.watch(userVehiclesProvider),
        onRetry: () => ref.invalidate(userVehiclesProvider),
        data: (vehicles) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refresh(ref),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (vehicles.isEmpty)
                      EmptyView(
                        message: l10n.vehiclesEmpty,
                        actionLabel: l10n.vehicleAdd,
                        onAction: add,
                      ),
                    for (final vehicle in vehicles)
                      VehicleCard(
                        key: ValueKey(vehicle.id),
                        vehicle: vehicle,
                        onTap: () => _select(context, ref, vehicle),
                        menu: _VehicleMenu(
                          vehicle: vehicle,
                          onSelected: (action) =>
                              _run(context, ref, vehicle, action),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (vehicles.isNotEmpty)
              _AddBar(
                maxVehicles: maxVehicles,
                onAdd: vehicles.length < maxVehicles ? add : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _VehicleMenu extends StatelessWidget {
  final UserVehicle vehicle;
  final ValueChanged<_VehicleAction> onSelected;

  const _VehicleMenu({required this.vehicle, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    return PopupMenuButton<_VehicleAction>(
      tooltip: l10n.moreActions,
      onSelected: onSelected,
      itemBuilder: (_) => [
        if (!vehicle.isPrimary)
          PopupMenuItem(
            value: _VehicleAction.setPrimary,
            child: Text(l10n.vehicleMakePrimary),
          ),
        PopupMenuItem(value: _VehicleAction.edit, child: Text(l10n.edit)),
        PopupMenuItem(
          value: _VehicleAction.delete,
          child: Text(l10n.delete, style: TextStyle(color: error)),
        ),
      ],
    );
  }
}

/// [onAdd] `null` ise araç sınırına ulaşılmıştır.
class _AddBar extends StatelessWidget {
  final int maxVehicles;
  final VoidCallback? onAdd;

  const _AddBar({required this.maxVehicles, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onAdd == null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l10n.vehicleLimit(maxVehicles),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.mutedText),
                ),
              ),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(l10n.vehicleAdd),
            ),
          ],
        ),
      ),
    );
  }
}
