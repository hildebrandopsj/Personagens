/// Entries and lookup helpers for the six AD&D 2e ability score tables.
class StrengthEntry {
  final String score;
  final int hitProb;
  final int damageAdj;
  final double weightAllowance;
  final double maxPress;
  final String openDoors;
  final int bendBars;
  final String notes;

  const StrengthEntry({
    required this.score,
    required this.hitProb,
    required this.damageAdj,
    required this.weightAllowance,
    required this.maxPress,
    required this.openDoors,
    required this.bendBars,
    required this.notes,
  });

  factory StrengthEntry.fromJson(Map<String, dynamic> json) {
    return StrengthEntry(
      score: json['score'] as String,
      hitProb: json['hit_prob'] as int,
      damageAdj: json['damage_adj'] as int,
      weightAllowance: (json['weight_allowance'] as num).toDouble(),
      maxPress: (json['max_press'] as num).toDouble(),
      openDoors: json['open_doors'] as String,
      bendBars: json['bend_bars'] as int,
      notes: (json['notes'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'hit_prob': hitProb,
      'damage_adj': damageAdj,
      'weight_allowance': weightAllowance,
      'max_press': maxPress,
      'open_doors': openDoors,
      'bend_bars': bendBars,
      'notes': notes,
    };
  }
}

class DexterityEntry {
  final String score;
  final int reactionAdj;
  final int missileAttackAdj;
  final int defensiveAdj;

  const DexterityEntry({
    required this.score,
    required this.reactionAdj,
    required this.missileAttackAdj,
    required this.defensiveAdj,
  });

  factory DexterityEntry.fromJson(Map<String, dynamic> json) {
    return DexterityEntry(
      score: json['score'] as String,
      reactionAdj: json['reaction_adj'] as int,
      missileAttackAdj: json['missile_attack_adj'] as int,
      defensiveAdj: json['defensive_adj'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'reaction_adj': reactionAdj,
      'missile_attack_adj': missileAttackAdj,
      'defensive_adj': defensiveAdj,
    };
  }
}

class ConstitutionEntry {
  final String score;
  final int hpAdj;
  final int hpAdjWarrior;
  final int systemShock;
  final int resurrectionSurvival;
  final int poisonSaveAdj;
  final String regeneration;
  final int minHpRoll;

  const ConstitutionEntry({
    required this.score,
    required this.hpAdj,
    required this.hpAdjWarrior,
    required this.systemShock,
    required this.resurrectionSurvival,
    required this.poisonSaveAdj,
    required this.regeneration,
    required this.minHpRoll,
  });

  factory ConstitutionEntry.fromJson(Map<String, dynamic> json) {
    return ConstitutionEntry(
      score: json['score'] as String,
      hpAdj: json['hp_adj'] as int,
      hpAdjWarrior: json['hp_adj_warrior'] as int,
      systemShock: json['system_shock'] as int,
      resurrectionSurvival: json['resurrection_survival'] as int,
      poisonSaveAdj: json['poison_save_adj'] as int,
      regeneration: json['regeneration'] as String,
      minHpRoll: json['min_hp_roll'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'hp_adj': hpAdj,
      'hp_adj_warrior': hpAdjWarrior,
      'system_shock': systemShock,
      'resurrection_survival': resurrectionSurvival,
      'poison_save_adj': poisonSaveAdj,
      'regeneration': regeneration,
      'min_hp_roll': minHpRoll,
    };
  }
}

class IntelligenceEntry {
  final String score;
  final int numLanguages;
  final int maxSpellLevel;
  final int chanceToLearnSpell;
  final int maxSpellsPerLevel;
  final int illusionImmunity;

  const IntelligenceEntry({
    required this.score,
    required this.numLanguages,
    required this.maxSpellLevel,
    required this.chanceToLearnSpell,
    required this.maxSpellsPerLevel,
    required this.illusionImmunity,
  });

  factory IntelligenceEntry.fromJson(Map<String, dynamic> json) {
    return IntelligenceEntry(
      score: json['score'] as String,
      numLanguages: json['num_languages'] as int,
      maxSpellLevel: json['max_spell_level'] as int,
      chanceToLearnSpell: json['chance_to_learn_spell'] as int,
      maxSpellsPerLevel: json['max_spells_per_level'] as int,
      illusionImmunity: json['illusion_immunity'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'num_languages': numLanguages,
      'max_spell_level': maxSpellLevel,
      'chance_to_learn_spell': chanceToLearnSpell,
      'max_spells_per_level': maxSpellsPerLevel,
      'illusion_immunity': illusionImmunity,
    };
  }
}

class WisdomEntry {
  final String score;
  final int magicDefenseAdj;
  final List<int> bonusSpells;
  final int spellFailureChance;
  final List<String> spellImmunity;

  const WisdomEntry({
    required this.score,
    required this.magicDefenseAdj,
    required this.bonusSpells,
    required this.spellFailureChance,
    required this.spellImmunity,
  });

  factory WisdomEntry.fromJson(Map<String, dynamic> json) {
    return WisdomEntry(
      score: json['score'] as String,
      magicDefenseAdj: json['magic_defense_adj'] as int,
      bonusSpells: (json['bonus_spells'] as List<dynamic>)
          .map((e) => e as int)
          .toList(growable: false),
      spellFailureChance: json['spell_failure_chance'] as int,
      spellImmunity: (json['spell_immunity'] as List<dynamic>)
          .map((e) => e as String)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'magic_defense_adj': magicDefenseAdj,
      'bonus_spells': bonusSpells,
      'spell_failure_chance': spellFailureChance,
      'spell_immunity': spellImmunity,
    };
  }
}

class CharismaEntry {
  final String score;
  final int maxHenchmen;
  final int loyaltyBase;
  final int reactionAdj;

  const CharismaEntry({
    required this.score,
    required this.maxHenchmen,
    required this.loyaltyBase,
    required this.reactionAdj,
  });

  factory CharismaEntry.fromJson(Map<String, dynamic> json) {
    return CharismaEntry(
      score: json['score'] as String,
      maxHenchmen: json['max_henchmen'] as int,
      loyaltyBase: json['loyalty_base'] as int,
      reactionAdj: json['reaction_adj'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'max_henchmen': maxHenchmen,
      'loyalty_base': loyaltyBase,
      'reaction_adj': reactionAdj,
    };
  }
}

/// Aggregated container holding all six AD&D 2e ability score lookup tables.
class AbilityTables {
  final List<StrengthEntry> strength;
  final List<DexterityEntry> dexterity;
  final List<ConstitutionEntry> constitution;
  final List<IntelligenceEntry> intelligence;
  final List<WisdomEntry> wisdom;
  final List<CharismaEntry> charisma;

  const AbilityTables({
    required this.strength,
    required this.dexterity,
    required this.constitution,
    required this.intelligence,
    required this.wisdom,
    required this.charisma,
  });

  /// Returns the matching Strength entry for [score] (1..25).
  ///
  /// When [score] is `18` and [exceptional] is provided (`1`..`100`, or `0`
  /// representing `18/00`), resolves to the corresponding `18/xx` tier.
  StrengthEntry? lookupStrength(int score, {int? exceptional}) {
    final clamped = score.clamp(1, 25);
    if (clamped == 18 && exceptional != null) {
      final key = switch (exceptional) {
        0 || 100 => '18/00',
        >= 1 && <= 50 => '18/01-50',
        >= 51 && <= 75 => '18/51-75',
        >= 76 && <= 90 => '18/76-90',
        >= 91 && <= 99 => '18/91-99',
        _ => '18',
      };
      return _findByScore(strength, (e) => e.score, key);
    }
    return _findByScore(strength, (e) => e.score, '$clamped');
  }

  DexterityEntry? lookupDexterity(int score) =>
      _findByScore(dexterity, (e) => e.score, '${score.clamp(1, 25)}');

  ConstitutionEntry? lookupConstitution(int score) =>
      _findByScore(constitution, (e) => e.score, '${score.clamp(1, 25)}');

  IntelligenceEntry? lookupIntelligence(int score) =>
      _findByScore(intelligence, (e) => e.score, '${score.clamp(1, 25)}');

  WisdomEntry? lookupWisdom(int score) =>
      _findByScore(wisdom, (e) => e.score, '${score.clamp(1, 25)}');

  CharismaEntry? lookupCharisma(int score) =>
      _findByScore(charisma, (e) => e.score, '${score.clamp(1, 25)}');

  static T? _findByScore<T>(
    List<T> entries,
    String Function(T) scoreOf,
    String target,
  ) {
    for (final entry in entries) {
      if (scoreOf(entry) == target) return entry;
    }
    return null;
  }
}
