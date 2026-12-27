/// One row of an AD&D 2e attack matrix mapping an Armor Class to the d20 roll needed.
class AttackMatrixRow {
  final int armorClass;

  /// Raw roll required (`effectiveThac0 - armorClass`).
  final int targetRoll;

  const AttackMatrixRow({
    required this.armorClass,
    required this.targetRoll,
  });

  /// Natural 1 always misses, natural 20 always hits in AD&D 2e.
  bool get isAutoMissOnly => targetRoll > 20;
  bool get isGuaranteedExceptOne => targetRoll <= 2;

  /// Clamped display value for the d20 roll (2..20), noting auto-hit/miss rules.
  int get clampedRoll => targetRoll.clamp(2, 20);
}

/// Pure AD&D 2e combat calculators (THAC0, attack matrices, and Armor Class).
abstract final class CombatCalculator {
  /// Computes the effective THAC0 for a specific weapon.
  ///
  /// Positive bonuses (e.g. Strength `hitProb`, magic `+1`, specialization)
  /// reduce THAC0 because lower rolls are better.
  static int calculateWeaponThac0({
    required int baseThac0,
    int abilityHitAdj = 0,
    int weaponMagicBonus = 0,
    int specializationBonus = 0,
    int miscBonus = 0,
  }) {
    return baseThac0 -
        abilityHitAdj -
        weaponMagicBonus -
        specializationBonus -
        miscBonus;
  }

  /// Generates the attack matrix from [maxAc] (`10`) down to [minAc] (`-10`).
  static List<AttackMatrixRow> buildAttackMatrix({
    required int thac0,
    int abilityHitAdj = 0,
    int weaponMagicBonus = 0,
    int specializationBonus = 0,
    int miscBonus = 0,
    int maxAc = 10,
    int minAc = -10,
  }) {
    final effectiveThac0 = calculateWeaponThac0(
      baseThac0: thac0,
      abilityHitAdj: abilityHitAdj,
      weaponMagicBonus: weaponMagicBonus,
      specializationBonus: specializationBonus,
      miscBonus: miscBonus,
    );

    final rows = <AttackMatrixRow>[];
    for (var ac = maxAc; ac >= minAc; ac--) {
      rows.add(AttackMatrixRow(
        armorClass: ac,
        targetRoll: effectiveThac0 - ac,
      ));
    }
    return List.unmodifiable(rows);
  }

  /// Computes effective AD&D 2e Armor Class (lower is better).
  ///
  /// Note that [dexterityDefensiveAdj] follows the sign convention stored in
  /// `assets/data/dexterity.json` (e.g., `-4` for DEX 18, `+5` for DEX 1).
  static int calculateArmorClass({
    required int baseArmorAc,
    int shieldBonus = 0,
    int armorMagicBonus = 0,
    int dexterityDefensiveAdj = 0,
    int miscAcModifier = 0,
  }) {
    return baseArmorAc -
        shieldBonus -
        armorMagicBonus +
        dexterityDefensiveAdj +
        miscAcModifier;
  }
}
