// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../l10n/app_localizations.dart';
import '../../vehicle/utils/vehicle_format.dart';
import '../../vehicle/widgets/vehicle_form_field.dart';
import '../models/toll_road.dart';
import '../utils/toll_format.dart';
import '../widgets/toll_form_state.dart';

/// S28 otoyol formu.
class TollRoadFormScreen extends ConsumerStatefulWidget {
  /// `null` ise yeni kayıt.
  final TollRoad? road;

  const TollRoadFormScreen({super.key, this.road});

  @override
  ConsumerState<TollRoadFormScreen> createState() => _TollRoadFormScreenState();
}

class _TollRoadFormScreenState extends TollFormState<TollRoadFormScreen> {
  final _roadRef = TextEditingController();
  final _namePattern = TextEditingController();
  final _length = TextEditingController();
  final _minLat = TextEditingController();
  final _maxLat = TextEditingController();
  final _minLng = TextEditingController();
  final _maxLng = TextEditingController();

  @override
  TollRoad? get tariff => widget.road;

  @override
  String title(AppLocalizations l10n) =>
      tariff == null ? l10n.tollRoadAdd : l10n.tollRoadEdit;

  @override
  String priceLabel(AppLocalizations l10n) => l10n.tollFullPrice;

  @override
  String get priceField => 'fullPriceTl';

  @override
  List<TextEditingController> get mappingControllers =>
      [_roadRef, _namePattern, _length, _minLat, _maxLat, _minLng, _maxLng];

  @override
  void fillMapping(AppLocalizations l10n) {
    final road = tariff;
    _roadRef.text = road?.roadRef ?? '';
    _namePattern.text = road?.namePattern ?? '';
    _length.text =
        tollNumberText(l10n, road?.lengthKm, TollValidators.lengthDecimals);
    for (final (controller, value) in [
      (_minLat, road?.minLat),
      (_maxLat, road?.maxLat),
      (_minLng, road?.minLng),
      (_maxLng, road?.maxLng),
    ]) {
      controller.text =
          tollNumberText(l10n, value, TollValidators.coordinateDecimals);
    }
  }

  @override
  TollRoad read({
    required String name,
    required double priceTl,
    required DateTime tariffDate,
    required bool active,
  }) =>
      TollRoad(
        id: tariff?.id,
        name: name,
        roadRef: textOrNull(_roadRef.text),
        namePattern: textOrNull(_namePattern.text),
        priceTl: priceTl,
        lengthKm: parseDecimal(_length.text)!,
        minLat: parseDecimal(_minLat.text),
        maxLat: parseDecimal(_maxLat.text),
        minLng: parseDecimal(_minLng.text),
        maxLng: parseDecimal(_maxLng.text),
        tariffDate: tariffDate,
        active: active,
      );

  List<Widget> _bounds(
    AppLocalizations l10n, {
    required (TextEditingController, String, String) min,
    required (TextEditingController, String, String) max,
    required double limit,
  }) =>
      [
        coordinateField(
          l10n,
          controller: min.$1,
          label: l10n.optional(min.$2),
          field: min.$3,
          validator: (v) => TollValidators.lowerBound(l10n, v,
              upper: max.$1.text, limit: limit),
        ),
        coordinateField(
          l10n,
          controller: max.$1,
          label: l10n.optional(max.$2),
          field: max.$3,
          validator: (v) => TollValidators.coordinate(l10n, v,
              limit: limit, required: false),
        ),
      ];

  @override
  List<Widget> mappingFields(AppLocalizations l10n) => [
        VehicleFormField(
          controller: _roadRef,
          label: l10n.tollRoadRef,
          helper: l10n.tollRoadRefHint,
          maxLength: TollValidators.maxRoadRefLength,
          validator: (v) => TollValidators.roadRef(l10n, v,
              namePattern: _namePattern.text),
          serverError: serverError(l10n, 'roadRef'),
        ),
        VehicleFormField(
          controller: _namePattern,
          label: l10n.tollNamePattern,
          helper: l10n.tollNamePatternHint,
          maxLength: TollValidators.maxPatternLength,
          validator: (v) => TollValidators.namePattern(l10n, v),
          serverError: serverError(l10n, 'namePattern'),
        ),
        VehicleFormField(
          controller: _length,
          label: l10n.tollLength,
          suffix: 'km',
          kind: VehicleFieldKind.decimal,
          validator: (v) => TollValidators.length(l10n, v),
          serverError: serverError(l10n, 'lengthKm'),
        ),
        ..._bounds(
          l10n,
          min: (_minLat, l10n.tollMinLat, 'minLat'),
          max: (_maxLat, l10n.tollMaxLat, 'maxLat'),
          limit: TollValidators.maxLatitude,
        ),
        ..._bounds(
          l10n,
          min: (_minLng, l10n.tollMinLng, 'minLng'),
          max: (_maxLng, l10n.tollMaxLng, 'maxLng'),
          limit: TollValidators.maxLongitude,
        ),
      ];
}
