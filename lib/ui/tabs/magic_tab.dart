import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/character_calculator.dart';
import '../../l10n/app_localizations.dart';
import '../../models/character/character.dart';
import '../../models/rules/rules.dart';
import '../../providers/character_providers.dart';
import '../../providers/locale_provider.dart';
import '../../providers/rules_providers.dart';

enum _SpellTradition { none, arcane, divine }

_SpellTradition _traditionForClass(ClassRule? cls) {
  if (cls == null) return _SpellTradition.none;
  final id = cls.id;
  if (id == 'Mage' ||
      id == 'Specialist' ||
      id == 'Bard' ||
      cls.group == 'Wizard') {
    return _SpellTradition.arcane;
  }
  if (id == 'Cleric' ||
      id == 'Druid' ||
      id == 'Paladin' ||
      id == 'Ranger' ||
      cls.group == 'Priest') {
    return _SpellTradition.divine;
  }
  return _SpellTradition.none;
}

List<ClassRule> _effectiveClasses(DerivedCharacterStats stats) {
  final result = <ClassRule>[];
  final seen = <String>{};

  for (final cls in stats.classes) {
    if (seen.add(cls.id)) {
      result.add(cls);
    }
  }
  final primary = stats.characterClass;
  if (primary != null && seen.add(primary.id)) {
    result.add(primary);
  }
  return result;
}

List<_SpellTradition> _resolveTraditions(List<ClassRule> classes) {
  final result = <_SpellTradition>[];
  for (final cls in classes) {
    final tradition = _traditionForClass(cls);
    if (tradition != _SpellTradition.none && !result.contains(tradition)) {
      result.add(tradition);
    }
  }
  return result;
}

SpellProgressionEntry? _resolveSpellProgression(
  List<ClassRule> classes,
  int level,
) {
  final entries = classes
      .map((cls) => cls.spellProgression[level])
      .whereType<SpellProgressionEntry>()
      .toList();
  if (entries.isEmpty) return null;
  if (entries.length == 1) return entries.first;

  final maxCircles = entries.fold<int>(
    0,
    (acc, e) => math.max(acc, e.spellsPerLevel.length),
  );
  final combinedSlots = List<int>.generate(maxCircles, (idx) {
    var best = 0;
    for (final e in entries) {
      if (idx < e.spellsPerLevel.length) {
        best = math.max(best, e.spellsPerLevel[idx]);
      }
    }
    return best;
  });

  final bestCasterLevel = entries.fold<int>(
    entries.first.casterLevel,
    (acc, e) => math.max(acc, e.casterLevel),
  );

  return SpellProgressionEntry(
    casterLevel: bestCasterLevel,
    spellsPerLevel: combinedSlots,
  );
}

int? _firstSpellLevel(List<ClassRule> classes) {
  int? earliest;
  for (final cls in classes) {
    if (cls.spellProgression.isEmpty) continue;
    final levels = cls.spellProgression.keys.toList()..sort();
    for (final level in levels) {
      final entry = cls.spellProgression[level];
      if (entry != null && entry.spellsPerLevel.any((slots) => slots > 0)) {
        earliest = earliest == null ? level : math.min(earliest, level);
        break;
      }
    }
  }
  return earliest;
}

/// Spell slots summary, memorization/casting tracker, and spellbook list.
class MagicTab extends ConsumerWidget {
  const MagicTab({super.key});

