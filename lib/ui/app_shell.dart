import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/rules/rules.dart';
import '../providers/character_providers.dart';
import '../providers/characters_roster_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/roll_log_provider.dart';
import '../providers/rules_providers.dart';
import '../services/character_calculator.dart';
import 'pdf_preview_page.dart';
import 'tabs/inventory_tab.dart';
import 'tabs/magic_tab.dart';
import 'tabs/skills_combat_tab.dart';
import 'tabs/stats_tab.dart';
import 'widgets/dice_roller_sheet.dart';

/// Root scaffold hosting the 4 main AD&D 2e character sheet tabs.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _currentIndex = 0;
  bool _allowPop = false;
  late final AppLifecycleListener _exitListener;

  static const List<Widget> _tabs = [
    StatsTab(),
    SkillsCombatTab(),
    InventoryTab(),
    MagicTab(),
  ];

  @override
  void initState() {
    super.initState();
    _exitListener = AppLifecycleListener(
      onExitRequested: _handleAppExitRequest,
    );
  }

  @override
  void dispose() {
    _exitListener.dispose();
    super.dispose();
  }

  String _formatClassDisplayName({
    required String rawClassId,
    required String languageCode,
    RulesBundle? rules,
    DerivedCharacterStats? derived,
  }) {
    final fromDerived = derived?.classDisplayName(languageCode).trim();
    if (fromDerived != null &&
        fromDerived.isNotEmpty &&
        !fromDerived.toLowerCase().startsWith('mc:') &&
        !fromDerived.contains('+')) {
      return fromDerived;
    }

    final isEn = languageCode.toLowerCase().startsWith('en');
    final withoutPrefix =
        rawClassId.replaceFirst(RegExp(r'^mc:', caseSensitive: false), '');
    final parts = withoutPrefix
        .split(RegExp(r'[/+,&]+'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .map((part) {
          final fromRules = rules?.classes[part]?.localizedName(languageCode);
          if (fromRules != null && fromRules.trim().isNotEmpty) {
            return fromRules.trim();
          }
          return switch (part.toLowerCase()) {
            'fighter' || 'warrior' || 'guerreiro' =>
              isEn ? 'Fighter' : 'Guerreiro',
            'mage' || 'wizard' || 'mago' => isEn ? 'Mage' : 'Mago',
            'cleric' || 'priest' || 'clerigo' || 'clérigo' =>
              isEn ? 'Cleric' : 'Clérigo',
            'thief' || 'rogue' || 'ladrao' || 'ladrão' =>
              isEn ? 'Thief' : 'Ladrão',
            'ranger' || 'patrulheiro' => isEn ? 'Ranger' : 'Patrulheiro',
            'paladin' || 'paladino' => isEn ? 'Paladin' : 'Paladino',
            'bard' || 'bardo' => isEn ? 'Bard' : 'Bardo',
            'druid' || 'druida' => isEn ? 'Druid' : 'Druida',
            _ => part,
          };
        })
        .toList();

    final deduped = <String>[];
    for (final label in parts) {
      if (!deduped.contains(label)) {
        deduped.add(label);
      }
    }
    return deduped.join('/');
  }

  Future<void> _saveCurrentCharacter({bool showFeedback = false}) async {
    final character = ref.read(characterProvider);
    await ref.read(charactersRosterProvider.notifier).saveCharacter(character);
    if (!showFeedback || !mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.characterSavedMessage(character.name))),
    );
  }

  Future<String?> _showSaveChangesDialog() {
    final isEn =
        ref.read(localeProvider).languageCode.toLowerCase().startsWith('en');
    final character = ref.read(characterProvider);

    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isEn ? 'Save changes?' : 'Salvar alterações?',
        ),
        content: Text(
          isEn
              ? 'Do you want to save changes to "${character.name}" before closing?'
              : 'Deseja salvar as alterações em "${character.name}" antes de fechar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('cancel'),
            child: Text(isEn ? 'Cancel' : 'Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('discard'),
            child: Text(isEn ? 'Exit without saving' : 'Sair sem salvar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop('save'),
            child: Text(isEn ? 'Save and exit' : 'Salvar e sair'),
          ),
        ],
      ),
    );
  }

  /// Intercepts the OS window close button (X on Windows).
  Future<AppExitResponse> _handleAppExitRequest() async {
    if (!mounted) return AppExitResponse.exit;

    final action = await _showSaveChangesDialog();
    if (action == null || action == 'cancel') {
      return AppExitResponse.cancel;
    }

    if (action == 'save') {
      await _saveCurrentCharacter();
    }

    return AppExitResponse.exit;
  }

  /// Intercepts the in-app back button / navigation pop.
  Future<void> _confirmAndExit() async {
    final action = await _showSaveChangesDialog();
    if (!mounted || action == null || action == 'cancel') return;

    if (action == 'save') {
      await _saveCurrentCharacter();
    }

    if (!mounted) return;
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  Future<void> _exportRollLogTxt(BuildContext context) async {
    final isEn =
        ref.read(localeProvider).languageCode.toLowerCase().startsWith('en');
    final character = ref.read(characterProvider);
    final text = ref.read(rollLogProvider.notifier).exportAsText(
          characterName: character.name,
          isEn: isEn,
        );

    final now = DateTime.now();
    final safeName = character.name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName =
        'rolagens_${safeName.isEmpty ? 'personagem' : safeName}_'
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}-${now.second.toString().padLeft(2, '0')}.txt';

    String? savedPath;
    try {
      final homeDir = Platform.environment['USERPROFILE'] ??
          Platform.environment['HOME'];
      final targetDir = (homeDir != null && homeDir.isNotEmpty)
          ? Directory('$homeDir${Platform.pathSeparator}Downloads')
          : Directory.systemTemp;
      final dir = await targetDir.exists() ? targetDir : Directory.systemTemp;
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsString(text);
      savedPath = file.path;
    } catch (_) {
      savedPath = null;
    }

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isEn ? 'Export Roll History (.txt)' : 'Exportar Rolagens (.txt)',
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (savedPath != null) ...[
                Text(
                  isEn ? 'Saved to: $savedPath' : 'Salvo em: $savedPath',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
              ],
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isEn ? 'Close' : 'Fechar'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isEn
                        ? 'Roll history copied to clipboard.'
                        : 'Histórico de rolagens copiado.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 18),
            label: Text(isEn ? 'Copy' : 'Copiar'),
          ),
        ],
      ),
    );
  }

  void _showRollHistory(BuildContext context) {
    final isEn =
        ref.read(localeProvider).languageCode.toLowerCase().startsWith('en');
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Consumer(
        builder: (context, ref, _) {
          final logs = ref.watch(rollLogProvider);
          final onSurface = Theme.of(context).colorScheme.onSurface;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEn ? 'Session Roll History' : 'Histórico de Rolagens',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (logs.isNotEmpty) ...[
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: onSurface,
                        ),
                        onPressed: () => _exportRollLogTxt(context),
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('.txt'),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: onSurface,
                        ),
                        onPressed: () =>
                            ref.read(rollLogProvider.notifier).clear(),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(isEn ? 'Clear' : 'Limpar'),
                      ),
                    ],
                  ],
                ),
                const Divider(height: 8),
                if (logs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      isEn
                          ? 'No rolls in this session yet.'
                          : 'Nenhuma rolagem nesta sessão ainda.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        final entry = logs[index];
                        return ListTile(
                          dense: true,
                          leading: Text(
                            entry.formattedTime,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          title: Text(entry.message),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.watch(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;
    DerivedCharacterStats? derived;
    if (rules != null) {
      try {
        derived = DerivedCharacterStats.compute(
          character: character,
          rules: rules,
        );
      } catch (_) {
        derived = null;
      }
    }
    final rollLogs = ref.watch(rollLogProvider);
    final latestRoll = rollLogs.isNotEmpty ? rollLogs.first : null;
    final raceName = rules?.races[character.raceId]?.localizedName(lang) ??
        character.raceId;
    final className = _formatClassDisplayName(
      rawClassId: character.classId,
      languageCode: lang,
      rules: rules,
      derived: derived,
    );
    final theme = Theme.of(context);

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmAndExit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(character.name),
              Text(
                '$raceName • $className ${l10n.levelLabel(character.level)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: l10n.saveCharacterTooltip,
              icon: const Icon(Icons.save_outlined),
              onPressed: () => _saveCurrentCharacter(showFeedback: true),
            ),
            TextButton(
              onPressed: () => ref.read(localeProvider.notifier).toggle(),
              child: Tooltip(
                message: l10n.toggleLanguageTooltip,
                child: Text(lang.toUpperCase()),
              ),
            ),
            IconButton(
              tooltip: l10n.exportPdfTooltip,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PdfPreviewPage(),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: l10n.diceRollerTitle,
              icon: const Icon(Icons.casino),
              onPressed: () => DiceRollerSheet.show(context),
            ),
          ],
        ),
        body: Column(
          children: [
            if (latestRoll != null)
              Material(
                color: theme.colorScheme.secondaryContainer,
                child: InkWell(
                  onTap: () => _showRollHistory(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.casino_outlined,
                          size: 18,
                          color: Colors.black,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            latestRoll.message,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${rollLogs.length}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.black,
                          ),
                        ),
                        IconButton(
                          tooltip: isEn ? 'Export .txt' : 'Exportar .txt',
                          color: Colors.black,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.download_outlined, size: 18),
                          onPressed: () => _exportRollLogTxt(context),
                        ),
                        IconButton(
                          tooltip: isEn ? 'Roll history' : 'Histórico',
                          color: Colors.black,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.history, size: 18),
                          onPressed: () => _showRollHistory(context),
                        ),
                        IconButton(
                          tooltip: isEn ? 'Clear' : 'Limpar',
                          color: Colors.black,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () =>
                              ref.read(rollLogProvider.notifier).clear(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: _tabs,
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) =>
              setState(() => _currentIndex = index),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l10n.tabStatus,
            ),
            NavigationDestination(
              icon: const Icon(Icons.shield_outlined),
              selectedIcon: const Icon(Icons.shield),
              label: l10n.tabSkills,
            ),
            NavigationDestination(
              icon: const Icon(Icons.inventory_2_outlined),
              selectedIcon: const Icon(Icons.inventory_2),
              label: l10n.tabInventory,
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_fix_high_outlined),
              selectedIcon: const Icon(Icons.auto_fix_high),
              label: l10n.tabMagic,
            ),
          ],
        ),
      ),
    );
  }
}