import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/character/character.dart';
import '../models/rules/rules.dart';
import '../providers/character_providers.dart';
import '../providers/characters_roster_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/rules_providers.dart';
import '../services/character_calculator.dart';
import 'app_shell.dart';
import 'pdf_preview_page.dart';
import 'widgets/dice_roller_sheet.dart';

/// Initial character management screen (create, open/edit, save, duplicate, export, import, delete).
class CharacterRosterPage extends ConsumerWidget {
  const CharacterRosterPage({super.key});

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

  Future<void> _openCharacter(
    BuildContext context,
    WidgetRef ref,
    Character character,
  ) async {
    ref.read(characterProvider.notifier).loadCharacter(character);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AppShell(),
      ),
    );
  }

  Future<void> _showCreateDialog(
    BuildContext context,
    WidgetRef ref,
    RulesBundle rules,
  ) async {
    final created = await showDialog<Character>(
      context: context,
      builder: (_) => _CreateCharacterDialog(rules: rules),
    );
    if (created == null || !context.mounted) return;
    await _openCharacter(context, ref, created);
  }

  Future<void> _showExportJsonDialog(
    BuildContext context,
    WidgetRef ref,
    Character character,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final jsonText =
        ref.read(charactersRosterProvider.notifier).exportToJson(character);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${character.name} — JSON'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonText,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.close),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.copiedToClipboard)),
              );
            },
            icon: const Icon(Icons.copy, size: 18),
            label: Text(l10n.copyButton),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportJsonDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final raw = await showDialog<String>(
      context: context,
      builder: (_) => const _ImportJsonDialog(),
    );
    if (raw == null || raw.trim().isEmpty || !context.mounted) return;

    try {
      final imported = await ref
          .read(charactersRosterProvider.notifier)
          .importFromJson(raw);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.importSuccessMessage(imported.name))),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.importErrorMessage('$e'))),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Character character,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteCharacterTitle),
        content: Text(l10n.deleteCharacterBody(character.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(charactersRosterProvider.notifier)
          .deleteCharacter(character.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final lang = ref.watch(localeProvider).languageCode;
    final isEn = lang.toLowerCase().startsWith('en');
    final rules = ref.watch(rulesBundleProvider).value;
    final rosterAsync = ref.watch(charactersRosterProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.rosterTitle),
        actions: [
          TextButton(
            onPressed: () => ref.read(localeProvider.notifier).toggle(),
            child: Tooltip(
              message: l10n.toggleLanguageTooltip,
              child: Text(lang.toUpperCase()),
            ),
          ),
          IconButton(
            tooltip: isEn ? 'Print blank sheet' : 'Imprimir ficha em branco',
            icon: const Icon(Icons.description_outlined),
            onPressed: rules == null
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PdfPreviewPage(isBlank: true),
                      ),
                    );
                  },
          ),
          IconButton(
            tooltip: l10n.importJsonTooltip,
            icon: const Icon(Icons.file_upload_outlined),
            onPressed: () => _showImportJsonDialog(context, ref),
          ),
          IconButton(
            tooltip: l10n.diceRollerTitle,
            icon: const Icon(Icons.casino),
            onPressed: () => DiceRollerSheet.show(context),
          ),
        ],
      ),
      floatingActionButton: rules == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showCreateDialog(context, ref, rules),
              icon: const Icon(Icons.add),
              label: Text(l10n.newCharacterButton),
            ),
      body: rosterAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$error', textAlign: TextAlign.center),
          ),
        ),
        data: (characters) {
          if (characters.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.noCharactersSaved,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: characters.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final character = characters[index];
              final raceName =
                  rules?.races[character.raceId]?.localizedName(lang) ??
                      character.raceId;
              final derived = rules == null
                  ? null
                  : DerivedCharacterStats.compute(
                      character: character,
                      rules: rules,
                    );
              final className = _formatClassDisplayName(
                rawClassId: character.classId,
                languageCode: lang,
                rules: rules,
                derived: derived,
              );
              final effectiveAc =
                  derived?.effectiveArmorClass ?? character.baseArmorClass;
              final profSummary = derived == null
                  ? ''
                  : (isEn
                      ? '  •  WP ${derived.usedWeaponProficiencies}/${derived.maxWeaponProficiencies}'
                        ' • NWP ${derived.usedGeneralProficiencies}/${derived.maxGeneralProficiencies}'
                      : '  •  Armas ${derived.usedWeaponProficiencies}/${derived.maxWeaponProficiencies}'
                        ' • Gerais ${derived.usedGeneralProficiencies}/${derived.maxGeneralProficiencies}');
              final thac0Label = isEn ? 'THAC0' : 'TAC0';
              final thac0Summary = derived?.baseThac0 == null
                  ? ''
                  : '  •  $thac0Label ${derived!.baseThac0}';

              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      character.name.isEmpty
                          ? '?'
                          : character.name[0].toUpperCase(),
                    ),
                  ),
                  title: Text(character.name),
                  subtitle: Text(
                    '$raceName • $className ${l10n.levelLabel(character.level)}\n'
                    '${l10n.hpShort} ${character.currentHp}/${character.maxHp}  •  '
                    '${l10n.acShort} $effectiveAc$thac0Summary$profSummary',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<_RosterAction>(
                    onSelected: (action) async {
                      switch (action) {
                        case _RosterAction.edit:
                          await _openCharacter(context, ref, character);
                        case _RosterAction.duplicate:
                          await ref
                              .read(charactersRosterProvider.notifier)
                              .duplicateCharacter(character);
                        case _RosterAction.exportPdf:
                          ref
                              .read(characterProvider.notifier)
                              .loadCharacter(character);
                          if (!context.mounted) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PdfPreviewPage(),
                            ),
                          );
                        case _RosterAction.exportJson:
                          await _showExportJsonDialog(context, ref, character);
                        case _RosterAction.delete:
                          await _confirmDelete(context, ref, character);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _RosterAction.edit,
                        child: ListTile(
                          leading: const Icon(Icons.edit_outlined),
                          title: Text(l10n.edit),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: _RosterAction.duplicate,
                        child: ListTile(
                          leading: const Icon(Icons.copy_outlined),
                          title: Text(l10n.duplicateAction),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: _RosterAction.exportPdf,
                        child: ListTile(
                          leading: const Icon(Icons.picture_as_pdf_outlined),
                          title: Text(l10n.exportPdfAction),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: _RosterAction.exportJson,
                        child: ListTile(
                          leading: const Icon(Icons.code_outlined),
                          title: Text(l10n.exportJsonAction),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: _RosterAction.delete,
                        child: ListTile(
                          leading: Icon(
                            Icons.delete_outline,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          title: Text(
                            l10n.delete,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _openCharacter(context, ref, character),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

enum _RosterAction { edit, duplicate, exportPdf, exportJson, delete }

class _CreateCharacterDialog extends ConsumerStatefulWidget {
  final RulesBundle rules;

  const _CreateCharacterDialog({required this.rules});

  @override
  ConsumerState<_CreateCharacterDialog> createState() =>
      _CreateCharacterDialogState();
}

class _CreateCharacterDialogState
    extends ConsumerState<_CreateCharacterDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String _resolveHumanRaceId() {
    final races = widget.rules.races;
    if (races.containsKey('Human')) return 'Human';
    for (final entry in races.entries) {
      if (entry.key.toLowerCase() == 'human' ||
          entry.value.localizedName('pt').toLowerCase().contains('humano')) {
        return entry.key;
      }
    }
    return races.keys.first;
  }

  String _resolveFighterClassId() {
    final classes = widget.rules.classes;
    if (classes.containsKey('Fighter')) return 'Fighter';
    for (final entry in classes.entries) {
      if (entry.key.toLowerCase() == 'fighter' ||
          entry.value.localizedName('pt').toLowerCase().contains('guerreiro')) {
        return entry.key;
      }
    }
    return classes.keys.first;
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _submitting) return;
    setState(() => _submitting = true);

    final created = await ref
        .read(charactersRosterProvider.notifier)
        .createCharacter(
          name: name,
          raceId: _resolveHumanRaceId(),
          classId: _resolveFighterClassId(),
          gender: 'male',
          alignment: '',
          maxHp: 0,
        );
    if (!mounted) return;
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.createCharacterTitle),
      content: TextField(
        controller: _nameCtrl,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: l10n.characterNameLabel,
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
          onPressed: _submitting ? null : _submit,
          child: Text(l10n.createButton),
        ),
      ],
    );
  }
}

class _ImportJsonDialog extends StatefulWidget {
  const _ImportJsonDialog();

  @override
  State<_ImportJsonDialog> createState() => _ImportJsonDialogState();
}

class _ImportJsonDialogState extends State<_ImportJsonDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.importJsonTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: TextField(
          controller: _controller,
          minLines: 6,
          maxLines: 12,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          decoration: InputDecoration(
            hintText: l10n.importJsonHint,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.importButton),
        ),
      ],
    );
  }
}