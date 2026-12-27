/// Single equipment, animal, or clothing catalog entry parsed from `equipment.json`.
class EquipmentEntry {
  final String name;
  final String? category;
  final String cost;
  final double? weightKg;
  final String? weightFlag;
  final String? weightNote;
  final String? notes;

  const EquipmentEntry({
    required this.name,
    this.category,
    required this.cost,
    this.weightKg,
    this.weightFlag,
    this.weightNote,
    this.notes,
  });

  factory EquipmentEntry.fromJson(Map<String, dynamic> json) {
    return EquipmentEntry(
      name: json['name'] as String,
      category: json['category'] as String?,
      cost: json['cost'] as String,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      weightFlag: json['weight_flag'] as String?,
      weightNote: json['weight_note'] as String?,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (category != null) 'category': category,
      'cost': cost,
      if (weightKg != null) 'weight_kg': weightKg,
      if (weightFlag != null) 'weight_flag': weightFlag,
      if (weightNote != null) 'weight_note': weightNote,
      if (notes != null) 'notes': notes,
    };
  }
}

/// Root catalog for miscellaneous gear, animals, clothing sets, and clothing items.
class EquipmentCatalog {
  final Map<String, String> weightNotes;
  final List<EquipmentEntry> misc;
  final List<EquipmentEntry> animals;
  final List<EquipmentEntry> clothingSets;
  final List<EquipmentEntry> clothingItems;

  const EquipmentCatalog({
    this.weightNotes = const {},
    this.misc = const [],
    this.animals = const [],
    this.clothingSets = const [],
    this.clothingItems = const [],
  });

  List<EquipmentEntry> get allItems => [
        ...misc,
        ...animals,
        ...clothingSets,
        ...clothingItems,
      ];

  factory EquipmentCatalog.fromJson(Map<String, dynamic> json) {
    List<EquipmentEntry> parseList(String key) =>
        ((json[key] as List<dynamic>?) ?? [])
            .map((e) => EquipmentEntry.fromJson(e as Map<String, dynamic>))
            .toList(growable: false);

    final rawNotes = (json['weight_notes'] as Map<String, dynamic>?) ?? {};

    return EquipmentCatalog(
      weightNotes: rawNotes.map((k, v) => MapEntry(k, v as String)),
      misc: parseList('misc'),
      animals: parseList('animals'),
      clothingSets: parseList('clothing_sets'),
      clothingItems: parseList('clothing_items'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (weightNotes.isNotEmpty) 'weight_notes': weightNotes,
      'misc': misc.map((e) => e.toJson()).toList(growable: false),
      'animals': animals.map((e) => e.toJson()).toList(growable: false),
      'clothing_sets':
          clothingSets.map((e) => e.toJson()).toList(growable: false),
      'clothing_items':
          clothingItems.map((e) => e.toJson()).toList(growable: false),
    };
  }
}
