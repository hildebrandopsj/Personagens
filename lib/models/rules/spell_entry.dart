/// Catalog definition for an arcane or divine AD&D 2e spell parsed from `spells.json`.
class SpellEntry {
  final String id;
  final String namePt;
  final String nameEn;
  final int circle;

  /// Magic school (for arcane spells, e.g. `"Evocação"`).
  final String? school;

  /// Priest sphere (for divine spells, e.g. `"Cura"`).
  final String? sphere;
  final String? range;
  final String? components;
  final String? duration;
  final String? castingTime;
  final String? areaOfEffect;
  final String? savingThrow;
  final bool reversible;
  final String descriptionPt;
  final String descriptionEn;

  const SpellEntry({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.circle,
    this.school,
    this.sphere,
    this.range,
    this.components,
    this.duration,
    this.castingTime,
    this.areaOfEffect,
    this.savingThrow,
    this.reversible = false,
    this.descriptionPt = '',
    this.descriptionEn = '',
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  String localizedDescription(String languageCode) =>
      languageCode.toLowerCase().startsWith('en')
          ? (descriptionEn.isEmpty ? descriptionPt : descriptionEn)
          : (descriptionPt.isEmpty ? descriptionEn : descriptionPt);

  factory SpellEntry.fromJson(Map<String, dynamic> json) {
    return SpellEntry(
      id: json['id'] as String,
      namePt: json['name_pt'] as String,
      nameEn: (json['name_en'] as String?) ?? (json['name_pt'] as String),
      circle: json['circle'] as int,
      school: json['school'] as String?,
      sphere: json['sphere'] as String?,
      range: json['range'] as String?,
      components: json['components'] as String?,
      duration: json['duration'] as String?,
      castingTime: json['casting_time'] as String?,
      areaOfEffect: json['area_of_effect'] as String?,
      savingThrow: json['saving_throw'] as String?,
      reversible: (json['reversible'] as bool?) ?? false,
      descriptionPt: (json['description_pt'] as String?) ?? '',
      descriptionEn: (json['description_en'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_pt': namePt,
      'name_en': nameEn,
      'circle': circle,
      if (school != null) 'school': school,
      if (sphere != null) 'sphere': sphere,
      if (range != null) 'range': range,
      if (components != null) 'components': components,
      if (duration != null) 'duration': duration,
      if (castingTime != null) 'casting_time': castingTime,
      if (areaOfEffect != null) 'area_of_effect': areaOfEffect,
      if (savingThrow != null) 'saving_throw': savingThrow,
      if (reversible) 'reversible': reversible,
      'description_pt': descriptionPt,
      'description_en': descriptionEn,
    };
  }
}

/// Root model for `spells.json` separating arcane and divine catalogs.
class SpellCatalog {
  final List<SpellEntry> arcane;
  final List<SpellEntry> divine;

  const SpellCatalog({
    this.arcane = const [],
    this.divine = const [],
  });

  List<SpellEntry> get all => [...arcane, ...divine];

  factory SpellCatalog.fromJson(Map<String, dynamic> json) {
    List<SpellEntry> parseList(String key) =>
        ((json[key] as List<dynamic>?) ?? [])
            .map((e) => SpellEntry.fromJson(e as Map<String, dynamic>))
            .toList(growable: false);

    return SpellCatalog(
      arcane: parseList('arcane'),
      divine: parseList('divine'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'arcane': arcane.map((e) => e.toJson()).toList(growable: false),
      'divine': divine.map((e) => e.toJson()).toList(growable: false),
    };
  }
}
