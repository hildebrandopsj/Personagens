import 'dice_roller.dart';

/// Classic AD&D 2e PHB ability score generation methods.
enum AbilityRollMethod {
  /// Method I: Roll 3d6 straight down in order (STR, DEX, CON, INT, WIS, CHA).
  method1ThreeD6InOrder,

  /// Method II: Roll 3d6 twice per ability in order and keep the higher result.
  method2BestOfTwoThreeD6,

  /// Method III: Roll 3d6 six times and assign freely to any ability.
  method3ThreeD6Assign,

  /// Method IV: Roll 3d6 twelve times, keep the highest six, and assign freely.
  method4BestSixOfTwelve,

  /// Method V: Roll 4d6, drop the lowest die, six times, and assign freely.
  method5FourD6DropLowest;

  bool get isInOrder =>
      this == AbilityRollMethod.method1ThreeD6InOrder ||
      this == AbilityRollMethod.method2BestOfTwoThreeD6;

  bool get requiresAssignment => !isInOrder;
}

/// One rolled ability score along with a human-readable dice breakdown.
class GeneratedAbilityRoll {
  final int value;
  final List<int> dice;
  final String detail;

  const GeneratedAbilityRoll({
    required this.value,
    required this.dice,
    required this.detail,
  });
}

/// Output of rolling a full set of 6 ability scores using [AbilityRollMethod].
class AbilityGenerationResult {
  final AbilityRollMethod method;
  final List<GeneratedAbilityRoll> rolls;

  /// Optional extra discarded rolls (e.g. lowest 6 in Method IV) for transparency.
  final List<int> discardedTotals;

  const AbilityGenerationResult({
    required this.method,
    required this.rolls,
    this.discardedTotals = const [],
  });
}

/// Generates AD&D 2e ability scores and exceptional Strength percentiles.
class AbilityGenerator {
  static const List<String> abilityOrder = [
    'strength',
    'dexterity',
    'constitution',
    'intelligence',
    'wisdom',
    'charisma',
  ];

  final DiceRoller _roller;

  AbilityGenerator({DiceRoller? roller}) : _roller = roller ?? DiceRoller();

  AbilityGenerationResult generate(AbilityRollMethod method) {
    return switch (method) {
      AbilityRollMethod.method1ThreeD6InOrder => _rollMethod1(),
      AbilityRollMethod.method2BestOfTwoThreeD6 => _rollMethod2(),
      AbilityRollMethod.method3ThreeD6Assign => _rollMethod3(),
      AbilityRollMethod.method4BestSixOfTwelve => _rollMethod4(),
      AbilityRollMethod.method5FourD6DropLowest => _rollMethod5(),
    };
  }

  /// Rolls percentile `1..100` for exceptional Strength (`18/xx`, where `100` is `18/00`).
  int rollExceptionalStrength() => _roller.rollPercentile();

  GeneratedAbilityRoll _roll3d6() {
    final result = _roller.roll('3d6');
    return GeneratedAbilityRoll(
      value: result.total,
      dice: result.rolls,
      detail: '[${result.rolls.join(', ')}] = ${result.total}',
    );
  }

  AbilityGenerationResult _rollMethod1() {
    final rolls = List<GeneratedAbilityRoll>.generate(6, (_) => _roll3d6());
    return AbilityGenerationResult(
      method: AbilityRollMethod.method1ThreeD6InOrder,
      rolls: rolls,
    );
  }

  AbilityGenerationResult _rollMethod2() {
    final rolls = List<GeneratedAbilityRoll>.generate(6, (_) {
      final first = _roller.roll('3d6');
      final second = _roller.roll('3d6');
      final best = first.total >= second.total ? first : second;
      return GeneratedAbilityRoll(
        value: best.total,
        dice: best.rolls,
        detail:
            '(${first.total} / ${second.total}) → [${best.rolls.join(', ')}] = ${best.total}',
      );
    });
    return AbilityGenerationResult(
      method: AbilityRollMethod.method2BestOfTwoThreeD6,
      rolls: rolls,
    );
  }

  AbilityGenerationResult _rollMethod3() {
    final rolls = List<GeneratedAbilityRoll>.generate(6, (_) => _roll3d6());
    return AbilityGenerationResult(
      method: AbilityRollMethod.method3ThreeD6Assign,
      rolls: rolls,
    );
  }

  AbilityGenerationResult _rollMethod4() {
    final all = List<GeneratedAbilityRoll>.generate(12, (_) => _roll3d6())
      ..sort((a, b) => b.value.compareTo(a.value));
    final kept = all.take(6).toList(growable: false);
    final discarded = all.skip(6).map((r) => r.value).toList(growable: false);
    return AbilityGenerationResult(
      method: AbilityRollMethod.method4BestSixOfTwelve,
      rolls: kept,
      discardedTotals: discarded,
    );
  }

  AbilityGenerationResult _rollMethod5() {
    final rolls = List<GeneratedAbilityRoll>.generate(6, (_) {
      final result = _roller.roll('4d6');
      final sorted = [...result.rolls]..sort();
      final dropped = sorted.first;
      final keptTotal = sorted.skip(1).fold(0, (sum, v) => sum + v);
      return GeneratedAbilityRoll(
        value: keptTotal,
        dice: result.rolls,
        detail: '[${result.rolls.join(', ')}] (-$dropped) = $keptTotal',
      );
    });
    return AbilityGenerationResult(
      method: AbilityRollMethod.method5FourD6DropLowest,
      rolls: rolls,
    );
  }
}
