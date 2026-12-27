import '../models/rules/multiclass_option.dart';
import '../models/rules/rules.dart';

/// XP and level progress snapshot for a single component class of a character.
class ClassXpProgress {
  /// The canonical identifier of the component class.
  final String classId;

  /// The localized display name of the component class.
  final String className;

  /// The XP allocated to this component class.
  final int xp;

  /// The current level achieved in this component class.
  final int level;

  /// The minimum XP threshold for [level].
  final int currentLevelXp;

  /// The XP threshold required for the next level, or `null` at the cap.
  final int? nextLevelXp;

  /// The fractional progress (`0.0` to `1.0`) toward [nextLevelXp].
  final double? progress;

  /// The full level progression table for this class.
  final Map<int, LevelProgressionEntry> progression;

  /// Creates a [ClassXpProgress] snapshot.
  const ClassXpProgress({
    required this.classId,
    required this.className,
    required this.xp,
    required this.level,
    required this.currentLevelXp,
    required this.nextLevelXp,
    required this.progress,
    required this.progression,
  });
}

/// Level transition for a single component class after an XP change.
class ClassLevelDelta {
  /// The canonical identifier of the component class.
  final String classId;

  /// The class level before the XP change.
  final int oldLevel;

  /// The class level after the XP change.
  final int newLevel;

  /// Creates a [ClassLevelDelta] between [oldLevel] and [newLevel].
  const ClassLevelDelta({
    required this.classId,
    required this.oldLevel,
    required this.newLevel,
  });

  /// The net number of levels gained (or lost if negative).
  int get delta => newLevel - oldLevel;
}

/// Utilities for splitting XP and evaluating level progress in multiclass characters.
class MulticlassXpService {
  /// Splits [deltaXp] evenly across [classCount] component classes.
  ///
  /// Returns the integer `share` for each class and any leftover `remainder`.
  static ({int share, int remainder}) splitXp(int deltaXp, int classCount) {
    if (classCount <= 1) return (share: deltaXp, remainder: 0);
    return (share: deltaXp ~/ classCount, remainder: deltaXp % classCount);
  }

  /// Computes per-class level deltas for a multiclass XP change.
  ///
  /// Parses component classes from [characterClassId] and splits [oldTotalXp]
  /// and [newTotalXp] evenly across them. When [allowLevelDrop] is `false`,
  /// each class level is prevented from dropping below its previous level.
  static List<ClassLevelDelta> evaluateClassLevelUps({
    required String characterClassId,
    required int oldTotalXp,
    required int newTotalXp,
    required int currentCharacterLevel,
    required Map<String, ClassRule> classes,
    bool allowLevelDrop = false,
  }) {
    final classIds = MulticlassOption.parseClassIds(characterClassId);
    if (classIds.isEmpty) return const [];

    final count = classIds.length;
    final oldShare = count > 1 ? oldTotalXp ~/ count : oldTotalXp;
    final newShare = count > 1 ? newTotalXp ~/ count : newTotalXp;

    return classIds.map((classId) {
      final rule = classes[classId];
      final oldLvl = rule?.levelForXp(oldShare) ?? currentCharacterLevel;
      var newLvl = rule?.levelForXp(newShare) ?? currentCharacterLevel;
      if (!allowLevelDrop && newLvl < oldLvl) {
        newLvl = oldLvl;
      }
      return ClassLevelDelta(
        classId: classId,
        oldLevel: oldLvl,
        newLevel: newLvl,
      );
    }).toList(growable: false);
  }

  /// Computes a [ClassXpProgress] entry for every component class in [characterClassId].
  ///
  /// Uses [perClassXp] overrides when provided, or divides [totalXp] evenly.
  /// Class names are localized according to [lang], and [fallbackLevel] is used
  /// if a class rule is missing from [classes].
  static List<ClassXpProgress> computeProgress({
    required String characterClassId,
    required int totalXp,
    required int fallbackLevel,
    required Map<String, ClassRule> classes,
    required String lang,
    Map<String, int>? perClassXp,
  }) {
    final classIds = MulticlassOption.parseClassIds(characterClassId);
    final share = classIds.length > 1 ? totalXp ~/ classIds.length : totalXp;

    return classIds.map((classId) {
      final rule = classes[classId];
      final xp = perClassXp?[classId] ?? share;
      final progression =
          rule?.levelProgression ?? const <int, LevelProgressionEntry>{};
      final sortedLevels = progression.keys.toList()..sort();

      final level = rule?.levelForXp(xp) ?? fallbackLevel;
      final currentLevelXp = progression[level]?.xp ?? 0;
      int? nextLevelXp;

      for (final lvl in sortedLevels) {
        if (lvl > level) {
          nextLevelXp = progression[lvl]!.xp;
          break;
        }
      }

      double? progress;
      if (nextLevelXp != null && nextLevelXp > currentLevelXp) {
        progress = ((xp - currentLevelXp) / (nextLevelXp - currentLevelXp))
            .clamp(0.0, 1.0);
      } else if (sortedLevels.isNotEmpty && level == sortedLevels.last) {
        progress = 1.0;
      }

      return ClassXpProgress(
        classId: classId,
        className: rule?.localizedName(lang) ?? classId,
        xp: xp,
        level: level,
        currentLevelXp: currentLevelXp,
        nextLevelXp: nextLevelXp,
        progress: progress,
        progression: progression,
      );
    }).toList();
  }
}