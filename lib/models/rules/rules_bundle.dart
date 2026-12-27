import 'ability_tables.dart';
import 'armor_entry.dart';
import 'class_rule.dart';
import 'encumbrance_movement_table.dart';
import 'equipment_entry.dart';
import 'followers_table.dart';
import 'proficiency_catalog.dart';
import 'race_rule.dart';
import 'saving_throw_table.dart';
import 'specialist_school.dart';
import 'spell_entry.dart';
import 'starting_wealth_table.dart';
import 'thief_skills_table.dart';
import 'turn_undead_table.dart';
import 'weapon_entry.dart';

/// Complete set of AD&D 2e rule tables loaded from `assets/data/`.
class RulesBundle {
  final AbilityTables abilities;
  final Map<String, RaceRule> races;
  final Map<String, ClassRule> classes;
  final SavingThrowTable savingThrows;
  final FollowersTable followers;
  final TurnUndeadTable turnUndead;
  final ThiefSkillsTable thiefSkills;
  final List<WeaponEntry> weapons;
  final EquipmentCatalog equipment;
  final ProficiencyCatalog proficiencies;
  final List<SpecialistSchoolRule> specialistSchools;
  final List<ArmorEntry> armors;
  final StartingWealthTable startingWealth;
  final EncumbranceMovementTable encumbranceMovement;
  final SpellCatalog spells;

  const RulesBundle({
    required this.abilities,
    required this.races,
    required this.classes,
    required this.savingThrows,
    required this.followers,
    required this.turnUndead,
    required this.thiefSkills,
    required this.weapons,
    required this.equipment,
    required this.proficiencies,
    required this.specialistSchools,
    required this.armors,
    required this.startingWealth,
    required this.encumbranceMovement,
    required this.spells,
  });

  /// Convenience lookup for saving throws using a class [classId] and [level].
  SavingThrowRange? savingThrowsForClass(String classId, int level) {
    final groupId = classes[classId]?.group;
    if (groupId == null) return null;
    return savingThrows.lookup(groupId, level);
  }
}
