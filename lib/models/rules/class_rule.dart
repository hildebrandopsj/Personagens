/// A single level row inside a class's XP, Hit Dice, THAC0, and BAB table.
class LevelProgressionEntry {
  final int level;
  final int xp;
  final String hitDice;
  final int? thac0;
  final int? bab;
  final String? note;

  const LevelProgressionEntry({
    required this.level,
    required this.xp,
    required this.hitDice,
    this.thac0,
    this.bab,
    this.note,
  });

  factory LevelProgressionEntry.fromJson(
    int level,
    Map<String, dynamic> json,
  ) {
    return LevelProgressionEntry(
      level: level,
      xp: json['xp'] as int,
      hitDice: json['hit_dice'] as String,
      thac0: json['thac0'] as int?,
      bab: json['bab'] as int?,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'xp': xp,
      'hit_dice': hitDice,
      if (thac0 != null) 'thac0': thac0,
      if (bab != null) 'bab': bab,
      if (note != null) 'note': note,
    };
  }
}

/// Spell slot allowance for a single class level.
class SpellProgressionEntry {
  final int casterLevel;
  final List<int> spellsPerLevel;

  const SpellProgressionEntry({
    required this.casterLevel,
    required this.spellsPerLevel,
  });

  /// Returns the number of base spell slots for the 1-indexed spell [circle].
  int slotsForCircle(int circle) {
    final index = circle - 1;
    if (index < 0 || index >= spellsPerLevel.length) return 0;
    return spellsPerLevel[index];
  }

  factory SpellProgressionEntry.fromJson(Map<String, dynamic> json) {
    return SpellProgressionEntry(
      casterLevel: json['caster_level'] as int,
      spellsPerLevel: (json['spells_per_level'] as List<dynamic>)
          .map((e) => e as int)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'caster_level': casterLevel,
      'spells_per_level': spellsPerLevel,
    };
  }
}

/// Stealth percentage skills for Rangers at a given level.
class RangerSkillEntry {
  final int hideInShadows;
  final int moveSilently;

  const RangerSkillEntry({
    required this.hideInShadows,
    required this.moveSilently,
  });

  factory RangerSkillEntry.fromJson(Map<String, dynamic> json) {
    return RangerSkillEntry(
      hideInShadows: json['hide_in_shadows'] as int,
      moveSilently: json['move_silently'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hide_in_shadows': hideInShadows,
      'move_silently': moveSilently,
    };
  }
}

/// Rule definition for a playable AD&D 2e class parsed from `classes.json`.
///
/// Optional sections (`levelProgression`, `spellProgression`, `attacksPerRound`,
/// `rangerSkills`, `hitDie`) remain nullable so classes can be populated
/// incrementally over time as new rule tables are added.
class ClassRule {
  final String id;
  final String namePt;
  final String nameEn;
  final String? group;
  final String? hitDie;
  final Map<String, int> minRequirements;
  final Map<String, String> attacksPerRound;
  final Map<String, Map<String, String>> specialistAttacksPerRound;
  final Map<int, LevelProgressionEntry> levelProgression;
  final Map<int, SpellProgressionEntry> spellProgression;
  final Map<int, RangerSkillEntry> rangerSkills;
  final List<String> spellNotes;
  final String? notes;

