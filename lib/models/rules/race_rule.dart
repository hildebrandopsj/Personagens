/// Minimum and maximum allowed score for a single ability on a race.
class AttributeLimit {
  final int min;
  final int max;

  const AttributeLimit({required this.min, required this.max});

  bool allows(int score) => score >= min && score <= max;

  factory AttributeLimit.fromJson(Map<String, dynamic> json) {
    return AttributeLimit(
      min: json['min'] as int,
      max: json['max'] as int,
    );
  }

  Map<String, dynamic> toJson() => {'min': min, 'max': max};
}

/// Starting and maximum age dice formulas for a race.
class AgeRule {
  final int base;
  final String variation;
  final int maxBase;
  final String maxVariation;

  const AgeRule({
    required this.base,
    required this.variation,
    required this.maxBase,
    required this.maxVariation,
  });

  factory AgeRule.fromJson(Map<String, dynamic> json) {
    return AgeRule(
      base: json['base'] as int,
      variation: json['variation'] as String,
      maxBase: json['max_base'] as int,
      maxVariation: json['max_variation'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'base': base,
      'variation': variation,
      'max_base': maxBase,
      'max_variation': maxVariation,
    };
  }
}

/// Base male/female physical dimension (height in cm or weight in kg) + dice modifier.
class PhysicalDimensionRule {
  final int baseMale;
  final int baseFemale;
  final String modifier;

  const PhysicalDimensionRule({
    required this.baseMale,
    required this.baseFemale,
    required this.modifier,
  });

  factory PhysicalDimensionRule.fromJson(Map<String, dynamic> json) {
    return PhysicalDimensionRule(
      baseMale: json['base_male'] as int,
      baseFemale: json['base_female'] as int,
      modifier: json['modifier'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'base_male': baseMale,
      'base_female': baseFemale,
      'modifier': modifier,
    };
  }
}

/// Base movement rates for a race (Table 64).
class MovementRule {
  final int base;
  final int outdoorM;
  final int indoorCombatM;

  const MovementRule({
    required this.base,
    required this.outdoorM,
    required this.indoorCombatM,
  });

  factory MovementRule.fromJson(Map<String, dynamic> json) {
    return MovementRule(
      base: json['base'] as int,
      outdoorM: json['outdoor_m'] as int,
      indoorCombatM: json['indoor_combat_m'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'base': base,
      'outdoor_m': outdoorM,
      'indoor_combat_m': indoorCombatM,
    };
  }
}

/// Rule definition for a playable AD&D 2e race parsed from `races.json`.
class RaceRule {
  final String id;
  final String namePt;
  final String nameEn;
  final Map<String, AttributeLimit> limits;
  final Map<String, int> modifiers;
  final AgeRule age;
  final PhysicalDimensionRule height;
  final PhysicalDimensionRule weight;
  final MovementRule movement;
  final List<String> notes;

  const RaceRule({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.limits,
    required this.modifiers,
    required this.age,
    required this.height,
    required this.weight,
    this.movement = const MovementRule(
      base: 12,
      outdoorM: 120,
      indoorCombatM: 36,
    ),
    required this.notes,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  bool isScoreAllowed(String attribute, int score) {
    final limit = limits[attribute];
    return limit == null || limit.allows(score);
  }

  int modifierFor(String attribute) => modifiers[attribute] ?? 0;

  factory RaceRule.fromJson(String id, Map<String, dynamic> json) {
    final rawLimits = json['limits'] as Map<String, dynamic>;
    final rawModifiers = (json['modifiers'] as Map<String, dynamic>?) ?? {};
    final rawNotes = (json['notes'] as List<dynamic>?) ?? [];

    return RaceRule(
      id: id,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
      limits: rawLimits.map(
        (key, value) => MapEntry(
          key,
          AttributeLimit.fromJson(value as Map<String, dynamic>),
        ),
      ),
      modifiers: rawModifiers.map(
        (key, value) => MapEntry(key, value as int),
      ),
      age: AgeRule.fromJson(json['age'] as Map<String, dynamic>),
      height: PhysicalDimensionRule.fromJson(
        json['height'] as Map<String, dynamic>,
      ),
      weight: PhysicalDimensionRule.fromJson(
        json['weight'] as Map<String, dynamic>,
      ),
      movement: json['movement'] is Map<String, dynamic>
          ? MovementRule.fromJson(json['movement'] as Map<String, dynamic>)
          : const MovementRule(base: 12, outdoorM: 120, indoorCombatM: 36),
      notes: rawNotes.map((e) => e as String).toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name_pt': namePt,
      'name_en': nameEn,
      'limits': limits.map((key, value) => MapEntry(key, value.toJson())),
      'modifiers': modifiers,
      'age': age.toJson(),
      'height': height.toJson(),
      'weight': weight.toJson(),
      'movement': movement.toJson(),
      'notes': notes,
    };
  }
}
