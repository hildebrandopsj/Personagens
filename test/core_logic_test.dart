import 'dart:io';
import 'dart:math';

import 'package:adnd_manager/models/character/character.dart';
import 'package:adnd_manager/models/rules/rules.dart';
import 'package:adnd_manager/services/ability_generator.dart';
import 'package:adnd_manager/services/character_calculator.dart';
import 'package:adnd_manager/services/combat_calculator.dart';
import 'package:adnd_manager/services/dice_roller.dart';
import 'package:adnd_manager/services/progression_service.dart';
import 'package:adnd_manager/services/rules_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  late RulesBundle rules;

  setUpAll(() async {
    rules = await RulesRepository(bundle: _FileAssetBundle()).loadAll();
  });

  group('DiceRoller', () {
    test('parses NdS+M, NdS-M, and dS formulas deterministically', () {
      final roller = DiceRoller(random: Random(42));
      final r1 = roller.roll('2d10+4');
      expect(r1.count, 2);
      expect(r1.sides, 10);
      expect(r1.modifier, 4);
      expect(r1.rolls, hasLength(2));
      expect(r1.total, r1.diceSum + 4);

      final r2 = roller.roll('d6-1');
      expect(r2.count, 1);
      expect(r2.sides, 6);
      expect(r2.modifier, -1);

      expect(() => roller.roll('abc'), throwsFormatException);
    });

    test('performs roll-under ability check', () {
      final roller = DiceRoller(random: Random(1));
      final result = roller.checkAgainst(15, modifier: 1);
      expect(result.effectiveTarget, 16);
      expect(result.success, result.roll <= 16);
    });
  });

  group('CombatCalculator', () {
    test('builds attack matrix from AC 10 down to -10', () {
      final matrix = CombatCalculator.buildAttackMatrix(
        thac0: 20,
        abilityHitAdj: 2,
        weaponMagicBonus: 1,
      );

      expect(matrix, hasLength(21));
      expect(matrix.first.armorClass, 10);
      expect(matrix.first.targetRoll, 7);
      expect(matrix.last.armorClass, -10);
      expect(matrix.last.targetRoll, 27);
      expect(matrix.last.isAutoMissOnly, isTrue);
    });

    test('calculates AD&D 2e Armor Class correctly', () {
      expect(
        CombatCalculator.calculateArmorClass(
          baseArmorAc: 5,
          shieldBonus: 1,
          armorMagicBonus: 1,
          dexterityDefensiveAdj: -2,
        ),
        1,
      );
    });
  });

  group('ProgressionService', () {
    test('detects Mage level-up and generates reminders', () {
      final report = ProgressionService.evaluateXpGain(
        rules: rules,
        classId: 'Mage',
        currentLevel: 1,
        currentXp: 0,
        xpDelta: 10500,
      );

      expect(report.didLevelUp, isTrue);
      expect(report.newLevel, 4);
      expect(report.oldThac0, 20);
      expect(report.newThac0, 19);
      expect(report.newSpellProgression?.slotsForCircle(2), 2);
      expect(report.reminders, isNotEmpty);
    });

    test('notifies Fighter follower table unlock at level 9', () {
      final report = ProgressionService.evaluateXpGain(
        rules: rules,
        classId: 'Fighter',
        currentLevel: 8,
        currentXp: 125000,
        xpDelta: 130000,
      );

      expect(report.newLevel, 9);
      expect(
        report.reminders.any((r) => r.contains('seguidores')),
        isTrue,
      );
    });
  });

  group('DerivedCharacterStats', () {
    test('computes derived stats, encumbrance, and effective AC', () {
      const char = Character(
        id: 't1',
        name: 'Test',
        raceId: 'Elf',
        classId: 'Mage',
        level: 1,
        experience: 0,
        baseArmorClass: 10,
        abilities: AbilityScores(
          strength: 10,
          dexterity: 16,
          constitution: 12,
          intelligence: 17,
          wisdom: 13,
          charisma: 14,
        ),
        inventory: [
          InventoryItem(name: 'Mochila', weightKg: 20),
        ],
      );

      final stats = DerivedCharacterStats.compute(
        character: char,
        rules: rules,
      );

      // Elf gets +1 Dex (16 -> 17), granting -3 AC defensive adjustment.
      expect(stats.effectiveAbilities.dexterity, 17);
      expect(stats.effectiveArmorClass, 7);
      expect(stats.baseThac0, 20);
      expect(stats.encumbrance, EncumbranceStatus.heavy);
      expect(stats.xpProgress(1250, 1), 0.5);
      expect(stats.bonusLanguageSlots, 6);
      expect(stats.maxSpellSlotsForCircle(1, wisdomScore: 13), 1);
      expect(stats.maxSpellSlotsForCircle(2, wisdomScore: 13), 0);
    });

    test('includes Wisdom bonus spells for Priests and respects WIS 17/18 cap', () {
      const cleric = Character(
        id: 'c1',
        name: 'Acolyte',
        raceId: 'Human',
        classId: 'Cleric',
        level: 1,
        abilities: AbilityScores(
          strength: 12,
          dexterity: 10,
          constitution: 12,
          intelligence: 10,
          wisdom: 15,
          charisma: 12,
        ),
      );
      final clericStats = DerivedCharacterStats.compute(
        character: cleric,
        rules: rules,
      );
      // Level 1 Cleric has 1 base 1st-circle slot, WIS 15 adds +1 2nd-circle only when unlocked.
      expect(clericStats.maxSpellSlotsForCircle(1, wisdomScore: 15), 1);
      expect(clericStats.maxSpellSlotsForCircle(2, wisdomScore: 15), 0);

      final clericLv3 = DerivedCharacterStats.compute(
        character: cleric.copyWith(level: 3),
        rules: rules,
      );
      expect(clericLv3.maxSpellSlotsForCircle(2, wisdomScore: 15), 2);
    });
  });

  group('AbilityGenerator', () {
    test('generates valid scores for all 5 AD&D 2e methods', () {
      final generator = AbilityGenerator(roller: DiceRoller(random: Random(7)));

      for (final method in AbilityRollMethod.values) {
        final result = generator.generate(method);
        expect(result.rolls, hasLength(6));
        for (final roll in result.rolls) {
          expect(roll.value, inInclusiveRange(3, 18));
          expect(roll.detail, isNotEmpty);
        }
        if (method == AbilityRollMethod.method4BestSixOfTwelve) {
          expect(result.discardedTotals, hasLength(6));
        }
      }

      expect(generator.rollExceptionalStrength(), inInclusiveRange(1, 100));
    });
  });
}