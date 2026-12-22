class Brand {
  final int id;
  final String name;
  final String? country;

  const Brand({required this.id, required this.name, this.country});

  factory Brand.fromJson(Map<String, dynamic> json) => Brand(
        id: json['id'] as int,
        name: json['name'] as String,
        country: json['country'] as String?,
      );
}