  const ClassRule({
    required this.id,
    required this.namePt,
    required this.nameEn,
    this.group,
    this.hitDie,
    required this.minRequirements,
    this.attacksPerRound = const {},
    this.specialistAttacksPerRound = const {},
    this.levelProgression = const {},
    this.spellProgression = const {},
    this.rangerSkills = const {},
    this.spellNotes = const [],
    this.notes,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  /// Returns `true` if every provided ability score meets the class minimum.
  bool meetsRequirements(Map<String, int> scores) {
    for (final entry in minRequirements.entries) {
      final value = scores[entry.key];
      if (value == null || value < entry.value) return false;
    }
    return true;
  }

  /// Resolves the highest level unlocked by [xp] based on [levelProgression].
  /// Returns `null` if no progression table is registered for this class yet.
  int? levelForXp(int xp) {
    if (levelProgression.isEmpty) return null;
    final sortedLevels = levelProgression.keys.toList()..sort();
    int? resolved;
    for (final lvl in sortedLevels) {
      if (xp >= levelProgression[lvl]!.xp) {
        resolved = lvl;
      } else {
        break;
      }
    }
    return resolved ?? sortedLevels.first;
  }

  /// Resolves the attacks-per-round notation (e.g. `"1"`, `"3/2"`, `"2"`) for [level].
  String? attacksPerRoundForLevel(int level) =>
      _lookupRange(attacksPerRound, level);

  /// Resolves Table 35 specialist attacks-per-round map for [level].
  Map<String, String>? specialistAttackTableForLevel(int level) =>
      _lookupRange(specialistAttacksPerRound, level);

  /// Returns a formatted attacks-per-round label for [weaponName] at [level]
  /// using Table 35 (when [specialized] is `true`) or Table 15 otherwise.
  String? attacksForWeapon({
    required int level,
    required String weaponName,
    required bool specialized,
  }) {
    if (!specialized) return attacksPerRoundForLevel(level);
    final table = specialistAttackTableForLevel(level);
    if (table == null) return attacksPerRoundForLevel(level);

    final lower = weaponName.toLowerCase();
    if (lower.contains('besta leve')) return table['light_crossbow'];
    if (lower.contains('besta pesada')) return table['heavy_crossbow'];
    if (lower.contains('dardo')) return table['thrown_dart'];
    if (lower.contains('adaga') || lower.contains('punhal')) {
      final melee = table['melee'];
      final thrown = table['thrown_dagger'];
      if (melee != null && thrown != null) return '$melee / $thrown';
      return melee ?? thrown;
    }
    if (lower.contains('azagaia') ||
        lower.contains('machado de mão') ||
        lower.contains('faca') ||
        lower.contains('lança')) {
      return table['other_thrown'];
    }
    return table['melee'];
  }

  static T? _lookupRange<T>(Map<String, T> map, int level) {
    for (final entry in map.entries) {
      final key = entry.key.trim();
      if (key.endsWith('+')) {
        final min = int.tryParse(key.substring(0, key.length - 1));
        if (min != null && level >= min) return entry.value;
      } else if (key.contains('-')) {
        final parts = key.split('-');
        final min = int.tryParse(parts[0]);
        final max = int.tryParse(parts[1]);
        if (min != null && max != null && level >= min && level <= max) {
          return entry.value;
        }
      } else if (int.tryParse(key) == level) {
        return entry.value;
      }
    }
    return null;
  }

  factory ClassRule.fromJson(String id, Map<String, dynamic> json) {
    final rawReq = json['min_requirements'] as Map<String, dynamic>;
    final rawAttacks =
        (json['attacks_per_round'] as Map<String, dynamic>?) ?? {};
    final rawSpecAttacks =
        (json['specialist_attacks_per_round'] as Map<String, dynamic>?) ?? {};
    final rawProgression =
        (json['level_progression'] as Map<String, dynamic>?) ?? {};
    final rawSpells =
        (json['spell_progression'] as Map<String, dynamic>?) ?? {};
    final rawRangerSkills =
        (json['ranger_skills'] as Map<String, dynamic>?) ?? {};
    final rawSpellNotes = (json['spell_notes'] as List<dynamic>?) ?? [];

    return ClassRule(
      id: id,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
      group: json['group'] as String?,
      hitDie: json['hit_die'] as String?,
      minRequirements: rawReq.map((k, v) => MapEntry(k, v as int)),
      attacksPerRound: rawAttacks.map((k, v) => MapEntry(k, v as String)),
      specialistAttacksPerRound: rawSpecAttacks.map(
        (rangeKey, value) => MapEntry(
          rangeKey,
          (value as Map<String, dynamic>).map(
            (k, v) => MapEntry(k, v as String),
          ),
        ),
      ),
      levelProgression: rawProgression.map((k, v) {
        final level = int.parse(k);
        return MapEntry(
          level,
          LevelProgressionEntry.fromJson(level, v as Map<String, dynamic>),
        );
      }),
      spellProgression: rawSpells.map(
        (k, v) => MapEntry(
          int.parse(k),
          SpellProgressionEntry.fromJson(v as Map<String, dynamic>),
        ),
      ),
      rangerSkills: rawRangerSkills.map(
        (k, v) => MapEntry(
          int.parse(k),
          RangerSkillEntry.fromJson(v as Map<String, dynamic>),
        ),
      ),
      spellNotes: rawSpellNotes.map((e) => e as String).toList(growable: false),
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name_pt': namePt,
      'name_en': nameEn,
      if (group != null) 'group': group,
      if (hitDie != null) 'hit_die': hitDie,
      'min_requirements': minRequirements,
      if (attacksPerRound.isNotEmpty) 'attacks_per_round': attacksPerRound,
      if (specialistAttacksPerRound.isNotEmpty)
        'specialist_attacks_per_round': specialistAttacksPerRound,
      if (levelProgression.isNotEmpty)
        'level_progression': levelProgression.map(
          (k, v) => MapEntry('$k', v.toJson()),
        ),
      if (spellProgression.isNotEmpty)
        'spell_progression': spellProgression.map(
          (k, v) => MapEntry('$k', v.toJson()),
        ),
      if (rangerSkills.isNotEmpty)
        'ranger_skills': rangerSkills.map(
          (k, v) => MapEntry('$k', v.toJson()),
        ),
      if (spellNotes.isNotEmpty) 'spell_notes': spellNotes,
      if (notes != null) 'notes': notes,
    };
  }
}
