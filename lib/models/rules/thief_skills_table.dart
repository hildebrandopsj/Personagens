/// Metadata describing a single thief/bard skill.
class ThiefSkillDefinition {
  final String id;
  final String namePt;
  final String nameEn;

  const ThiefSkillDefinition({
    required this.id,
    required this.namePt,
    required this.nameEn,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  factory ThiefSkillDefinition.fromJson(Map<String, dynamic> json) {
    return ThiefSkillDefinition(
      id: json['id'] as String,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_pt': namePt,
      'name_en': nameEn,
    };
  }
}

/// Armor-based adjustment row for Thief/Bard skills (Table 29).
class ThiefArmorModifier {
  final String id;
  final String namePt;
  final String nameEn;
  final Map<String, int> modifiers;

  const ThiefArmorModifier({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.modifiers,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  int modifierFor(String skillId) => modifiers[skillId] ?? 0;

  factory ThiefArmorModifier.fromJson(String id, Map<String, dynamic> json) {
    final rawMods = (json['modifiers'] as Map<String, dynamic>?) ?? {};
    return ThiefArmorModifier(
      id: id,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
      modifiers: rawMods.map((k, v) => MapEntry(k, v as int)),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name_pt': namePt,
      'name_en': nameEn,
      'modifiers': modifiers,
    };
  }
}

/// Discretionary point allocation rules for Thief/Bard talents.
class ThiefSkillPointsRule {
  final int initialPoints;
  final int perLevel;

  const ThiefSkillPointsRule({
    required this.initialPoints,
    required this.perLevel,
  });

  int totalPointsAtLevel(int level) {
    if (level <= 1) return initialPoints;
    return initialPoints + ((level - 1) * perLevel);
  }

  factory ThiefSkillPointsRule.fromJson(Map<String, dynamic> json) {
    return ThiefSkillPointsRule(
      initialPoints: json['initial_points'] as int,
      perLevel: json['per_level'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'initial_points': initialPoints,
      'per_level': perLevel,
    };
  }
}

/// Root model for `thief_skills.json`.
class ThiefSkillsTable {
  final List<ThiefSkillDefinition> skills;
  final Map<String, Map<String, int>> baseScores;
  final Map<String, Map<String, int>> racialModifiers;
  final Map<int, Map<String, int>> dexterityModifiers;
  final Map<String, ThiefArmorModifier> armorModifiers;
  final Map<String, ThiefSkillPointsRule> pointsRules;
  final String notes;

  const ThiefSkillsTable({
    required this.skills,
    required this.baseScores,
    this.racialModifiers = const {},
    this.dexterityModifiers = const {},
    this.armorModifiers = const {},
    required this.pointsRules,
    this.notes = '',
  });

  bool supportsClass(String classId) => baseScores.containsKey(classId);

  /// Returns only the skills available for [classId] (8 for Thief, 4 for Bard).
  List<ThiefSkillDefinition> skillsForClass(String classId) {
    final bases = baseScores[classId];
    if (bases == null) return const [];
    return skills
        .where((skill) => bases.containsKey(skill.id))
        .toList(growable: false);
  }

  int baseValueFor(String classId, String skillId) =>
      baseScores[classId]?[skillId] ?? 0;

  int racialModifierFor(String raceId, String skillId) =>
      racialModifiers[raceId]?[skillId] ?? 0;

  int dexterityModifierFor(int dexterity, String skillId) {
    if (dexterityModifiers.isEmpty) return 0;
    final direct = dexterityModifiers[dexterity];
    if (direct != null) return direct[skillId] ?? 0;
    final keys = dexterityModifiers.keys.toList()..sort();
    if (dexterity < keys.first) {
      return dexterityModifiers[keys.first]?[skillId] ?? 0;
    }
    if (dexterity > keys.last) {
      return dexterityModifiers[keys.last]?[skillId] ?? 0;
    }
    return 0;
  }

  int? totalBudgetFor(String classId, int level) =>
      pointsRules[classId]?.totalPointsAtLevel(level);

  factory ThiefSkillsTable.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'] as List<dynamic>;
    final rawBases = json['base_scores'] as Map<String, dynamic>;
    final rawRacial =
        (json['racial_modifiers'] as Map<String, dynamic>?) ?? {};
    final rawDex =
        (json['dexterity_modifiers'] as Map<String, dynamic>?) ?? {};
    final rawArmor = (json['armor_modifiers'] as Map<String, dynamic>?) ?? {};
    final rawPoints = (json['points_rule'] as Map<String, dynamic>?) ?? {};

    return ThiefSkillsTable(
      skills: rawSkills
          .map((e) => ThiefSkillDefinition.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      baseScores: rawBases.map(
        (classId, value) => MapEntry(
          classId,
          (value as Map<String, dynamic>).map(
            (skillId, score) => MapEntry(skillId, score as int),
          ),
        ),
      ),
      racialModifiers: rawRacial.map(
        (raceId, value) => MapEntry(
          raceId,
          (value as Map<String, dynamic>).map(
            (skillId, mod) => MapEntry(skillId, mod as int),
          ),
        ),
      ),
      dexterityModifiers: rawDex.map(
        (scoreKey, value) => MapEntry(
          int.parse(scoreKey),
          (value as Map<String, dynamic>).map(
            (skillId, mod) => MapEntry(skillId, mod as int),
          ),
        ),
      ),
      armorModifiers: rawArmor.map(
        (id, value) => MapEntry(
          id,
          ThiefArmorModifier.fromJson(id, value as Map<String, dynamic>),
        ),
      ),
      pointsRules: rawPoints.map(
        (classId, value) => MapEntry(
          classId,
          ThiefSkillPointsRule.fromJson(value as Map<String, dynamic>),
        ),
      ),
      notes: (json['notes'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'skills': skills.map((e) => e.toJson()).toList(growable: false),
      'base_scores': baseScores,
      if (racialModifiers.isNotEmpty) 'racial_modifiers': racialModifiers,
      if (dexterityModifiers.isNotEmpty)
        'dexterity_modifiers': dexterityModifiers.map(
          (k, v) => MapEntry('$k', v),
        ),
      if (armorModifiers.isNotEmpty)
        'armor_modifiers': armorModifiers.map(
          (k, v) => MapEntry(k, v.toJson()),
        ),
      'points_rule': pointsRules.map((k, v) => MapEntry(k, v.toJson())),
      if (notes.isNotEmpty) 'notes': notes,
    };
  }
}
