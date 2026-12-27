/// Level column header inside `turn_undead.json`.
class TurnUndeadColumn {
  final String label;
  final int minLevel;
  final int? maxLevel;

  const TurnUndeadColumn({
    required this.label,
    required this.minLevel,
    required this.maxLevel,
  });

  bool matchesLevel(int effectiveLevel) =>
      effectiveLevel >= minLevel &&
      (maxLevel == null || effectiveLevel <= maxLevel!);

  factory TurnUndeadColumn.fromJson(Map<String, dynamic> json) {
    return TurnUndeadColumn(
      label: json['label'] as String,
      minLevel: json['min_level'] as int,
      maxLevel: json['max_level'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'min_level': minLevel,
      'max_level': maxLevel,
    };
  }
}

/// One undead row inside `turn_undead.json`.
class TurnUndeadRow {
  final String id;
  final String namePt;
  final String nameEn;
  final List<String> results;

  const TurnUndeadRow({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.results,
  });

  String localizedName(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? nameEn : namePt;

  factory TurnUndeadRow.fromJson(Map<String, dynamic> json) {
    return TurnUndeadRow(
      id: json['id'] as String,
      namePt: json['name_pt'] as String,
      nameEn: json['name_en'] as String,
      results: (json['results'] as List<dynamic>)
          .map((e) => e as String)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_pt': namePt,
      'name_en': nameEn,
      'results': results,
    };
  }
}

/// Root model for `turn_undead.json` (Poder da Fé).
class TurnUndeadTable {
  final List<TurnUndeadColumn> columns;
  final int paladinLevelOffset;
  final int paladinMinLevel;
  final List<TurnUndeadRow> rows;

  const TurnUndeadTable({
    required this.columns,
    required this.paladinLevelOffset,
    required this.paladinMinLevel,
    required this.rows,
  });

  /// Returns the effective turning level for [classId], or `null` if the
  /// class cannot turn undead at [level].
  int? effectiveLevelFor(String classId, int level) {
    if (classId == 'Cleric' && level >= 1) return level;
    if (classId == 'Paladin' && level >= paladinMinLevel) {
      return (level + paladinLevelOffset).clamp(1, 99);
    }
    return null;
  }

  /// Resolves the column index matching [effectiveLevel].
  int? columnIndexFor(int effectiveLevel) {
    for (var i = 0; i < columns.length; i++) {
      if (columns[i].matchesLevel(effectiveLevel)) return i;
    }
    return null;
  }

  /// Returns `(row, result)` pairs for [classId] at [level], or empty if unavailable.
  List<({TurnUndeadRow row, String result})> entriesFor(
    String classId,
    int level,
  ) {
    final effective = effectiveLevelFor(classId, level);
    if (effective == null) return const [];
    final colIndex = columnIndexFor(effective);
    if (colIndex == null) return const [];

    return rows
        .map((row) => (row: row, result: row.results[colIndex]))
        .toList(growable: false);
  }

  factory TurnUndeadTable.fromJson(Map<String, dynamic> json) {
    return TurnUndeadTable(
      columns: (json['level_columns'] as List<dynamic>)
          .map((e) => TurnUndeadColumn.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      paladinLevelOffset: (json['paladin_level_offset'] as int?) ?? -2,
      paladinMinLevel: (json['paladin_min_level'] as int?) ?? 3,
      rows: (json['rows'] as List<dynamic>)
          .map((e) => TurnUndeadRow.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'level_columns': columns.map((e) => e.toJson()).toList(growable: false),
      'paladin_level_offset': paladinLevelOffset,
      'paladin_min_level': paladinMinLevel,
      'rows': rows.map((e) => e.toJson()).toList(growable: false),
    };
  }
}
