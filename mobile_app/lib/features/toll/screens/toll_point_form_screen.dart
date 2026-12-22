// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/toll_point.dart';
import '../utils/toll_format.dart';
import '../widgets/toll_form_state.dart';

/// S28 köprü ve tünel formu.
class TollPointFormScreen extends ConsumerStatefulWidget {
  /// `null` ise yeni kayıt.
  final TollPoint? point;

  const TollPointFormScreen({super.key, this.point});

  @override
  ConsumerState<TollPointFormScreen> createState() =>
      _TollPointFormScreenState();
}

class _TollPointFormScreenState extends TollFormState<TollPointFormScreen> {
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _radius = TextEditingController();
  late String _type = widget.point?.type ?? TollPoint.bridge;

  @override
  TollPoint? get tariff => widget.point;

  @override
  String title(AppLocalizations l10n) =>
      tariff == null ? l10n.tollPointAdd : l10n.tollPointEdit;

  @override
  String priceLabel(AppLocalizations l10n) => l10n.tollPrice;

  @override
  String get priceField => 'priceTl';

  @override
  List<TextEditingController> get mappingControllers =>
      [_latitude, _longitude, _radius];

  @override
  void fillMapping(AppLocalizations l10n) {
    const decimals = TollValidators.coordinateDecimals;
    _latitude.text = tollNumberText(l10n, tariff?.latitude, decimals);
    _longitude.text = tollNumberText(l10n, tariff?.longitude, decimals);
    _radius.text =
        '${tariff?.detectionRadiusM ?? TollValidators.defaultRadiusM}';
  }

  @override
  Object get typeValue => _type;

  @override
  TollPoint read({
    required String name,
    required double priceTl,
    required DateTime tariffDate,
    required bool active,
  }) =>
      TollPoint(
        id: tariff?.id,
        name: name,
        type: _type,
        latitude: parseDecimal(_latitude.text)!,
        longitude: parseDecimal(_longitude.text)!,
        detectionRadiusM: int.parse(_radius.text.trim()),
        priceTl: priceTl,
        tariffDate: tariffDate,
        active: active,
      );

  @override
  List<Widget> typeFields(AppLocalizations l10n) => [
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DropdownButtonFormField<String>(
            initialValue: _type,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.tollType),
            forceErrorText: serverError(l10n, 'type'),
            items: [
              DropdownMenuItem(
                  value: TollPoint.bridge, child: Text(l10n.tollBridge)),
              DropdownMenuItem(
                  value: TollPoint.tunnel, child: Text(l10n.tollTunnel)),
            ],
            onChanged: (type) => change(() => _type = type!),
          ),
        ),
      ];

  @override
  List<Widget> mappingFields(AppLocalizations l10n) => [
        coordinateField(
          l10n,
          controller: _latitude,
          label: l10n.tollLatitude,
          field: 'latitude',
          validator: (v) => TollValidators.coordinate(l10n, v,
              limit: TollValidators.maxLatitude),
        ),
        coordinateField(
          l10n,
          controller: _longitude,
          label: l10n.tollLongitude,
          field: 'longitude',
          validator: (v) => TollValidators.coordinate(l10n, v,
              limit: TollValidators.maxLongitude),
        ),
        VehicleFormField(
          controller: _radius,
          label: l10n.tollRadius,
          suffix: 'm',
          kind: VehicleFieldKind.integer,
          validator: (v) => TollValidators.radius(l10n, v),
          serverError: serverError(l10n, 'detectionRadiusM'),
        ),
      ];
}
