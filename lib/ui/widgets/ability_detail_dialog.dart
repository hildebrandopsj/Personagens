import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/character/character.dart';
import '../../models/rules/rules.dart';
import '../../providers/character_providers.dart';
import '../../providers/rules_providers.dart';
import '../../services/ability_generator.dart';

/// Shows every rule-table detail for an ability score and allows manual edits.
class AbilityDetailDialog extends ConsumerStatefulWidget {
  final String abilityKey;

  const AbilityDetailDialog({
    super.key,
    required this.abilityKey,
  });

  static Future<void> show(BuildContext context, String abilityKey) {
    return showDialog<void>(
      context: context,
      builder: (_) => AbilityDetailDialog(abilityKey: abilityKey),
    );
  }

  @override
  ConsumerState<AbilityDetailDialog> createState() =>
      _AbilityDetailDialogState();
}

class _AbilityDetailDialogState extends ConsumerState<AbilityDetailDialog> {
  late AbilityScores _scores;

  @override
  void initState() {
    super.initState();
    _scores = ref.read(characterProvider).abilities;
  }

  String _signed(int v) => v >= 0 ? '+$v' : '$v';

  int _currentValue() => _scores.asMap()[widget.abilityKey] ?? 10;

  void _updateValue(int next) {
    final clamped = next.clamp(1, 25);
    setState(() {
      _scores = switch (widget.abilityKey) {
        'strength' => _scores.copyWith(
            strength: clamped,
            clearExceptionalStrength: clamped != 18,
          ),
        'dexterity' => _scores.copyWith(dexterity: clamped),
        'constitution' => _scores.copyWith(constitution: clamped),
        'intelligence' => _scores.copyWith(intelligence: clamped),
        'wisdom' => _scores.copyWith(wisdom: clamped),
        'charisma' => _scores.copyWith(charisma: clamped),
        _ => _scores,
      };
    });
  }

  void _rollExceptional() {
    final generator = AbilityGenerator(roller: ref.read(diceRollerProvider));
    final rolled = generator.rollExceptionalStrength();
    setState(() {
      _scores = _scores.copyWith(strength: 18, exceptionalStrength: rolled);
    });
  }

  String _title(AppLocalizations l10n) {
    return switch (widget.abilityKey) {
      'strength' => l10n.attrStrength,
      'dexterity' => l10n.attrDexterity,
      'constitution' => l10n.attrConstitution,
      'intelligence' => l10n.attrIntelligence,
      'wisdom' => l10n.attrWisdom,
      'charisma' => l10n.attrCharisma,
      _ => widget.abilityKey,
    };
  }

