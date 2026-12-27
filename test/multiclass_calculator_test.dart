import 'dart:convert';
import 'dart:io';

import 'package:adnd_manager/models/character/character.dart';
import 'package:adnd_manager/models/rules/rules.dart';
import 'package:adnd_manager/services/character_calculator.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

Future<String> _readAssetString(String relativePath) async {
  final assetKey = 'assets/data/$relativePath';

  // Tenta primeiro via rootBundle (funciona independentemente do cwd do runner).
  try {
    return await rootBundle.loadString(assetKey);
  } catch (_) {
    // Fallback para leitura direta em disco a partir da raiz do projeto.
  }

  var dir = Directory.current;
  for (var i = 0; i < 8; i++) {
    final candidate = File(
      '${dir.path}${Platform.pathSeparator}assets${Platform.pathSeparator}data${Platform.pathSeparator}$relativePath',
    );
    if (await candidate.exists()) {
      return candidate.readAsString();
    }
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }

  fail('Asset JSON não encontrado: $assetKey (cwd=${Directory.current.path})');
}

Future<dynamic> _readJson(String relativePath) async {
  final content = await _readAssetString(relativePath);
  return jsonDecode(content);
}

Future<List<dynamic>> _readJsonList(String relativePath) async {
  final decoded = await _readJson(relativePath);
  if (decoded is! List<dynamic>) {
    fail('Esperada lista JSON em assets/data/$relativePath');
  }
  return decoded;
}

