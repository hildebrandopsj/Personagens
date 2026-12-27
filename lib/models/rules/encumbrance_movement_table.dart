/// One load threshold step from Table 48 (`maxWeightKg` → `movementBase`).
class EncumbranceStep {
  final double maxWeightKg;
  final int movementBase;

  const EncumbranceStep({
    required this.maxWeightKg,
    required this.movementBase,
  });
}

/// Root model for `encumbrance_movement.json` (Table 48: Modified Movement by Load).
class EncumbranceMovementTable {
  final List<int> move12;
  final List<int> move6;
  final Map<String, List<double?>> rows;

  const EncumbranceMovementTable({
    required this.move12,
    required this.move6,
    required this.rows,
  });

  List<int> _columnsFor(int baseMove) => baseMove <= 6 ? move6 : move12;

  /// Returns all non-null `(maxWeightKg, movementBase)` steps for [strengthKey].
  List<EncumbranceStep> stepsFor({
    required String? strengthKey,
    required int baseMove,
  }) {
    if (strengthKey == null) return const [];
    final row = rows[strengthKey];
    if (row == null) return const [];
    final columns = _columnsFor(baseMove);
    final result = <EncumbranceStep>[];
    for (var i = 0; i < row.length && i < columns.length; i++) {
      final weight = row[i];
      if (weight != null) {
        result.add(EncumbranceStep(maxWeightKg: weight, movementBase: columns[i]));
      }
    }
    return result;
  }

  /// Resolves the exact modified movement rate for [carriedWeightKg] using Table 48.
  ///
  /// Returns `null` when [strengthKey] is not present in Table 48 (e.g. STR 1 or 19+),
  /// allowing the caller to fall back to Strength weight allowance / max press.
  int? lookupMovementBase({
    required String? strengthKey,
    required int baseMove,
    required double carriedWeightKg,
  }) {
    final steps = stepsFor(strengthKey: strengthKey, baseMove: baseMove);
    if (steps.isEmpty) return null;
    for (final step in steps) {
      if (carriedWeightKg <= step.maxWeightKg) {
        return step.movementBase;
      }
    }
    return 1;
  }

  factory EncumbranceMovementTable.fromJson(Map<String, dynamic> json) {
    final raw12 = json['move_12'] as List<dynamic>;
    final raw6 = json['move_6'] as List<dynamic>;
    final rawRows = json['rows'] as Map<String, dynamic>;

    return EncumbranceMovementTable(
      move12: raw12.map((e) => e as int).toList(growable: false),
      move6: raw6.map((e) => e as int).toList(growable: false),
      rows: rawRows.map(
        (key, list) => MapEntry(
          key,
          (list as List<dynamic>)
              .map((e) => e == null ? null : (e as num).toDouble())
              .toList(growable: false),
        ),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'move_12': move12,
      'move_6': move6,
      'rows': rows,
    };
  }
}