  List<_DetailRow> _buildRows(
    AppLocalizations l10n,
    RulesBundle rules,
    int score,
  ) {
    switch (widget.abilityKey) {
      case 'strength':
        final entry = rules.abilities.lookupStrength(
          score,
          exceptional: _scores.exceptionalStrength,
        );
        if (entry == null) return const [];
        return [
          _DetailRow(l10n.abilityHitProb, _signed(entry.hitProb)),
          _DetailRow(l10n.abilityDamageAdj, _signed(entry.damageAdj)),
          _DetailRow(
            l10n.abilityWeightAllowance,
            '${entry.weightAllowance.toStringAsFixed(1)} kg',
          ),
          _DetailRow(
            l10n.abilityMaxPress,
            '${entry.maxPress.toStringAsFixed(1)} kg',
          ),
          _DetailRow(l10n.abilityOpenDoors, entry.openDoors),
          _DetailRow(l10n.abilityBendBars, '${entry.bendBars}%'),
          if (entry.notes.isNotEmpty) _DetailRow(l10n.notesLabel, entry.notes),
        ];
      case 'dexterity':
        final entry = rules.abilities.lookupDexterity(score);
        if (entry == null) return const [];
        return [
          _DetailRow(l10n.abilityReactionAdj, _signed(entry.reactionAdj)),
          _DetailRow(l10n.abilityMissileAdj, _signed(entry.missileAttackAdj)),
          _DetailRow(l10n.abilityDefensiveAdj, _signed(entry.defensiveAdj)),
        ];
      case 'constitution':
        final entry = rules.abilities.lookupConstitution(score);
        if (entry == null) return const [];
        return [
          _DetailRow(l10n.abilityHpAdj, _signed(entry.hpAdj)),
          _DetailRow(l10n.abilityHpAdjWarrior, _signed(entry.hpAdjWarrior)),
          _DetailRow(l10n.abilitySystemShock, '${entry.systemShock}%'),
          _DetailRow(
            l10n.abilityResurrection,
            '${entry.resurrectionSurvival}%',
          ),
          _DetailRow(l10n.abilityPoisonSave, _signed(entry.poisonSaveAdj)),
          _DetailRow(l10n.abilityRegeneration, entry.regeneration),
          _DetailRow(l10n.abilityMinHpRoll, '${entry.minHpRoll}'),
        ];
      case 'intelligence':
        final entry = rules.abilities.lookupIntelligence(score);
        if (entry == null) return const [];
        return [
          _DetailRow(l10n.abilityLanguages, '${entry.numLanguages}'),
          _DetailRow(
            l10n.abilityMaxSpellLevel,
            entry.maxSpellLevel == 0
                ? '—'
                : l10n.circlePrefix(entry.maxSpellLevel),
          ),
          _DetailRow(
            l10n.abilityLearnSpell,
            entry.chanceToLearnSpell == 0
                ? '—'
                : '${entry.chanceToLearnSpell}%',
          ),
          _DetailRow(
            l10n.abilityMaxSpellsPerLevel,
            entry.maxSpellsPerLevel >= 999
                ? l10n.abilityAll
                : entry.maxSpellsPerLevel == 0
                    ? '—'
                    : '${entry.maxSpellsPerLevel}',
          ),
          _DetailRow(
            l10n.abilityIllusionImmunity,
            entry.illusionImmunity == 0
                ? '—'
                : l10n.circlePrefix(entry.illusionImmunity),
          ),
        ];
      case 'wisdom':
        final entry = rules.abilities.lookupWisdom(score);
        if (entry == null) return const [];
        return [
          _DetailRow(l10n.abilityMagicDefense, _signed(entry.magicDefenseAdj)),
          _DetailRow(
            l10n.abilityBonusSpells,
            entry.bonusSpells.isEmpty
                ? l10n.abilityNone
                : entry.bonusSpells.map((c) => l10n.circlePrefix(c)).join(', '),
          ),
          _DetailRow(l10n.abilitySpellFailure, '${entry.spellFailureChance}%'),
          _DetailRow(
            l10n.abilitySpellImmunity,
            entry.spellImmunity.isEmpty
                ? l10n.abilityNone
                : entry.spellImmunity.join(', '),
          ),
        ];
      case 'charisma':
        final entry = rules.abilities.lookupCharisma(score);
        if (entry == null) return const [];
        return [
          _DetailRow(l10n.abilityMaxHenchmen, '${entry.maxHenchmen}'),
          _DetailRow(l10n.abilityLoyaltyBase, _signed(entry.loyaltyBase)),
          _DetailRow(l10n.abilityReactionAdj, _signed(entry.reactionAdj)),
        ];
      default:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;

    if (rules == null) {
      return const AlertDialog(
        content: Center(child: CircularProgressIndicator()),
      );
    }

    final score = _currentValue();
    final race = rules.races[character.raceId];
    final limit = race?.limits[widget.abilityKey];
    final isHalfling = character.raceId == 'Halfling';
    final displayScore = widget.abilityKey == 'strength'
        ? _scores.formattedStrength
        : '$score';
    final rows = _buildRows(l10n, rules, score);

    return AlertDialog(
      title: Text(_title(l10n)),
      content: SingleChildScrollView(
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: score > 1 ? () => _updateValue(score - 1) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      displayScore,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: score < 25 ? () => _updateValue(score + 1) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              if (limit != null && !limit.allows(score)) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.raceLimitWarning(limit.min, limit.max),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              if (widget.abilityKey == 'strength' && score == 18) ...[
                const SizedBox(height: 12),
                if (isHalfling)
                  Text(
                    l10n.halflingNoExceptionalStr,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: _rollExceptional,
                        icon: const Icon(Icons.casino),
                        label: Text(l10n.rollExceptionalStr),
                      ),
                      if (_scores.exceptionalStrength != null)
                        TextButton(
                          onPressed: () => setState(() {
                            _scores = _scores.copyWith(
                              clearExceptionalStrength: true,
                            );
                          }),
                          child: const Text('18'),
                        ),
                    ],
                  ),
              ],
              const SizedBox(height: 12),
              const Divider(),
              ...rows.map(
                (row) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          row.label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Text(
                          row.value,
                          textAlign: TextAlign.right,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            ref.read(characterProvider.notifier).updateAbilities(_scores);
            Navigator.of(context).pop();
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _DetailRow {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);
}
