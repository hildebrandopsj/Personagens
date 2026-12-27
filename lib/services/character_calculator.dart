import 'dart:math' as math;

import '../models/character/character.dart';
import '../models/rules/rules.dart';
import 'combat_calculator.dart';
import 'progression_service.dart';

/// Encumbrance tier compared against Strength weight allowance and max press.
enum EncumbranceStatus { light, heavy, overloaded }

/// Effective movement rates calculated from racial base movement and load.
class MovementRates {
  final int base;
  final int outdoorM;
  final int indoorCombatM;

  const MovementRates({
    required this.base,
    required this.outdoorM,
    required this.indoorCombatM,
  });

  /// Scales base movement rate proportionally for encumbrance variations.
  factory MovementRates.scaled(MovementRule rule, double factor) {
    final scaledBase = (rule.base * factor).round().clamp(1, rule.base);
    final ratio = rule.base == 0 ? 0.0 : scaledBase / rule.base;
    return MovementRates(
      base: scaledBase,
      outdoorM: (rule.outdoorM * ratio).round(),
      indoorCombatM: (rule.indoorCombatM * ratio).round(),
    );
  }
}

/// AD&D 2e proficiency slot parameters per class group.
class _ClassProficiencySpec {
  final int startingWeapon;
  final int weaponEveryLevels;
  final int startingGeneral;
  final int generalEveryLevels;

  const _ClassProficiencySpec({
    required this.startingWeapon,
    required this.weaponEveryLevels,
    required this.startingGeneral,
    required this.generalEveryLevels,
  });
}

/// Snapshot of every derived stat computed from a [Character] and [RulesBundle].
class DerivedCharacterStats {
  final RaceRule? race;
  final ClassRule? characterClass;
  final List<ClassRule> classes;
  final List<String> resolvedClassIds;
  final AbilityScores effectiveAbilities;
  final StrengthEntry? strength;
  final DexterityEntry? dexterity;
  final ConstitutionEntry? constitution;
  final IntelligenceEntry? intelligence;
  final WisdomEntry? wisdom;
  final CharismaEntry? charisma;
  final int? baseThac0;
  final int? baseBab;
  final String? hitDice;
  final String? attacksPerRound;
  final SavingThrowRange? savingThrows;
  final SpellProgressionEntry? spellProgression;
  final RangerSkillEntry? rangerSkills;
  final int? nextLevelXp;
  final int effectiveArmorClass;
  final double carriedWeightKg;
  final EncumbranceStatus encumbrance;
  final MovementRule baseMovement;
  final MovementRates currentMovement;
  final bool isSpecialistWizard;
  final int maxWeaponProficiencies;
  final int maxGeneralProficiencies;
  final int usedWeaponProficiencies;
  final int usedGeneralProficiencies;
  final List<String> multiclassRestrictionsPt;
  final List<String> multiclassRestrictionsEn;

  const DerivedCharacterStats({
    this.race,
    this.characterClass,
    this.classes = const [],
    this.resolvedClassIds = const [],
    required this.effectiveAbilities,
    this.strength,
    this.dexterity,
    this.constitution,
    this.intelligence,
    this.wisdom,
    this.charisma,
    this.baseThac0,
    this.baseBab,
    this.hitDice,
    this.attacksPerRound,
    this.savingThrows,
    this.spellProgression,
    this.rangerSkills,
    this.nextLevelXp,
    required this.effectiveArmorClass,
    required this.carriedWeightKg,
    required this.encumbrance,
    required this.baseMovement,
    required this.currentMovement,
    this.isSpecialistWizard = false,
    this.maxWeaponProficiencies = 0,
    this.maxGeneralProficiencies = 0,
    this.usedWeaponProficiencies = 0,
    this.usedGeneralProficiencies = 0,
    this.multiclassRestrictionsPt = const [],
    this.multiclassRestrictionsEn = const [],
  });

  bool get isMulticlass => resolvedClassIds.length > 1;

