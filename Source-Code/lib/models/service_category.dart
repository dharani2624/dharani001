class ServiceCategory {
  final String id;
  final String name;
  final String shortName;
  final String description;
  final String iconKey;
  final int accentColorHex;

  const ServiceCategory({
    required this.id,
    required this.name,
    required this.shortName,
    required this.description,
    required this.iconKey,
    required this.accentColorHex,
  });

  factory ServiceCategory.fromJson(Map<String, dynamic> json) {
    return ServiceCategory(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortName: json['shortName'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'default',
      accentColorHex: json['accentColorHex'] as int? ?? 0xFF0F5C6E,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'description': description,
        'iconKey': iconKey,
        'accentColorHex': accentColorHex,
      };
}
