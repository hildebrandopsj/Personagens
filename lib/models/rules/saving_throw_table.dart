/// Metadata describing one of the five AD&D 2e saving throw categories.
class SavingThrowCategory {
  final String id;
  final String namePt;
  final String nameEn;

  const SavingThrowCategory({
    required this.id,
    required this.namePt,
    required this.nameEn,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  factory SavingThrowCategory.fromJson(String id, Map<String, dynamic> json) {
    return SavingThrowCategory(
      id: id,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
    );
  }

  Map<String, dynamic> toJson() => {'name_pt': namePt, 'name_en': nameEn};
}

/// Saving throw target numbers for a specific level range.
class SavingThrowRange {
  final String label;
  final int minLevel;
  final int? maxLevel;
  final int paralyzationPoisonDeath;
  final int rodStaffWand;
  final int petrificationPolymorph;
  final int breathWeapon;
  final int spell;

  const SavingThrowRange({
    required this.label,
    required this.minLevel,
    required this.maxLevel,
    required this.paralyzationPoisonDeath,
    required this.rodStaffWand,
    required this.petrificationPolymorph,
    required this.breathWeapon,
    required this.spell,
  });

  bool matchesLevel(int level) =>
      level >= minLevel && (maxLevel == null || level <= maxLevel!);

  int valueForCategory(String categoryId) {
    return switch (categoryId) {
      'paralyzation_poison_death' => paralyzationPoisonDeath,
      'rod_staff_wand' => rodStaffWand,
      'petrification_polymorph' => petrificationPolymorph,
      'breath_weapon' => breathWeapon,
      'spell' => spell,
      _ => throw ArgumentError.value(categoryId, 'categoryId', 'Unknown save'),
    };
  }

  factory SavingThrowRange.fromJson(Map<String, dynamic> json) {
    return SavingThrowRange(
      label: json['label'] as String,
      minLevel: json['min_level'] as int,
      maxLevel: json['max_level'] as int?,
      paralyzationPoisonDeath: json['paralyzation_poison_death'] as int,
      rodStaffWand: json['rod_staff_wand'] as int,
      petrificationPolymorph: json['petrification_polymorph'] as int,
      breathWeapon: json['breath_weapon'] as int,
      spell: json['spell'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'min_level': minLevel,
      'max_level': maxLevel,
      'paralyzation_poison_death': paralyzationPoisonDeath,
      'rod_staff_wand': rodStaffWand,
      'petrification_polymorph': petrificationPolymorph,
      'breath_weapon': breathWeapon,
      'spell': spell,
    };
  }
}

/// Saving throw progression for one class group (`Warrior`, `Wizard`, `Priest`, `Rogue`, `Psionicist`).
class SavingThrowGroup {
  final String id;
  final String namePt;
  final String nameEn;
  final List<SavingThrowRange> ranges;

  const SavingThrowGroup({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.ranges,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  SavingThrowRange? forLevel(int level) {
    for (final range in ranges) {
      if (range.matchesLevel(level)) return range;
    }
    return null;
  }

  factory SavingThrowGroup.fromJson(String id, Map<String, dynamic> json) {
    final rawRanges = json['ranges'] as List<dynamic>;
    return SavingThrowGroup(
      id: id,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
      ranges: rawRanges
          .map((e) => SavingThrowRange.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name_pt': namePt,
      'name_en': nameEn,
      'ranges': ranges.map((e) => e.toJson()).toList(growable: false),
    };
  }
}

/// Root model for `saving_throws.json`.
class SavingThrowTable {
  final Map<String, SavingThrowCategory> categories;
  final Map<String, SavingThrowGroup> groups;

  const SavingThrowTable({
    required this.categories,
    required this.groups,
  });

  SavingThrowRange? lookup(String groupId, int level) =>
      groups[groupId]?.forLevel(level);

  factory SavingThrowTable.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'] as Map<String, dynamic>;
    final rawGroups = json['groups'] as Map<String, dynamic>;

    return SavingThrowTable(
      categories: rawCategories.map(
        (key, value) => MapEntry(
          key,
          SavingThrowCategory.fromJson(key, value as Map<String, dynamic>),
        ),
      ),
      groups: rawGroups.map(
        (key, value) => MapEntry(
          key,
          SavingThrowGroup.fromJson(key, value as Map<String, dynamic>),
        ),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categories': categories.map((k, v) => MapEntry(k, v.toJson())),
      'groups': groups.map((k, v) => MapEntry(k, v.toJson())),
    };
  }
}
