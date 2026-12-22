typedef ConsumptionPair = ({double? city, double? highway});

/// Kaydetmeden önceki etkin tüketim önizlemesi
/// (docs/modules/vehicle.md Bölüm 5 kural 4). Kaydedilen değer sunucudan gelir.
ConsumptionPair previewConsumption({
  required double? factoryCity,
  required double? factoryHighway,
  double? adjustmentPercent,
  double? customCity,
  double? customHighway,
}) =>
    (
      city: _resolve(factoryCity, customCity, adjustmentPercent),
      highway: _resolve(factoryHighway, customHighway, adjustmentPercent),
    );

double? _resolve(double? factory, double? custom, double? percent) {
  if (custom != null) return _hundredths(custom) / 100;
  if (factory == null || percent == null) return factory;
  // Tam sayı hesabı: sunucudaki HALF_UP yuvarlamasıyla aynı sonucu verir.
  final product = _hundredths(factory) * (10000 + _hundredths(percent));
  return ((product + 5000) ~/ 10000) / 100;
}

int _hundredths(double value) => (value * 100).round();
