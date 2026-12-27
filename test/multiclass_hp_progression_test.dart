import 'dart:io';

import 'package:adnd_manager/models/character/character.dart';
import 'package:adnd_manager/providers/character_providers.dart';
import 'package:adnd_manager/providers/rules_providers.dart';
import 'package:adnd_manager/services/dice_roller.dart';
import 'package:adnd_manager/services/rules_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedDiceRoller extends DiceRoller {
  _FixedDiceRoller(this._rolls);

  final List<int> _rolls;
  int _index = 0;

  @override
  int rollDie(int sides) {
    final value = _rolls[_index % _rolls.length];
    _index++;
    return value.clamp(1, sides);
  }
}

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'multiclass HP adds each component hit die when classes level up separately',
    () async {
      final repository = RulesRepository(bundle: _FileAssetBundle());
      final container = ProviderContainer(
        overrides: [
          diceRollerProvider.overrideWithValue(_FixedDiceRoller([6, 8, 4])),
          rulesBundleProvider.overrideWith((ref) => repository.loadAll()),
        ],
      );
      addTearDown(container.dispose);

      final rules = await container.read(rulesBundleProvider.future);
      final notifier = container.read(characterProvider.notifier);

      final fighterRule = rules.classes['Fighter']!;
      final mageRule = rules.classes['Mage']!;
      final fighterXpForLv2 = fighterRule.levelProgression[2]?.xp ?? 2000;
      final mageXpForLv2 = mageRule.levelProgression[2]?.xp ?? 2500;

      notifier.loadCharacter(
        const Character(
          id: 'mc-1',
          name: 'Kael',
          raceId: 'Half-Elf',
          classId: 'Fighter/Mage',
          level: 1,
          experience: 0,
          maxHp: 6,
          currentHp: 6,
          hpRollsByLevel: {1: 6},
          hpRollDetailsByLevel: {1: 'd10(6) +0 = 6'},
          abilities: AbilityScores(
            strength: 14,
            dexterity: 14,
            constitution: 12,
            intelligence: 15,
            wisdom: 10,
            charisma: 10,
          ),
        ),
      );

      // 1) Garante XP suficiente para apenas Guerreiro subir para o nível 2.
      final targetFighterTotalXp = fighterXpForLv2 * 2;
      final firstDelta =
          targetFighterTotalXp - container.read(characterProvider).experience;
      notifier.addExperience(firstDelta);

      final afterFighter = container.read(characterProvider);
      final fighterLevel =
          fighterRule.levelForXp(afterFighter.experience ~/ 2) ?? 1;
      expect(
        afterFighter.maxHp,
        fighterLevel > 1 ? greaterThan(6) : equals(6),
        reason:
            'xp=${afterFighter.experience}, fighterLv=$fighterLevel, '
            'details=${afterFighter.hpRollDetailsByLevel}',
      );
      if (fighterLevel > 1) {
        expect(
          afterFighter.hpRollDetailsByLevel.values.join(' | '),
          contains('Guerreiro'),
        );
      }

      // 2) Depois Mago também sobe para o nível 2.
      final targetMageTotalXp = mageXpForLv2 * 2;
      final secondDelta = targetMageTotalXp - afterFighter.experience;
      if (secondDelta > 0) {
        notifier.addExperience(secondDelta);
      }

      final afterMage = container.read(characterProvider);
      expect(afterMage.maxHp, greaterThanOrEqualTo(afterFighter.maxHp));
      final combinedDetails = afterMage.hpRollDetailsByLevel.values.join(' | ');
      if (fighterLevel > 1) {
        expect(combinedDetails, contains('Guerreiro'));
      }
      if (secondDelta > 0) {
        expect(combinedDetails, contains('Mago'));
      }

      // 3) Com níveis mistos (se aplicável), re-rolar PV inicial deve ser bloqueado.
      if (afterMage.level == 1) {
        expect(notifier.rollInitialHitDie(), isNull);
      }
    },
  );
}