import '../../services/dice_roller.dart';

/// Starting gold rule for a single AD&D 2e class group (Table 43).
class StartingWealthRule {
  final String groupId;
  final String namePt;
  final String nameEn;
  final String formula;
  final int multiplier;
  final String display;
  final String? note;

  const StartingWealthRule({
    required this.groupId,
    required this.namePt,
    required this.nameEn,
    required this.formula,
    required this.multiplier,
    required this.display,
    this.note,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  /// Rolls starting wealth using [roller] (`formula` total × `multiplier`).
  int rollGold(DiceRoller roller) => roller.roll(formula).total * multiplier;

  /// Expected average gold value for comparing rules in multiclass characters.
  double get averageGold {
    final normalized = formula.replaceAll(' ', '').toLowerCase();
    final match = RegExp(r'^(\d*)d(\d+)([+-]\d+)?$').firstMatch(normalized);
    if (match == null) {
      return ((int.tryParse(normalized) ?? 0) * multiplier).toDouble();
    }
    final count = int.tryParse(match.group(1) ?? '') ?? 1;
    final sides = int.tryParse(match.group(2) ?? '') ?? 1;
    final mod = int.tryParse(match.group(3) ?? '') ?? 0;
    final avg = (count * (sides + 1) / 2.0) + mod;
    return avg * multiplier;
  }

  factory StartingWealthRule.fromJson(
    String groupId,
    Map<String, dynamic> json,
  ) {
    return StartingWealthRule(
      groupId: groupId,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
      formula: json['formula'] as String,
      multiplier: (json['multiplier'] as int?) ?? 1,
      display: json['display'] as String,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name_pt': namePt,
      'name_en': nameEn,
      'formula': formula,
      'multiplier': multiplier,
      'display': display,
      if (note != null) 'note': note,
    };
  }
}

/// Root model for `starting_wealth.json`.
class StartingWealthTable {
  final String currency;
  final Map<String, StartingWealthRule> groups;

  const StartingWealthTable({
    required this.currency,
    required this.groups,
  });

  StartingWealthRule? forGroup(String? groupId) =>
      groupId == null ? null : groups[groupId];

  factory StartingWealthTable.fromJson(Map<String, dynamic> json) {
    final rawGroups = (json['groups'] as Map<String, dynamic>?) ?? {};
    return StartingWealthTable(
      currency: (json['currency'] as String?) ?? 'po',
      groups: rawGroups.map(
        (id, value) => MapEntry(
          id,
          StartingWealthRule.fromJson(id, value as Map<String, dynamic>),
        ),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currency': currency,
      'groups': groups.map((k, v) => MapEntry(k, v.toJson())),
    };
  }
}
