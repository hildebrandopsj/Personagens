import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/character/character.dart';
import '../../providers/character_providers.dart';
import '../../providers/locale_provider.dart';
import '../../providers/rules_providers.dart';
import '../../services/ability_generator.dart';

/// Dialog allowing players to roll and assign ability scores using classic AD&D 2e methods.
class AbilityRollerDialog extends ConsumerStatefulWidget {
  const AbilityRollerDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const AbilityRollerDialog(),
    );
  }

  @override
  ConsumerState<AbilityRollerDialog> createState() =>
      _AbilityRollerDialogState();
}

class _AbilityRollerDialogState extends ConsumerState<AbilityRollerDialog> {
  AbilityRollMethod _method = AbilityRollMethod.method5FourD6DropLowest;
  late AbilityGenerationResult _result;

  /// Maps each ability key to an index in `_result.rolls`.
  late List<int> _assignments;
  bool _applyRacialModifiers = true;
  int? _exceptionalStrength;

  @override
  void initState() {
    super.initState();
    final generator = AbilityGenerator(roller: ref.read(diceRollerProvider));
    _result = generator.generate(_method);
    _assignments = List<int>.generate(6, (i) => i);
  }

  void _rollAll() {
    final generator = AbilityGenerator(roller: ref.read(diceRollerProvider));
    final generated = generator.generate(_method);
    setState(() {
      _result = generated;
      _assignments = List<int>.generate(6, (i) => i);
      _exceptionalStrength = null;
    });
  }

  String _methodLabel(AppLocalizations l10n, AbilityRollMethod method) {
    return switch (method) {
      AbilityRollMethod.method1ThreeD6InOrder => l10n.method1Label,
      AbilityRollMethod.method2BestOfTwoThreeD6 => l10n.method2Label,
      AbilityRollMethod.method3ThreeD6Assign => l10n.method3Label,
      AbilityRollMethod.method4BestSixOfTwelve => l10n.method4Label,
      AbilityRollMethod.method5FourD6DropLowest => l10n.method5Label,
    };
  }

  String _abilityLabel(AppLocalizations l10n, String key) {
    return switch (key) {
      'strength' => l10n.attrStrength,
      'dexterity' => l10n.attrDexterity,
      'constitution' => l10n.attrConstitution,
      'intelligence' => l10n.attrIntelligence,
      'wisdom' => l10n.attrWisdom,
      'charisma' => l10n.attrCharisma,
      _ => key,
    };
  }

  void _assignSlot(int abilityIndex, int newSlotIndex) {
    setState(() {
      final previousSlot = _assignments[abilityIndex];
      final existingAbilityIndex = _assignments.indexOf(newSlotIndex);
      _assignments[abilityIndex] = newSlotIndex;
      if (existingAbilityIndex != -1 && existingAbilityIndex != abilityIndex) {
        _assignments[existingAbilityIndex] = previousSlot;
      }
      if (_finalValueFor(0) != 18) {
        _exceptionalStrength = null;
      }
    });
  }

  int _rawValueFor(int abilityIndex) => _result.rolls[_assignments[abilityIndex]].value;

  int _racialModFor(int abilityIndex) {
    if (!_applyRacialModifiers) return 0;
    final rules = ref.read(rulesBundleProvider).value;
    final raceId = ref.read(characterProvider).raceId;
    final race = rules?.races[raceId];
    return race?.modifierFor(AbilityGenerator.abilityOrder[abilityIndex]) ?? 0;
  }

  int _finalValueFor(int abilityIndex) =>
      (_rawValueFor(abilityIndex) + _racialModFor(abilityIndex)).clamp(1, 25);

  AbilityScores _buildRawScores() {
    final rawStr = _rawValueFor(0);
    return AbilityScores(
      strength: rawStr,
      exceptionalStrength:
          _finalValueFor(0) == 18 ? _exceptionalStrength : null,
      dexterity: _rawValueFor(1),
      constitution: _rawValueFor(2),
      intelligence: _rawValueFor(3),
      wisdom: _rawValueFor(4),
      charisma: _rawValueFor(5),
    );
  }