  /// Convenience flag identifying warrior classes for Constitution HP bonus
  /// and exceptional Strength (`18/xx`) retention.
  bool get isWarrior =>
      characterClass?.group == 'Warrior' ||
      classes.any((c) => c.group == 'Warrior');

  /// Bonus non-weapon proficiency slots granted by Intelligence (Number of Languages).
  int get bonusLanguageSlots => intelligence?.numLanguages ?? 0;

  String classDisplayName(String languageCode) {
    final isEn = languageCode.toLowerCase().startsWith('en');
    if (resolvedClassIds.isEmpty) {
      return characterClass?.localizedName(languageCode) ?? '';
    }

    final labels = <String>[];
    for (var i = 0; i < resolvedClassIds.length; i++) {
      final id = resolvedClassIds[i];
      final rule = i < classes.length ? classes[i] : null;
      final label = (rule != null && rule.id == id)
          ? rule.localizedName(languageCode)
          : _fallbackClassName(id, isEn);
      if (!labels.contains(label)) {
        labels.add(label);
      }
    }
    return labels.join('/');
  }

  List<String> multiclassRestrictions(String languageCode) =>
      languageCode.toLowerCase().startsWith('en')
          ? multiclassRestrictionsEn
          : multiclassRestrictionsPt;

  /// Total allowed spell slots for 1-indexed [circle], enforcing class/level
  /// limits, Priest Wisdom bonus spells (and WIS 17/18 cap for circles 6–7),
  /// and +1 slot per unlocked circle for Specialist Wizards.
  int maxSpellSlotsForCircle(int circle, {required int wisdomScore}) {
    final prog = spellProgression;
    if (prog == null) return 0;

    final base = prog.slotsForCircle(circle);
    if (base <= 0) return 0;

    var total = base;

    final hasPriest = characterClass?.group == 'Priest' ||
        classes.any((c) => c.group == 'Priest');
    if (hasPriest) {
      if (circle == 6 && wisdomScore < 17) return 0;
      if (circle == 7 && wisdomScore < 18) return 0;
      final bonusCount =
          wisdom?.bonusSpells.where((c) => c == circle).length ?? 0;
      total += bonusCount;
    } else if (isSpecialistWizard) {
      total += 1;
    }

    return total;
  }

  int get constitutionHpBonus {
    final entry = constitution;
    if (entry == null) return 0;
    return isWarrior ? entry.hpAdjWarrior : entry.hpAdj;
  }

  /// Fraction (0..1) of XP progress toward the next level.
  double? xpProgress(int currentXp, int currentLevel) {
    final next = nextLevelXp;
    final currentThreshold =
        characterClass?.levelProgression[currentLevel]?.xp ?? 0;
    if (next == null || next <= currentThreshold) return null;
    return ((currentXp - currentThreshold) / (next - currentThreshold))
        .clamp(0.0, 1.0);
  }

  /// Multiclass initial HP: sum of rolled class dice divided by the number of
  /// classes (floor), plus Constitution bonus (minimum 1).
  static int initialMulticlassHp({
    required Iterable<int> rolledDice,
    required int constitutionBonus,
  }) {
    final diceList = rolledDice.toList(growable: false);
    final divisor = diceList.isEmpty ? 1 : diceList.length;
    final sum = diceList.fold<int>(0, (acc, die) => acc + die);
    final total = (sum ~/ divisor) + constitutionBonus;
    return total < 1 ? 1 : total;
  }

  /// Single-class level-up HP gain: full rolled die + full Constitution bonus
  /// (minimum 1).
  static int singleClassLevelUpHpGain({
    required int rolledDie,
    required int constitutionBonus,
  }) {
    final total = rolledDie + constitutionBonus;
    return total < 1 ? 1 : total;
  }

