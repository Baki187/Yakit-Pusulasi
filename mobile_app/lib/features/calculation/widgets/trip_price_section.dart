// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../fuel/providers/fuel_price_providers.dart';
import '../../fuel/screens/fuel_prices_screen.dart';
import '../../vehicle/models/user_vehicle.dart';
import '../../vehicle/providers/selected_vehicle_provider.dart';
import '../../vehicle/utils/fuel_type_rules.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../providers/trip_form_provider.dart';
import '../utils/trip_format.dart';

/// Araç özetinin altında: hesapta kullanılacak fiyat (dokununca S11) ve
/// kaydedilmemiş araçta isteğe bağlı özel fiyat alanı.
class TripPriceSection extends ConsumerWidget {
  const TripPriceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = ref.watch(selectedVehicleProvider);
    if (vehicle == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _UsedPriceTile(vehicle: vehicle),
        if (!vehicle.isSaved)
          _CustomPriceField(
            key: ValueKey((vehicle.trimId, vehicle.activeFuelType)),
            fuelType: vehicle.activeFuelType,
          ),
      ],
    );
  }
}

class _UsedPriceTile extends ConsumerWidget {
  final UserVehicle vehicle;

  const _UsedPriceTile({required this.vehicle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final custom = vehicle.isSaved
        ? vehicle.customFuelPrice
        : ref.watch(tripFormProvider.select((f) => f.customFuelPrice));
    // Yüklenene kadar veya hata olursa yalnızca başlık görünür.
    final national = ref
        .watch(fuelPricesProvider)
        .valueOrNull
        ?.where((price) => price.fuelType == vehicle.activeFuelType)
        .firstOrNull;
    final value = custom ?? national?.priceTl;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.sell_outlined),
        title: Text(l10n.resultPrice),
        subtitle: value == null
            ? null
            : Text('${formatUnitPrice(l10n, value, fuelUnit(vehicle.activeFuelType))}'
                ' · ${custom != null ? l10n.resultPriceCustom : l10n.resultPriceNational}'),
        trailing: Icon(Icons.chevron_right, color: colors.mutedText),
        onTap: () => FuelPricesScreen.open(context),
      ),
    );
  }
}

class _CustomPriceField extends ConsumerStatefulWidget {
  final String fuelType;

  const _CustomPriceField({super.key, required this.fuelType});

  @override
  ConsumerState<_CustomPriceField> createState() => _CustomPriceFieldState();
}

class _CustomPriceFieldState extends ConsumerState<_CustomPriceField> {
  late final _controller = TextEditingController(
      text: ref.read(tripFormProvider).customFuelPriceText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text =
        ref.watch(tripFormProvider.select((f) => f.customFuelPriceText));
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: VehicleFormField(
        controller: _controller,
        label: l10n.optional(l10n.tripCustomPrice),
        helper: l10n.vehicleCustomPriceHint,
        suffix: '₺/${fuelUnit(widget.fuelType)}',
        kind: VehicleFieldKind.decimal,
        // Geçersizken "Hesapla" kapalıdır; nedeni hemen görünmelidir.
        serverError: VehicleValidators.positive(l10n, text,
            max: VehicleValidators.maxFuelPrice),
        onChanged: ref.read(tripFormProvider.notifier).setCustomFuelPrice,
      ),
    );
  }
}
