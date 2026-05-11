// lib/features/adopt/models/animal.dart

class Animal {
  final String id;
  final String name;
  final String species; // Dog, Cat
  final String breed;
  final String sex;
  final String age; // Baby, Young, Adult, Senior
  final String size; // Small, Medium, Large, Extra Large
  final double? weight;
  final String description;
  final List<String> photos;
  final List<String> attributes;
  final String status;
  final String shelterUrl;
  final String? color;
  final bool spayedNeutered;
  final bool houseTrained;
  final bool declawed;
  final bool specialNeeds;
  final bool shotsCurrent;

  const Animal({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.sex,
    required this.age,
    required this.size,
    this.weight,
    required this.description,
    required this.photos,
    required this.attributes,
    required this.status,
    required this.shelterUrl,
    this.color,
    this.spayedNeutered = false,
    this.houseTrained = false,
    this.declawed = false,
    this.specialNeeds = false,
    this.shotsCurrent = false,
  });

  factory Animal.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] as Map<String, dynamic>? ?? {};
    final photos = (json['photos'] as List<dynamic>? ?? [])
        .map((p) => (p['large'] ?? p['medium'] ?? p['small'] ?? '') as String)
        .where((url) => url.isNotEmpty)
        .toList();

    final tags = (json['tags'] as List<dynamic>? ?? [])
        .map((t) => t.toString())
        .toList();

    return Animal(
      id: json['id'].toString(),
      name: json['name'] ?? 'Unknown',
      species: json['species'] ?? 'Unknown',
      breed: (json['breeds'] as Map<String, dynamic>?)?['primary'] ?? 'Mixed',
      sex: json['gender'] ?? 'Unknown',
      age: json['age'] ?? 'Unknown',
      size: json['size'] ?? 'Unknown',
      weight: null,
      description: json['description'] ?? 'No description available.',
      photos: photos,
      attributes: tags,
      status: json['status'] ?? 'adoptable',
      shelterUrl: json['url'] ?? '',
      color: (json['colors'] as Map<String, dynamic>?)?['primary'],
      spayedNeutered: attrs['spayed_neutered'] ?? false,
      houseTrained: attrs['house_trained'] ?? false,
      declawed: attrs['declawed'] ?? false,
      specialNeeds: attrs['special_needs'] ?? false,
      shotsCurrent: attrs['shots_current'] ?? false,
    );
  }

  String get displayAge {
    switch (age.toLowerCase()) {
      case 'baby':
        return '< 1 year';
      case 'young':
        return '1–3 years';
      case 'adult':
        return '3–8 years';
      case 'senior':
        return '8+ years';
      default:
        return age;
    }
  }

  String get primaryPhoto =>
      photos.isNotEmpty ? photos.first : 'https://placedog.net/400/300';
}

class AnimalFilters {
  final String? species;
  final String? sex;
  final String? age;
  final String? size;
  final String? breed;
  final String? name;

  const AnimalFilters({
    this.species,
    this.sex,
    this.age,
    this.size,
    this.breed,
    this.name,
  });

  AnimalFilters copyWith({
    String? species,
    String? sex,
    String? age,
    String? size,
    String? breed,
    String? name,
  }) {
    return AnimalFilters(
      species: species ?? this.species,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      size: size ?? this.size,
      breed: breed ?? this.breed,
      name: name ?? this.name,
    );
  }

  Map<String, String> toQueryParams() {
    final params = <String, String>{};
    if (species != null) params['type'] = species!;
    if (sex != null) params['gender'] = sex!;
    if (age != null) params['age'] = age!;
    if (size != null) params['size'] = size!;
    if (breed != null) params['breed'] = breed!;
    if (name != null && name!.isNotEmpty) params['name'] = name!;
    return params;
  }
}
