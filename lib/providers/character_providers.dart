import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/character/character.dart';
import '../models/rules/multiclass_option.dart';
import '../models/rules/rules.dart';
import '../services/character_calculator.dart';
import '../services/dice_roller.dart';
import '../services/multiclass_xp_service.dart';
import '../services/progression_service.dart';
import 'rules_providers.dart';

/// Shared [DiceRoller] instance for the application.
final diceRollerProvider = Provider<DiceRoller>((ref) => DiceRoller());

/// Manages the active [Character] sheet state using Riverpod 3 [Notifier].
class CharacterNotifier extends Notifier<Character> {
  @override
  Character build() {
    // Starter sample character starts at 0 HP until the initial Hit Die is rolled.
    return const Character(
      id: 'sample-1',
      name: 'Lyra Valen',
      raceId: 'Elf',
      classId: 'Mage',
      alignment: 'Neutro e Bom',
      gender: 'female',
      age: 112,
      heightCm: 138,
      weightKg: 39,
      level: 1,
      experience: 0,
      maxHp: 0,
      currentHp: 0,
      baseArmorClass: 10,
      rationsDays: 5,
      waterDays: 3,
      abilities: AbilityScores(
        strength: 10,
        dexterity: 16,
        constitution: 12,
        intelligence: 17,
        wisdom: 13,
        charisma: 14,
      ),
      inventory: [
        InventoryItem(name: 'Adaga', weightKg: 0.5, equipped: true),
        InventoryItem(name: 'Grimório', weightKg: 1.5, equipped: true),
        InventoryItem(
          name: 'Bolsa de Componentes',
          weightKg: 0.5,
          equipped: true,
        ),
        InventoryItem(name: 'Rações de Viagem', quantity: 5, weightKg: 0.5),
      ],
      spells: [
        CharacterSpell(
          name: 'Mísseis Mágicos',
          circle: 1,
          memorized: true,
          description: 'Dispara projéteis de energia arcana que nunca erram.',
        ),
        CharacterSpell(
          name: 'Ler Magia',
          circle: 1,
          memorized: false,
          description: 'Permite decifrar inscrições mágicas e pergaminhos.',
        ),
      ],
      proficiencies: [
        ProficiencyEntry(
          name: 'Conhecimento Arcano',
          ability: 'intelligence',
          description: 'Identifica tradições, escolas e efeitos mágicos.',
        ),
        ProficiencyEntry(
          name: 'Ler/Escrever',
          ability: 'intelligence',
          modifier: 1,
          description: 'Capacidade de ler e redigir textos no idioma nativo.',
        ),
      ],
      weaponProficiencies: ['Adaga', 'Cajado'],
      weaponAmmo: {'Adaga': 1},
    );
  }

  int _parseHitDieSides(String? hitDie) {
    if (hitDie == null) return 6;
    return int.tryParse(hitDie.replaceAll(RegExp(r'[^0-9]'), '')) ?? 6;
  }

