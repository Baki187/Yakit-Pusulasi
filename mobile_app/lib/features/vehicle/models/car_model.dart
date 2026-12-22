class CarModel {
  final int id;
  final String name;
  final int? startYear;

  /// `null` ise model hâlâ üretimdedir.
  final int? endYear;

  const CarModel({
    required this.id,
    required this.name,
    this.startYear,
    this.endYear,
  });

  factory CarModel.fromJson(Map<String, dynamic> json) => CarModel(
        id: json['id'] as int,
        name: json['name'] as String,
        startYear: json['startYear'] as int?,
        endYear: json['endYear'] as int?,
      );
}
