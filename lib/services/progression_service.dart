import '../models/rules/multiclass_option.dart';
import '../models/rules/rules.dart';

/// Progression rule for weapon and general (non-weapon) proficiency slots
/// by AD&D 2e class group.
class ProficiencyProgression {
  final String groupId;
  final int initialWeaponSlots;
  final int weaponSlotEveryLevels;
  final int nonProficiencyPenalty;
  final int initialGeneralSlots;
  final int generalSlotEveryLevels;

  const ProficiencyProgression({
    required this.groupId,
    required this.initialWeaponSlots,
    required this.weaponSlotEveryLevels,
    required this.nonProficiencyPenalty,
    required this.initialGeneralSlots,
    required this.generalSlotEveryLevels,
  });

  int totalWeaponSlots(int level) {
    final extra = level > 1 ? level - 1 : 0;
    return initialWeaponSlots + (extra ~/ weaponSlotEveryLevels);
  }

  int totalGeneralSlots(int level) {
    final extra = level > 1 ? level - 1 : 0;
    return initialGeneralSlots + (extra ~/ generalSlotEveryLevels);
  }

  int weaponSlotsGained({required int oldLevel, required int newLevel}) {
    if (newLevel <= oldLevel) return 0;
    return totalWeaponSlots(newLevel) - totalWeaponSlots(oldLevel);
  }

  int generalSlotsGained({required int oldLevel, required int newLevel}) {
    if (newLevel <= oldLevel) return 0;
    return totalGeneralSlots(newLevel) - totalGeneralSlots(oldLevel);
  }

  static const Map<String, ProficiencyProgression> byGroup = {
    'warrior': ProficiencyProgression(
      groupId: 'warrior',
      initialWeaponSlots: 4,
      weaponSlotEveryLevels: 3,
      nonProficiencyPenalty: -2,
      initialGeneralSlots: 3,
      generalSlotEveryLevels: 3,
    ),
    'wizard': ProficiencyProgression(
      groupId: 'wizard',
      initialWeaponSlots: 1,
      weaponSlotEveryLevels: 6,
      nonProficiencyPenalty: -5,
      initialGeneralSlots: 4,
      generalSlotEveryLevels: 3,
    ),
    'priest': ProficiencyProgression(
      groupId: 'priest',
      initialWeaponSlots: 2,
      weaponSlotEveryLevels: 4,
      nonProficiencyPenalty: -3,
      initialGeneralSlots: 4,
      generalSlotEveryLevels: 3,
    ),
    'rogue': ProficiencyProgression(
      groupId: 'rogue',
      initialWeaponSlots: 2,
      weaponSlotEveryLevels: 4,
      nonProficiencyPenalty: -3,
      initialGeneralSlots: 3,
      generalSlotEveryLevels: 4,
    ),
    'psionic': ProficiencyProgression(
      groupId: 'psionic',
      initialWeaponSlots: 2,
      weaponSlotEveryLevels: 5,
      nonProficiencyPenalty: -4,
      initialGeneralSlots: 3,
      generalSlotEveryLevels: 3,
    ),
  };

  static ProficiencyProgression? forClassGroup(String? group) {
    if (group == null) return null;
    final normalized = group.trim().toLowerCase();
    if (byGroup.containsKey(normalized)) {
      return byGroup[normalized];
    }
    return switch (normalized) {
      'homem de armas' || 'fighter' || 'warrior' => byGroup['warrior'],
      'arcano' || 'mage' || 'wizard' => byGroup['wizard'],
      'sacerdote' || 'cleric' || 'priest' => byGroup['priest'],
      'ladino' || 'thief' || 'rogue' => byGroup['rogue'],
      'psiônico' || 'psionicist' || 'psionic' => byGroup['psionic'],
      _ => null,
    };
  }
}

/// Describes the mechanical changes and reminders triggered by gaining XP.
class LevelUpReport {
  final int oldXp;
  final int newXp;
  final int oldLevel;
  final int newLevel;
  final int? nextLevelXp;
  final String? oldHitDice;
  final String? newHitDice;
  final int? oldThac0;
  final int? newThac0;
  final int? oldBab;
  final int? newBab;
  final String? oldAttacksPerRound;
  final String? newAttacksPerRound;
  final SavingThrowRange? oldSavingThrows;
  final SavingThrowRange? newSavingThrows;
  final SpellProgressionEntry? oldSpellProgression;
  final SpellProgressionEntry? newSpellProgression;
  final RangerSkillEntry? newRangerSkills;
  final int weaponProficienciesGained;
  final int generalProficienciesGained;
  final List<String> reminders;

