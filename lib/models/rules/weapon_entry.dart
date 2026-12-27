/// Single weapon or ammunition entry parsed from `weapons.json`.
class WeaponEntry {
  final String name;
  final String? category;
  final String cost;
  final double? weightKg;
  final String size;
  final String type;
  final int? speedFactor;
  final String damageSm;
  final String damageL;
  final bool isAmmunition;
  final String? footnote;

  const WeaponEntry({
    required this.name,
    this.category,
    required this.cost,
    this.weightKg,
    required this.size,
    required this.type,
    this.speedFactor,
    required this.damageSm,
    required this.damageL,
    this.isAmmunition = false,
    this.footnote,
  });

  factory WeaponEntry.fromJson(Map<String, dynamic> json) {
    return WeaponEntry(
      name: json['name'] as String,
      category: json['category'] as String?,
      cost: json['cost'] as String,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      size: json['size'] as String,
      type: json['type'] as String,
      speedFactor: json['speed_factor'] as int?,
      damageSm: json['damage_sm'] as String,
      damageL: json['damage_l'] as String,
      isAmmunition: (json['is_ammunition'] as bool?) ?? false,
      footnote: json['footnote'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (category != null) 'category': category,
      'cost': cost,
      'weight_kg': weightKg,
      'size': size,
      'type': type,
      'speed_factor': speedFactor,
      'damage_sm': damageSm,
      'damage_l': damageL,
      'is_ammunition': isAmmunition,
      if (footnote != null) 'footnote': footnote,
    };
  }
}
