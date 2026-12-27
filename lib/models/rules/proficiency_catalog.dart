/// Single non-weapon proficiency definition parsed from `proficiencies.json`.
class ProficiencyDefinition {
  final String name;
  final int slots;

  /// Canonical ability keys (`strength`, `dexterity`, etc.). Empty means `NN*`.
  final List<String> abilities;

  /// Test modifier for the roll-under check (`null` when `NN*`).
  final int? modifier;
  final String? flag;
  final String? setting;

  const ProficiencyDefinition({
    required this.name,
    required this.slots,
    this.abilities = const [],
    this.modifier,
    this.flag,
    this.setting,
  });

  bool get requiresCheck => abilities.isNotEmpty && modifier != null;

  factory ProficiencyDefinition.fromJson(Map<String, dynamic> json) {
    return ProficiencyDefinition(
      name: json['name'] as String,
      slots: json['slots'] as int,
      abilities: ((json['abilities'] as List<dynamic>?) ?? [])
          .map((e) => e as String)
          .toList(growable: false),
      modifier: json['modifier'] as int?,
      flag: json['flag'] as String?,
      setting: json['setting'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'slots': slots,
      'abilities': abilities,
      'modifier': modifier,
      if (flag != null) 'flag': flag,
      if (setting != null) 'setting': setting,
    };
  }
}

/// Weapon and non-weapon proficiency slot allowance for a class group.
class ProficiencySlotRule {
  final int weaponInitial;
  final int weaponEveryLevels;
  final int nonProficiencyPenalty;
  final int nonWeaponInitial;
  final int nonWeaponEveryLevels;

  const ProficiencySlotRule({
    required this.weaponInitial,
    required this.weaponEveryLevels,
    required this.nonProficiencyPenalty,
    required this.nonWeaponInitial,
    required this.nonWeaponEveryLevels,
  });

  int weaponSlotsAtLevel(int level) {
    if (level <= 1) return weaponInitial;
    return weaponInitial + ((level - 1) ~/ weaponEveryLevels);
  }

  int nonWeaponSlotsAtLevel(int level) {
    if (level <= 1) return nonWeaponInitial;
    return nonWeaponInitial + ((level - 1) ~/ nonWeaponEveryLevels);
  }

  factory ProficiencySlotRule.fromJson(Map<String, dynamic> json) {
    return ProficiencySlotRule(
      weaponInitial: json['weapon_initial'] as int,
      weaponEveryLevels: json['weapon_every_levels'] as int,
      nonProficiencyPenalty: json['non_proficiency_penalty'] as int,
      nonWeaponInitial: json['non_weapon_initial'] as int,
      nonWeaponEveryLevels: json['non_weapon_every_levels'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weapon_initial': weaponInitial,
      'weapon_every_levels': weaponEveryLevels,
      'non_proficiency_penalty': nonProficiencyPenalty,
      'non_weapon_initial': nonWeaponInitial,
      'non_weapon_every_levels': nonWeaponEveryLevels,
    };
  }
}

/// Root catalog for non-weapon proficiencies, Table 38 group overlap, and slot rules.
class ProficiencyCatalog {
  final Map<String, String> notes;
  final Map<String, List<String>> classGroups;
  final Map<String, ProficiencySlotRule> slotProgression;
  final Map<String, List<ProficiencyDefinition>> groups;

  const ProficiencyCatalog({
    this.notes = const {},
    this.classGroups = const {},
    this.slotProgression = const {},
    this.groups = const {},
  });

  ProficiencySlotRule? slotRuleForGroup(String? groupId) =>
      groupId == null ? null : slotProgression[groupId];

  /// Returns general proficiencies plus those specific to [groupId].
  List<ProficiencyDefinition> availableForGroup(
    String? groupId, {
    bool includeSettings = true,
  }) {
    final result = <ProficiencyDefinition>[
      ...?groups['General'],
      if (groupId != null && groupId != 'General') ...?groups[groupId],
    ];
    if (includeSettings) return result;
    return result.where((p) => p.setting == null).toList(growable: false);
  }

  /// Returns deduplicated proficiencies allowed for [classId] using Table 38 overlap.
  List<ProficiencyDefinition> availableForClass(
    String classId, {
    bool includeSettings = true,
  }) {
    final allowed = classGroups[classId] ?? const ['General'];
    final seen = <String>{};
    final result = <ProficiencyDefinition>[];
    for (final groupId in allowed) {
      final list = groups[groupId];
      if (list == null) continue;
      for (final item in list) {
        if (!includeSettings && item.setting != null) continue;
        if (seen.add(item.name)) {
          result.add(item);
        }
      }
    }
    return result;
  }

  factory ProficiencyCatalog.fromJson(Map<String, dynamic> json) {
    final rawNotes = (json['notes'] as Map<String, dynamic>?) ?? {};
    final rawClassGroups =
        (json['class_groups'] as Map<String, dynamic>?) ?? {};
    final rawSlots = (json['slot_progression'] as Map<String, dynamic>?) ?? {};
    final rawGroups = (json['groups'] as Map<String, dynamic>?) ?? {};

    return ProficiencyCatalog(
      notes: rawNotes.map((k, v) => MapEntry(k, v as String)),
      classGroups: rawClassGroups.map(
        (classId, list) => MapEntry(
          classId,
          (list as List<dynamic>).map((e) => e as String).toList(growable: false),
        ),
      ),
      slotProgression: rawSlots.map(
        (groupId, value) => MapEntry(
          groupId,
          ProficiencySlotRule.fromJson(value as Map<String, dynamic>),
        ),
      ),
      groups: rawGroups.map(
        (groupId, list) => MapEntry(
          groupId,
          (list as List<dynamic>)
              .map(
                (e) =>
                    ProficiencyDefinition.fromJson(e as Map<String, dynamic>),
              )
              .toList(growable: false),
        ),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (notes.isNotEmpty) 'notes': notes,
      if (classGroups.isNotEmpty) 'class_groups': classGroups,
      if (slotProgression.isNotEmpty)
        'slot_progression': slotProgression.map(
          (k, v) => MapEntry(k, v.toJson()),
        ),
      'groups': groups.map(
        (k, list) => MapEntry(
          k,
          list.map((e) => e.toJson()).toList(growable: false),
        ),
      ),
    };
  }
}
