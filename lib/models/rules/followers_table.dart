/// Single percentile roll entry in a followers table.
class FollowerEntry {
  final String roll;
  final String description;
  final bool unique;

  const FollowerEntry({
    required this.roll,
    required this.description,
    this.unique = false,
  });

  /// Returns `true` if a `d100` [value] (1..100, where `00` equals `100`) matches [roll].
  bool matchesRoll(int value) {
    final normalized = roll.trim();
    if (normalized == '00' || normalized == '100') {
      return value == 0 || value == 100;
    }
    if (normalized.contains('-')) {
      final parts = normalized.split('-');
      final min = int.tryParse(parts[0].trim());
      final max = int.tryParse(parts[1].trim());
      if (min != null && max != null) {
        return value >= min && value <= max;
      }
      return false;
    }
    return int.tryParse(normalized) == value;
  }

  factory FollowerEntry.fromJson(Map<String, dynamic> json) {
    return FollowerEntry(
      roll: json['roll'] as String,
      description: json['description'] as String,
      unique: (json['unique'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'roll': roll,
      'description': description,
      'unique': unique,
    };
  }
}

/// Sub-tables for Fighter followers (Table 16).
class FighterFollowersRule {
  final List<FollowerEntry> leader;
  final List<FollowerEntry> troops;
  final List<FollowerEntry> eliteUnit;

  const FighterFollowersRule({
    required this.leader,
    required this.troops,
    required this.eliteUnit,
  });

  factory FighterFollowersRule.fromJson(Map<String, dynamic> json) {
    List<FollowerEntry> parseList(String key) => (json[key] as List<dynamic>)
        .map((e) => FollowerEntry.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    return FighterFollowersRule(
      leader: parseList('leader'),
      troops: parseList('troops'),
      eliteUnit: parseList('elite_unit'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'leader': leader.map((e) => e.toJson()).toList(growable: false),
      'troops': troops.map((e) => e.toJson()).toList(growable: false),
      'elite_unit': eliteUnit.map((e) => e.toJson()).toList(growable: false),
    };
  }
}

/// Follower table for Rangers (Table 19).
class RangerFollowersRule {
  final List<FollowerEntry> followers;
  final List<String> notes;

  const RangerFollowersRule({
    required this.followers,
    this.notes = const [],
  });

  FollowerEntry? lookup(int roll) {
    for (final entry in followers) {
      if (entry.matchesRoll(roll)) return entry;
    }
    return null;
  }

  factory RangerFollowersRule.fromJson(Map<String, dynamic> json) {
    final rawFollowers = json['followers'] as List<dynamic>;
    final rawNotes = (json['notes'] as List<dynamic>?) ?? [];

    return RangerFollowersRule(
      followers: rawFollowers
          .map((e) => FollowerEntry.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      notes: rawNotes.map((e) => e as String).toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'followers': followers.map((e) => e.toJson()).toList(growable: false),
      if (notes.isNotEmpty) 'notes': notes,
    };
  }
}

/// Root model for `followers.json`.
class FollowersTable {
  final FighterFollowersRule? fighter;
  final RangerFollowersRule? ranger;

  const FollowersTable({this.fighter, this.ranger});

  factory FollowersTable.fromJson(Map<String, dynamic> json) {
    return FollowersTable(
      fighter: json['Fighter'] is Map<String, dynamic>
          ? FighterFollowersRule.fromJson(
              json['Fighter'] as Map<String, dynamic>,
            )
          : null,
      ranger: json['Ranger'] is Map<String, dynamic>
          ? RangerFollowersRule.fromJson(json['Ranger'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (fighter != null) 'Fighter': fighter!.toJson(),
      if (ranger != null) 'Ranger': ranger!.toJson(),
    };
  }
}
