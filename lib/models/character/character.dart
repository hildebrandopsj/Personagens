/// Ability scores for an AD&D 2e character, including optional exceptional Strength (`18/xx`).
class AbilityScores {
  final int strength;

  /// Optional percentile value for Strength 18 (`1`..`100`, where `100` represents `18/00`).
  final int? exceptionalStrength;
  final int dexterity;
  final int constitution;
  final int intelligence;
  final int wisdom;
  final int charisma;

  const AbilityScores({
    required this.strength,
    this.exceptionalStrength,
    required this.dexterity,
    required this.constitution,
    required this.intelligence,
    required this.wisdom,
    required this.charisma,
  });

  Map<String, int> asMap() => {
        'strength': strength,
        'dexterity': dexterity,
        'constitution': constitution,
        'intelligence': intelligence,
        'wisdom': wisdom,
        'charisma': charisma,
      };

  String get formattedStrength {
    if (strength == 18 && exceptionalStrength != null) {
      if (exceptionalStrength == 100 || exceptionalStrength == 0) {
        return '18/00';
      }
      return '18/${exceptionalStrength!.toString().padLeft(2, '0')}';
    }
    return '$strength';
  }

  AbilityScores copyWith({
    int? strength,
    int? exceptionalStrength,
    bool clearExceptionalStrength = false,
    int? dexterity,
    int? constitution,
    int? intelligence,
    int? wisdom,
    int? charisma,
  }) {
    return AbilityScores(
      strength: strength ?? this.strength,
      exceptionalStrength: clearExceptionalStrength
          ? null
          : (exceptionalStrength ?? this.exceptionalStrength),
      dexterity: dexterity ?? this.dexterity,
      constitution: constitution ?? this.constitution,
      intelligence: intelligence ?? this.intelligence,
      wisdom: wisdom ?? this.wisdom,
      charisma: charisma ?? this.charisma,
    );
  }

  factory AbilityScores.fromJson(Map<String, dynamic> json) {
    return AbilityScores(
      strength: json['strength'] as int,
      exceptionalStrength: json['exceptional_strength'] as int?,
      dexterity: json['dexterity'] as int,
      constitution: json['constitution'] as int,
      intelligence: json['intelligence'] as int,
      wisdom: json['wisdom'] as int,
      charisma: json['charisma'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'strength': strength,
      if (exceptionalStrength != null)
        'exceptional_strength': exceptionalStrength,
      'dexterity': dexterity,
      'constitution': constitution,
      'intelligence': intelligence,
      'wisdom': wisdom,
      'charisma': charisma,
    };
  }
}

/// Generic item carried by the character.
class InventoryItem {
  final String name;
  final int quantity;
  final double weightKg;
  final bool equipped;
  final String notes;

  const InventoryItem({
    required this.name,
    this.quantity = 1,
    this.weightKg = 0.0,
    this.equipped = false,
    this.notes = '',
  });

  double get totalWeightKg => weightKg * quantity;

  InventoryItem copyWith({
    String? name,
    int? quantity,
    double? weightKg,
    bool? equipped,
    String? notes,
  }) {
    return InventoryItem(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      weightKg: weightKg ?? this.weightKg,
      equipped: equipped ?? this.equipped,
      notes: notes ?? this.notes,
    );
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      name: json['name'] as String,
      quantity: (json['quantity'] as int?) ?? 1,
      weightKg: ((json['weight_kg'] as num?) ?? 0).toDouble(),
      equipped: (json['equipped'] as bool?) ?? false,
      notes: (json['notes'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'weight_kg': weightKg,
      'equipped': equipped,
      'notes': notes,
    };
  }
}

/// A spell recorded in a character's spellbook or prayer list.
class CharacterSpell {
  final String name;
  final int circle;
  final bool memorized;
  final bool cast;
  final String description;

  const CharacterSpell({
    required this.name,
    required this.circle,
    this.memorized = false,
    this.cast = false,
    this.description = '',
  });

  CharacterSpell copyWith({
    String? name,
    int? circle,
    bool? memorized,
    bool? cast,
    String? description,
  }) {
    return CharacterSpell(
      name: name ?? this.name,
      circle: circle ?? this.circle,
      memorized: memorized ?? this.memorized,
      cast: cast ?? this.cast,
      description: description ?? this.description,
    );
  }