  AbilityScores _buildPreviewScores() {
    final finalStr = _finalValueFor(0);
    return AbilityScores(
      strength: finalStr,
      exceptionalStrength: finalStr == 18 ? _exceptionalStrength : null,
      dexterity: _finalValueFor(1),
      constitution: _finalValueFor(2),
      intelligence: _finalValueFor(3),
      wisdom: _finalValueFor(4),
      charisma: _finalValueFor(5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.watch(localeProvider).languageCode;
    final theme = Theme.of(context);
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;
    final isHalfling = character.raceId == 'Halfling';
    final finalScores = _buildPreviewScores();
    final currentClass = rules?.classes[character.classId];
    final meetsClass = currentClass?.meetsRequirements(finalScores.asMap());
    final canRollExceptional = finalScores.strength == 18 && !isHalfling;

    return AlertDialog(
      title: Text(l10n.rollAbilitiesTitle),
      content: SingleChildScrollView(
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<AbilityRollMethod>(
                initialValue: _method,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.rollMethodLabel,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                items: AbilityRollMethod.values
                    .map(
                      (method) => DropdownMenuItem(
                        value: method,
                        child: Text(
                          _methodLabel(l10n, method),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  _method = value;
                  _rollAll();
                },
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _rollAll,
                icon: const Icon(Icons.casino),
                label: Text(l10n.rollAbilitiesButton),
              ),
              if (_result.discardedTotals.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  l10n.discardedRollsLabel(_result.discardedTotals.join(', ')),
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.applyRacialModifiers),
                value: _applyRacialModifiers,
                onChanged: (value) => setState(() {
                  _applyRacialModifiers = value;
                  if (_finalValueFor(0) != 18) {
                    _exceptionalStrength = null;
                  }
                }),
              ),
              const Divider(),
              for (var i = 0; i < 6; i++)
                _buildAbilityRow(
                  context,
                  l10n,
                  abilityIndex: i,
                  abilityKey: AbilityGenerator.abilityOrder[i],
                ),
              if (finalScores.strength == 18) ...[
                const SizedBox(height: 8),
                if (isHalfling)
                  Text(
                    l10n.halflingNoExceptionalStr,
                    style: theme.textTheme.bodySmall,
                  )
                else if (canRollExceptional)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.exceptionalStrLabel}: '
                        '${finalScores.formattedStrength}',
                        style: theme.textTheme.labelLarge,
                      ),
                      TextButton.icon(
                        onPressed: () {
                          final gen = AbilityGenerator(
                            roller: ref.read(diceRollerProvider),
                          );
                          setState(() {
                            _exceptionalStrength = gen.rollExceptionalStrength();
                          });
                        },
                        icon: const Icon(Icons.casino, size: 18),
                        label: Text(l10n.rollExceptionalStr),
                      ),
                    ],
                  ),
              ],
              if (currentClass != null && meetsClass != null) ...[
                const SizedBox(height: 8),
                Chip(
                  avatar: Icon(
                    meetsClass ? Icons.check_circle : Icons.warning_amber,
                    size: 18,
                    color: meetsClass ? Colors.green : theme.colorScheme.error,
                  ),
                  label: Text(
                    meetsClass
                        ? l10n.classRequirementMet(
                            currentClass.localizedName(lang),
                          )
                        : l10n.classRequirementNotMet(
                            currentClass.localizedName(lang),
                          ),
                  ),
                ),
              ],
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
            // Store raw rolled scores; racial modifiers are applied dynamically
            // by DerivedCharacterStats.compute.
            ref
                .read(characterProvider.notifier)
                .updateAbilities(_buildRawScores());
            Navigator.of(context).pop();
          },
          child: Text(l10n.apply),
        ),
      ],
    );
  }

  Widget _buildAbilityRow(
    BuildContext context,
    AppLocalizations l10n, {
    required int abilityIndex,
    required String abilityKey,
  }) {
    final theme = Theme.of(context);
    final rollIndex = _assignments[abilityIndex];
    final roll = _result.rolls[rollIndex];
    final mod = _racialModFor(abilityIndex);
    final finalVal = _finalValueFor(abilityIndex);
    final modText = mod == 0 ? '' : ' (${mod > 0 ? '+' : ''}$mod)';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _abilityLabel(l10n, abilityKey),
                  style: theme.textTheme.labelLarge,
                ),
                Text(
                  roll.detail,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (_method.requiresAssignment)
            SizedBox(
              width: 78,
              child: DropdownButtonFormField<int>(
                key: ValueKey('$abilityIndex-$rollIndex'),
                initialValue: rollIndex,
                isDense: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                ),
                items: List.generate(
                  6,
                  (slot) => DropdownMenuItem(
                    value: slot,
                    child: Text('${_result.rolls[slot].value}'),
                  ),
                ),
                onChanged: (value) {
                  if (value != null) _assignSlot(abilityIndex, value);
                },
              ),
            )
          else
            Text(
              '${roll.value}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          const SizedBox(width: 8),
          SizedBox(
            width: 56,
            child: Text(
              '$finalVal$modText',
              textAlign: TextAlign.right,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
