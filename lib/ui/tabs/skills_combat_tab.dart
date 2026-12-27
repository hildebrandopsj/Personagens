import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/character/character.dart';
import '../../models/rules/multiclass_option.dart';
import '../../models/rules/rules.dart';
import '../../providers/character_providers.dart';
import '../../providers/locale_provider.dart';
import '../../providers/roll_log_provider.dart';
import '../../providers/rules_providers.dart';
import '../../services/character_calculator.dart';
import '../../services/combat_calculator.dart';
import '../widgets/add_proficiency_dialog.dart';
import '../widgets/catalog_pickers.dart';

/// Displays editable weapon proficiencies (with TAC0/THAC0 attack matrices),
/// Turn Undead (Power of Faith) for Clerics/Paladins, Thief/Bard skills,
/// Ranger stealth skills, and editable rollable non-weapon proficiencies.
class SkillsCombatTab extends ConsumerWidget {
  const SkillsCombatTab({super.key});

  List<String> _candidateClassIds(
    Character character,
    DerivedCharacterStats stats,
  ) {
    final ids = <String>[
      ...MulticlassOption.parseClassIds(character.classId),
      ...stats.classes.map((c) => c.id),
      if (stats.characterClass != null) stats.characterClass!.id,
      character.classId,
    ];
    final seen = <String>{};
    final result = <String>[];
    for (final id in ids) {
      final trimmed = id.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  String? _resolveTurnUndeadClassId(
    TurnUndeadTable table,
    List<String> candidates,
    int level,
  ) {
    for (final id in candidates) {
      final effective = table.effectiveLevelFor(id, level);
      final entries = table.entriesFor(id, level);
      if (effective != null && entries.isNotEmpty) {
        return id;
      }
    }
    return null;
  }

  String? _resolveThiefSkillClassId(
    ThiefSkillsTable table,
    List<String> candidates,
  ) {
    for (final id in candidates) {
      if (table.supportsClass(id) && table.skillsForClass(id).isNotEmpty) {
        return id;
      }
    }
    return null;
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

  Future<void> _showAddWeaponDialog(BuildContext context, WidgetRef ref) async {
    final weaponName = await AddWeaponCatalogDialog.show(context);
    if (weaponName != null && weaponName.isNotEmpty) {
      ref.read(characterProvider.notifier).addWeaponProficiency(weaponName);
    }
  }

  Future<void> _showProficiencyEditor(
    BuildContext context,
    WidgetRef ref, {
    int? index,
    ProficiencyEntry? existing,
  }) async {
    if (index == null && existing == null) {
      final rules = ref.read(rulesBundleProvider).value;
      if (rules == null) return;
      final character = ref.read(characterProvider);
      final picked = await AddProficiencyTabbedDialog.show(
        context,
        catalog: rules.proficiencies,
        classId: character.classId,
      );
      if (picked != null) {
        ref.read(characterProvider.notifier).addProficiency(picked);
      }
      return;
    }
    final saved = await showDialog<ProficiencyEntry>(
      context: context,
      builder: (_) => _ProficiencyEditorDialog(existing: existing),
    );
    if (saved == null) return;
    final notifier = ref.read(characterProvider.notifier);
    if (index == null) {
      notifier.addProficiency(saved);
    } else {
      notifier.updateProficiencyAt(index, saved);
    }
  }

  void _showWeaponMatrix(
    BuildContext context, {
    required String weaponName,
    required int? baseThac0,
    required int abilityHitAdj,
    int specializationBonus = 0,
  }) {
    final l10n = AppLocalizations.of(context)!;
    if (baseThac0 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.thac0Missing)),
      );
      return;
    }

    final effectiveThac0 = CombatCalculator.calculateWeaponThac0(
      baseThac0: baseThac0,
      abilityHitAdj: abilityHitAdj,
      specializationBonus: specializationBonus,
    );
    final rows = CombatCalculator.buildAttackMatrix(
      thac0: baseThac0,
      abilityHitAdj: abilityHitAdj,
      specializationBonus: specializationBonus,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.weaponMatrixHeader(weaponName, effectiveThac0),
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.weaponMatrixSubtitle,
                style: Theme.of(sheetContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final row = rows[index];
                    final label = row.isAutoMissOnly
                        ? l10n.critOnly
                        : row.isGuaranteedExceptOne
                            ? '2+'
                            : '${row.targetRoll}+';
                    return ListTile(
                      dense: true,
                      title: Text(l10n.armorClassRow(row.armorClass)),
                      trailing: Text(
                        label,
                        style: Theme.of(sheetContext)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showProficiencyDialog(
    BuildContext context,
    WidgetRef ref, {
    required int index,
    required ProficiencyEntry proficiency,
    required int abilityScore,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final roller = ref.read(diceRollerProvider);
    final abilityName = _abilityLabel(l10n, proficiency.ability);
    final modText = proficiency.modifier > 0
        ? '+${proficiency.modifier}'
        : '${proficiency.modifier}';

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(proficiency.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.abilityLabelValue(abilityName, abilityScore) +
                  (proficiency.modifier == 0
                      ? ''
                      : l10n.modifierSuffix(modText)),
              style: Theme.of(dialogContext).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Text(
              proficiency.description.isEmpty
                  ? l10n.noDescription
                  : proficiency.description,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(characterProvider.notifier).removeProficiencyAt(index);
            },
            child: Text(
              l10n.delete,
              style: TextStyle(color: Theme.of(dialogContext).colorScheme.error),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _showProficiencyEditor(
                context,
                ref,
                index: index,
                existing: proficiency,
              );
            },
            child: Text(l10n.edit),
          ),
          FilledButton.icon(
            onPressed: () {
              final check = roller.checkAgainst(
                abilityScore,
                modifier: proficiency.modifier,
              );
              Navigator.of(dialogContext).pop();
              final message = check.success
                  ? l10n.checkResultSuccess(
                      proficiency.name,
                      check.roll,
                      check.effectiveTarget,
                    )
                  : l10n.checkResultFailure(
                      proficiency.name,
                      check.roll,
                      check.effectiveTarget,
                    );
              ref.read(rollLogProvider.notifier).add(message);
            },
            icon: const Icon(Icons.casino),
            label: Text(l10n.rollCheckButton),
          ),
        ],
      ),
    );
  }

  String _formatTurnResult(AppLocalizations l10n, String raw) {
    return switch (raw) {
      'T' => l10n.turnUndeadAutoTurn,
      'D' => l10n.turnUndeadAutoDestroy,
      'D*' => l10n.turnUndeadAutoDestroyStar,
      '-' => '—',
      _ => '$raw+',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.watch(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;
    final stats = ref.watch(derivedStatsProvider);

    if (rules == null || stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final abilitiesMap = stats.effectiveAbilities.asMap();
    final candidateClassIds = _candidateClassIds(character, stats);

    final turnClassId = _resolveTurnUndeadClassId(
      rules.turnUndead,
      candidateClassIds,
      character.level,
    );
    final turnEffectiveLevel = turnClassId == null
        ? null
        : rules.turnUndead.effectiveLevelFor(turnClassId, character.level);
    final turnEntries = turnClassId == null
        ? const []
        : rules.turnUndead.entriesFor(turnClassId, character.level);

    final thiefSkillClassId = _resolveThiefSkillClassId(
      rules.thiefSkills,
      candidateClassIds,
    );
    final supportsThiefSkills = thiefSkillClassId != null;

    final slotRule = rules.proficiencies.slotRuleForGroup(
      stats.characterClass?.group,
    );
    final isFighter = !stats.isMulticlass && character.classId == 'Fighter';
    final hasOtherSpecialization = character.specializedWeapons.isNotEmpty;
    final weaponSlotsUsed = character.weaponProficiencies.fold<int>(
      0,
      (sum, name) =>
          sum + (isFighter && character.specializedWeapons.contains(name) ? 2 : 1),
    );
    final nonWeaponSlotsUsed = character.proficiencies.fold<int>(
      0,
      (sum, p) => sum + p.slots,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (slotRule != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                l10n.proficiencySlotsSummaryWithLang(
                  weaponSlotsUsed,
                  slotRule.weaponSlotsAtLevel(character.level),
                  slotRule.nonProficiencyPenalty,
                  nonWeaponSlotsUsed,
                  slotRule.nonWeaponSlotsAtLevel(character.level) +
                      stats.bonusLanguageSlots,
                  slotRule.nonWeaponSlotsAtLevel(character.level),
                  stats.bonusLanguageSlots,
                ),
                style: theme.textTheme.labelMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Weapons proficiency section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(l10n.weaponsTitle, style: theme.textTheme.titleMedium),
            ),
            IconButton(
              tooltip: l10n.addWeaponTitle,
              onPressed: () => _showAddWeaponDialog(context, ref),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        Text(l10n.weaponsSubtitle, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        if (character.weaponProficiencies.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.noWeapons),
            ),
          )
        else
          ...List.generate(character.weaponProficiencies.length, (index) {
            final weapon = character.weaponProficiencies[index];
            final isSpecialized =
                isFighter && character.specializedWeapons.contains(weapon);
            final specHit = isSpecialized ? 1 : 0;
            final specDmg = isSpecialized ? 2 : 0;
            final totalHitAdj = (stats.strength?.hitProb ?? 0) + specHit;
            final totalDmgAdj = (stats.strength?.damageAdj ?? 0) + specDmg;
            final hitText = totalHitAdj >= 0 ? '+$totalHitAdj' : '$totalHitAdj';
            final dmgText = totalDmgAdj >= 0 ? '+$totalDmgAdj' : '$totalDmgAdj';
            final effective = stats.baseThac0 == null
                ? null
                : CombatCalculator.calculateWeaponThac0(
                    baseThac0: stats.baseThac0!,
                    abilityHitAdj: stats.strength?.hitProb ?? 0,
                    specializationBonus: specHit,
                  );
            final weaponMatches = rules.weapons.where((w) => w.name == weapon);
            final weaponData =
                weaponMatches.isEmpty ? null : weaponMatches.first;
            final dmgDiceText = weaponData != null && weaponData.damageSm != '—'
                ? ' (${weaponData.damageSm}/${weaponData.damageL})'
                : '';
            final apr = stats.characterClass?.attacksForWeapon(
              level: character.level,
              weaponName: weapon,
              specialized: isSpecialized,
            );
            final aprSuffix = apr == null ? '' : ' • $apr atq/rod';
            final canSelectSpec = isSpecialized || !hasOtherSpecialization;

            return Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.gps_fixed),
                    title: Text('$weapon$dmgDiceText'),
                    subtitle: Text(
                      (effective == null
                              ? l10n.weaponBonusesNoThac0(hitText, dmgText)
                              : l10n.weaponBonusesLabel(
                                  effective,
                                  hitText,
                                  dmgText,
                                )) +
                          aprSuffix,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.table_chart_outlined),
                        IconButton(
                          tooltip: l10n.removeItem,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref
                              .read(characterProvider.notifier)
                              .removeWeaponProficiencyAt(index),
                        ),
                      ],
                    ),
                    onTap: () => _showWeaponMatrix(
                      context,
                      weaponName: weapon,
                      baseThac0: stats.baseThac0,
                      abilityHitAdj: stats.strength?.hitProb ?? 0,
                      specializationBonus: specHit,
                    ),
                  ),
                  if (isFighter)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FilterChip(
                          label: Text(l10n.specialistChipLabel),
                          selected: isSpecialized,
                          onSelected: canSelectSpec
                              ? (_) => ref
                                  .read(characterProvider.notifier)
                                  .toggleWeaponSpecialization(weapon)
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),

        // Specialist attacks per round summary (Table 35) for pure Fighters
        if (isFighter &&
            character.specializedWeapons.isNotEmpty &&
            stats.characterClass
                    ?.specialistAttackTableForLevel(character.level) !=
                null) ...[
          const SizedBox(height: 12),
          Builder(
            builder: (_) {
              final specTable = stats.characterClass!
                  .specialistAttackTableForLevel(character.level)!;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEn
                            ? 'Specialist Attacks/Round (Table 35 — Lv. ${character.level})'
                            : 'Ataques de Especialista/Rodada (Tabela 35 — Nív. ${character.level})',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(
                            label: Text(
                              '${isEn ? 'Melee' : 'Corpo a Corpo'}: ${specTable['melee']}',
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${isEn ? 'Light Xbow' : 'Besta Leve'}: ${specTable['light_crossbow']}',
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${isEn ? 'Heavy Xbow' : 'Besta Pesada'}: ${specTable['heavy_crossbow']}',
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${isEn ? 'Thrown Dagger' : 'Adaga Arr.'}: ${specTable['thrown_dagger']}',
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${isEn ? 'Thrown Dart' : 'Dardo Arr.'}: ${specTable['thrown_dart']}',
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${isEn ? 'Other Thrown' : 'Outras Arr.'}: ${specTable['other_thrown']}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],

        // Turn Undead (Power of Faith) for Clerics & Paladins 3+
        if (turnEffectiveLevel != null && turnEntries.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.turnUndeadTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            l10n.turnUndeadSubtitle(turnEffectiveLevel),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: turnEntries.map((entry) {
                final targetNumber = int.tryParse(entry.result);
                final name = entry.row.localizedName(lang);
                return ListTile(
                  dense: true,
                  title: Text(name),
                  trailing: Text(
                    _formatTurnResult(l10n, entry.result),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: targetNumber != null ||
                              entry.result.startsWith('T') ||
                              entry.result.startsWith('D')
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline,
                    ),
                  ),
                  onTap: targetNumber == null
                      ? null
                      : () {
                          final roll = ref.read(diceRollerProvider).rollD20();
                          final success = roll >= targetNumber;
                          ref.read(rollLogProvider.notifier).add(
                                success
                                    ? l10n.turnUndeadResultSuccess(
                                        name,
                                        roll,
                                        targetNumber,
                                      )
                                    : l10n.turnUndeadResultFailure(
                                        name,
                                        roll,
                                        targetNumber,
                                      ),
                              );
                        },
                );
              }).toList(),
            ),
          ),
        ],

        // Thief / Bard Skills
        if (supportsThiefSkills) ...[
          const SizedBox(height: 16),
          _ThiefSkillsCard(
            character: character,
            skillClassId: thiefSkillClassId,
            table: rules.thiefSkills,
            effectiveDexterity: stats.effectiveAbilities.dexterity,
            languageCode: lang,
          ),
        ],

        // Ranger stealth talents
        if (stats.rangerSkills != null) ...[
          const SizedBox(height: 16),
          Text(l10n.rangerSkillsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.visibility_off),
                  title: Text(l10n.hideInShadows),
                  trailing: Text(
                    '${stats.rangerSkills!.hideInShadows}%',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.directions_walk),
                  title: Text(l10n.moveSilently),
                  trailing: Text(
                    '${stats.rangerSkills!.moveSilently}%',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        ],

        // Non-weapon proficiencies section
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l10n.proficienciesTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: l10n.addProficiencyTitle,
              onPressed: () => _showProficiencyEditor(context, ref),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        Text(l10n.proficienciesSubtitle, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        if (character.proficiencies.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.noProficiencies),
            ),
          )
        else
          ...List.generate(character.proficiencies.length, (index) {
            final prof = character.proficiencies[index];
            final baseScore = abilitiesMap[prof.ability] ?? 10;
            final target = baseScore + prof.modifier;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(prof.name),
                subtitle: Text(
                  l10n.targetCheck(_abilityLabel(l10n, prof.ability), target),
                ),
                trailing: const Icon(Icons.casino_outlined),
                onTap: () => _showProficiencyDialog(
                  context,
                  ref,
                  index: index,
                  proficiency: prof,
                  abilityScore: baseScore,
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ThiefSkillsCard extends ConsumerWidget {
  final Character character;
  final String skillClassId;
  final ThiefSkillsTable table;
  final int effectiveDexterity;
  final String languageCode;

  const _ThiefSkillsCard({
    required this.character,
    required this.skillClassId,
    required this.table,
    required this.effectiveDexterity,
    required this.languageCode,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isEn = languageCode.toLowerCase().startsWith('en');
    final classSkills = table.skillsForClass(skillClassId);
    final spent = classSkills.fold<int>(
      0,
      (sum, skill) => sum + (character.thiefSkillPoints[skill.id] ?? 0),
    );
    final level = character.level < 1 ? 1 : character.level;
    final fallbackBudget = 60 + (level - 1) * 30;
    final budget = table.totalBudgetFor(skillClassId, level) ?? fallbackBudget;
    final maxPerSkill = 30 + (level - 1) * 15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.thiefSkillsTitle, style: theme.textTheme.titleMedium),
            Text(
              '${l10n.thiefSkillsPoints(spent, budget)} • ${isEn ? 'max' : 'máx'} $maxPerSkill%',
              style: theme.textTheme.bodySmall?.copyWith(
                color: spent > budget ? theme.colorScheme.error : null,
                fontWeight: spent > budget ? FontWeight.bold : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              if (table.armorModifiers.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: DropdownButtonFormField<String>(
                    initialValue:
                        table.armorModifiers.containsKey(character.thiefArmorId)
                            ? character.thiefArmorId
                            : table.armorModifiers.keys.first,
                    decoration: InputDecoration(
                      labelText: l10n.armorTypeLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: table.armorModifiers.values
                        .map(
                          (armor) => DropdownMenuItem(
                            value: armor.id,
                            child: Text(armor.localizedName(languageCode)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(characterProvider.notifier)
                            .updateThiefArmorId(value);
                      }
                    },
                  ),
                ),
              ...classSkills.map((skill) {
                final base = table.baseValueFor(skillClassId, skill.id);
                final racial = table.racialModifierFor(
                  character.raceId,
                  skill.id,
                );
                final dexMod = table.dexterityModifierFor(
                  effectiveDexterity,
                  skill.id,
                );
                final armorMod = table
                        .armorModifiers[character.thiefArmorId]
                        ?.modifierFor(skill.id) ??
                    0;
                final pts = character.thiefSkillPoints[skill.id] ?? 0;
                final total =
                    (base + racial + dexMod + armorMod + pts).clamp(0, 99);
                final canIncrement = pts < maxPerSkill && spent < budget;
                final name = skill.localizedName(languageCode);
                final parts = <String>[
                  if (racial != 0)
                    '${isEn ? 'Race' : 'Raça'} ${racial > 0 ? '+' : ''}$racial%',
                  if (dexMod != 0)
                    '${isEn ? 'Dex' : 'Des'} ${dexMod > 0 ? '+' : ''}$dexMod%',
                  if (armorMod != 0)
                    '${isEn ? 'Arm' : 'Arm'} ${armorMod > 0 ? '+' : ''}$armorMod%',
                ];
                final modsText = parts.isEmpty ? '' : ' (${parts.join(', ')})';

                return ListTile(
                  dense: true,
                  title: Text(name),
                  subtitle: Text(
                    '${l10n.thiefSkillBreakdown(base, pts)}$modsText',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: pts > 0
                            ? () => ref
                                .read(characterProvider.notifier)
                                .updateThiefSkillPoints(skill.id, pts - 1)
                            : null,
                      ),
                      SizedBox(
                        width: 38,
                        child: Text(
                          '$total%',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: canIncrement
                            ? () => ref
                                .read(characterProvider.notifier)
                                .updateThiefSkillPoints(skill.id, pts + 1)
                            : null,
                      ),
                    ],
                  ),
                  onTap: () {
                    final roll = ref.read(diceRollerProvider).rollPercentile();
                    final success = roll <= total;
                    ref.read(rollLogProvider.notifier).add(
                          success
                              ? l10n.thiefSkillCheckSuccess(name, roll, total)
                              : l10n.thiefSkillCheckFailure(name, roll, total),
                        );
                  },
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProficiencyEditorDialog extends StatefulWidget {
  final ProficiencyEntry? existing;

  const _ProficiencyEditorDialog({this.existing});

  @override
  State<_ProficiencyEditorDialog> createState() =>
      _ProficiencyEditorDialogState();
}

class _ProficiencyEditorDialogState extends State<_ProficiencyEditorDialog> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final TextEditingController _modCtrl = TextEditingController(
    text: '${widget.existing?.modifier ?? 0}',
  );
  late final TextEditingController _slotsCtrl = TextEditingController(
    text: '${widget.existing?.slots ?? 1}',
  );
  late final TextEditingController _descCtrl = TextEditingController(
    text: widget.existing?.description ?? '',
  );
  late String _ability = widget.existing?.ability ?? 'intelligence';

  static const List<String> _abilityKeys = [
    'strength',
    'dexterity',
    'constitution',
    'intelligence',
    'wisdom',
    'charisma',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _modCtrl.dispose();
    _slotsCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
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

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final modifier = int.tryParse(_modCtrl.text.trim()) ?? 0;
    final slots = int.tryParse(_slotsCtrl.text.trim()) ?? 1;
    Navigator.of(context).pop(
      ProficiencyEntry(
        name: name,
        ability: _ability,
        modifier: modifier,
        slots: slots < 1 ? 1 : slots,
        description: _descCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEditing = widget.existing != null;
    return AlertDialog(
      title: Text(
        isEditing ? l10n.editProficiencyTitle : l10n.addProficiencyTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.proficiencyNameLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _ability,
              decoration: InputDecoration(
                labelText: l10n.abilityFieldLabel,
                border: const OutlineInputBorder(),
              ),
              items: _abilityKeys
                  .map(
                    (key) => DropdownMenuItem(
                      value: key,
                      child: Text(_abilityLabel(l10n, key)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _ability = value);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _modCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.modifierFieldLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _slotsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.slotsFieldLabel,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.descriptionOptionalLabel,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}