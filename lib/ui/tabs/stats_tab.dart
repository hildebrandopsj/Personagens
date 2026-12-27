import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/rules/multiclass_option.dart';
import '../../models/rules/rules.dart';
import '../../providers/character_providers.dart';
import '../../providers/characters_roster_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/roll_log_provider.dart';
import '../../providers/rules_providers.dart';
import '../../services/character_calculator.dart';
import '../../services/multiclass_xp_service.dart';
import '../../services/progression_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/ability_detail_dialog.dart';
import '../widgets/ability_roller_dialog.dart';
import '../widgets/character_bio_cards.dart';
import '../widgets/class_xp_awards_sheet.dart';
import '../widgets/multiclass_xp_section.dart';
import '../widgets/racial_abilities_card.dart';

/// Main overview tab: identity, HP/CA/THAC0, XP & level-up, abilities, saves.
class StatsTab extends ConsumerWidget {
  const StatsTab({super.key});

  static const List<String> _alignmentOptions = [
    'Ordeiro e Bom',
    'Neutro e Bom',
    'Caótico e Bom',
    'Ordeiro e Neutro',
    'Neutro',
    'Caótico e Neutro',
    'Ordeiro e Mau',
    'Neutro e Mau',
    'Caótico e Mau',
  ];

  String _formatSigned(int value) => value >= 0 ? '+$value' : '$value';

  String _formatScoreWithRaceMod(String scoreText, int raceMod) {
    if (raceMod == 0) return scoreText;
    return '$scoreText (${_formatSigned(raceMod)})';
  }

  String _normalizeAlignment(String raw) {
    final lower = raw.toLowerCase();

    final isLawful = lower.contains('ordeiro') || lower.contains('lawful');
    final isChaotic = lower.contains('caótico') ||
        lower.contains('caotico') ||
        lower.contains('chaotic');
    final isGood = lower.contains('bom') || lower.contains('good');
    final isEvil = lower.contains('mau') ||
        lower.contains('mal') ||
        lower.contains('evil');

    if (isLawful && isGood) return 'Ordeiro e Bom';
    if (isChaotic && isGood) return 'Caótico e Bom';
    if (isLawful && isEvil) return 'Ordeiro e Mau';
    if (isChaotic && isEvil) return 'Caótico e Mau';
    if (isGood) return 'Neutro e Bom';
    if (isEvil) return 'Neutro e Mau';
    if (isLawful) return 'Ordeiro e Neutro';
    if (isChaotic) return 'Caótico e Neutro';
    return 'Neutro';
  }

  String _localizedAlignmentLabel(String value, bool isEn) {
    if (!isEn) return value;
    return switch (value) {
      'Ordeiro e Bom' => 'Lawful Good',
      'Neutro e Bom' => 'Neutral Good',
      'Caótico e Bom' => 'Chaotic Good',
      'Ordeiro e Neutro' => 'Lawful Neutral',
      'Neutro' => 'True Neutral',
      'Caótico e Neutro' => 'Chaotic Neutral',
      'Ordeiro e Mau' => 'Lawful Evil',
      'Neutro e Mau' => 'Neutral Evil',
      'Caótico e Mau' => 'Chaotic Evil',
      _ => value,
    };
  }

  bool _hasMixedLevelOneMulticlass(List<ClassXpProgress> mcEntries) {
    if (mcEntries.length < 2) return false;
    final hasLevelOne = mcEntries.any((entry) => entry.level <= 1);
    final hasAboveLevelOne = mcEntries.any((entry) => entry.level > 1);
    return hasLevelOne && hasAboveLevelOne;
  }

  Future<void> _persistCharacter(WidgetRef ref) async {
    await ref.read(charactersRosterProvider.notifier).persistActiveCharacter();
  }

  void _logHpRollDetails(
    WidgetRef ref, {
    required int fromLevel,
    required int toLevel,
    required bool isMulticlass,
    required List<ClassXpProgress> previousMcEntries,
    required List<ClassXpProgress> currentMcEntries,
    required bool isEn,
  }) {
    if (toLevel <= fromLevel) return;
    final character = ref.read(characterProvider);
    final rules = ref.read(rulesBundleProvider).value;
    final lang = ref.read(localeProvider).languageCode;
    final logger = ref.read(rollLogProvider.notifier);

    if (isMulticlass && currentMcEntries.isNotEmpty) {
      final prevById = {
        for (final entry in previousMcEntries) entry.classId: entry.level,
      };
      final leveledClasses = currentMcEntries
          .where((entry) => entry.level > (prevById[entry.classId] ?? 1))
          .map((entry) {
            final name = rules?.classes[entry.classId]?.localizedName(lang);
            final label =
                (name != null && name.isNotEmpty) ? name : entry.classId;
            return '$label (${entry.level})';
          })
          .toList();

      final detail = character.hpRollDetailsByLevel[toLevel];
      if (detail != null && detail.trim().isNotEmpty) {
        final suffix =
            leveledClasses.isNotEmpty ? ' [${leveledClasses.join(', ')}]' : '';
        logger.add(
          isEn
              ? 'Level $toLevel HP$suffix: $detail'
              : 'PV Nível $toLevel$suffix: $detail',
        );
        return;
      }
    }

    for (var lvl = fromLevel + 1; lvl <= toLevel; lvl++) {
      final detail = character.hpRollDetailsByLevel[lvl];
      if (detail == null || detail.trim().isEmpty) continue;
      logger.add(
        isEn
            ? 'Level $lvl HP: $detail'
            : 'PV Nível $lvl: $detail',
      );
    }
  }

