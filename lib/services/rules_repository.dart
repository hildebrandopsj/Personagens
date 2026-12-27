import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/constants/asset_paths.dart';
import '../models/rules/rules.dart';

/// Loads and caches AD&D 2e JSON rule tables from an [AssetBundle].
///
/// Inject a custom [AssetBundle] in tests or to override bundled assets with
/// user-edited files in the future.
class RulesRepository {
  final AssetBundle _bundle;
  RulesBundle? _cached;

  RulesRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  /// The [AssetBundle] backing this repository (useful for auxiliary catalogs).
  AssetBundle get bundle => _bundle;

  /// Clears the cached [RulesBundle] so subsequent loads re-read the assets.
  void clearCache() {
    _cached = null;
  }

  /// Loads every registered rule table in parallel and caches the result.
  Future<RulesBundle> loadAll({bool forceReload = false}) async {
    if (!forceReload && _cached != null) return _cached!;

    final results = await Future.wait<dynamic>([
      loadAbilityTables(),
      loadRaces(),
      loadClasses(),
      loadSavingThrows(),
      loadFollowers(),
      loadTurnUndead(),
      loadThiefSkills(),
      loadWeapons(),
      loadEquipment(),
      loadProficiencies(),
      loadSpecialistSchools(),
      loadArmors(),
      loadStartingWealth(),
      loadEncumbranceMovement(),
      loadSpells(),
    ]);

    final bundle = RulesBundle(
      abilities: results[0] as AbilityTables,
      races: results[1] as Map<String, RaceRule>,
      classes: results[2] as Map<String, ClassRule>,
      savingThrows: results[3] as SavingThrowTable,
      followers: results[4] as FollowersTable,
      turnUndead: results[5] as TurnUndeadTable,
      thiefSkills: results[6] as ThiefSkillsTable,
      weapons: results[7] as List<WeaponEntry>,
      equipment: results[8] as EquipmentCatalog,
      proficiencies: results[9] as ProficiencyCatalog,
      specialistSchools: results[10] as List<SpecialistSchoolRule>,
      armors: results[11] as List<ArmorEntry>,
      startingWealth: results[12] as StartingWealthTable,
      encumbranceMovement: results[13] as EncumbranceMovementTable,
      spells: results[14] as SpellCatalog,
    );

    _cached = bundle;
    return bundle;
  }

  Future<AbilityTables> loadAbilityTables() async {
    final lists = await Future.wait<List<Map<String, dynamic>>>([
      _loadJsonList(AssetPaths.strength),
      _loadJsonList(AssetPaths.dexterity),
      _loadJsonList(AssetPaths.constitution),
      _loadJsonList(AssetPaths.intelligence),
      _loadJsonList(AssetPaths.wisdom),
      _loadJsonList(AssetPaths.charisma),
    ]);

    return AbilityTables(
      strength:
          lists[0].map(StrengthEntry.fromJson).toList(growable: false),
      dexterity:
          lists[1].map(DexterityEntry.fromJson).toList(growable: false),
      constitution:
          lists[2].map(ConstitutionEntry.fromJson).toList(growable: false),
      intelligence:
          lists[3].map(IntelligenceEntry.fromJson).toList(growable: false),
      wisdom: lists[4].map(WisdomEntry.fromJson).toList(growable: false),
      charisma:
          lists[5].map(CharismaEntry.fromJson).toList(growable: false),
    );
  }

  Future<Map<String, RaceRule>> loadRaces() async {
    final json = await _loadJsonMap(AssetPaths.races);
    return json.map(
      (id, value) =>
          MapEntry(id, RaceRule.fromJson(id, value as Map<String, dynamic>)),
    );
  }

  Future<Map<String, ClassRule>> loadClasses() async {
    final json = await _loadJsonMap(AssetPaths.classes);
    return json.map(
      (id, value) =>
          MapEntry(id, ClassRule.fromJson(id, value as Map<String, dynamic>)),
    );
  }

  Future<SavingThrowTable> loadSavingThrows() async {
    final json = await _loadJsonMap(AssetPaths.savingThrows);
    return SavingThrowTable.fromJson(json);
  }

  Future<FollowersTable> loadFollowers() async {
    final json = await _loadJsonMap(AssetPaths.followers);
    return FollowersTable.fromJson(json);
  }

  Future<TurnUndeadTable> loadTurnUndead() async {
    final json = await _loadJsonMap(AssetPaths.turnUndead);
    return TurnUndeadTable.fromJson(json);
  }

  Future<ThiefSkillsTable> loadThiefSkills() async {
    final json = await _loadJsonMap(AssetPaths.thiefSkills);
    return ThiefSkillsTable.fromJson(json);
  }

  Future<List<WeaponEntry>> loadWeapons() async {
    final list = await _loadJsonList(AssetPaths.weapons);
    return list.map(WeaponEntry.fromJson).toList(growable: false);
  }

  Future<EquipmentCatalog> loadEquipment() async {
    final json = await _loadJsonMap(AssetPaths.equipment);
    return EquipmentCatalog.fromJson(json);
  }

  Future<ProficiencyCatalog> loadProficiencies() async {
    final json = await _loadJsonMap(AssetPaths.proficiencies);
    return ProficiencyCatalog.fromJson(json);
  }

  Future<List<SpecialistSchoolRule>> loadSpecialistSchools() async {
    final list = await _loadJsonList(AssetPaths.specialistSchools);
    return list.map(SpecialistSchoolRule.fromJson).toList(growable: false);
  }

  Future<List<ArmorEntry>> loadArmors() async {
    final list = await _loadJsonList(AssetPaths.armors);
    return list.map(ArmorEntry.fromJson).toList(growable: false);
  }

  Future<StartingWealthTable> loadStartingWealth() async {
    final json = await _loadJsonMap(AssetPaths.startingWealth);
    return StartingWealthTable.fromJson(json);
  }

  Future<EncumbranceMovementTable> loadEncumbranceMovement() async {
    final json = await _loadJsonMap(AssetPaths.encumbranceMovement);
    return EncumbranceMovementTable.fromJson(json);
  }

  Future<SpellCatalog> loadSpells() async {
    final json = await _loadJsonMap(AssetPaths.spells);
    return SpellCatalog.fromJson(json);
  }

  Future<Map<String, dynamic>> _loadJsonMap(String assetPath) async {
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Expected a JSON object in $assetPath.');
    }
    return decoded;
  }

  Future<List<Map<String, dynamic>>> _loadJsonList(String assetPath) async {
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) {
      throw FormatException('Expected a JSON array in $assetPath.');
    }
    return decoded
        .map((item) => item as Map<String, dynamic>)
        .toList(growable: false);
  }
}
