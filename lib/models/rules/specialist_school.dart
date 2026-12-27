/// Requirements and opposition schools for an AD&D 2e specialist wizard (Table 22).
class SpecialistSchoolRule {
  final String id;
  final String specialistPt;
  final String specialistEn;
  final String schoolPt;
  final String schoolEn;
  final List<String> allowedRaces;
  final Map<String, int> minRequirements;
  final List<String> oppositionSchools;

  const SpecialistSchoolRule({
    required this.id,
    required this.specialistPt,
    required this.specialistEn,
    required this.schoolPt,
    required this.schoolEn,
    required this.allowedRaces,
    required this.minRequirements,
    required this.oppositionSchools,
  });

  String localizedSpecialistName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? specialistEn : specialistPt;

  String localizedSchoolName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? schoolEn : schoolPt;

  /// Returns `true` if [raceId] and ability [scores] qualify for this specialization.
  bool qualifies({
    required String raceId,
    required Map<String, int> scores,
  }) {
    if (!allowedRaces.contains(raceId)) return false;
    for (final entry in minRequirements.entries) {
      final score = scores[entry.key];
      if (score == null || score < entry.value) return false;
    }
    return true;
  }

  factory SpecialistSchoolRule.fromJson(Map<String, dynamic> json) {
    final rawReq = (json['min_requirements'] as Map<String, dynamic>?) ?? {};
    return SpecialistSchoolRule(
      id: json['id'] as String,
      specialistPt: json['specialist_pt'] as String,
      specialistEn: json['specialist_en'] as String,
      schoolPt: json['school_pt'] as String,
      schoolEn: json['school_en'] as String,
      allowedRaces: (json['allowed_races'] as List<dynamic>)
          .map((e) => e as String)
          .toList(growable: false),
      minRequirements: rawReq.map((k, v) => MapEntry(k, v as int)),
      oppositionSchools: (json['opposition_schools'] as List<dynamic>)
          .map((e) => e as String)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'specialist_pt': specialistPt,
      'specialist_en': specialistEn,
      'school_pt': schoolPt,
      'school_en': schoolEn,
      'allowed_races': allowedRaces,
      'min_requirements': minRequirements,
      'opposition_schools': oppositionSchools,
    };
  }
}
