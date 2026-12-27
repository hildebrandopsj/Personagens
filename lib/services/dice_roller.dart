import 'dart:math';

/// Result of a parsed dice roll expression (e.g. `5d6`, `2d10+4`, `1d8+1d12`).
class DiceRollResult {
  final String formula;
  final int count;
  final int sides;
  final int modifier;
  final List<int> rolls;
  final String? breakdown;
  final int? explicitTotal;

  const DiceRollResult({
    required this.formula,
    required this.count,
    required this.sides,
    required this.modifier,
    required this.rolls,
    this.breakdown,
    this.explicitTotal,
  });

  int get diceSum => rolls.fold(0, (sum, value) => sum + value);
  int get total => explicitTotal ?? (diceSum + modifier);

  @override
  String toString() {
    if (breakdown != null) {
      return '$formula => $breakdown = $total';
    }
    final modText = switch (modifier) {
      > 0 => ' + $modifier',
      < 0 => ' - ${modifier.abs()}',
      _ => '',
    };
    return '$formula => [${rolls.join(', ')}]$modText = $total';
  }
}

/// Result of an AD&D 2e roll-under proficiency/ability check (`1d20 <= target`).
class AbilityCheckResult {
  final int roll;
  final int targetScore;
  final int modifier;

  const AbilityCheckResult({
    required this.roll,
    required this.targetScore,
    required this.modifier,
  });

  int get effectiveTarget => targetScore + modifier;
  bool get success => roll <= effectiveTarget;
}

/// Flexible RPG dice roller supporting `NdS`, `NdS+M`, `NdS-M`, `dS`, and
/// compound expressions like `1d8+1d12`.
class DiceRoller {
  static final RegExp _formulaPattern = RegExp(
    r'^\s*(\d*)\s*[dD]\s*(\d+)\s*([+-]\s*\d+)?\s*$',
  );

  static final RegExp _diceTermPattern = RegExp(
    r'^([+-])?\s*(\d*)\s*[dD]\s*(\d+)\s*$',
  );

  final Random _random;

  DiceRoller({Random? random}) : _random = random ?? Random();

  /// Rolls a formula such as `"3d6"`, `"2d10+4"`, `"1d8-1"`, `"d20"`, or
  /// compound formulas like `"1d8+1d12"`.
  ///
  /// Throws a [FormatException] when [formula] cannot be parsed.
  DiceRollResult roll(String formula) {
    final trimmed = formula.trim();
    final match = _formulaPattern.firstMatch(trimmed);
    if (match != null) {
      final countRaw = match.group(1);
      final count = (countRaw == null || countRaw.isEmpty)
          ? 1
          : int.parse(countRaw);
      final sides = int.parse(match.group(2)!);
      final modRaw = match.group(3)?.replaceAll(' ', '');
      final modifier = modRaw == null ? 0 : int.parse(modRaw);

      if (count <= 0 || sides <= 0) {
        throw FormatException(
          'Quantidade e lados devem ser maiores que zero: "$formula".',
        );
      }

      final rolls = List<int>.generate(
        count,
        (_) => _random.nextInt(sides) + 1,
        growable: false,
      );

      return DiceRollResult(
        formula: trimmed,
        count: count,
        sides: sides,
        modifier: modifier,
        rolls: rolls,
      );
    }

    return _rollCompound(trimmed);
  }

  DiceRollResult _rollCompound(String formula) {
    if (formula.isEmpty) {
      throw FormatException('Fórmula de dados inválida: "$formula".');
    }

    final normalized = formula.replaceAll(' ', '').replaceAll('-', '+-');
    final terms = normalized.split('+').where((t) => t.isNotEmpty).toList();
    if (terms.isEmpty) {
      throw FormatException('Fórmula de dados inválida: "$formula".');
    }

    final allRolls = <int>[];
    final breakdownParts = <String>[];
    var total = 0;
    var primaryCount = 0;
    var primarySides = 0;
    var modifierSum = 0;
    var hasDiceTerm = false;

    for (final term in terms) {
      final diceMatch = _diceTermPattern.firstMatch(term);
      if (diceMatch != null) {
        hasDiceTerm = true;
        final sign = diceMatch.group(1) == '-' ? -1 : 1;
        final countRaw = diceMatch.group(2);
        final count = (countRaw == null || countRaw.isEmpty)
            ? 1
            : int.parse(countRaw);
        final sides = int.parse(diceMatch.group(3)!);

        if (count <= 0 || sides <= 0) {
          throw FormatException(
            'Quantidade e lados devem ser maiores que zero: "$formula".',
          );
        }

        if (primarySides == 0) {
          primaryCount = count;
          primarySides = sides;
        }

        final termRolls = List<int>.generate(
          count,
          (_) => _random.nextInt(sides) + 1,
          growable: false,
        );
        allRolls.addAll(termRolls);

        final termSum = termRolls.fold(0, (a, b) => a + b) * sign;
        total += termSum;

        final prefix = sign < 0 ? '-' : (breakdownParts.isEmpty ? '' : '+');
        breakdownParts.add('$prefix[${termRolls.join(', ')}]');
      } else {
        final constant = int.tryParse(term);
        if (constant == null) {
          throw FormatException('Fórmula de dados inválida: "$formula".');
        }
        modifierSum += constant;
        total += constant;
        final prefix =
            constant >= 0 && breakdownParts.isNotEmpty ? '+' : '';
        breakdownParts.add('$prefix$constant');
      }
    }

    if (!hasDiceTerm) {
      throw FormatException('Fórmula de dados inválida: "$formula".');
    }

    return DiceRollResult(
      formula: formula,
      count: primaryCount,
      sides: primarySides,
      modifier: modifierSum,
      rolls: List.unmodifiable(allRolls),
      breakdown: breakdownParts.join(' '),
      explicitTotal: total,
    );
  }

  /// Rolls a single die with [sides] faces (`1..sides`).
  int rollDie(int sides) {
    if (sides <= 0) {
      throw ArgumentError.value(sides, 'sides', 'Must be positive.');
    }
    return _random.nextInt(sides) + 1;
  }

  int rollD20() => rollDie(20);

  /// Rolls a percentile die (`1..100`).
  int rollPercentile() => rollDie(100);

  /// Performs an AD&D 2e roll-under proficiency/ability check (`1d20 <= score + modifier`).
  AbilityCheckResult checkAgainst(int targetScore, {int modifier = 0}) {
    return AbilityCheckResult(
      roll: rollD20(),
      targetScore: targetScore,
      modifier: modifier,
    );
  }

  /// Rolls a base integer plus a dice variation formula (e.g. age, height, weight).
  DiceRollResult rollWithBase(int base, String variationFormula) {
    final inner = roll(variationFormula);
    return DiceRollResult(
      formula: '$base + ${inner.formula}',
      count: inner.count,
      sides: inner.sides,
      modifier: inner.modifier + base,
      rolls: inner.rolls,
    );
  }
}