  const LevelUpReport({
    required this.oldXp,
    required this.newXp,
    required this.oldLevel,
    required this.newLevel,
    this.nextLevelXp,
    this.oldHitDice,
    this.newHitDice,
    this.oldThac0,
    this.newThac0,
    this.oldBab,
    this.newBab,
    this.oldAttacksPerRound,
    this.newAttacksPerRound,
    this.oldSavingThrows,
    this.newSavingThrows,
    this.oldSpellProgression,
    this.newSpellProgression,
    this.newRangerSkills,
    this.weaponProficienciesGained = 0,
    this.generalProficienciesGained = 0,
    this.reminders = const [],
  });

  bool get didLevelUp => newLevel > oldLevel;
  int get levelsGained => (newLevel - oldLevel).clamp(0, 100);
  int? get xpRemainingToNext =>
      nextLevelXp == null ? null : (nextLevelXp! - newXp).clamp(0, nextLevelXp!);
}

/// Computes XP thresholds, automatic level-ups, and change reminders.
abstract final class ProgressionService {
  /// Returns the XP threshold required to reach `currentLevel + 1`, or `null`
  /// if no higher level is registered for [classRule].
  static int? nextLevelXp(ClassRule classRule, int currentLevel) {
    final nextEntry = classRule.levelProgression[currentLevel + 1];
    return nextEntry?.xp;
  }

