import 'dart:io';

import 'package:adnd_manager/models/character/character.dart';
import 'package:adnd_manager/models/rules/rules.dart';
import 'package:adnd_manager/services/rules_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads assets directly from the workspace filesystem during unit tests.
class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  late RulesRepository repository;
  late RulesBundle rules;

  setUpAll(() async {
    repository = RulesRepository(bundle: _FileAssetBundle());
    rules = await repository.loadAll();
  });

  group('AbilityTables', () {
    test('loads all six ability tables with expected row counts', () {
      expect(rules.abilities.strength, hasLength(30));
      expect(rules.abilities.dexterity, hasLength(25));
      expect(rules.abilities.constitution, hasLength(25));
      expect(rules.abilities.intelligence, hasLength(25));
      expect(rules.abilities.wisdom, hasLength(25));
      expect(rules.abilities.charisma, hasLength(25));
    });

    test('resolves exceptional Strength 18/xx tiers accurately', () {
      expect(rules.abilities.lookupStrength(18)?.score, '18');
      expect(
        rules.abilities.lookupStrength(18, exceptional: 1)?.score,
        '18/01-50',
      );
      expect(
        rules.abilities.lookupStrength(18, exceptional: 55)?.score,
        '18/51-75',
      );
      expect(
        rules.abilities.lookupStrength(18, exceptional: 90)?.score,
        '18/76-90',
      );
      expect(
        rules.abilities.lookupStrength(18, exceptional: 95)?.score,
        '18/91-99',
      );
      expect(
        rules.abilities.lookupStrength(18, exceptional: 100)?.score,
        '18/00',
      );
      expect(
        rules.abilities.lookupStrength(18, exceptional: 0)?.score,
        '18/00',
      );
      expect(rules.abilities.lookupStrength(25)?.notes, 'Titã');
    });

    test('round-trips ability entries cleanly', () {
      final str = rules.abilities.lookupStrength(19)!;
      expect(StrengthEntry.fromJson(str.toJson()).notes, str.notes);

      final wis = rules.abilities.lookupWisdom(19)!;
      expect(
        WisdomEntry.fromJson(wis.toJson()).spellImmunity,
        wis.spellImmunity,
      );
    });
  });

  group('Races', () {
    test('loads all 6 core races and checks limits/modifiers', () {
      expect(
        rules.races.keys,
        containsAll([
          'Dwarf',
          'Elf',
          'Gnome',
          'Half-Elf',
          'Halfling',
          'Human',
        ]),
      );

      final dwarf = rules.races['Dwarf']!;
      expect(dwarf.localizedName('pt'), 'Anão');
      expect(dwarf.localizedName('en'), 'Dwarf');
      expect(dwarf.modifierFor('constitution'), 1);
      expect(dwarf.modifierFor('charisma'), -1);
      expect(dwarf.isScoreAllowed('constitution', 11), isTrue);
      expect(dwarf.isScoreAllowed('constitution', 10), isFalse);

      final roundTripped = RaceRule.fromJson('Dwarf', dwarf.toJson());
      expect(roundTripped.age.maxVariation, '2d100');
      expect(roundTripped.height.baseFemale, 104);
      expect(roundTripped.weight.baseMale, 59);
      expect(roundTripped.movement.base, 6);
      expect(roundTripped.movement.outdoorM, 60);
      expect(roundTripped.movement.indoorCombatM, 18);
      expect(rules.races['Human']!.movement.base, 12);
      expect(rules.races['Elf']!.movement.indoorCombatM, 36);
    });
  });

  group('Classes', () {
    test('loads all 9 classes including partial/extensible definitions', () {
      expect(rules.classes.keys, hasLength(9));

      final fighter = rules.classes['Fighter']!;
      expect(fighter.levelForXp(0), 1);
      expect(fighter.levelForXp(2500), 2);
      expect(fighter.levelForXp(3000000), 20);
      expect(fighter.attacksPerRoundForLevel(1), '1');
      expect(fighter.attacksPerRoundForLevel(7), '3/2');
      expect(fighter.attacksPerRoundForLevel(13), '2');
      expect(
        fighter.attacksForWeapon(
          level: 1,
          weaponName: 'Espada longa',
          specialized: true,
        ),
        '3/2',
      );
      expect(
        fighter.attacksForWeapon(
          level: 7,
          weaponName: 'Dardo',
          specialized: true,
        ),
        '5/1',
      );
      expect(
        fighter.attacksForWeapon(
          level: 13,
          weaponName: 'Besta pesada',
          specialized: true,
        ),
        '3/2',
      );
      expect(fighter.levelProgression[1]!.thac0, 20);
      expect(fighter.levelProgression[20]!.thac0, 1);
      expect(fighter.levelProgression[20]!.bab, 19);

      final mage = rules.classes['Mage']!;
      expect(mage.levelProgression[10]!.thac0, 17);
      expect(mage.levelProgression[10]!.bab, 3);
      expect(mage.spellProgression[20]!.slotsForCircle(9), 2);

      final cleric = rules.classes['Cleric']!;
      expect(cleric.levelProgression[19]!.thac0, 8);
      expect(cleric.spellProgression[14]!.slotsForCircle(7), 1);

      final bard = rules.classes['Bard']!;
      expect(bard.spellProgression[2]!.slotsForCircle(1), 1);
      expect(bard.spellProgression[20]!.slotsForCircle(6), 3);
    });

    test('round-trips ClassRule cleanly', () {
      final ranger = rules.classes['Ranger']!;
      final roundTripped = ClassRule.fromJson('Ranger', ranger.toJson());
      expect(roundTripped.rangerSkills[13]!.moveSilently, 99);
      expect(roundTripped.spellProgression[16]!.slotsForCircle(3), 3);
    });
  });

  group('SavingThrows', () {
    test('loads all 4 groups and looks up saves by class and level', () {
      expect(
        rules.savingThrows.groups.keys,
        containsAll([
          'Priest',
          'Rogue',
          'Warrior',
          'Wizard',
        ]),
      );

      final fighterSave = rules.savingThrowsForClass('Fighter', 1)!;
      expect(fighterSave.paralyzationPoisonDeath, 14);
      expect(fighterSave.spell, 17);

      final mageSave = rules.savingThrowsForClass('Mage', 21)!;
      expect(mageSave.rodStaffWand, 3);

      final rogueHigh = rules.savingThrows.lookup('Rogue', 25)!;
      expect(rogueHigh.rodStaffWand, 7);
    });
  });

  group('Followers', () {
    test('loads Fighter and Ranger follower tables and matches rolls', () {
      expect(rules.followers.fighter, isNotNull);
      expect(rules.followers.fighter!.leader, hasLength(5));
      expect(rules.followers.fighter!.troops, hasLength(5));
      expect(rules.followers.fighter!.eliteUnit, hasLength(7));

      final ranger = rules.followers.ranger!;
      expect(ranger.lookup(21)?.description, 'Brownie');
      expect(ranger.lookup(21)?.unique, isTrue);
      expect(ranger.lookup(100)?.description, contains('Outra criatura'));
      expect(ranger.lookup(5)?.unique, isFalse);
    });
  });

  group('TurnUndead & ThiefSkills', () {
    test('loads Turn Undead table for Clerics and Paladins', () {
      expect(rules.turnUndead.effectiveLevelFor('Cleric', 1), 1);
      expect(rules.turnUndead.effectiveLevelFor('Paladin', 2), isNull);
      expect(rules.turnUndead.effectiveLevelFor('Paladin', 3), 1);
      final cleric1 = rules.turnUndead.entriesFor('Cleric', 1);
      expect(cleric1.first.result, '10');
    });

    test('loads Thief and Bard skill tables with racial & armor modifiers', () {
      expect(rules.thiefSkills.skillsForClass('Thief'), hasLength(8));
      expect(rules.thiefSkills.skillsForClass('Bard'), hasLength(4));
      expect(rules.thiefSkills.baseValueFor('Thief', 'climb_walls'), 60);
      expect(rules.thiefSkills.racialModifierFor('Elf', 'hide_in_shadows'), 10);
      expect(rules.thiefSkills.dexterityModifierFor(18, 'open_locks'), 15);
      expect(rules.thiefSkills.dexterityModifierFor(9, 'move_silently'), -20);
      expect(rules.thiefSkills.dexterityModifierFor(14, 'pick_pockets'), 0);
      expect(
        rules.thiefSkills.armorModifiers['elven_chain']!
            .modifierFor('pick_pockets'),
        -20,
      );
      expect(rules.thiefSkills.totalBudgetFor('Thief', 2), 90);
    });

    test('loads non-weapon proficiency catalog cleanly', () {
      const expectedGroups = [
        'General',
        'Priest',
        'Warrior',
        'Wizard',
        'Rogue',
      ];
      expect(rules.proficiencies.groups.keys, containsAll(expectedGroups));

      for (final group in expectedGroups) {
        final entries = rules.proficiencies.groups[group]!;
        expect(entries, isNotEmpty, reason: 'Grupo $group não deve estar vazio');
        final names = entries.map((p) => p.name).toList();
        expect(
          names.toSet().length,
          names.length,
          reason: 'Nomes duplicados no grupo $group',
        );
        for (final prof in entries) {
          expect(prof.name.trim(), isNotEmpty);
          expect(prof.slots, greaterThan(0));
        }
      }

      final warriorCore = rules.proficiencies.availableForGroup(
        'Warrior',
        includeSettings: false,
      );
      expect(warriorCore.any((p) => p.name == 'Barganha'), isFalse);
      expect(warriorCore.any((p) => p.name == 'Rastrear'), isTrue);

      expect(
        rules.proficiencies.classGroups['Bard'],
        containsAll([
          'Rogue',
          'Warrior',
          'Wizard',
          'General',
        ]),
      );
      final warriorSlots = rules.proficiencies.slotRuleForGroup('Warrior')!;
      expect(warriorSlots.weaponSlotsAtLevel(1), 4);
      expect(warriorSlots.weaponSlotsAtLevel(4), 5);
      expect(warriorSlots.nonProficiencyPenalty, -2);
      expect(warriorSlots.nonWeaponSlotsAtLevel(7), 5);

      final bardProfs = rules.proficiencies.availableForClass('Bard');
      final bardNames = bardProfs.map((p) => p.name).toSet();
      expect(bardNames.length, bardProfs.length);
      expect(bardNames, contains('Astrologia'));
      expect(bardNames, contains('Rastrear'));
    });

    test('loads specialist wizard schools and checks qualification', () {
      expect(rules.specialistSchools, hasLength(8));
      final illusionist = rules.specialistSchools.firstWhere(
        (s) => s.id == 'illusionist',
      );
      expect(illusionist.allowedRaces, containsAll(['Human', 'Gnome']));
      expect(illusionist.oppositionSchools, hasLength(3));
      expect(
        illusionist.qualifies(raceId: 'Gnome', scores: {'dexterity': 16}),
        isTrue,
      );
      expect(
        illusionist.qualifies(raceId: 'Elf', scores: {'dexterity': 18}),
        isFalse,
      );
    });

    test('loads armors, shields, helmets and starting wealth cleanly', () {
      expect(rules.armors, hasLength(20));
      final chainMail = rules.armors.firstWhere(
        (a) => a.name == 'Cota de malha',
      );
      expect(chainMail.baseAc, 5);
      expect(chainMail.isArmor, isTrue);

      final shield = rules.armors.firstWhere(
        (a) => a.name == 'Escudo - Escudo médio',
      );
      expect(shield.isShield, isTrue);
      expect(shield.acModifier, -1);

      expect(rules.startingWealth.forGroup('Warrior')?.formula, '5d4');
      expect(rules.startingWealth.forGroup('Wizard')?.formula, '1d4+1');
      expect(rules.startingWealth.forGroup('Priest')?.note, isNotEmpty);
    });

    test('loads Table 48 encumbrance movement thresholds accurately', () {
      expect(rules.encumbranceMovement.rows, hasLength(22));
      expect(
        rules.encumbranceMovement.lookupMovementBase(
          strengthKey: '10',
          baseMove: 12,
          carriedWeightKg: 25,
        ),
        10,
      );
      expect(
        rules.encumbranceMovement.lookupMovementBase(
          strengthKey: '14',
          baseMove: 6,
          carriedWeightKg: 50,
        ),
        3,
      );
      expect(
        rules.encumbranceMovement.lookupMovementBase(
          strengthKey: '18/00',
          baseMove: 12,
          carriedWeightKg: 240,
        ),
        1,
      );
      expect(
        rules.encumbranceMovement.lookupMovementBase(
          strengthKey: '2',
          baseMove: 12,
          carriedWeightKg: 1.0,
        ),
        10,
      );
      expect(
        rules.encumbranceMovement.lookupMovementBase(
          strengthKey: '25',
          baseMove: 12,
          carriedWeightKg: 50,
        ),
        isNull,
      );
    });

    test('loads arcane and divine spell catalog', () {
      expect(rules.spells.arcane, isNotEmpty);
      expect(rules.spells.divine, isNotEmpty);
      final mm = rules.spells.arcane.firstWhere((s) => s.id == 'magic_missile');
      expect(mm.circle, 1);
      expect(mm.school, 'Evocação');
      final cure =
          rules.spells.divine.firstWhere((s) => s.id == 'cure_light_wounds');
      expect(cure.sphere, 'Cura');
      expect(cure.reversible, isTrue);
    });

    test('loads weapons table cleanly', () {
      expect(rules.weapons, isNotEmpty);
      final longsword = rules.weapons.firstWhere(
        (w) => w.name == 'Espada longa',
      );
      expect(longsword.damageSm, '1d8');
      expect(longsword.damageL, '1d12');
      expect(longsword.weightKg, 2.0);
    });

    test('loads equipment catalog cleanly', () {
      expect(rules.equipment.misc, isNotEmpty);
      expect(rules.equipment.animals, hasLength(35));
      expect(rules.equipment.clothingSets, hasLength(3));
      expect(rules.equipment.clothingItems, hasLength(29));
      final holyWater = rules.equipment.misc.firstWhere(
        (item) => item.name == 'Água Benta',
      );
      expect(holyWater.cost, '25 po');
      expect(holyWater.weightFlag, '*');
      expect(holyWater.weightKg, 0.05);
    });
  });

  group('Character', () {
    test('serializes and calculates carried weight & exceptional STR', () {
      const character = Character(
        id: 'char-1',
        name: 'Aldric',
        raceId: 'Human',
        classId: 'Fighter',
        abilities: AbilityScores(
          strength: 18,
          exceptionalStrength: 75,
          dexterity: 14,
          constitution: 16,
          intelligence: 10,
          wisdom: 11,
          charisma: 12,
        ),
        inventory: [
          InventoryItem(name: 'Rações', quantity: 5, weightKg: 0.5),
          InventoryItem(name: 'Espada Longa', weightKg: 2.0, equipped: true),
        ],
      );

      expect(character.abilities.formattedStrength, '18/75');
      expect(character.carriedWeightKg, 4.5);

      final roundTripped = Character.fromJson(character.toJson());
      expect(roundTripped.name, 'Aldric');
      expect(roundTripped.abilities.exceptionalStrength, 75);
      expect(roundTripped.inventory, hasLength(2));
    });
  });
}