Future<AbilityTables> _loadAbilityTables() async {
  final strengthRaw = await _readJsonList('strength.json');
  final dexterityRaw = await _readJsonList('dexterity.json');
  final constitutionRaw = await _readJsonList('constitution.json');
  final intelligenceRaw = await _readJsonList('intelligence.json');
  final wisdomRaw = await _readJsonList('wisdom.json');
  final charismaRaw = await _readJsonList('charisma.json');

  return AbilityTables(
    strength: strengthRaw
        .map((e) => StrengthEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    dexterity: dexterityRaw
        .map((e) => DexterityEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    constitution: constitutionRaw
        .map((e) => ConstitutionEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    intelligence: intelligenceRaw
        .map((e) => IntelligenceEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    wisdom: wisdomRaw
        .map((e) => WisdomEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
    charisma: charismaRaw
        .map((e) => CharismaEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false),
  );
}

Future<RulesBundle> _loadRulesFromAssets() async {
  final abilities = await _loadAbilityTables();
  final racesRaw = await _readJson('races.json') as Map<String, dynamic>;
  final classesRaw = await _readJson('classes.json') as Map<String, dynamic>;
  final savingThrowsRaw =
      await _readJson('saving_throws.json') as Map<String, dynamic>;
  final followersRaw = await _readJson('followers.json') as Map<String, dynamic>;
  final turnUndeadRaw =
      await _readJson('turn_undead.json') as Map<String, dynamic>;
  final thiefSkillsRaw =
      await _readJson('thief_skills.json') as Map<String, dynamic>;
  final weaponsRaw = await _readJson('weapons.json') as List<dynamic>;
  final equipmentRaw =
      await _readJson('equipment.json') as Map<String, dynamic>;
  final proficienciesRaw =
      await _readJson('proficiencies.json') as Map<String, dynamic>;
  final schoolsRaw =
      await _readJson('specialist_schools.json') as List<dynamic>;
  final armorsRaw = await _readJson('armors.json') as List<dynamic>;
  final startingWealthRaw =
      await _readJson('starting_wealth.json') as Map<String, dynamic>;
  final encumbranceRaw =
      await _readJson('encumbrance_movement.json') as Map<String, dynamic>;
  final spellsRaw = await _readJson('spells.json') as Map<String, dynamic>;

  final races = racesRaw.map(
    (key, value) => MapEntry(
      key,
      RaceRule.fromJson(key, value as Map<String, dynamic>),
    ),
  );

  final classes = classesRaw.map(
    (key, value) => MapEntry(
      key,
      ClassRule.fromJson(key, value as Map<String, dynamic>),
    ),
  );

  return RulesBundle(
    abilities: abilities,
    races: races,
    classes: classes,
    savingThrows: SavingThrowTable.fromJson(savingThrowsRaw),
    followers: FollowersTable.fromJson(followersRaw),
    turnUndead: TurnUndeadTable.fromJson(turnUndeadRaw),
    thiefSkills: ThiefSkillsTable.fromJson(thiefSkillsRaw),
    weapons: weaponsRaw.cast(),
    equipment: EquipmentCatalog.fromJson(equipmentRaw),
    proficiencies: ProficiencyCatalog.fromJson(proficienciesRaw),
    specialistSchools: schoolsRaw.cast(),
    armors: armorsRaw.cast(),
    startingWealth: StartingWealthTable.fromJson(startingWealthRaw),
    encumbranceMovement: EncumbranceMovementTable.fromJson(encumbranceRaw),
    spells: SpellCatalog.fromJson(spellsRaw),
  );
}

Character _makeCharacter({
  required String classId,
  int level = 1,
  AbilityScores abilities = const AbilityScores(
    strength: 18,
    exceptionalStrength: 85,
    dexterity: 15,
    constitution: 17,
    intelligence: 12,
    wisdom: 12,
    charisma: 12,
  ),
}) {
  return Character(
    id: 'test-char',
    name: 'Test Hero',
    raceId: 'Elf',
    classId: classId,
    level: level,
    maxHp: 10,
    currentHp: 10,
    baseArmorClass: 10,
    abilities: abilities,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RulesBundle rules;

  setUpAll(() async {
    rules = await _loadRulesFromAssets();
  });

  group('DerivedCharacterStats.compute multiclass (real assets/data)', () {
    test('retains exceptional Strength 18/xx when Warrior is in multiclass', () {
      final character = _makeCharacter(classId: 'Fighter/Mage');
      final stats = DerivedCharacterStats.compute(
        character: character,
        rules: rules,
      );

      expect(stats.isMulticlass, isTrue);
      expect(stats.isWarrior, isTrue);
      expect(stats.effectiveAbilities.strength, 18);
      expect(stats.effectiveAbilities.exceptionalStrength, 85);
      expect(stats.strength, isNotNull);
      expect(stats.strength!.score, startsWith('18/'));
      expect(stats.constitutionHpBonus, greaterThanOrEqualTo(1));
    });

    test('drops exceptional Strength when no Warrior class is present', () {
      final character = _makeCharacter(classId: 'Mage/Thief');
      final stats = DerivedCharacterStats.compute(
        character: character,
        rules: rules,
      );

      expect(stats.isMulticlass, isTrue);
      expect(stats.isWarrior, isFalse);
      expect(stats.effectiveAbilities.exceptionalStrength, isNull);
      expect(stats.strength?.score, '18');
    });

    test('combines best THAC0 and best saving throws across classes', () {
      final character = _makeCharacter(classId: 'Fighter/Mage/Thief', level: 2);
      final stats = DerivedCharacterStats.compute(
        character: character,
        rules: rules,
      );

      final fighterThac0 = rules.classes['Fighter']?.levelProgression[2]?.thac0;
      final mageThac0 = rules.classes['Mage']?.levelProgression[2]?.thac0;
      final thiefThac0 = rules.classes['Thief']?.levelProgression[2]?.thac0;
      final expectedBestThac0 = [fighterThac0, mageThac0, thiefThac0]
          .whereType<int>()
          .reduce((a, b) => a < b ? a : b);

      expect(stats.baseThac0, expectedBestThac0);
      expect(stats.savingThrows, isNotNull);
      expect(stats.classDisplayName('pt'), 'Guerreiro/Mago/Ladrão');
      expect(stats.classDisplayName('en'), 'Fighter/Mage/Thief');
    });

    test('populates localized multiclass restrictions for Wizard and Rogue', () {
      final character = _makeCharacter(classId: 'Mage/Thief');
      final stats = DerivedCharacterStats.compute(
        character: character,
        rules: rules,
      );

      expect(stats.multiclassRestrictions('pt'), hasLength(2));
      expect(stats.multiclassRestrictions('en'), hasLength(2));
      expect(stats.multiclassRestrictions('en').first, contains('Wizard'));
      expect(stats.multiclassRestrictions('en').last, contains('Rogue'));
    });
  });

  group('DerivedCharacterStats HP helpers', () {
    test('initialMulticlassHp computes floor(sum/2) + conBonus with min 1', () {
      expect(
        DerivedCharacterStats.initialMulticlassHp(
          rolledDice: [6, 4],
          constitutionBonus: 2,
        ),
        7,
      );
      expect(
        DerivedCharacterStats.initialMulticlassHp(
          rolledDice: [1, 1],
          constitutionBonus: -5,
        ),
        1,
      );
    });

    test('singleClassLevelUpHpGain uses full die + CON bonus (min 1)', () {
      expect(
        DerivedCharacterStats.singleClassLevelUpHpGain(
          rolledDie: 8,
          constitutionBonus: 1,
        ),
        9,
      );
      expect(
        DerivedCharacterStats.singleClassLevelUpHpGain(
          rolledDie: 1,
          constitutionBonus: -5,
        ),
        1,
      );
    });
  });
}