  factory CharacterSpell.fromJson(Map<String, dynamic> json) {
    return CharacterSpell(
      name: json['name'] as String,
      circle: json['circle'] as int,
      memorized: (json['memorized'] as bool?) ?? false,
      cast: (json['cast'] as bool?) ?? false,
      description: (json['description'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'circle': circle,
      'memorized': memorized,
      'cast': cast,
      'description': description,
    };
  }
}

/// A weapon or non-weapon proficiency associated with the character.
class ProficiencyEntry {
  final String name;
  final String ability;
  final int modifier;
  final int slots;
  final String description;

  const ProficiencyEntry({
    required this.name,
    required this.ability,
    this.modifier = 0,
    this.slots = 1,
    this.description = '',
  });

  factory ProficiencyEntry.fromJson(Map<String, dynamic> json) {
    return ProficiencyEntry(
      name: json['name'] as String,
      ability: json['ability'] as String,
      modifier: (json['modifier'] as int?) ?? 0,
      slots: (json['slots'] as int?) ?? 1,
      description: (json['description'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'ability': ability,
      'modifier': modifier,
      'slots': slots,
      'description': description,
    };
  }
}

/// Core AD&D 2e character sheet domain model.
class Character {
  final String id;
  final String name;
  final String raceId;
  final String classId;
  final String alignment;
  final String gender;
  final int age;
  final int heightCm;
  final double weightKg;
  final String eyeColor;
  final String hairColor;
  final String generalAppearance;
  final String backstory;
  final String eventLog;

  /// Gold pieces (PO).
  final int goldPieces;

  /// Silver pieces (PP).
  final int silverPieces;

  /// Copper pieces (PC).
  final int copperPieces;

  /// Electrum pieces (PE).
  final int electrumPieces;

  /// Platinum pieces (PL).
  final int platinumPieces;

  final int rationsDays;
  final int waterDays;
  final String thiefArmorId;
  final String? specialistSchoolId;
  final int level;
  final int experience;
  final int maxHp;
  final int currentHp;
  final int baseArmorClass;
  final AbilityScores abilities;
  final List<InventoryItem> inventory;
  final List<CharacterSpell> spells;
  final List<ProficiencyEntry> proficiencies;
  final List<String> weaponProficiencies;

  /// Weapon names in which a Fighter has invested 2 slots for Specialization (+1 hit, +2 dmg).
  final List<String> specializedWeapons;

  /// Extra discretionary percentage points assigned to Thief/Bard skills.
  final Map<String, int> thiefSkillPoints;

  /// Remaining ammunition count per ranged/thrown weapon name.
  final Map<String, int> weaponAmmo;

  /// HP gained/rolled per level transition (`level -> hpDelta`), persisted for XP reversals.
  final Map<int, int> hpRollsByLevel;

  /// Human-readable die and formula breakdown per level (e.g. `d6 (4 + 1) = 5` or multiclass math).
  final Map<int, String> hpRollDetailsByLevel;

  const Character({
    required this.id,
    required this.name,
    required this.raceId,
    required this.classId,
    this.alignment = '',
    this.gender = 'male',
    this.age = 20,
    this.heightCm = 170,
    this.weightKg = 70.0,
    this.eyeColor = '',
    this.hairColor = '',
    this.generalAppearance = '',
    this.backstory = '',
    this.eventLog = '',
    this.goldPieces = 0,
    this.silverPieces = 0,
    this.copperPieces = 0,
    this.electrumPieces = 0,
    this.platinumPieces = 0,
    this.rationsDays = 0,
    this.waterDays = 0,
    this.thiefArmorId = 'no_armor',
    this.specialistSchoolId,
    this.level = 1,
    this.experience = 0,
    this.maxHp = 0,
    this.currentHp = 0,
    this.baseArmorClass = 10,
    required this.abilities,
    this.inventory = const [],
    this.spells = const [],
    this.proficiencies = const [],
    this.weaponProficiencies = const [],
    this.specializedWeapons = const [],
    this.thiefSkillPoints = const {},
    this.weaponAmmo = const {},
    this.hpRollsByLevel = const {},
    this.hpRollDetailsByLevel = const {},
  });

  double get carriedWeightKg =>
      inventory.fold(0.0, (sum, item) => sum + item.totalWeightKg);

  Character copyWith({
    String? id,
    String? name,
    String? raceId,
    String? classId,
    String? alignment,
    String? gender,
    int? age,
    int? heightCm,
    double? weightKg,
    String? eyeColor,
    String? hairColor,
    String? generalAppearance,
    String? backstory,
    String? eventLog,
    int? goldPieces,
    int? silverPieces,
    int? copperPieces,
    int? electrumPieces,
    int? platinumPieces,
    int? rationsDays,
    int? waterDays,
    String? thiefArmorId,
    String? specialistSchoolId,
    bool clearSpecialistSchool = false,
    int? level,
    int? experience,
    int? maxHp,
    int? currentHp,
    int? baseArmorClass,
    AbilityScores? abilities,
    List<InventoryItem>? inventory,
    List<CharacterSpell>? spells,
    List<ProficiencyEntry>? proficiencies,
    List<String>? weaponProficiencies,
    List<String>? specializedWeapons,
    Map<String, int>? thiefSkillPoints,
    Map<String, int>? weaponAmmo,
    Map<int, int>? hpRollsByLevel,
    Map<int, String>? hpRollDetailsByLevel,
  }) {
    return Character(
      id: id ?? this.id,
      name: name ?? this.name,
      raceId: raceId ?? this.raceId,
      classId: classId ?? this.classId,
      alignment: alignment ?? this.alignment,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      eyeColor: eyeColor ?? this.eyeColor,
      hairColor: hairColor ?? this.hairColor,
      generalAppearance: generalAppearance ?? this.generalAppearance,
      backstory: backstory ?? this.backstory,
      eventLog: eventLog ?? this.eventLog,
      goldPieces: goldPieces ?? this.goldPieces,
      silverPieces: silverPieces ?? this.silverPieces,
      copperPieces: copperPieces ?? this.copperPieces,
      electrumPieces: electrumPieces ?? this.electrumPieces,
      platinumPieces: platinumPieces ?? this.platinumPieces,
      rationsDays: rationsDays ?? this.rationsDays,
      waterDays: waterDays ?? this.waterDays,
      thiefArmorId: thiefArmorId ?? this.thiefArmorId,
      specialistSchoolId: clearSpecialistSchool
          ? null
          : (specialistSchoolId ?? this.specialistSchoolId),
      level: level ?? this.level,
      experience: experience ?? this.experience,
      maxHp: maxHp ?? this.maxHp,
      currentHp: currentHp ?? this.currentHp,
      baseArmorClass: baseArmorClass ?? this.baseArmorClass,
      abilities: abilities ?? this.abilities,
      inventory: inventory ?? this.inventory,
      spells: spells ?? this.spells,
      proficiencies: proficiencies ?? this.proficiencies,
      weaponProficiencies: weaponProficiencies ?? this.weaponProficiencies,
      specializedWeapons: specializedWeapons ?? this.specializedWeapons,
      thiefSkillPoints: thiefSkillPoints ?? this.thiefSkillPoints,
      weaponAmmo: weaponAmmo ?? this.weaponAmmo,
      hpRollsByLevel: hpRollsByLevel ?? this.hpRollsByLevel,
      hpRollDetailsByLevel: hpRollDetailsByLevel ?? this.hpRollDetailsByLevel,
    );
  }

  factory Character.fromJson(Map<String, dynamic> json) {
    final rawHpRolls =
        (json['hp_rolls_by_level'] as Map<String, dynamic>?) ?? const {};
    final parsedHpRolls = <int, int>{};
    for (final entry in rawHpRolls.entries) {
      final lvl = int.tryParse(entry.key);
      if (lvl != null && entry.value is num) {
        parsedHpRolls[lvl] = (entry.value as num).toInt();
      }
    }

    final rawHpDetails =
        (json['hp_roll_details_by_level'] as Map<String, dynamic>?) ??
            const {};
    final parsedHpDetails = <int, String>{};
    for (final entry in rawHpDetails.entries) {
      final lvl = int.tryParse(entry.key);
      if (lvl != null && entry.value != null) {
        parsedHpDetails[lvl] = entry.value.toString();
      }
    }

    return Character(
      id: json['id'] as String,
      name: json['name'] as String,
      raceId: json['race_id'] as String,
      classId: json['class_id'] as String,
      alignment: (json['alignment'] as String?) ?? '',
      gender: (json['gender'] as String?) ?? 'male',
      age: (json['age'] as int?) ?? 20,
      heightCm: (json['height_cm'] as int?) ?? 170,
      weightKg: ((json['weight_kg'] as num?) ?? 70).toDouble(),
      eyeColor: (json['eye_color'] as String?) ?? '',
      hairColor: (json['hair_color'] as String?) ?? '',
      generalAppearance: (json['general_appearance'] as String?) ?? '',
      backstory: (json['backstory'] as String?) ?? '',
      eventLog: (json['event_log'] as String?) ?? '',
      goldPieces: (json['gold_pieces'] as int?) ?? 0,
      silverPieces: (json['silver_pieces'] as int?) ?? 0,
      copperPieces: (json['copper_pieces'] as int?) ?? 0,
      electrumPieces: (json['electrum_pieces'] as int?) ?? 0,
      platinumPieces: (json['platinum_pieces'] as int?) ?? 0,
      rationsDays: (json['rations_days'] as int?) ?? 0,
      waterDays: (json['water_days'] as int?) ?? 0,
      thiefArmorId: (json['thief_armor_id'] as String?) ?? 'no_armor',
      specialistSchoolId: json['specialist_school_id'] as String?,
      level: (json['level'] as int?) ?? 1,
      experience: (json['experience'] as int?) ?? 0,
      maxHp: (json['max_hp'] as int?) ?? 1,
      currentHp: (json['current_hp'] as int?) ?? 1,
      baseArmorClass: (json['base_armor_class'] as int?) ?? 10,
      abilities: AbilityScores.fromJson(
        json['abilities'] as Map<String, dynamic>,
      ),
      inventory: ((json['inventory'] as List<dynamic>?) ?? [])
          .map((e) => InventoryItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      spells: ((json['spells'] as List<dynamic>?) ?? [])
          .map((e) => CharacterSpell.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      proficiencies: ((json['proficiencies'] as List<dynamic>?) ?? [])
          .map((e) => ProficiencyEntry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      weaponProficiencies:
          ((json['weapon_proficiencies'] as List<dynamic>?) ?? [])
              .map((e) => e as String)
              .toList(growable: false),
      specializedWeapons:
          ((json['specialized_weapons'] as List<dynamic>?) ?? [])
              .map((e) => e as String)
              .toList(growable: false),
      thiefSkillPoints:
          ((json['thief_skill_points'] as Map<String, dynamic>?) ?? {}).map(
        (key, value) => MapEntry(key, value as int),
      ),
      weaponAmmo:
          ((json['weapon_ammo'] as Map<String, dynamic>?) ?? {}).map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      ),
      hpRollsByLevel: parsedHpRolls,
      hpRollDetailsByLevel: parsedHpDetails,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'race_id': raceId,
      'class_id': classId,
      'alignment': alignment,
      'gender': gender,
      'age': age,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'eye_color': eyeColor,
      'hair_color': hairColor,
      'general_appearance': generalAppearance,
      'backstory': backstory,
      'event_log': eventLog,
      'gold_pieces': goldPieces,
      if (silverPieces > 0) 'silver_pieces': silverPieces,
      if (copperPieces > 0) 'copper_pieces': copperPieces,
      if (electrumPieces > 0) 'electrum_pieces': electrumPieces,
      if (platinumPieces > 0) 'platinum_pieces': platinumPieces,
      if (rationsDays > 0) 'rations_days': rationsDays,
      if (waterDays > 0) 'water_days': waterDays,
      'thief_armor_id': thiefArmorId,
      if (specialistSchoolId != null)
        'specialist_school_id': specialistSchoolId,
      'level': level,
      'experience': experience,
      'max_hp': maxHp,
      'current_hp': currentHp,
      'base_armor_class': baseArmorClass,
      'abilities': abilities.toJson(),
      'inventory': inventory.map((e) => e.toJson()).toList(growable: false),
      'spells': spells.map((e) => e.toJson()).toList(growable: false),
      'proficiencies':
          proficiencies.map((e) => e.toJson()).toList(growable: false),
      'weapon_proficiencies': weaponProficiencies,
      if (specializedWeapons.isNotEmpty)
        'specialized_weapons': specializedWeapons,
      if (thiefSkillPoints.isNotEmpty) 'thief_skill_points': thiefSkillPoints,
      if (weaponAmmo.isNotEmpty) 'weapon_ammo': weaponAmmo,
      if (hpRollsByLevel.isNotEmpty)
        'hp_rolls_by_level': {
          for (final entry in hpRollsByLevel.entries)
            '${entry.key}': entry.value,
        },
      if (hpRollDetailsByLevel.isNotEmpty)
        'hp_roll_details_by_level': {
          for (final entry in hpRollDetailsByLevel.entries)
            '${entry.key}': entry.value,
        },
    };
  }
}