  static List<String> _splitClassIds(String rawClassId) {
    final withoutPrefix = rawClassId
        .trim()
        .replaceFirst(RegExp(r'^mc:', caseSensitive: false), '');
    if (withoutPrefix.isEmpty) return const [];
    final parts = withoutPrefix
        .split(RegExp(r'[/+,&]+'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return [withoutPrefix];
    return parts;
  }

  static String _normalizeClassKey(String id) =>
      id.trim().toLowerCase().replaceAll('-', '_');

  static ClassRule? _lookupClass(RulesBundle rules, String id) {
    final direct = rules.classes[id];
    if (direct != null) return direct;
    final normalized = _normalizeClassKey(id);
    final aliasKey = switch (normalized) {
      'guerreiro' || 'warrior' => 'Fighter',
      'mago' || 'wizard' => 'Mage',
      'clerigo' || 'clérigo' || 'priest' => 'Cleric',
      'ladrao' || 'ladrão' || 'rogue' => 'Thief',
      'patrulheiro' => 'Ranger',
      'paladino' => 'Paladin',
      'bardo' => 'Bard',
      'druida' => 'Druid',
      'illusionist' || 'ilusionista' => 'Specialist',
      _ => null,
    };
    if (aliasKey != null && rules.classes[aliasKey] != null) {
      return rules.classes[aliasKey];
    }
    for (final entry in rules.classes.entries) {
      if (_normalizeClassKey(entry.key) == normalized) {
        return entry.value;
      }
    }
    return null;
  }

  static String _fallbackClassName(String id, bool isEn) {
    return switch (_normalizeClassKey(id)) {
      'fighter' || 'warrior' || 'guerreiro' => isEn ? 'Fighter' : 'Guerreiro',
      'mage' || 'wizard' || 'mago' => isEn ? 'Mage' : 'Mago',
      'cleric' || 'priest' || 'clerigo' || 'clérigo' =>
        isEn ? 'Cleric' : 'Clérigo',
      'thief' || 'rogue' || 'ladrao' || 'ladrão' => isEn ? 'Thief' : 'Ladrão',
      'ranger' || 'patrulheiro' => isEn ? 'Ranger' : 'Patrulheiro',
      'paladin' || 'paladino' => isEn ? 'Paladin' : 'Paladino',
      'bard' || 'bardo' => isEn ? 'Bard' : 'Bardo',
      'druid' || 'druida' => isEn ? 'Druid' : 'Druida',
      _ => id,
    };
  }

  static _ClassProficiencySpec _proficiencySpecForClass(
    RulesBundle rules,
    ClassRule? cls,
    String rawClassId,
  ) {
    ProficiencyCatalog? catalog;
    try {
      catalog = rules.proficiencies;
    } on UnimplementedError {
      catalog = null;
    }

    if (catalog != null) {
      final groups = <String?>{
        if (cls != null) ...catalog.classGroups[cls.id] ?? const [],
        ...catalog.classGroups[rawClassId] ?? const [],
        cls?.group,
      };

      for (final group in groups) {
        if (group == null) continue;
        final rule = catalog.slotRuleForGroup(group);
        if (rule != null) {
          return _ClassProficiencySpec(
            startingWeapon: rule.weaponInitial,
            weaponEveryLevels: rule.weaponEveryLevels,
            startingGeneral: rule.nonWeaponInitial,
            generalEveryLevels: rule.nonWeaponEveryLevels,
          );
        }
      }
    }

    return _proficiencySpecForGroup(cls?.group);
  }

  static _ClassProficiencySpec _proficiencySpecForGroup(String? group) {
    return switch (group) {
      'Warrior' => const _ClassProficiencySpec(
          startingWeapon: 4,
          weaponEveryLevels: 3,
          startingGeneral: 3,
          generalEveryLevels: 3,
        ),
      'Priest' => const _ClassProficiencySpec(
          startingWeapon: 2,
          weaponEveryLevels: 4,
          startingGeneral: 4,
          generalEveryLevels: 3,
        ),
      'Rogue' => const _ClassProficiencySpec(
          startingWeapon: 2,
          weaponEveryLevels: 4,
          startingGeneral: 3,
          generalEveryLevels: 4,
        ),
      'Wizard' => const _ClassProficiencySpec(
          startingWeapon: 1,
          weaponEveryLevels: 6,
          startingGeneral: 4,
          generalEveryLevels: 3,
        ),
      'Psionicist' => const _ClassProficiencySpec(
          startingWeapon: 2,
          weaponEveryLevels: 5,
          startingGeneral: 3,
          generalEveryLevels: 3,
        ),
      _ => const _ClassProficiencySpec(
          startingWeapon: 2,
          weaponEveryLevels: 4,
          startingGeneral: 3,
          generalEveryLevels: 4,
        ),
    };
  }

  static SavingThrowRange? _bestSavingThrows(
    RulesBundle rules,
    List<String> classIds,
    List<ClassRule> classes,
    int level,
  ) {
    final ranges = <SavingThrowRange>[];
    for (var i = 0; i < classIds.length; i++) {
      final id = classIds[i];
      final rule = i < classes.length ? classes[i] : null;
      final groupId = rule?.group;
      final range = rules.savingThrowsForClass(id, level) ??
          (groupId != null ? rules.savingThrows.lookup(groupId, level) : null);
      if (range != null) {
        ranges.add(range);
      }
    }
    if (ranges.isEmpty) return null;
    if (ranges.length == 1) return ranges.first;

    final first = ranges.first;
    return SavingThrowRange(
      label: first.label,
      minLevel: first.minLevel,
      maxLevel: first.maxLevel,
      paralyzationPoisonDeath: ranges
          .map((r) => r.paralyzationPoisonDeath)
          .reduce(math.min),
      rodStaffWand: ranges.map((r) => r.rodStaffWand).reduce(math.min),
      petrificationPolymorph:
          ranges.map((r) => r.petrificationPolymorph).reduce(math.min),
      breathWeapon: ranges.map((r) => r.breathWeapon).reduce(math.min),
      spell: ranges.map((r) => r.spell).reduce(math.min),
    );
  }

  /// Computes a complete [DerivedCharacterStats] snapshot from live state.
  factory DerivedCharacterStats.compute({
    required Character character,
    required RulesBundle rules,
  }) {
    final race = rules.races[character.raceId];
    final rawIds = _splitClassIds(character.classId);
    final resolvedClasses = <ClassRule>[];
    final resolvedIds = <String>[];

    for (final rawId in rawIds) {
      final rule = _lookupClass(rules, rawId);
      if (rule != null) {
        resolvedClasses.add(rule);
        resolvedIds.add(rule.id);
      } else {
        resolvedIds.add(rawId);
      }
    }

    final cls = resolvedClasses.isNotEmpty
        ? resolvedClasses.first
        : rules.classes[character.classId];

    final hasWarriorClass = cls?.group == 'Warrior' ||
        resolvedClasses.any((c) => c.group == 'Warrior');

    int applyRaceMod(String attribute, int baseScore) {
      final mod = race?.modifierFor(attribute) ?? 0;
      return (baseScore + mod).clamp(1, 25);
    }

    final effStr = applyRaceMod('strength', character.abilities.strength);
    final effectiveExceptionalStr =
        (effStr == 18 && hasWarriorClass)
            ? character.abilities.exceptionalStrength
            : null;

    final effectiveAbilities = AbilityScores(
      strength: effStr,
      exceptionalStrength: effectiveExceptionalStr,
      dexterity: applyRaceMod('dexterity', character.abilities.dexterity),
      constitution: applyRaceMod(
        'constitution',
        character.abilities.constitution,
      ),
      intelligence: applyRaceMod(
        'intelligence',
        character.abilities.intelligence,
      ),
      wisdom: applyRaceMod('wisdom', character.abilities.wisdom),
      charisma: applyRaceMod('charisma', character.abilities.charisma),
    );

    final str = rules.abilities.lookupStrength(
          effectiveAbilities.strength,
          exceptional: effectiveAbilities.exceptionalStrength,
        ) ??
        rules.abilities.lookupStrength(effectiveAbilities.strength);
    final dex = rules.abilities.lookupDexterity(effectiveAbilities.dexterity);
    final con = rules.abilities.lookupConstitution(
      effectiveAbilities.constitution,
    );
    final intl = rules.abilities.lookupIntelligence(
      effectiveAbilities.intelligence,
    );
    final wis = rules.abilities.lookupWisdom(effectiveAbilities.wisdom);
    final cha = rules.abilities.lookupCharisma(effectiveAbilities.charisma);

    final classProgs = resolvedClasses
        .map((c) => c.levelProgression[character.level])
        .whereType<LevelProgressionEntry>()
        .toList();
    final prog = cls?.levelProgression[character.level];

    final bestThac0 = classProgs
            .map((p) => p.thac0)
            .whereType<int>()
            .fold<int?>(null, (acc, v) => acc == null ? v : math.min(acc, v)) ??
        prog?.thac0;

    final bestBab = classProgs
            .map((p) => p.bab)
            .whereType<int>()
            .fold<int?>(null, (acc, v) => acc == null ? v : math.max(acc, v)) ??
        prog?.bab;

    final bestSaves = _bestSavingThrows(
      rules,
      resolvedIds.isEmpty ? [character.classId] : resolvedIds,
      resolvedClasses,
      character.level,
    );

    final specSources = rawIds.isEmpty ? [character.classId] : rawIds;
    final effectiveSpecs = <_ClassProficiencySpec>[];
    for (var i = 0; i < specSources.length; i++) {
      final rawId = specSources[i];
      final rule = i < resolvedClasses.length ? resolvedClasses[i] : cls;
      effectiveSpecs.add(_proficiencySpecForClass(rules, rule, rawId));
    }
    if (effectiveSpecs.isEmpty) {
      effectiveSpecs.add(_proficiencySpecForClass(rules, cls, character.classId));
    }

    final baseWeapon =
        effectiveSpecs.map((s) => s.startingWeapon).reduce(math.max);
    final baseGeneral =
        effectiveSpecs.map((s) => s.startingGeneral).reduce(math.max);
    final fastestWeaponEvery = effectiveSpecs
        .map((s) => s.weaponEveryLevels)
        .where((r) => r > 0)
        .reduce(math.min);
    final fastestGeneralEvery = effectiveSpecs
        .map((s) => s.generalEveryLevels)
        .where((r) => r > 0)
        .reduce(math.min);

    final extraLevels = math.max(0, character.level - 1);
    final maxWeaponProf = baseWeapon + (extraLevels ~/ fastestWeaponEvery);
    final maxGeneralProf =
        baseGeneral + (extraLevels ~/ fastestGeneralEvery) + (intl?.numLanguages ?? 0);

    final isPureFighter = resolvedIds.length <= 1 &&
        (cls?.id == 'Fighter' || character.classId == 'Fighter');
    final usedWeaponProf = character.weaponProficiencies.fold<int>(
      0,
      (sum, name) =>
          sum +
          (isPureFighter && character.specializedWeapons.contains(name) ? 2 : 1),
    );
    final usedGeneralProf = character.proficiencies.fold<int>(
      0,
      (sum, p) => sum + (p.slots <= 0 ? 1 : p.slots),
    );

    final restrictionsPt = <String>[];
    final restrictionsEn = <String>[];
    if (resolvedIds.length > 1) {
      final groups = resolvedClasses.map((c) => c.group).toSet();
      if (groups.contains('Priest')) {
        restrictionsPt.add(
          'Sacerdote: obedeça às restrições de armas do seu mito.',
        );
        restrictionsEn.add(
          'Priest: obey weapon restrictions of your mythos.',
        );
      }
      if (groups.contains('Wizard')) {
        restrictionsPt.add(
          'Mago: armaduras restringem magias (exceto cota élfica para elfos).',
        );
        restrictionsEn.add(
          'Wizard: armor restricts casting (except elven chain for elves).',
        );
      }
      if (groups.contains('Rogue')) {
        restrictionsPt.add(
          'Ladrão: talentos bloqueados em armadura proibida; remova luvas/capacete para abrir fechaduras ou detectar ruídos.',
        );
        restrictionsEn.add(
          'Rogue: skills blocked in disallowed armor; remove gloves/helm for locks or noise.',
        );
      }
    }

    final carried = character.carriedWeightKg;

    final EncumbranceStatus encumbrance;
    if (str == null || carried <= str.weightAllowance) {
      encumbrance = EncumbranceStatus.light;
    } else if (carried <= str.maxPress) {
      encumbrance = EncumbranceStatus.heavy;
    } else {
      encumbrance = EncumbranceStatus.overloaded;
    }

    final effectiveAc = CombatCalculator.calculateArmorClass(
      baseArmorAc: character.baseArmorClass,
      dexterityDefensiveAdj: dex?.defensiveAdj ?? 0,
    );

    final baseMove = race?.movement ??
        const MovementRule(base: 12, outdoorM: 120, indoorCombatM: 36);
    final MovementRates currentMove;
    final exactMoveBase = rules.encumbranceMovement.lookupMovementBase(
      strengthKey: str?.score,
      baseMove: baseMove.base,
      carriedWeightKg: carried,
    );
    if (exactMoveBase != null) {
      final ratio = baseMove.base == 0 ? 0.0 : exactMoveBase / baseMove.base;
      currentMove = MovementRates(
        base: exactMoveBase,
        outdoorM: (baseMove.outdoorM * ratio).round(),
        indoorCombatM: (baseMove.indoorCombatM * ratio).round(),
      );
    } else if (str == null || carried <= str.weightAllowance) {
      currentMove = MovementRates(
        base: baseMove.base,
        outdoorM: baseMove.outdoorM,
        indoorCombatM: baseMove.indoorCombatM,
      );
    } else if (carried <= str.maxPress) {
      final midpoint = (str.weightAllowance + str.maxPress) / 2;
      final factor = carried <= midpoint ? (2 / 3) : (1 / 3);
      currentMove = MovementRates.scaled(baseMove, factor);
    } else {
      currentMove = const MovementRates(base: 1, outdoorM: 10, indoorCombatM: 3);
    }

    return DerivedCharacterStats(
      race: race,
      characterClass: cls,
      classes: resolvedClasses,
      resolvedClassIds: resolvedIds,
      effectiveAbilities: effectiveAbilities,
      strength: str,
      dexterity: dex,
      constitution: con,
      intelligence: intl,
      wisdom: wis,
      charisma: cha,
      baseThac0: bestThac0,
      baseBab: bestBab,
      hitDice: prog?.hitDice,
      attacksPerRound: cls?.attacksPerRoundForLevel(character.level),
      savingThrows: bestSaves,
      spellProgression: cls?.spellProgression[character.level],
      rangerSkills: cls?.rangerSkills[character.level],
      nextLevelXp: cls == null
          ? null
          : ProgressionService.nextLevelXp(cls, character.level),
      effectiveArmorClass: effectiveAc,
      carriedWeightKg: carried,
      encumbrance: encumbrance,
      baseMovement: baseMove,
      currentMovement: currentMove,
      isSpecialistWizard: character.classId == 'Specialist' ||
          resolvedIds.contains('Specialist'),
      maxWeaponProficiencies: maxWeaponProf,
      maxGeneralProficiencies: maxGeneralProf,
      usedWeaponProficiencies: usedWeaponProf,
      usedGeneralProficiencies: usedGeneralProf,
      multiclassRestrictionsPt: restrictionsPt,
      multiclassRestrictionsEn: restrictionsEn,
    );
  }
}