  Future<void> _showAddSpellDialog(
    BuildContext context,
    WidgetRef ref,
    List<_SpellTradition> traditions,
  ) async {
    if (traditions.isEmpty) return;
    final spell = await showDialog<CharacterSpell>(
      context: context,
      builder: (_) => _AddSpellDialog(traditions: traditions),
    );

    if (spell != null) {
      ref.read(characterProvider.notifier).addSpell(spell);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isEn =
        ref.watch(localeProvider).languageCode.toLowerCase().startsWith('en');
    final character = ref.watch(characterProvider);
    final stats = ref.watch(derivedStatsProvider);

    if (stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final effectiveClasses = _effectiveClasses(stats);
    final prog =
        stats.spellProgression ?? _resolveSpellProgression(effectiveClasses, character.level);
    final traditions = _resolveTraditions(effectiveClasses);
    final canUseMagic = traditions.isNotEmpty;
    final hasSpellAccess =
        canUseMagic && prog != null && prog.spellsPerLevel.any((s) => s > 0);
    final unlockLevel = _firstSpellLevel(effectiveClasses);
    final wisdomScore = stats.effectiveAbilities.wisdom;
    final spellNotes = effectiveClasses
        .expand((cls) => cls.spellNotes)
        .toSet()
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.spellSlotsTitle, style: theme.textTheme.titleMedium),
            Row(
              children: [
                TextButton.icon(
                  onPressed: hasSpellAccess
                      ? () => ref.read(characterProvider.notifier).restSpells()
                      : null,
                  icon: const Icon(Icons.bedtime_outlined),
                  label: Text(l10n.restButton),
                ),
                IconButton(
                  tooltip: l10n.addSpellTooltip,
                  onPressed: hasSpellAccess
                      ? () => _showAddSpellDialog(context, ref, traditions)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!canUseMagic)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, color: theme.colorScheme.outline),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEn
                          ? 'This class does not cast spells.'
                          : 'Esta classe não utiliza magias.',
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (!hasSpellAccess)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.lock_clock_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      unlockLevel != null
                          ? (isEn
                              ? 'Spellcasting unlocks at level $unlockLevel.'
                              : 'As magias desta classe serão desbloqueadas no nível $unlockLevel.')
                          : l10n.noSpellSlots,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.casterLevel(prog.casterLevel),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < prog.spellsPerLevel.length; i++)
                        if (stats.maxSpellSlotsForCircle(
                              i + 1,
                              wisdomScore: wisdomScore,
                            ) >
                            0)
                          Builder(
                            builder: (_) {
                              final circle = i + 1;
                              final maxSlots = stats.maxSpellSlotsForCircle(
                                circle,
                                wisdomScore: wisdomScore,
                              );
                              final usedSlots = character.spells
                                  .where(
                                    (s) => s.memorized && s.circle == circle,
                                  )
                                  .length;
                              return Chip(
                                label: Text(
                                  '$circleº: $usedSlots/$maxSlots',
                                ),
                                backgroundColor: usedSlots >= maxSlots
                                    ? theme.colorScheme.primaryContainer
                                    : null,
                              );
                            },
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (canUseMagic && spellNotes.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...spellNotes.map(
            (note) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $note', style: theme.textTheme.bodySmall),
            ),
          ),
        ],
        if (hasSpellAccess) ...[
          const SizedBox(height: 16),
          Text(l10n.spellbookTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (character.spells.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.noSpells),
              ),
            )
          else
            ...List.generate(character.spells.length, (index) {
              final spell = character.spells[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text('${spell.circle}'),
                  ),
                  title: Text(
                    spell.name,
                    style: spell.cast
                        ? const TextStyle(decoration: TextDecoration.lineThrough)
                        : null,
                  ),
                  subtitle: spell.description.isEmpty
                      ? null
                      : Text(spell.description),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: spell.memorized
                            ? l10n.forgetSpell
                            : l10n.memorizeSpell,
                        icon: Icon(
                          spell.memorized
                              ? Icons.bookmark
                              : Icons.bookmark_outline,
                        ),
                        onPressed: () {
                          final ok = ref
                              .read(characterProvider.notifier)
                              .toggleSpellMemorized(index);
                          if (!ok) {
                            final maxSlots = stats.maxSpellSlotsForCircle(
                              spell.circle,
                              wisdomScore: wisdomScore,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.spellLimitReached(spell.circle, maxSlots),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      if (spell.memorized)
                        IconButton(
                          tooltip:
                              spell.cast ? l10n.restoreSpell : l10n.markCast,
                          icon: Icon(
                            spell.cast ? Icons.auto_fix_off : Icons.auto_fix_high,
                          ),
                          onPressed: () => ref
                              .read(characterProvider.notifier)
                              .toggleSpellCast(index),
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ],
    );
  }
}

class _AddSpellDialog extends ConsumerStatefulWidget {
  final List<_SpellTradition> traditions;

  const _AddSpellDialog({required this.traditions});

  @override
  ConsumerState<_AddSpellDialog> createState() => _AddSpellDialogState();
}

class _AddSpellDialogState extends ConsumerState<_AddSpellDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  String _query = '';
  int _circle = 1;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _saveManual() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(
      CharacterSpell(
        name: name,
        circle: _circle,
        description: _descCtrl.text.trim(),
      ),
    );
  }

  Widget _buildCatalogTab(
    List<SpellEntry> spells,
    String lang,
    AppLocalizations l10n,
  ) {
    final filtered = spells
        .where(
          (s) =>
              _query.isEmpty ||
              s.namePt.toLowerCase().contains(_query) ||
              s.nameEn.toLowerCase().contains(_query) ||
              (s.school?.toLowerCase().contains(_query) ?? false) ||
              (s.sphere?.toLowerCase().contains(_query) ?? false),
        )
        .toList();

    return Column(
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          onChanged: (value) =>
              setState(() => _query = value.trim().toLowerCase()),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: filtered.length,
            itemBuilder: (_, index) {
              final spell = filtered[index];
              final tag = spell.school ?? spell.sphere ?? '';
              return ListTile(
                dense: true,
                leading: CircleAvatar(radius: 14, child: Text('${spell.circle}')),
                title: Text(spell.localizedName(lang)),
                subtitle: Text(
                  '${tag.isEmpty ? '' : '$tag • '}'
                  '${spell.localizedDescription(lang)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.of(context).pop(
                  CharacterSpell(
                    name: spell.localizedName(lang),
                    circle: spell.circle,
                    description: spell.localizedDescription(lang),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.watch(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final catalog = ref.watch(rulesBundleProvider).value?.spells;
    final hasArcane = widget.traditions.contains(_SpellTradition.arcane);
    final hasDivine = widget.traditions.contains(_SpellTradition.divine);

    final tabs = <Tab>[
      if (hasArcane) Tab(text: isEn ? 'Arcane' : 'Arcanas'),
      if (hasDivine) Tab(text: isEn ? 'Divine' : 'Divinas'),
      Tab(text: l10n.manualTab),
    ];

    final views = <Widget>[
      if (hasArcane)
        _buildCatalogTab(catalog?.arcane ?? const [], lang, l10n),
      if (hasDivine)
        _buildCatalogTab(catalog?.divine ?? const [], lang, l10n),
      SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.spellNameLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _circle,
              decoration: InputDecoration(
                labelText: l10n.circleLabel,
                border: const OutlineInputBorder(),
              ),
              items: List.generate(
                9,
                (i) => DropdownMenuItem(
                  value: i + 1,
                  child: Text(l10n.circleOption(i + 1)),
                ),
              ),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _circle = value);
                }
              },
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
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saveManual,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: AlertDialog(
        title: Text(l10n.addSpellTitle),
        content: SizedBox(
          width: double.maxFinite,
          height: 380,
          child: Column(
            children: [
              TabBar(tabs: tabs),
              const SizedBox(height: 8),
              Expanded(child: TabBarView(children: views)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }
}