  void _logPartialMulticlassHpIfNeeded(
    WidgetRef ref, {
    required int hpBefore,
    required String? detailBefore,
    required int levelKey,
    required List<ClassXpProgress> previousMcEntries,
    required List<ClassXpProgress> currentMcEntries,
    required bool isEn,
  }) {
    final updated = ref.read(characterProvider);
    final hpGain = updated.maxHp - hpBefore;
    final currentDetail = updated.hpRollDetailsByLevel[levelKey]?.trim();
    if (hpGain <= 0 || currentDetail == null || currentDetail.isEmpty) return;
    if (currentDetail == detailBefore?.trim()) return;

    final rules = ref.read(rulesBundleProvider).value;
    final lang = ref.read(localeProvider).languageCode;
    final prevById = {
      for (final entry in previousMcEntries) entry.classId: entry.level,
    };
    final leveledClasses = currentMcEntries
        .where((entry) => entry.level > (prevById[entry.classId] ?? 1))
        .map((entry) {
          final name = rules?.classes[entry.classId]?.localizedName(lang);
          final label =
              (name != null && name.isNotEmpty) ? name : entry.classId;
          return '$label (${entry.level})';
        })
        .toList();

    final suffix =
        leveledClasses.isNotEmpty ? ' [${leveledClasses.join(', ')}]' : '';
    ref.read(rollLogProvider.notifier).add(
          isEn
              ? 'Multiclass HP (+$hpGain)$suffix: $currentDetail'
              : 'PV multiclasse (+$hpGain)$suffix: $currentDetail',
        );
  }