  /// Evaluates adding [xpDelta] to [currentXp] for [classId] at [currentLevel].
  static LevelUpReport evaluateXpGain({
    required RulesBundle rules,
    required String classId,
    required int currentLevel,
    required int currentXp,
    required int xpDelta,
  }) {
    final newXp = (currentXp + xpDelta).clamp(0, 999999999);
    final classRule = rules.classes[classId];

    if (classRule == null) {
      final componentIds = MulticlassOption.parseClassIds(classId);
      final componentRules = componentIds
          .map((id) => rules.classes[id])
          .whereType<ClassRule>()
          .toList(growable: false);

      if (componentRules.isEmpty) {
        return LevelUpReport(
          oldXp: currentXp,
          newXp: newXp,
          oldLevel: currentLevel,
          newLevel: currentLevel,
        );
      }

      final shareXp = newXp ~/ componentRules.length;
      final levels = componentRules
          .map((c) => c.levelForXp(shareXp) ?? currentLevel)
          .toList(growable: false);
      final minLevel = levels.reduce((a, b) => a < b ? a : b);
      final resolvedLevel = minLevel > currentLevel ? minLevel : currentLevel;

      final primary = componentRules.first;
      final reminders = <String>[];
      if (resolvedLevel > currentLevel) {
        reminders.add(
          'Multiclasse: PV atualizados automaticamente pela subida de nível.',
        );
      }

      return LevelUpReport(
        oldXp: currentXp,
        newXp: newXp,
        oldLevel: currentLevel,
        newLevel: resolvedLevel,
        nextLevelXp: nextLevelXp(primary, resolvedLevel),
        reminders: List.unmodifiable(reminders),
      );
    }

    final resolvedLevel = classRule.levelForXp(newXp) ?? currentLevel;
    final newLevel = resolvedLevel > currentLevel ? resolvedLevel : currentLevel;

    final oldProg = classRule.levelProgression[currentLevel];
    final newProg = classRule.levelProgression[newLevel];
    final oldApr = classRule.attacksPerRoundForLevel(currentLevel);
    final newApr = classRule.attacksPerRoundForLevel(newLevel);
    final oldSaves = rules.savingThrowsForClass(classId, currentLevel);
    final newSaves = rules.savingThrowsForClass(classId, newLevel);
    final oldSpells = classRule.spellProgression[currentLevel];
    final newSpells = classRule.spellProgression[newLevel];
    final newRangerSkills = classRule.rangerSkills[newLevel];

    final profProgression = ProficiencyProgression.forClassGroup(classRule.group);
    final weaponSlotsGained = profProgression == null
        ? 0
        : profProgression.weaponSlotsGained(
            oldLevel: currentLevel,
            newLevel: newLevel,
          );
    final generalSlotsGained = profProgression == null
        ? 0
        : profProgression.generalSlotsGained(
            oldLevel: currentLevel,
            newLevel: newLevel,
          );

    final reminders = <String>[];
    if (newLevel > currentLevel) {
      final levelsGained = newLevel - currentLevel;
      if (classRule.hitDie != null) {
        reminders.add(
          'Pontos de Vida rolados automaticamente (+$levelsGained ${classRule.hitDie}).',
        );
      } else {
        reminders.add(
          'Atualizar Pontos de Vida (+$levelsGained nível(is)).',
        );
      }

      if (weaponSlotsGained > 0) {
        reminders.add(
          'Recebeu +$weaponSlotsGained ponto(s) de perícia com armas.',
        );
      }

      if (generalSlotsGained > 0) {
        reminders.add(
          'Recebeu +$generalSlotsGained ponto(s) de perícia comum.',
        );
      }

      if (newProg?.hitDice != null && oldProg?.hitDice != newProg?.hitDice) {
        reminders.add(
          'Dados de Vida: ${oldProg?.hitDice ?? '-'} → ${newProg!.hitDice}.',
        );
      }

      if (newProg?.thac0 != null && oldProg?.thac0 != newProg?.thac0) {
        reminders.add(
          'TAC0 atualizado: ${oldProg?.thac0 ?? '-'} → ${newProg!.thac0}.',
        );
      }

      if (newApr != null && oldApr != newApr) {
        reminders.add(
          'Ataques por rodada: ${oldApr ?? '-'} → $newApr.',
        );
      }

      if (oldSaves?.label != newSaves?.label && newSaves != null) {
        reminders.add(
          'Salvaguardas melhoraram (faixa ${newSaves.label}).',
        );
      }

      if (newSpells != null &&
          !_sameSpellSlots(oldSpells?.spellsPerLevel, newSpells.spellsPerLevel)) {
        reminders.add(
          'Novos espaços de magia disponíveis (NC ${newSpells.casterLevel}).',
        );
      }

      if (classId == 'Ranger' && newRangerSkills != null) {
        reminders.add(
          'Talentos de Ranger: Esconder-se ${newRangerSkills.hideInShadows}%, Mover-se ${newRangerSkills.moveSilently}%.',
        );
      }

      if (currentLevel < 9 && newLevel >= 9) {
        if (classId == 'Fighter' || classId == 'Ranger') {
          reminders.add(
            'Nível 9 alcançado! Tabela de seguidores desbloqueada.',
          );
        }
        if (classId == 'Paladin') {
          reminders.add(
            'Nível 9 alcançado! Magias divinas desbloqueadas.',
          );
        }
      }

      if (classId == 'Ranger' && currentLevel < 8 && newLevel >= 8) {
        reminders.add(
          'Nível 8 alcançado! Magias druídicas desbloqueadas.',
        );
      }
    }

    return LevelUpReport(
      oldXp: currentXp,
      newXp: newXp,
      oldLevel: currentLevel,
      newLevel: newLevel,
      nextLevelXp: nextLevelXp(classRule, newLevel),
      oldHitDice: oldProg?.hitDice,
      newHitDice: newProg?.hitDice,
      oldThac0: oldProg?.thac0,
      newThac0: newProg?.thac0,
      oldBab: oldProg?.bab,
      newBab: newProg?.bab,
      oldAttacksPerRound: oldApr,
      newAttacksPerRound: newApr,
      oldSavingThrows: oldSaves,
      newSavingThrows: newSaves,
      oldSpellProgression: oldSpells,
      newSpellProgression: newSpells,
      newRangerSkills: newRangerSkills,
      weaponProficienciesGained: weaponSlotsGained,
      generalProficienciesGained: generalSlotsGained,
      reminders: List.unmodifiable(reminders),
    );
  }

  static bool _sameSpellSlots(List<int>? a, List<int>? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}