  String _formatDieLabel(String? hitDie, int sides) {
    final trimmed = hitDie?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return trimmed.toLowerCase().startsWith('d') ? trimmed : 'd$trimmed';
    }
    return 'd$sides';
  }

  int _resolveClassComponentLevel(RulesBundle? rules, String targetClassId) {
    final fallback = state.level < 1 ? 1 : state.level;
    if (rules == null) return fallback;

    final componentIds = MulticlassOption.parseClassIds(state.classId);
    if (componentIds.length <= 1) return fallback;

    final progress = MulticlassXpService.computeProgress(
      characterClassId: state.classId,
      totalXp: state.experience,
      fallbackLevel: fallback,
      classes: rules.classes,
      lang: 'pt',
    );

    final normalizedTarget = targetClassId.toLowerCase();
    for (final entry in progress) {
      if (entry.classId.toLowerCase() == normalizedTarget) {
        return entry.level < 1 ? 1 : entry.level;
      }
    }
    return fallback;
  }

  /// Resolve o nível efectivo usado na tabela de Poder da Fé para [classId]
  /// (por exemplo, `'Cleric'` ou `'Paladin'`).
  int? resolveTurnUndeadEffectiveLevel(String classId) {
    final rules = ref.read(rulesBundleProvider).value;
    if (rules == null) return null;

    final componentLevel = _resolveClassComponentLevel(rules, classId);
    return rules.turnUndead.effectiveLevelFor(classId, componentLevel);
  }

  ({int gain, String detail}) _rollLevelUpHpGainWithDetail({
    required RulesBundle rules,
    required Character referenceCharacter,
    required ClassRule? targetClass,
    required bool splitForMulticlass,
  }) {
    final stats = DerivedCharacterStats.compute(
      character: referenceCharacter,
      rules: rules,
    );
    final rawHitDie = targetClass?.hitDie ?? stats.characterClass?.hitDie;
    final sides = _parseHitDieSides(rawHitDie);
    final dieLabel = _formatDieLabel(rawHitDie, sides);
    final raw = ref.read(diceRollerProvider).rollDie(sides);
    final minRoll = stats.constitution?.minHpRoll ?? 1;
    final effective = raw < minRoll ? minRoll : raw;
    final conBonus = stats.constitutionHpBonus;
    final conSign = conBonus >= 0 ? '+' : '';

    if (splitForMulticlass) {
      final count = MulticlassOption.parseClassIds(referenceCharacter.classId)
          .length
          .clamp(2, 10);
      final partDie = effective ~/ count;
      final partCon = conBonus ~/ count;
      final rawSum = partDie + partCon;
      final gain = rawSum < 1 ? 1 : rawSum;
      final detail =
          '$dieLabel ($effective÷$count = $partDie) $conSign(CON $conBonus÷$count = $partCon) = $gain';
      return (gain: gain, detail: detail);
    }

    final rawSum = effective + conBonus;
    final gain = rawSum < 1 ? 1 : rawSum;
    final detail = '$dieLabel ($effective $conSign$conBonus) = $gain';
    return (gain: gain, detail: detail);
  }

  int _fallbackLevelHpRemoval({
    required RulesBundle rules,
    required Character referenceCharacter,
    required bool splitForMulticlass,
  }) {
    final stats = DerivedCharacterStats.compute(
      character: referenceCharacter,
      rules: rules,
    );
    final sides = _parseHitDieSides(stats.characterClass?.hitDie);
    final avgDie = ((sides + 1) / 2).floor();
    final conBonus = stats.constitutionHpBonus;

    if (splitForMulticlass) {
      final count = MulticlassOption.parseClassIds(referenceCharacter.classId)
          .length
          .clamp(2, 10);
      final partDie = avgDie ~/ count;
      final partCon = conBonus ~/ count;
      final perLevel = partDie + partCon;
      return perLevel < 1 ? 1 : perLevel;
    }

    final perLevel = avgDie + conBonus;
    return perLevel < 1 ? 1 : perLevel;
  }

  int _resolveTargetLevelForXp(RulesBundle rules, Character draft, int xp) {
    final directClass = rules.classes[draft.classId];
    if (directClass != null) {
      return directClass.levelForXp(xp) ?? draft.level;
    }

    final componentIds = MulticlassOption.parseClassIds(draft.classId);
    final componentRules = componentIds
        .map((id) => rules.classes[id])
        .whereType<ClassRule>()
        .toList(growable: false);
    if (componentRules.isEmpty) return draft.level;

    final shareXp = xp ~/ componentRules.length;
    final levels = componentRules
        .map((c) => c.levelForXp(shareXp) ?? draft.level)
        .toList(growable: false);
    return levels.reduce((a, b) => a < b ? a : b);
  }

  int _applyMulticlassLevelUpHp({
    required RulesBundle rules,
    required Character baseCharacter,
    required int oldXp,
    required int newXp,
    required int oldLevel,
    required int recordLevel,
    required Map<int, int> hpRolls,
    required Map<int, String> hpDetails,
  }) {
    final deltas = MulticlassXpService.evaluateClassLevelUps(
      characterClassId: baseCharacter.classId,
      oldTotalXp: oldXp,
      newTotalXp: newXp,
      currentCharacterLevel: oldLevel,
      classes: rules.classes,
      allowLevelDrop: false,
    );

    var totalGain = 0;
    final details = <String>[];

    for (final entry in deltas) {
      if (entry.delta <= 0) continue;
      final classRule = rules.classes[entry.classId];
      for (var i = 0; i < entry.delta; i++) {
        final rolled = _rollLevelUpHpGainWithDetail(
          rules: rules,
          referenceCharacter: baseCharacter.copyWith(level: recordLevel),
          targetClass: classRule,
          splitForMulticlass: true,
        );
        totalGain += rolled.gain;
        details.add(
          '${classRule?.localizedName('pt') ?? entry.classId}: ${rolled.detail}',
        );
      }
    }

    if (details.isNotEmpty) {
      hpRolls[recordLevel] = (hpRolls[recordLevel] ?? 0) + totalGain;
      final existingDetail = hpDetails[recordLevel];
      hpDetails[recordLevel] = existingDetail == null || existingDetail.isEmpty
          ? details.join(' | ')
          : '$existingDetail | ${details.join(' | ')}';
    }

    return totalGain;
  }

  LevelUpReport addExperience(int xpDelta) {
    final rules = ref.read(rulesBundleProvider).value;
    if (rules == null) {
      final newXp = (state.experience + xpDelta).clamp(0, 999999999);
      final report = LevelUpReport(
        oldXp: state.experience,
        newXp: newXp,
        oldLevel: state.level,
        newLevel: state.level,
      );
      state = state.copyWith(experience: newXp);
      return report;
    }

    final oldXp = state.experience;
    final oldLevel = state.level;
    final report = ProgressionService.evaluateXpGain(
      rules: rules,
      classId: state.classId,
      currentLevel: oldLevel,
      currentXp: oldXp,
      xpDelta: xpDelta,
    );

    final targetLevel = _resolveTargetLevelForXp(
      rules,
      state,
      report.newXp,
    ).clamp(1, 999);

    var nextMaxHp = state.maxHp;
    var nextCurrentHp = state.currentHp;
    final hpRolls = Map<int, int>.from(state.hpRollsByLevel);
    final hpDetails = Map<int, String>.from(state.hpRollDetailsByLevel);

    final componentIds = MulticlassOption.parseClassIds(state.classId);
    final isMulticlass = componentIds.length > 1;

    if (isMulticlass) {
      final classDeltas = MulticlassXpService.evaluateClassLevelUps(
        characterClassId: state.classId,
        oldTotalXp: oldXp,
        newTotalXp: report.newXp,
        currentCharacterLevel: oldLevel,
        classes: rules.classes,
        allowLevelDrop: false,
      );
      final hasAnyClassLevelUp = classDeltas.any((entry) => entry.delta > 0);
      if (hasAnyClassLevelUp) {
        final recordLevel = targetLevel > oldLevel ? targetLevel : oldLevel;
        final totalGained = _applyMulticlassLevelUpHp(
          rules: rules,
          baseCharacter: state,
          oldXp: oldXp,
          newXp: report.newXp,
          oldLevel: oldLevel,
          recordLevel: recordLevel,
          hpRolls: hpRolls,
          hpDetails: hpDetails,
        );
        nextMaxHp += totalGained;
        nextCurrentHp += totalGained;
      }
    } else if (targetLevel > oldLevel) {
      var totalGained = 0;
      final classRule = rules.classes[state.classId];
      for (var lvl = oldLevel + 1; lvl <= targetLevel; lvl++) {
        final rolled = _rollLevelUpHpGainWithDetail(
          rules: rules,
          referenceCharacter: state.copyWith(level: lvl),
          targetClass: classRule,
          splitForMulticlass: false,
        );
        hpRolls[lvl] = rolled.gain;
        hpDetails[lvl] = rolled.detail;
        totalGained += rolled.gain;
      }
      nextMaxHp += totalGained;
      nextCurrentHp += totalGained;
    } else if (targetLevel < oldLevel) {
      var totalRemoved = 0;
      for (var lvl = oldLevel; lvl > targetLevel; lvl--) {
        hpDetails.remove(lvl);
        totalRemoved += hpRolls.remove(lvl) ??
            _fallbackLevelHpRemoval(
              rules: rules,
              referenceCharacter: state.copyWith(level: targetLevel),
              splitForMulticlass: false,
            );
      }
      nextMaxHp = (nextMaxHp - totalRemoved).clamp(1, 999999);
      nextCurrentHp = nextCurrentHp.clamp(0, nextMaxHp);
    }

    state = state.copyWith(
      experience: report.newXp,
      level: targetLevel,
      maxHp: nextMaxHp,
      currentHp: nextCurrentHp,
      hpRollsByLevel: hpRolls,
      hpRollDetailsByLevel: hpDetails,
    );

    return LevelUpReport(
      oldXp: report.oldXp,
      newXp: report.newXp,
      oldLevel: oldLevel,
      newLevel: targetLevel,
      nextLevelXp: report.nextLevelXp,
      oldHitDice: report.oldHitDice,
      newHitDice: report.newHitDice,
      oldThac0: report.oldThac0,
      newThac0: report.newThac0,
      oldBab: report.oldBab,
      newBab: report.newBab,
      oldAttacksPerRound: report.oldAttacksPerRound,
      newAttacksPerRound: report.newAttacksPerRound,
      oldSavingThrows: report.oldSavingThrows,
      newSavingThrows: report.newSavingThrows,
      oldSpellProgression: report.oldSpellProgression,
      newSpellProgression: report.newSpellProgression,
      newRangerSkills: report.newRangerSkills,
      weaponProficienciesGained: report.weaponProficienciesGained,
      generalProficienciesGained: report.generalProficienciesGained,
      reminders: report.reminders,
    );
  }

  void setExperience(int newXp, {bool recalculateLevel = false}) {
    final clampedXp = newXp.clamp(0, 999999999);
    if (!recalculateLevel) {
      state = state.copyWith(experience: clampedXp);
      return;
    }

    final rules = ref.read(rulesBundleProvider).value;
    if (rules == null) {
      state = state.copyWith(experience: clampedXp);
      return;
    }

    final oldXp = state.experience;
    final oldLevel = state.level;
    final targetLevel = _resolveTargetLevelForXp(rules, state, clampedXp)
        .clamp(1, 999);

    var nextMaxHp = state.maxHp;
    var nextCurrentHp = state.currentHp;
    final hpRolls = Map<int, int>.from(state.hpRollsByLevel);
    final hpDetails = Map<int, String>.from(state.hpRollDetailsByLevel);

    final componentIds = MulticlassOption.parseClassIds(state.classId);
    final isMulticlass = componentIds.length > 1;

    if (isMulticlass) {
      final classDeltas = MulticlassXpService.evaluateClassLevelUps(
        characterClassId: state.classId,
        oldTotalXp: oldXp,
        newTotalXp: clampedXp,
        currentCharacterLevel: oldLevel,
        classes: rules.classes,
        allowLevelDrop: false,
      );
      final hasAnyClassLevelUp = classDeltas.any((entry) => entry.delta > 0);
      if (hasAnyClassLevelUp) {
        final recordLevel = targetLevel > oldLevel ? targetLevel : oldLevel;
        final totalGained = _applyMulticlassLevelUpHp(
          rules: rules,
          baseCharacter: state,
          oldXp: oldXp,
          newXp: clampedXp,
          oldLevel: oldLevel,
          recordLevel: recordLevel,
          hpRolls: hpRolls,
          hpDetails: hpDetails,
        );
        nextMaxHp += totalGained;
        nextCurrentHp += totalGained;
      }
    } else if (targetLevel < oldLevel) {
      var totalRemoved = 0;
      for (var lvl = oldLevel; lvl > targetLevel; lvl--) {
        hpDetails.remove(lvl);
        totalRemoved += hpRolls.remove(lvl) ??
            _fallbackLevelHpRemoval(
              rules: rules,
              referenceCharacter: state.copyWith(level: targetLevel),
              splitForMulticlass: false,
            );
      }
      nextMaxHp = (nextMaxHp - totalRemoved).clamp(1, 999999);
      nextCurrentHp = nextCurrentHp.clamp(0, nextMaxHp);
    } else if (targetLevel > oldLevel) {
      var totalGained = 0;
      final classRule = rules.classes[state.classId];
      for (var lvl = oldLevel + 1; lvl <= targetLevel; lvl++) {
        final rolled = _rollLevelUpHpGainWithDetail(
          rules: rules,
          referenceCharacter: state.copyWith(level: lvl),
          targetClass: classRule,
          splitForMulticlass: false,
        );
        hpRolls[lvl] = rolled.gain;
        hpDetails[lvl] = rolled.detail;
        totalGained += rolled.gain;
      }
      nextMaxHp += totalGained;
      nextCurrentHp += totalGained;
    }

    state = state.copyWith(
      experience: clampedXp,
      level: targetLevel,
      maxHp: nextMaxHp,
      currentHp: nextCurrentHp,
      hpRollsByLevel: hpRolls,
      hpRollDetailsByLevel: hpDetails,
    );
  }

  /// Race is locked once the character advances past level 1.
  void updateRace(String raceId) {
    if (state.level > 1) return;
    state = state.copyWith(raceId: raceId);
  }

  /// Class is locked once the character advances past level 1.
  void updateClass(String classId) {
    if (state.level > 1) return;

    final rules = ref.read(rulesBundleProvider).value;
    final updatedDraft = state.copyWith(classId: classId);
    final resolvedLevel = rules == null
        ? state.level
        : _resolveTargetLevelForXp(rules, updatedDraft, state.experience);
    final nextLevel = resolvedLevel < 1 ? 1 : resolvedLevel;

    state = updatedDraft.copyWith(level: nextLevel);

    if (rules == null || nextLevel != 1) return;
    final isMulticlass = MulticlassOption.parseClassIds(classId).length > 1;
    if (isMulticlass && state.hpRollsByLevel[1] == null) {
      rollInitialHitDie();
    }
  }

  int? recalculateMulticlassHp({bool forceReroll = false}) {
    final rules = ref.read(rulesBundleProvider).value;
    if (rules == null) return null;

    final componentIds = MulticlassOption.parseClassIds(state.classId);
    if (componentIds.length <= 1) return null;

    final hpRolls = Map<int, int>.from(state.hpRollsByLevel);
    final hpDetails = Map<int, String>.from(state.hpRollDetailsByLevel);
    var totalHp = 0;

    for (var lvl = 1; lvl <= state.level; lvl++) {
      if (!forceReroll && hpRolls[lvl] != null && hpRolls[lvl] != 1) {
        totalHp += hpRolls[lvl]!;
        continue;
      }

      if (lvl == 1) {
        final stats = DerivedCharacterStats.compute(
          character: state,
          rules: rules,
        );
        final rolled = _rollInitialMulticlassHp(
          rules: rules,
          componentIds: componentIds,
          minRoll: stats.constitution?.minHpRoll ?? 1,
          conBonus: stats.constitutionHpBonus,
        );
        if (rolled != null) {
          hpRolls[1] = rolled.gained;
          hpDetails[1] = rolled.formulaText;
          totalHp += rolled.gained;
          continue;
        }
      }

      var levelGain = 0;
      final details = <String>[];
      for (final classId in componentIds) {
        final classRule = rules.classes[classId];
        final rolled = _rollLevelUpHpGainWithDetail(
          rules: rules,
          referenceCharacter: state.copyWith(level: lvl),
          targetClass: classRule,
          splitForMulticlass: true,
        );
        levelGain += rolled.gain;
        details.add(
          '${classRule?.localizedName('pt') ?? classId}: ${rolled.detail}',
        );
      }
      if (levelGain < 1) levelGain = 1;
      hpRolls[lvl] = levelGain;
      hpDetails[lvl] = details.join(' | ');
      totalHp += levelGain;
    }

    state = state.copyWith(
      maxHp: totalHp,
      currentHp: state.currentHp.clamp(0, totalHp),
      hpRollsByLevel: hpRolls,
      hpRollDetailsByLevel: hpDetails,
    );
    return totalHp;
  }

  ({
    int rawRoll,
    int effectiveRoll,
    int gained,
    String formulaText,
  })? _rollInitialMulticlassHp({
    required RulesBundle rules,
    required List<String> componentIds,
    required int minRoll,
    required int conBonus,
  }) {
    final roller = ref.read(diceRollerProvider);
    final diceParts = <String>[];
    var diceSum = 0;
    var firstRaw = 0;
    var firstEffective = 0;

    for (var i = 0; i < componentIds.length; i++) {
      final classId = componentIds[i];
      final classRule = rules.classes[classId];
      final hitDie = classRule?.hitDie;
      if (hitDie == null || hitDie.trim().isEmpty) continue;

      final sides = _parseHitDieSides(hitDie);
      final dieLabel = _formatDieLabel(hitDie, sides);
      final raw = roller.rollDie(sides);
      final effective = raw < minRoll ? minRoll : raw;

      if (i == 0) {
        firstRaw = raw;
        firstEffective = effective;
      }

      diceSum += effective;
      diceParts.add(
        effective != raw
            ? '$dieLabel($raw→$effective)'
            : '$dieLabel($effective)',
      );
    }

    if (diceParts.isEmpty) return null;

    final avgDice = diceSum ~/ componentIds.length;
    final rawTotal = avgDice + conBonus;
    final gained = rawTotal < 1 ? 1 : rawTotal;
    final conSign = conBonus >= 0 ? '+' : '';
    final formulaText =
        '(${diceParts.join(' + ')})÷${componentIds.length} = $avgDice $conSign$conBonus = $gained';

    return (
      rawRoll: firstRaw,
      effectiveRoll: firstEffective,
      gained: gained,
      formulaText: formulaText,
    );
  }

  void updateHp(int currentHp, {int? maxHp}) {
    final effectiveMax = maxHp ?? state.maxHp;
    state = state.copyWith(
      maxHp: effectiveMax < 1 ? 1 : effectiveMax,
      currentHp: currentHp.clamp(0, effectiveMax < 1 ? 1 : effectiveMax),
    );
  }

  void updateBaseArmorClass(int baseAc) {
    state = state.copyWith(baseArmorClass: baseAc.clamp(-10, 10));
  }

  void addItem(InventoryItem item) {
    state = state.copyWith(inventory: [...state.inventory, item]);
  }

  void removeItemAt(int index) {
    final updated = [...state.inventory]..removeAt(index);
    state = state.copyWith(inventory: updated);
  }

  void toggleItemEquipped(int index) {
    final updated = [...state.inventory];
    final current = updated[index];
    updated[index] = current.copyWith(equipped: !current.equipped);
    state = state.copyWith(inventory: updated);
  }

  void setRations(int days) {
    state = state.copyWith(rationsDays: days < 0 ? 0 : days);
  }

  void adjustRations(int delta) {
    setRations(state.rationsDays + delta);
  }

  void setWater(int days) {
    state = state.copyWith(waterDays: days < 0 ? 0 : days);
  }

  void adjustWater(int delta) {
    setWater(state.waterDays + delta);
  }

  void consumeDailySupplies() {
    state = state.copyWith(
      rationsDays: state.rationsDays > 0 ? state.rationsDays - 1 : 0,
      waterDays: state.waterDays > 0 ? state.waterDays - 1 : 0,
    );
  }

  bool toggleSpellMemorized(int index) {
    final updated = [...state.spells];
    final current = updated[index];

    if (!current.memorized) {
      final rules = ref.read(rulesBundleProvider).value;
      if (rules != null) {
        final stats = DerivedCharacterStats.compute(
          character: state,
          rules: rules,
        );
        final maxSlots = stats.maxSpellSlotsForCircle(
          current.circle,
          wisdomScore: stats.effectiveAbilities.wisdom,
        );
        final usedSlots = state.spells
            .where((s) => s.memorized && s.circle == current.circle)
            .length;
        if (usedSlots >= maxSlots) {
          return false;
        }
      }
    }

    updated[index] = current.copyWith(
      memorized: !current.memorized,
      cast: current.memorized ? false : current.cast,
    );
    state = state.copyWith(spells: updated);
    return true;
  }

  void toggleSpellCast(int index) {
    final updated = [...state.spells];
    final current = updated[index];
    if (!current.memorized) return;
    updated[index] = current.copyWith(cast: !current.cast);
    state = state.copyWith(spells: updated);
  }

  void addSpell(CharacterSpell spell) {
    state = state.copyWith(spells: [...state.spells, spell]);
  }

  void restSpells() {
    final updated = state.spells
        .map((s) => s.copyWith(memorized: false, cast: false))
        .toList(growable: false);
    state = state.copyWith(spells: updated);
  }

  void updateName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(name: trimmed);
  }

  void updateAbilities(AbilityScores abilities) {
    state = state.copyWith(abilities: abilities);
  }

  void addProficiency(ProficiencyEntry proficiency) {
    state = state.copyWith(
      proficiencies: [...state.proficiencies, proficiency],
    );
  }

  void updateProficiencyAt(int index, ProficiencyEntry updated) {
    final list = [...state.proficiencies];
    list[index] = updated;
    state = state.copyWith(proficiencies: list);
  }

  void removeProficiencyAt(int index) {
    final list = [...state.proficiencies]..removeAt(index);
    state = state.copyWith(proficiencies: list);
  }

  void addWeaponProficiency(String weaponName) {
    final trimmed = weaponName.trim();
    if (trimmed.isEmpty) return;
    state = state.copyWith(
      weaponProficiencies: [...state.weaponProficiencies, trimmed],
    );
  }

  void removeWeaponProficiencyAt(int index) {
    final removed = state.weaponProficiencies[index];
    final list = [...state.weaponProficiencies]..removeAt(index);
    final specs =
        state.specializedWeapons.where((w) => w != removed).toList();
    final updatedAmmo = Map<String, int>.from(state.weaponAmmo)
      ..remove(removed);
    state = state.copyWith(
      weaponProficiencies: list,
      specializedWeapons: specs,
      weaponAmmo: updatedAmmo,
    );
  }

  void toggleWeaponSpecialization(String weaponName) {
    // Only pure Fighters may specialize in weapons.
    if (state.classId != 'Fighter') return;
    final specs = [...state.specializedWeapons];
    if (specs.contains(weaponName)) {
      specs.remove(weaponName);
    } else if (specs.isEmpty) {
      specs.add(weaponName);
    } else {
      return;
    }
    state = state.copyWith(specializedWeapons: specs);
  }

  void setWeaponAmmo(String weaponName, int amount) {
    final updated = Map<String, int>.from(state.weaponAmmo);
    updated[weaponName] = amount < 0 ? 0 : amount;
    state = state.copyWith(weaponAmmo: updated);
  }

  void adjustWeaponAmmo(String weaponName, int delta) {
    final current = state.weaponAmmo[weaponName] ?? 0;
    setWeaponAmmo(weaponName, current + delta);
  }

  bool consumeWeaponAmmo(String weaponName) {
    final current = state.weaponAmmo[weaponName] ?? 0;
    if (current <= 0) return false;
    setWeaponAmmo(weaponName, current - 1);
    return true;
  }

  void updateThiefSkillPoints(String skillId, int points) {
    final rules = ref.read(rulesBundleProvider).value;
    final componentIds = MulticlassOption.parseClassIds(state.classId);
    final isBard = state.classId == 'Bard' || componentIds.contains('Bard');
    final isThief = state.classId == 'Thief' || componentIds.contains('Thief');
    final rogueClassId = isThief ? 'Thief' : (isBard ? 'Bard' : 'Thief');
    final rogueLevel = _resolveClassComponentLevel(rules, rogueClassId);

    final rule = rules?.thiefSkills.pointsRules[rogueClassId];
    final initialPts = rule?.initialPoints ?? (isBard && !isThief ? 20 : 60);
    final perLevel = rule?.perLevel ?? (isBard && !isThief ? 15 : 30);
    final maxTotalPoints = initialPts + ((rogueLevel - 1) * perLevel);
    final maxPerSkill = (initialPts ~/ 2) + ((rogueLevel - 1) * (perLevel ~/ 2));

    final usedByOthers = state.thiefSkillPoints.entries
        .where((e) => e.key != skillId)
        .fold<int>(0, (sum, e) => sum + e.value);
    final availableForSkill =
        (maxTotalPoints - usedByOthers).clamp(0, maxTotalPoints);
    final effectiveMax =
        maxPerSkill < availableForSkill ? maxPerSkill : availableForSkill;

    final updated = Map<String, int>.from(state.thiefSkillPoints);
    updated[skillId] = points.clamp(0, effectiveMax);
    state = state.copyWith(thiefSkillPoints: updated);
  }

  void updateThiefArmorId(String armorId) {
    state = state.copyWith(thiefArmorId: armorId);
  }

  void updateSpecialistSchool(String? schoolId) {
    state = state.copyWith(
      specialistSchoolId: schoolId,
      clearSpecialistSchool: schoolId == null,
    );
  }

  void updateGold(int gold) {
    state = state.copyWith(goldPieces: gold < 0 ? 0 : gold);
  }

  void updateCoin(String coinKey, int amount) {
    final clamped = amount < 0 ? 0 : amount;
    state = switch (coinKey) {
      'po' => state.copyWith(goldPieces: clamped),
      'pp' => state.copyWith(silverPieces: clamped),
      'pc' => state.copyWith(copperPieces: clamped),
      'pe' => state.copyWith(electrumPieces: clamped),
      'pl' => state.copyWith(platinumPieces: clamped),
      _ => state,
    };
  }

  void adjustCoin(String coinKey, int delta) {
    final current = switch (coinKey) {
      'po' => state.goldPieces,
      'pp' => state.silverPieces,
      'pc' => state.copperPieces,
      'pe' => state.electrumPieces,
      'pl' => state.platinumPieces,
      _ => 0,
    };
    updateCoin(coinKey, current + delta);
  }

  int? rollStartingGold() {
    final rules = ref.read(rulesBundleProvider).value;
    if (rules == null) return null;
    final stats = DerivedCharacterStats.compute(character: state, rules: rules);
    final groups = <String?>{
      if (stats.characterClass?.group != null) stats.characterClass!.group,
      for (final c in stats.classes)
        if (c.group != null) c.group,
    };
    final rulesForGroups = groups
        .map((g) => rules.startingWealth.forGroup(g))
        .whereType<StartingWealthRule>()
        .toList();
    final wealthRule = rulesForGroups.isEmpty
        ? rules.startingWealth.forGroup(stats.characterClass?.group)
        : rulesForGroups.reduce(
            (a, b) => b.averageGold > a.averageGold ? b : a,
          );
    if (wealthRule == null) return null;
    final rolled = wealthRule.rollGold(ref.read(diceRollerProvider));
    state = state.copyWith(goldPieces: rolled);
    return rolled;
  }

  void updateGender(String gender) {
    state = state.copyWith(gender: gender);
  }

  void updatePhysicalDetails({
    int? age,
    int? heightCm,
    double? weightKg,
    String? eyeColor,
    String? hairColor,
    String? generalAppearance,
  }) {
    state = state.copyWith(
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      eyeColor: eyeColor,
      hairColor: hairColor,
      generalAppearance: generalAppearance,
    );
  }

  ({int age, int maxAge, int heightCm, double weightKg})?
      rollPhysicalCharacteristics() {
    final rules = ref.read(rulesBundleProvider).value;
    final race = rules?.races[state.raceId];
    if (race == null) return null;

    final roller = ref.read(diceRollerProvider);
    final isFemale = state.gender == 'female';
    final ageRoll = roller.rollWithBase(race.age.base, race.age.variation);
    final maxAgeRoll = roller.rollWithBase(
      race.age.maxBase,
      race.age.maxVariation,
    );
    final heightBase =
        isFemale ? race.height.baseFemale : race.height.baseMale;
    final weightBase =
        isFemale ? race.weight.baseFemale : race.weight.baseMale;
    final heightRoll = roller.rollWithBase(heightBase, race.height.modifier);
    final weightRoll = roller.rollWithBase(weightBase, race.weight.modifier);

    state = state.copyWith(
      age: ageRoll.total,
      heightCm: heightRoll.total,
      weightKg: weightRoll.total.toDouble(),
    );

    return (
      age: ageRoll.total,
      maxAge: maxAgeRoll.total,
      heightCm: heightRoll.total,
      weightKg: weightRoll.total.toDouble(),
    );
  }

  void updateBackstory(String text) {
    state = state.copyWith(backstory: text);
  }

  void updateEventLog(String text) {
    state = state.copyWith(eventLog: text);
  }

  void loadCharacter(Character character) {
    state = character;
  }

  /// Rolls or freely rerolls the initial Level 1 Hit Die, replacing the Level 1
  /// HP contribution and recording the die/formula in [hpRollDetailsByLevel].
  ({int rawRoll, int effectiveRoll, int conBonus, int gained})?
      rollInitialHitDie({String? classId}) {
    if (state.level != 1) return null;

    final rules = ref.read(rulesBundleProvider).value;
    if (rules == null) return null;

    final stats = DerivedCharacterStats.compute(character: state, rules: rules);
    final componentIds = MulticlassOption.parseClassIds(state.classId);
    final isMulticlass = stats.isMulticlass || componentIds.length > 1;

    if (isMulticlass && classId == null) {
      final mcProgress = MulticlassXpService.computeProgress(
        characterClassId: state.classId,
        totalXp: state.experience,
        fallbackLevel: state.level,
        classes: rules.classes,
        lang: 'pt',
      );
      final hasLevelOne = mcProgress.any((entry) => entry.level <= 1);
      final hasAboveLevelOne = mcProgress.any((entry) => entry.level > 1);
      if (hasLevelOne && hasAboveLevelOne) return null;
    }

    final hpRolls = Map<int, int>.from(state.hpRollsByLevel);
    final hpDetails = Map<int, String>.from(state.hpRollDetailsByLevel);
    final previousRoll = hpRolls[1];

    final minRoll = stats.constitution?.minHpRoll ?? 1;
    final conBonus = stats.constitutionHpBonus;

    final int raw;
    final int effective;
    final int gained;
    final String formulaText;

    if (isMulticlass && classId == null) {
      final rolledMc = _rollInitialMulticlassHp(
        rules: rules,
        componentIds: componentIds,
        minRoll: minRoll,
        conBonus: conBonus,
      );
      if (rolledMc == null) return null;
      raw = rolledMc.rawRoll;
      effective = rolledMc.effectiveRoll;
      gained = rolledMc.gained;
      formulaText = rolledMc.formulaText;
    } else {
      ClassRule? targetClass;
      if (classId != null) {
        targetClass = rules.classes[classId] ??
            stats.classes.cast<ClassRule?>().firstWhere(
                  (c) => c?.id.toLowerCase() == classId.toLowerCase(),
                  orElse: () => null,
                );
      }
      targetClass ??= stats.characterClass ??
          (componentIds.isNotEmpty ? rules.classes[componentIds.first] : null);

      final hitDie = targetClass?.hitDie;
      if (hitDie == null || hitDie.trim().isEmpty) return null;

      final sides = _parseHitDieSides(hitDie);
      final dieLabel = _formatDieLabel(hitDie, sides);
      raw = ref.read(diceRollerProvider).rollDie(sides);
      effective = raw < minRoll ? minRoll : raw;
      final conSign = conBonus >= 0 ? '+' : '';

      final rawSum = effective + conBonus;
      gained = rawSum < 1 ? 1 : rawSum;
      formulaText = '$dieLabel ($effective $conSign$conBonus) = $gained';
    }

    final otherLevelsHp = hpRolls.entries
        .where((entry) => entry.key != 1)
        .fold<int>(0, (sum, entry) => sum + entry.value);

    final nextMaxHp = (otherLevelsHp + gained).clamp(1, 999999);
    final wasUnrolledOrFull = state.maxHp == 0 ||
        previousRoll == null ||
        state.currentHp >= state.maxHp;
    final nextCurrentHp = wasUnrolledOrFull
        ? nextMaxHp
        : (state.currentHp + (nextMaxHp - state.maxHp)).clamp(0, nextMaxHp);

    hpRolls[1] = gained;
    hpDetails[1] = formulaText;

    state = state.copyWith(
      maxHp: nextMaxHp,
      currentHp: nextCurrentHp,
      hpRollsByLevel: hpRolls,
      hpRollDetailsByLevel: hpDetails,
    );

    return (
      rawRoll: raw,
      effectiveRoll: effective,
      conBonus: conBonus,
      gained: gained,
    );
  }
}

final characterProvider = NotifierProvider<CharacterNotifier, Character>(
  CharacterNotifier.new,
);

final derivedStatsProvider = Provider<DerivedCharacterStats?>((ref) {
  final rulesAsync = ref.watch(rulesBundleProvider);
  final character = ref.watch(characterProvider);
  final rules = rulesAsync.value;
  if (rules == null) return null;
  return DerivedCharacterStats.compute(character: character, rules: rules);
});