  Future<void> _showClassXpTableSheet(
    BuildContext context, {
    required String className,
    required int currentLevel,
    required int currentXp,
    required Map<int, LevelProgressionEntry> progression,
    required bool isEn,
    required String localeName,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: AppTheme.primaryGold, width: 1),
      ),
      builder: (_) => _ClassXpTableSheet(
        className: className,
        currentLevel: currentLevel,
        currentXp: currentXp,
        progression: progression,
        isEn: isEn,
        localeName: localeName,
      ),
    );
  }

  Future<void> _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: currentName),
    );

    if (updated != null && updated.trim().isNotEmpty) {
      ref.read(characterProvider.notifier).updateName(updated);
      await _persistCharacter(ref);
    }
  }

  Future<void> _showAddXpDialog(BuildContext context, WidgetRef ref) async {
    final delta = await showDialog<int>(
      context: context,
      builder: (_) => const _AddXpDialog(),
    );

    if (delta == null || delta <= 0 || !context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.read(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final character = ref.read(characterProvider);
    final rules = ref.read(rulesBundleProvider).value;
    final classIds = MulticlassOption.parseClassIds(character.classId);
    final isMulticlass = classIds.length > 1;
    final split = MulticlassXpService.splitXp(delta, classIds.length);

    final hpBefore = character.maxHp;
    final detailBefore = character.hpRollDetailsByLevel[character.level];
    final prevMcEntries = isMulticlass && rules != null
        ? MulticlassXpService.computeProgress(
            characterClassId: character.classId,
            totalXp: character.experience,
            fallbackLevel: character.level,
            classes: rules.classes,
            lang: lang,
          )
        : const <ClassXpProgress>[];

    final report = ref.read(characterProvider.notifier).addExperience(delta);
    final updatedCharacter = ref.read(characterProvider);
    final nextMcEntries = isMulticlass && rules != null
        ? MulticlassXpService.computeProgress(
            characterClassId: updatedCharacter.classId,
            totalXp: updatedCharacter.experience,
            fallbackLevel: updatedCharacter.level,
            classes: rules.classes,
            lang: lang,
          )
        : const <ClassXpProgress>[];

    if (report.didLevelUp) {
      _logHpRollDetails(
        ref,
        fromLevel: report.oldLevel,
        toLevel: report.newLevel,
        isMulticlass: isMulticlass,
        previousMcEntries: prevMcEntries,
        currentMcEntries: nextMcEntries,
        isEn: isEn,
      );
    } else if (isMulticlass) {
      _logPartialMulticlassHpIfNeeded(
        ref,
        hpBefore: hpBefore,
        detailBefore: detailBefore,
        levelKey: updatedCharacter.level,
        previousMcEntries: prevMcEntries,
        currentMcEntries: nextMcEntries,
        isEn: isEn,
      );
    }

    await _persistCharacter(ref);
    if (!context.mounted) return;

    if (report.didLevelUp) {
      await _showLevelUpDialog(context, report);
    } else if (isMulticlass) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'XP adicionado: +$delta (${split.share} XP por classe)',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.xpAddedMessage(delta, report.newXp))),
      );
    }
  }

  Future<void> _showAdjustXpDialog(BuildContext context, WidgetRef ref) async {
    final character = ref.read(characterProvider);
    final rules = ref.read(rulesBundleProvider).value;
    final lang = ref.read(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final oldLevel = character.level;
    final isMulticlass =
        MulticlassOption.parseClassIds(character.classId).length > 1;

    final hpBefore = character.maxHp;
    final detailBefore = character.hpRollDetailsByLevel[character.level];
    final prevMcEntries = isMulticlass && rules != null
        ? MulticlassXpService.computeProgress(
            characterClassId: character.classId,
            totalXp: character.experience,
            fallbackLevel: character.level,
            classes: rules.classes,
            lang: lang,
          )
        : const <ClassXpProgress>[];

    final result = await showDialog<({int xp, bool recalculateLevel})>(
      context: context,
      builder: (_) => _AdjustXpDialog(initialXp: character.experience),
    );

    if (result == null || !context.mounted) return;

    ref
        .read(characterProvider.notifier)
        .setExperience(result.xp, recalculateLevel: result.recalculateLevel);

    final updated = ref.read(characterProvider);
    final nextMcEntries = isMulticlass && rules != null
        ? MulticlassXpService.computeProgress(
            characterClassId: updated.classId,
            totalXp: updated.experience,
            fallbackLevel: updated.level,
            classes: rules.classes,
            lang: lang,
          )
        : const <ClassXpProgress>[];

    if (result.recalculateLevel && updated.level > oldLevel) {
      _logHpRollDetails(
        ref,
        fromLevel: oldLevel,
        toLevel: updated.level,
        isMulticlass: isMulticlass,
        previousMcEntries: prevMcEntries,
        currentMcEntries: nextMcEntries,
        isEn: isEn,
      );
    } else if (result.recalculateLevel && isMulticlass) {
      _logPartialMulticlassHpIfNeeded(
        ref,
        hpBefore: hpBefore,
        detailBefore: detailBefore,
        levelKey: updated.level,
        previousMcEntries: prevMcEntries,
        currentMcEntries: nextMcEntries,
        isEn: isEn,
      );
    }

    await _persistCharacter(ref);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEn
              ? 'XP updated to ${updated.experience} (Lv. ${updated.level}).'
              : 'XP atualizado para ${updated.experience} (Nív. ${updated.level}).',
        ),
      ),
    );
  }

  Future<void> _showAdjustHpDialog(BuildContext context, WidgetRef ref) async {
    final character = ref.read(characterProvider);
    final isEn =
        ref.read(localeProvider).languageCode.toLowerCase().startsWith('en');

    final result = await showDialog<({int amount, bool isHeal})>(
      context: context,
      builder: (_) => _AdjustHpDialog(
        currentHp: character.currentHp,
        maxHp: character.maxHp,
        isEn: isEn,
      ),
    );

    if (result == null || result.amount <= 0 || !context.mounted) return;

    final nextHp = result.isHeal
        ? (character.currentHp + result.amount).clamp(0, character.maxHp)
        : (character.currentHp - result.amount).clamp(0, character.maxHp);

    ref.read(characterProvider.notifier).updateHp(nextHp);
    await _persistCharacter(ref);
    if (!context.mounted) return;

    final updated = ref.read(characterProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.isHeal
              ? (isEn
                  ? 'Healed +${result.amount} HP (${updated.currentHp}/${updated.maxHp}).'
                  : 'Curado +${result.amount} PV (${updated.currentHp}/${updated.maxHp}).')
              : (isEn
                  ? 'Took -${result.amount} HP damage (${updated.currentHp}/${updated.maxHp}).'
                  : 'Dano de -${result.amount} PV (${updated.currentHp}/${updated.maxHp}).'),
        ),
      ),
    );
  }

  Future<void> _showHpHistoryDialog(BuildContext context, WidgetRef ref) async {
    final character = ref.read(characterProvider);
    final isEn =
        ref.read(localeProvider).languageCode.toLowerCase().startsWith('en');

    final entries = character.hpRollsByLevel.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final recordedTotal = entries.fold<int>(0, (sum, e) => sum + e.value);

    final gainPattern = RegExp(r'=\s*(-?\d+)\s*$');
    final rows = <({String title, String? subtitle, int? hpGain})>[];

    for (final entry in entries) {
      final detail = character.hpRollDetailsByLevel[entry.key]?.trim();
      final levelLabel = isEn ? 'Level ${entry.key}' : 'Nível ${entry.key}';

      if (detail != null && detail.contains('|')) {
        final segments = detail
            .split('|')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(growable: false);

        for (final segment in segments) {
          final colonIdx = segment.indexOf(':');
          final String rowTitle;
          final String rowFormula;
          if (colonIdx > 0) {
            final className = segment.substring(0, colonIdx).trim();
            rowFormula = segment.substring(colonIdx + 1).trim();
            rowTitle = '$levelLabel — $className';
          } else {
            rowTitle = levelLabel;
            rowFormula = segment;
          }

          final match = gainPattern.firstMatch(rowFormula);
          final gain = match != null ? int.tryParse(match.group(1)!) : null;
          rows.add((
            title: rowTitle,
            subtitle: rowFormula.isEmpty ? null : rowFormula,
            hpGain: gain,
          ));
        }
      } else {
        rows.add((
          title: levelLabel,
          subtitle: (detail == null || detail.isEmpty) ? null : detail,
          hpGain: entry.value,
        ));
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEn ? 'HP History by Level' : 'Histórico de PV por nível'),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEn
                    ? 'Current HP: ${character.currentHp}/${character.maxHp}'
                    : 'PV atuais: ${character.currentHp}/${character.maxHp}',
                style: Theme.of(dialogContext).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                Text(
                  isEn
                      ? 'No level-by-level HP records saved yet.'
                      : 'Ainda não há registos de PV por nível guardados.',
                  style: Theme.of(dialogContext).textTheme.bodyMedium,
                )
              else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final row = rows[index];
                      final gain = row.hpGain;
                      final gainText = gain == null
                          ? null
                          : '${gain >= 0 ? '+' : ''}$gain PV';
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(row.title),
                        subtitle:
                            row.subtitle != null ? Text(row.subtitle!) : null,
                        trailing: gainText != null
                            ? Text(
                                gainText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      );
                    },
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEn ? 'Recorded sum' : 'Soma registada',
                      style: Theme.of(dialogContext).textTheme.bodySmall,
                    ),
                    Text(
                      '$recordedTotal PV',
                      style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isEn ? 'Close' : 'Fechar'),
          ),
        ],
      ),
    );
  }

  Future<void> _rollInitialHitDie(
    BuildContext context,
    WidgetRef ref,
    DerivedCharacterStats stats,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.read(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final character = ref.read(characterProvider);
    if (character.level != 1) return;

    final rules = ref.read(rulesBundleProvider).value;
    final componentIds = MulticlassOption.parseClassIds(character.classId);
    final isMulticlass = stats.isMulticlass || componentIds.length > 1;
    if (isMulticlass && rules != null) {
      final mcEntries = MulticlassXpService.computeProgress(
        characterClassId: character.classId,
        totalXp: character.experience,
        fallbackLevel: character.level,
        classes: rules.classes,
        lang: lang,
      );
      if (_hasMixedLevelOneMulticlass(mcEntries)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEn
                  ? 'Initial HP reroll is disabled when multiclass levels differ.'
                  : 'Re-rolagem de PV inicial desativada quando os níveis multiclasse diferem.',
            ),
          ),
        );
        return;
      }
    }

    final hitDie = stats.characterClass?.hitDie ??
        (componentIds.isNotEmpty
            ? rules?.classes[componentIds.first]?.hitDie
            : null);

    if (hitDie == null || hitDie.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.hitDieUnavailable)),
      );
      return;
    }

    final res = ref.read(characterProvider.notifier).rollInitialHitDie();
    if (res == null || !context.mounted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.hitDieUnavailable)),
        );
      }
      return;
    }

    final updated = ref.read(characterProvider);
    final formula = updated.hpRollDetailsByLevel[1]?.trim();
    final dieLabel =
        hitDie.trim().toLowerCase().startsWith('d') ? hitDie.trim() : 'd$hitDie';
    final bText = res.conBonus >= 0 ? '+${res.conBonus}' : '${res.conBonus}';
    final hasMulticlassFormula =
        isMulticlass && formula != null && formula.isNotEmpty;

    final logMessage = hasMulticlassFormula
        ? (isEn
            ? 'Initial multiclass HP: $formula'
            : 'PV inicial multiclasse: $formula')
        : l10n.hitDieRolledOne(
            dieLabel,
            res.effectiveRoll,
            bText,
            res.gained,
          );

    ref.read(rollLogProvider.notifier).add(logMessage);

    await _persistCharacter(ref);
    if (!context.mounted) return;

    final snackMessage = hasMulticlassFormula
        ? logMessage
        : (isEn
            ? 'Initial HP rolled ($dieLabel): +${res.gained} HP.'
            : 'PV inicial rolado ($dieLabel): +${res.gained} PV.');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMessage)),
    );
  }

  Future<void> _showLevelUpDialog(BuildContext context, LevelUpReport report) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.auto_awesome, size: 36),
        title: Text(l10n.levelUpTitle(report.newLevel)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.levelUpSubtitle,
                style: Theme.of(dialogContext).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              ...report.reminders.map(
                (reminder) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(reminder)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.gotIt),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final lang = locale.languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;
    final stats = ref.watch(derivedStatsProvider);

    if (rules == null || stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final xpProgress = stats.xpProgress(character.experience, character.level);
    final currentAlignment = _normalizeAlignment(character.alignment);
    final eff = stats.effectiveAbilities;
    final race = stats.race;
    final isMulticlass = MulticlassOption.isMulticlassId(character.classId);
    final classRule = stats.characterClass ?? rules.classes[character.classId];
    final progression =
        classRule?.levelProgression ?? const <int, LevelProgressionEntry>{};

    final mcEntries = isMulticlass
        ? MulticlassXpService.computeProgress(
            characterClassId: character.classId,
            totalXp: character.experience,
            fallbackLevel: character.level,
            classes: rules.classes,
            lang: lang,
          )
        : const <ClassXpProgress>[];

    final hasMixedLevelOne = _hasMixedLevelOneMulticlass(mcEntries);
    final canRollInitialHp = character.level == 1 && !hasMixedLevelOne;
    final canChangeRaceAndClass = character.level <= 1;

    final mcOptions = MulticlassCatalog.optionsForRace(character.raceId);
    final classItems = <DropdownMenuItem<String>>[
      ...rules.classes.values.map(
        (cls) => DropdownMenuItem(
          value: cls.id,
          child: Text(
            cls.localizedName(lang),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      ...mcOptions.map(
        (mc) => DropdownMenuItem(
          value: mc.id,
          child: Text(
            mc.localizedLabel(lang),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];

    final validClassValues = classItems.map((e) => e.value).toSet();
    final initialClassValue = validClassValues.contains(character.classId)
        ? character.classId
        : (rules.classes.containsKey(character.classId)
            ? character.classId
            : rules.classes.keys.first);

    final raceDropdown = Tooltip(
      message: canChangeRaceAndClass
          ? ''
          : (isEn
              ? 'Race is locked after level 1'
              : 'Raça bloqueada após o nível 1'),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: rules.races.containsKey(character.raceId)
            ? character.raceId
            : rules.races.keys.first,
        decoration: InputDecoration(
          labelText: l10n.raceLabel,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: rules.races.values
            .map(
              (r) => DropdownMenuItem(
                value: r.id,
                child: Text(
                  r.localizedName(lang),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: canChangeRaceAndClass
            ? (value) async {
                if (value != null) {
                  ref.read(characterProvider.notifier).updateRace(value);
                  await _persistCharacter(ref);
                }
              }
            : null,
      ),
    );

    final classDropdown = Tooltip(
      message: canChangeRaceAndClass
          ? ''
          : (isEn
              ? 'Class is locked after level 1'
              : 'Classe bloqueada após o nível 1'),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: initialClassValue,
        decoration: InputDecoration(
          labelText: l10n.classLabel,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: classItems,
        onChanged: canChangeRaceAndClass
            ? (value) async {
                if (value != null) {
                  final prevDetail = character.hpRollDetailsByLevel[1];
                  ref.read(characterProvider.notifier).updateClass(value);
                  final updated = ref.read(characterProvider);
                  final nextDetail = updated.hpRollDetailsByLevel[1]?.trim();
                  if (updated.level == 1 &&
                      nextDetail != null &&
                      nextDetail.isNotEmpty &&
                      nextDetail != prevDetail) {
                    ref.read(rollLogProvider.notifier).add(
                          isEn
                              ? 'Initial multiclass HP: $nextDetail'
                              : 'PV inicial multiclasse: $nextDetail',
                        );
                  }
                  await _persistCharacter(ref);
                }
              }
            : null,
      ),
    );

    final alignmentDropdown = DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: currentAlignment,
      decoration: InputDecoration(
        labelText: isEn ? 'Alignment' : 'Alinhamento',
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: _alignmentOptions
          .map(
            (option) => DropdownMenuItem(
              value: option,
              child: Text(
                _localizedAlignmentLabel(option, isEn),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: (value) async {
        if (value != null) {
          ref.read(characterProvider.notifier).loadCharacter(
                character.copyWith(alignment: value),
              );
          await _persistCharacter(ref);
        }
      },
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        character.name,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.editNameTitle,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () =>
                          _showEditNameDialog(context, ref, character.name),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 640) {
                      return Row(
                        children: [
                          Expanded(child: raceDropdown),
                          const SizedBox(width: 12),
                          Expanded(child: classDropdown),
                          const SizedBox(width: 12),
                          Expanded(child: alignmentDropdown),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: raceDropdown),
                            const SizedBox(width: 12),
                            Expanded(child: classDropdown),
                          ],
                        ),
                        const SizedBox(height: 12),
                        alignmentDropdown,
                      ],
                    );
                  },
                ),
                if (!canChangeRaceAndClass) ...[
                  const SizedBox(height: 6),
                  Text(
                    isEn
                        ? 'Race and class are locked after advancing past level 1.'
                        : 'Raça e classe ficam bloqueadas após avançar do nível 1.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (character.classId == 'Specialist') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: rules.specialistSchools.any(
                      (s) => s.id == character.specialistSchoolId,
                    )
                        ? character.specialistSchoolId
                        : null,
                    decoration: InputDecoration(
                      labelText: l10n.specialistSchoolLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: rules.specialistSchools
                        .map(
                          (school) => DropdownMenuItem(
                            value: school.id,
                            child: Text(
                              '${school.localizedSpecialistName(lang)} '
                              '(${school.localizedSchoolName(lang)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) async {
                      ref
                          .read(characterProvider.notifier)
                          .updateSpecialistSchool(value);
                      await _persistCharacter(ref);
                    },
                  ),
                  if (character.specialistSchoolId != null)
                    Builder(
                      builder: (context) {
                        final matches = rules.specialistSchools
                            .where((s) => s.id == character.specialistSchoolId);
                        if (matches.isEmpty) return const SizedBox.shrink();
                        final school = matches.first;
                        final qualifies = school.qualifies(
                          raceId: character.raceId,
                          scores: eff.asMap(),
                        );
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            l10n.oppositionSchoolsLabel(
                              school.oppositionSchools.join(', '),
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: qualifies
                                  ? null
                                  : theme.colorScheme.error,
                            ),
                          ),
                        );
                      },
                    ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Text(
                      l10n.levelAndXp(character.level, character.experience),
                      style: theme.textTheme.titleMedium,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: isEn ? 'Class XP awards' : 'Prémios por classe',
                          icon: const Icon(Icons.military_tech_outlined),
                          onPressed: () => ClassXpAwardsSheet.show(
                            context,
                            characterClassId: character.classId,
                            isEn: isEn,
                          ),
                        ),
                        if (!isMulticlass)
                          IconButton(
                            tooltip: isEn ? 'XP table' : 'Tabela de XP',
                            icon: const Icon(Icons.table_chart_outlined),
                            onPressed: () => _showClassXpTableSheet(
                              context,
                              className: classRule?.localizedName(lang) ??
                                  character.classId,
                              currentLevel: character.level,
                              currentXp: character.experience,
                              progression: progression,
                              isEn: isEn,
                              localeName: locale.toLanguageTag(),
                            ),
                          ),
                        IconButton(
                          tooltip: isEn ? 'Adjust XP' : 'Ajustar XP',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _showAdjustXpDialog(context, ref),
                        ),
                        const SizedBox(width: 4),
                        FilledButton.tonalIcon(
                          onPressed: () => _showAddXpDialog(context, ref),
                          icon: const Icon(Icons.add),
                          label: Text(l10n.xpButton),
                        ),
                      ],
                    ),
                  ],
                ),
                if (isMulticlass)
                  MulticlassXpSection(
                    entries: mcEntries,
                    isEn: isEn,
                    localeName: locale.toLanguageTag(),
                  )
                else if (xpProgress != null && stats.nextLevelXp != null) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: xpProgress),
                  const SizedBox(height: 4),
                  Text(
                    l10n.nextLevelAt(stats.nextLevelXp!),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const PhysicalCharacteristicsCard(),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: l10n.hpShort,
                value: '${character.currentHp}/${character.maxHp}',
                footer: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 2,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isEn
                          ? 'Apply damage or healing'
                          : 'Aplicar dano ou cura',
                      onPressed: () => _showAdjustHpDialog(context, ref),
                      icon: const Icon(Icons.healing_outlined),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: canRollInitialHp
                          ? (isEn
                              ? 'Roll / reroll initial hit die'
                              : 'Rolar / re-rolar dado de vida inicial')
                          : (hasMixedLevelOne
                              ? (isEn
                                  ? 'Disabled while one multiclass is at level 1'
                                  : 'Desativado enquanto uma classe multiclasse está no nível 1')
                              : (isEn
                                  ? 'Initial hit die is only available at level 1'
                                  : 'Dado inicial disponível apenas no nível 1')),
                      onPressed: canRollInitialHp
                          ? () => _rollInitialHitDie(context, ref, stats)
                          : null,
                      icon: const Icon(Icons.casino_outlined),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isEn ? 'HP history' : 'Histórico de PV',
                      onPressed: () => _showHpHistoryDialog(context, ref),
                      icon: const Icon(Icons.history),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                label: l10n.acShort,
                value: '${stats.effectiveArmorClass}',
                subtitle: l10n.acBase(character.baseArmorClass),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                label: l10n.thac0Short,
                value: stats.baseThac0?.toString() ?? '—',
                subtitle: stats.attacksPerRound != null
                    ? l10n.attacksPerRoundShort(stats.attacksPerRound!)
                    : (stats.baseBab != null
                        ? l10n.babShort(stats.baseBab!)
                        : l10n.notAvailable),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.abilitiesTitle, style: theme.textTheme.titleMedium),
            TextButton.icon(
              onPressed: () => AbilityRollerDialog.show(context),
              icon: const Icon(Icons.casino_outlined, size: 18),
              label: Text(l10n.rollAbilitiesButton),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _AbilityListRow(
                title: l10n.attrStrength,
                score: _formatScoreWithRaceMod(
                  eff.formattedStrength,
                  race?.modifierFor('strength') ?? 0,
                ),
                details: stats.strength == null
                    ? ''
                    : '${l10n.abilityHitProb}: ${_formatSigned(stats.strength!.hitProb)}  •  '
                        '${l10n.abilityDamageAdj}: ${_formatSigned(stats.strength!.damageAdj)}\n'
                        '${l10n.abilityWeightAllowance}: ${stats.strength!.weightAllowance.toStringAsFixed(1)} kg  •  '
                        '${l10n.abilityMaxPress}: ${stats.strength!.maxPress.toStringAsFixed(1)} kg\n'
                        '${l10n.abilityOpenDoors}: ${stats.strength!.openDoors}  •  '
                        '${l10n.abilityBendBars}: ${stats.strength!.bendBars}%',
                onTap: () => AbilityDetailDialog.show(context, 'strength'),
              ),
              const Divider(height: 1),
              _AbilityListRow(
                title: l10n.attrDexterity,
                score: _formatScoreWithRaceMod(
                  '${eff.dexterity}',
                  race?.modifierFor('dexterity') ?? 0,
                ),
                details: stats.dexterity == null
                    ? ''
                    : '${l10n.abilityReactionAdj}: ${_formatSigned(stats.dexterity!.reactionAdj)}  •  '
                        '${l10n.abilityMissileAdj}: ${_formatSigned(stats.dexterity!.missileAttackAdj)}\n'
                        '${l10n.abilityDefensiveAdj}: ${_formatSigned(stats.dexterity!.defensiveAdj)}',
                onTap: () => AbilityDetailDialog.show(context, 'dexterity'),
              ),
              const Divider(height: 1),
              _AbilityListRow(
                title: l10n.attrConstitution,
                score: _formatScoreWithRaceMod(
                  '${eff.constitution}',
                  race?.modifierFor('constitution') ?? 0,
                ),
                details: stats.constitution == null
                    ? ''
                    : '${l10n.abilityHpAdj}: ${_formatSigned(stats.constitutionHpBonus)}  •  '
                        '${l10n.abilityPoisonSave}: ${_formatSigned(stats.constitution!.poisonSaveAdj)}\n'
                        '${l10n.abilitySystemShock}: ${stats.constitution!.systemShock}%  •  '
                        '${l10n.abilityResurrection}: ${stats.constitution!.resurrectionSurvival}%',
                onTap: () => AbilityDetailDialog.show(context, 'constitution'),
              ),
              const Divider(height: 1),
              _AbilityListRow(
                title: l10n.attrIntelligence,
                score: _formatScoreWithRaceMod(
                  '${eff.intelligence}',
                  race?.modifierFor('intelligence') ?? 0,
                ),
                details: stats.intelligence == null
                    ? ''
                    : '${l10n.abilityLanguages}: ${stats.intelligence!.numLanguages}  •  '
                        '${l10n.abilityLearnSpell}: ${stats.intelligence!.chanceToLearnSpell}%\n'
                        '${l10n.abilityMaxSpellLevel}: ${stats.intelligence!.maxSpellLevel == 0 ? '—' : stats.intelligence!.maxSpellLevel}  •  '
                        '${l10n.abilityMaxSpellsPerLevel}: ${stats.intelligence!.maxSpellsPerLevel >= 999 ? l10n.abilityAll : stats.intelligence!.maxSpellsPerLevel}',
                onTap: () => AbilityDetailDialog.show(context, 'intelligence'),
              ),
              const Divider(height: 1),
              _AbilityListRow(
                title: l10n.attrWisdom,
                score: _formatScoreWithRaceMod(
                  '${eff.wisdom}',
                  race?.modifierFor('wisdom') ?? 0,
                ),
                details: stats.wisdom == null
                    ? ''
                    : '${l10n.abilityMagicDefense}: ${_formatSigned(stats.wisdom!.magicDefenseAdj)}  •  '
                        '${l10n.abilitySpellFailure}: ${stats.wisdom!.spellFailureChance}%\n'
                        '${l10n.abilityBonusSpells}: ${stats.wisdom!.bonusSpells.isEmpty ? l10n.abilityNone : stats.wisdom!.bonusSpells.join(', ')}',
                onTap: () => AbilityDetailDialog.show(context, 'wisdom'),
              ),
              const Divider(height: 1),
              _AbilityListRow(
                title: l10n.attrCharisma,
                score: _formatScoreWithRaceMod(
                  '${eff.charisma}',
                  race?.modifierFor('charisma') ?? 0,
                ),
                details: stats.charisma == null
                    ? ''
                    : '${l10n.abilityMaxHenchmen}: ${stats.charisma!.maxHenchmen}  •  '
                        '${l10n.abilityLoyaltyBase}: ${_formatSigned(stats.charisma!.loyaltyBase)}\n'
                        '${l10n.abilityReactionAdj}: ${_formatSigned(stats.charisma!.reactionAdj)}',
                onTap: () => AbilityDetailDialog.show(context, 'charisma'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.savingThrowsTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _SavingThrowsCard(
          stats: stats,
          table: rules.savingThrows,
          languageCode: lang,
        ),
        const SizedBox(height: 16),
        Text(
          isEn ? 'Racial Abilities' : 'Habilidades Específicas',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        RacialAbilitiesCard(
          raceId: character.raceId,
          classId: character.classId,
          isEn: isEn,
        ),
        const SizedBox(height: 16),
        const BackstoryAndEventsCard(),
      ],
    );
  }
}

class _AdjustHpDialog extends StatefulWidget {
  final int currentHp;
  final int maxHp;
  final bool isEn;

  const _AdjustHpDialog({
    required this.currentHp,
    required this.maxHp,
    required this.isEn,
  });

  @override
  State<_AdjustHpDialog> createState() => _AdjustHpDialogState();
}

class _AdjustHpDialogState extends State<_AdjustHpDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isHeal = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null || parsed <= 0) return;
    Navigator.of(context).pop((amount: parsed, isHeal: _isHeal));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isEn = widget.isEn;

    return AlertDialog(
      title: Text(isEn ? 'Adjust HP' : 'Ajustar PV'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isEn
                ? 'Current HP: ${widget.currentHp}/${widget.maxHp}'
                : 'PV atuais: ${widget.currentHp}/${widget.maxHp}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(Icons.heart_broken_outlined, size: 18),
                label: Text(isEn ? 'Damage' : 'Dano'),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(Icons.favorite_border, size: 18),
                label: Text(isEn ? 'Heal' : 'Cura'),
              ),
            ],
            selected: {_isHeal},
            onSelectionChanged: (selection) {
              setState(() => _isHeal = selection.first);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: isEn ? 'HP amount' : 'Valor em PV',
              hintText: isEn ? 'e.g. 6' : 'ex: 6',
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            _isHeal
                ? (isEn ? 'Apply heal' : 'Aplicar cura')
                : (isEn ? 'Apply damage' : 'Aplicar dano'),
          ),
        ),
      ],
    );
  }
}

class _ClassXpTableSheet extends StatelessWidget {
  const _ClassXpTableSheet({
    required this.className,
    required this.currentLevel,
    required this.currentXp,
    required this.progression,
    required this.isEn,
    required this.localeName,
  });

  final String className;
  final int currentLevel;
  final int currentXp;
  final Map<int, LevelProgressionEntry> progression;
  final bool isEn;
  final String localeName;

  @override
  Widget build(BuildContext context) {
    final levels = progression.keys.toList()..sort();
    final formatter = NumberFormat.decimalPattern(localeName);
    final hasThac0 = progression.values.any((entry) => entry.thac0 != null);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEn ? 'XP Table — $className' : 'Tabela de XP — $className',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isEn
                  ? 'Current level: $currentLevel • Current XP: ${formatter.format(currentXp)}'
                  : 'Nível atual: $currentLevel • XP atual: ${formatter.format(currentXp)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (levels.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  isEn
                      ? 'XP table not available for this class.'
                      : 'Tabela de XP não disponível para esta classe.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.55,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          const WidgetStatePropertyAll(AppTheme.surfaceLight),
                      columns: [
                        DataColumn(label: Text(isEn ? 'Lv.' : 'Nív.')),
                        const DataColumn(label: Text('XP'), numeric: true),
                        DataColumn(label: Text(isEn ? 'HD' : 'DV')),
                        if (hasThac0)
                          DataColumn(
                            label: Text(isEn ? 'THAC0' : 'TAC0'),
                            numeric: true,
                          ),
                        DataColumn(label: Text(isEn ? 'Status' : 'Status')),
                      ],
                      rows: [
                        for (final level in levels)
                          _buildLevelRow(
                            context,
                            entry: progression[level]!,
                            hasThac0: hasThac0,
                            formatter: formatter,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  DataRow _buildLevelRow(
    BuildContext context, {
    required LevelProgressionEntry entry,
    required bool hasThac0,
    required NumberFormat formatter,
  }) {
    final isCurrent = entry.level == currentLevel;
    final isReached = currentXp >= entry.xp;

    final statusLabel = isCurrent
        ? (isEn ? 'Current' : 'Atual')
        : isReached
            ? (isEn ? 'Reached' : 'Alcançado')
            : (isEn ? 'Pending' : 'Pendente');

    final rowColor =
        isCurrent ? AppTheme.primaryGold.withValues(alpha: 0.14) : null;
    final textColor = isCurrent ? AppTheme.primaryGold : null;
    final fontWeight = isCurrent ? FontWeight.bold : FontWeight.normal;

    return DataRow(
      color: rowColor == null ? null : WidgetStatePropertyAll(rowColor),
      cells: [
        DataCell(
          Text(
            '${entry.level}',
            style: TextStyle(color: textColor, fontWeight: fontWeight),
          ),
        ),
        DataCell(
          Text(
            formatter.format(entry.xp),
            style: TextStyle(color: textColor, fontWeight: fontWeight),
          ),
        ),
        DataCell(
          Text(
            entry.hitDice,
            style: TextStyle(color: textColor, fontWeight: fontWeight),
          ),
        ),
        if (hasThac0)
          DataCell(
            Text(
              entry.thac0?.toString() ?? '—',
              style: TextStyle(color: textColor, fontWeight: fontWeight),
            ),
          ),
        DataCell(
          Text(
            statusLabel,
            style: TextStyle(
              color: isCurrent
                  ? AppTheme.primaryGold
                  : isReached
                      ? const Color(0xFF00E676)
                      : Theme.of(context).textTheme.bodySmall?.color,
              fontWeight: fontWeight,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final Widget? footer;

  const _MetricCard({
    required this.label,
    required this.value,
    this.subtitle,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
            ?footer,
          ],
        ),
      ),
    );
  }
}

class _AbilityListRow extends StatelessWidget {
  final String title;
  final String score;
  final String details;
  final VoidCallback onTap;

  const _AbilityListRow({
    required this.title,
    required this.score,
    required this.details,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 124,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.labelLarge),
                  Text(
                    score,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                details,
                style: theme.textTheme.bodySmall,
              ),
            ),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SavingThrowsCard extends ConsumerWidget {
  final DerivedCharacterStats stats;
  final SavingThrowTable table;
  final String languageCode;

  const _SavingThrowsCard({
    required this.stats,
    required this.table,
    required this.languageCode,
  });

  void _rollSavingThrow(
    BuildContext context,
    WidgetRef ref, {
    required String name,
    required int target,
    required bool isEn,
  }) {
    final roll = ref.read(diceRollerProvider).rollD20();
    final success = roll >= target;

    final message = isEn
        ? (success
            ? '$name: rolled $roll (target $target+) — Success!'
            : '$name: rolled $roll (target $target+) — Failure!')
        : (success
            ? '$name: $roll no d20 (alvo $target+) — Sucesso!'
            : '$name: $roll no d20 (alvo $target+) — Falha!');

    ref.read(rollLogProvider.notifier).add(message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isEn = languageCode.toLowerCase().startsWith('en');
    final saves = stats.savingThrows;
    if (saves == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.savingThrowsMissing),
        ),
      );
    }

    return Card(
      child: Column(
        children: table.categories.entries.map((entry) {
          final name = entry.value.localizedName(languageCode);
          final value = saves.valueForCategory(entry.key);
          return ListTile(
            dense: true,
            title: Text(name),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$value',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: isEn
                      ? 'Roll saving throw ($value+)'
                      : 'Rolar salvaguarda ($value+)',
                  icon: const Icon(Icons.casino_outlined),
                  onPressed: () => _rollSavingThrow(
                    context,
                    ref,
                    name: name,
                    target: value,
                    isEn: isEn,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AdjustXpDialog extends ConsumerStatefulWidget {
  final int initialXp;

  const _AdjustXpDialog({required this.initialXp});

  @override
  ConsumerState<_AdjustXpDialog> createState() => _AdjustXpDialogState();
}

class _AdjustXpDialogState extends ConsumerState<_AdjustXpDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.initialXp}',
  );
  bool _recalculateLevel = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null) return;
    Navigator.of(context).pop((
      xp: parsed < 0 ? 0 : parsed,
      recalculateLevel: _recalculateLevel,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEn =
        ref.watch(localeProvider).languageCode.toLowerCase().startsWith('en');

    return AlertDialog(
      title: Text(isEn ? 'Adjust XP' : 'Ajustar XP'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: isEn ? 'Total XP' : 'XP total',
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _recalculateLevel,
            title: Text(
              isEn
                  ? 'Recalculate level from XP table'
                  : 'Recalcular nível pela tabela de XP',
            ),
            onChanged: (value) {
              setState(() => _recalculateLevel = value ?? true);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _AddXpDialog extends StatefulWidget {
  const _AddXpDialog();

  @override
  State<_AddXpDialog> createState() => _AddXpDialogState();
}

class _AddXpDialogState extends State<_AddXpDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = int.tryParse(_controller.text.trim());
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.addXpTitle),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: InputDecoration(
          labelText: l10n.xpAmountLabel,
          hintText: l10n.xpAmountHint,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.apply),
        ),
      ],
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  final String initialName;

  const _EditNameDialog({required this.initialName});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) return;
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.editNameTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: l10n.characterNameLabel,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (_) => _save(),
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