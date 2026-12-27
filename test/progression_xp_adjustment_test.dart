import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:adnd_manager/models/rules/rules.dart';
import 'package:adnd_manager/providers/character_providers.dart';
import 'package:adnd_manager/providers/characters_roster_provider.dart';
import 'package:adnd_manager/providers/rules_providers.dart';
import 'package:adnd_manager/services/character_storage.dart';
import 'package:adnd_manager/services/progression_service.dart';

class _FakeSavingThrowTable extends Fake implements SavingThrowTable {
  @override
  SavingThrowRange? lookup(String group, int level) => null;
}

class _FakeEncumbranceMovementTable extends Fake
    implements EncumbranceMovementTable {
  @override
  int? lookupMovementBase({
    String? strengthKey,
    required int baseMove,
    required double carriedWeightKg,
  }) =>
      null;
}

/// Minimal fake so tests can override [rulesBundleProvider] with only the
/// [classes] map without constructing all 15 rule tables.
class _FakeRulesBundle extends Fake implements RulesBundle {
  @override
  final Map<String, ClassRule> classes;

  _FakeRulesBundle({required this.classes});

  @override
  Map<String, RaceRule> get races => const {};

  @override
  AbilityTables get abilities => const AbilityTables(
        strength: [],
        dexterity: [],
        constitution: [],
        intelligence: [],
        wisdom: [],
        charisma: [],
      );

  @override
  ProficiencyCatalog get proficiencies => const ProficiencyCatalog();

  @override
  SavingThrowTable get savingThrows => _FakeSavingThrowTable();

  @override
  EncumbranceMovementTable get encumbranceMovement =>
      _FakeEncumbranceMovementTable();

  @override
  SavingThrowRange? savingThrowsForClass(String classId, int level) => null;
}

void main() {
  group('ProficiencyProgression', () {
    test('calculates weapon and general slots gained on level up', () {
      final warrior = ProficiencyProgression.forClassGroup('warrior')!;
      expect(warrior.weaponSlotsGained(oldLevel: 1, newLevel: 2), 0);
      expect(warrior.weaponSlotsGained(oldLevel: 2, newLevel: 3), 0);
      expect(warrior.weaponSlotsGained(oldLevel: 3, newLevel: 4), 1);
      expect(warrior.generalSlotsGained(oldLevel: 2, newLevel: 3), 0);
      expect(warrior.generalSlotsGained(oldLevel: 3, newLevel: 4), 1);
    });
  });

  group('CharacterNotifier.setExperience', () {
    test('clamps negative XP to zero without changing level when disabled', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(characterProvider.notifier);
      notifier.loadCharacter(
        container.read(characterProvider).copyWith(
              level: 3,
              experience: 4500,
            ),
      );

      notifier.setExperience(-500, recalculateLevel: false);

      final updated = container.read(characterProvider);
      expect(updated.experience, 0);
      expect(updated.level, 3);
    });

    test('recalculates level from class XP table when requested', () async {
      const mageClass = ClassRule(
        id: 'Mage',
        namePt: 'Mago',
        nameEn: 'Mage',
        group: 'wizard',
        hitDie: '1d4',
        minRequirements: {'intelligence': 9},
        levelProgression: {
          1: LevelProgressionEntry(level: 1, xp: 0, hitDice: '1', thac0: 20),
          2: LevelProgressionEntry(level: 2, xp: 2500, hitDice: '2', thac0: 20),
          3: LevelProgressionEntry(level: 3, xp: 5000, hitDice: '3', thac0: 19),
        },
      );

      final rules = _FakeRulesBundle(classes: {'Mage': mageClass});

      final container = ProviderContainer(
        overrides: [
          rulesBundleProvider.overrideWith((ref) async => rules),
        ],
      );
      addTearDown(container.dispose);

      await container.read(rulesBundleProvider.future);

      final notifier = container.read(characterProvider.notifier);
      notifier.loadCharacter(
        container.read(characterProvider).copyWith(
              classId: 'Mage',
              level: 3,
              experience: 6000,
            ),
      );

      notifier.setExperience(2600, recalculateLevel: true);

      final updated = container.read(characterProvider);
      expect(updated.experience, 2600);
      expect(updated.level, 2);
    });
  });

  group('XP adjustment persistence', () {
    test('persistActiveCharacter saves adjusted XP and level in roster', () async {
      final storage = InMemoryCharacterStorage();
      final container = ProviderContainer(
        overrides: [
          characterStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);

      await container.read(charactersRosterProvider.future);

      final starter = container.read(characterProvider);
      container.read(characterProvider.notifier).loadCharacter(
            starter.copyWith(level: 2, experience: 2500),
          );

      await container
          .read(charactersRosterProvider.notifier)
          .persistActiveCharacter();

      final roster = container.read(charactersRosterProvider).value!;
      final saved = roster.firstWhere((c) => c.id == starter.id);
      expect(saved.experience, 2500);
      expect(saved.level, 2);
    });
  });
}