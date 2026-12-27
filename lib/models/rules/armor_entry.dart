/// Armor, helmet, or shield catalog entry parsed from `armors.json`.
class ArmorEntry {
  final String name;

  /// One of `'armor'`, `'helmet'`, or `'shield'`.
  final String kind;
  final String? category;
  final String cost;
  final double weightKg;

  /// Base Armor Class granted by body armor (lower is better).
  final int? baseAc;

  /// Relative AC adjustment granted by shields (e.g. `-1`).
  final int? acModifier;

  const ArmorEntry({
    required this.name,
    required this.kind,
    this.category,
    required this.cost,
    required this.weightKg,
    this.baseAc,
    this.acModifier,
  });

  bool get isArmor => kind == 'armor';
  bool get isShield => kind == 'shield';
  bool get isHelmet => kind == 'helmet';

  factory ArmorEntry.fromJson(Map<String, dynamic> json) {
    return ArmorEntry(
      name: json['name'] as String,
      kind: json['kind'] as String,
      category: json['category'] as String?,
      cost: json['cost'] as String,
      weightKg: (json['weight_kg'] as num).toDouble(),
      baseAc: json['base_ac'] as int?,
      acModifier: json['ac_modifier'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'kind': kind,
      if (category != null) 'category': category,
      'cost': cost,
      'weight_kg': weightKg,
      if (baseAc != null) 'base_ac': baseAc,
      if (acModifier != null) 'ac_modifier': acModifier,
    };
  }
}
