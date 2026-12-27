import 'package:flutter/material.dart';

import '../../models/character/character.dart';
import '../../models/rules/proficiency_catalog.dart';

/// Abas de grupos de perícias na ordem solicitada.
enum ProficiencyGroupTab {
  general('General', 'Geral', 'General'),
  warrior('Warrior', 'Homem de Armas', 'Warrior'),
  priest('Priest', 'Sacerdote', 'Priest'),
  wizard('Wizard', 'Arcano', 'Wizard'),
  rogue('Rogue', 'Ladino', 'Rogue'),
  psionicist('Psionicist', 'Psionista', 'Psionicist');

  final String key;
  final String labelPt;
  final String labelEn;

  const ProficiencyGroupTab(this.key, this.labelPt, this.labelEn);

  String localizedLabel(bool isEn) => isEn ? labelEn : labelPt;
  String get label => labelPt;

  /// Encontra o grupo no mapa `catalog.groups` aceitando variações de chave.
  List<ProficiencyDefinition> entriesIn(ProficiencyCatalog catalog) {
    final direct = catalog.groups[key];
    if (direct != null) return direct;

    final lowerKey = key.toLowerCase();
    for (final entry in catalog.groups.entries) {
      final k = entry.key.trim().toLowerCase();
      if (k == lowerKey || k.contains(lowerKey)) return entry.value;
      if (this == ProficiencyGroupTab.general && k.contains('geral')) {
        return entry.value;
      }
      if (this == ProficiencyGroupTab.warrior &&
          (k.contains('homem de armas') || k.contains('guerreiro'))) {
        return entry.value;
      }
      if (this == ProficiencyGroupTab.priest && k.contains('sacerdote')) {
        return entry.value;
      }
      if (this == ProficiencyGroupTab.wizard &&
          (k.contains('arcano') || k.contains('mago'))) {
        return entry.value;
      }
      if (this == ProficiencyGroupTab.rogue &&
          (k.contains('ladino') || k.contains('ladr'))) {
        return entry.value;
      }
      if (this == ProficiencyGroupTab.psionicist && k.contains('psion')) {
        return entry.value;
      }
    }
    return const [];
  }
}

/// Regras de acesso usando `catalog.classGroups` (Tabela 38 do JSON).
abstract final class ProficiencyGroupRules {
  static Set<ProficiencyGroupTab> allowedGroupsForClass({
    required ProficiencyCatalog catalog,
    required String classId,
  }) {
    final rawAllowed = catalog.classGroups[classId];
    if (rawAllowed != null && rawAllowed.isNotEmpty) {
      final allowed = <ProficiencyGroupTab>{};
      for (final raw in rawAllowed) {
        final k = raw.trim().toLowerCase();
        if (k.contains('general') || k.contains('geral')) {
          allowed.add(ProficiencyGroupTab.general);
        } else if (k.contains('warrior') ||
            k.contains('homem de armas') ||
            k.contains('guerreiro')) {
          allowed.add(ProficiencyGroupTab.warrior);
        } else if (k.contains('priest') || k.contains('sacerdote')) {
          allowed.add(ProficiencyGroupTab.priest);
        } else if (k.contains('wizard') ||
            k.contains('arcano') ||
            k.contains('mago')) {
          allowed.add(ProficiencyGroupTab.wizard);
        } else if (k.contains('rogue') ||
            k.contains('ladino') ||
            k.contains('ladr')) {
          allowed.add(ProficiencyGroupTab.rogue);
        } else if (k.contains('psion')) {
          allowed.add(ProficiencyGroupTab.psionicist);
        }
      }
      if (allowed.isNotEmpty) return allowed;
    }

    // Fallback caso a classe não esteja em `class_groups` no JSON.
    final allowed = <ProficiencyGroupTab>{ProficiencyGroupTab.general};
    switch (classId.trim().toLowerCase()) {
      case 'fighter':
      case 'guerreiro':
        allowed.add(ProficiencyGroupTab.warrior);
      case 'paladin':
      case 'paladino':
        allowed.addAll([
          ProficiencyGroupTab.warrior,
          ProficiencyGroupTab.priest,
        ]);
      case 'ranger':
        allowed.addAll([
          ProficiencyGroupTab.warrior,
          ProficiencyGroupTab.wizard,
        ]);
      case 'cleric':
      case 'clerigo':
      case 'clérigo':
        allowed.add(ProficiencyGroupTab.priest);
      case 'druid':
      case 'druida':
        allowed.addAll([
          ProficiencyGroupTab.priest,
          ProficiencyGroupTab.warrior,
        ]);
      case 'mage':
      case 'mago':
      case 'illusionist':
      case 'ilusionista':
        allowed.add(ProficiencyGroupTab.wizard);
      case 'thief':
      case 'ladrao':
      case 'ladrão':
        allowed.add(ProficiencyGroupTab.rogue);
      case 'bard':
      case 'bardo':
        allowed.addAll([
          ProficiencyGroupTab.rogue,
          ProficiencyGroupTab.warrior,
          ProficiencyGroupTab.wizard,
        ]);
      case 'psionicist':
      case 'psionista':
        allowed.add(ProficiencyGroupTab.psionicist);
    }
    return allowed;
  }

  /// Soma +1 ponto quando o grupo está fora do acesso da classe.
  static int effectiveSlots({
    required int baseSlots,
    required ProficiencyGroupTab group,
    required Set<ProficiencyGroupTab> allowedGroups,
  }) {
    return allowedGroups.contains(group) ? baseSlots : baseSlots + 1;
  }
}

/// Diálogo com abas por grupo de perícia conectado ao [ProficiencyCatalog].
class AddProficiencyTabbedDialog extends StatefulWidget {
  final ProficiencyCatalog catalog;
  final String classId;
  final bool includeSettings;

  const AddProficiencyTabbedDialog({
    super.key,
    required this.catalog,
    required this.classId,
    this.includeSettings = true,
  });

  static Future<ProficiencyEntry?> show(
    BuildContext context, {
    required ProficiencyCatalog catalog,
    required String classId,
    bool includeSettings = true,
  }) {
    return showDialog<ProficiencyEntry>(
      context: context,
      builder: (_) => AddProficiencyTabbedDialog(
        catalog: catalog,
        classId: classId,
        includeSettings: includeSettings,
      ),
    );
  }

  @override
  State<AddProficiencyTabbedDialog> createState() =>
      _AddProficiencyTabbedDialogState();
}

class _AddProficiencyTabbedDialogState
    extends State<AddProficiencyTabbedDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _abilityLabel(ProficiencyDefinition def, bool isEn) {
    if (!def.requiresCheck) return isEn ? 'N/A*' : 'NN*';
    final mod = def.modifier!;
    final modText = mod >= 0 ? '+$mod' : '$mod';
    final names = def.abilities.map((a) => switch (a) {
          'strength' => isEn ? 'STR' : 'FOR',
          'dexterity' => isEn ? 'DEX' : 'DES',
          'constitution' => 'CON',
          'intelligence' => 'INT',
          'wisdom' => isEn ? 'WIS' : 'SAB',
          'charisma' => isEn ? 'CHA' : 'CAR',
          _ => a.toUpperCase(),
        });
    return '${names.join('/')} ($modText)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEn =
        Localizations.localeOf(context).languageCode.toLowerCase().startsWith('en');
    final allowedGroups = ProficiencyGroupRules.allowedGroupsForClass(
      catalog: widget.catalog,
      classId: widget.classId,
    );

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 560),
        child: DefaultTabController(
          length: ProficiencyGroupTab.values.length,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEn ? 'Add Proficiency' : 'Adicionar Perícia',
                      style: theme.textTheme.titleLarge,
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: isEn
                        ? 'Search proficiency...'
                        : 'Buscar perícia...',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              const SizedBox(height: 8),
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: ProficiencyGroupTab.values.map((group) {
                  final isAllowed = allowedGroups.contains(group);
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(group.localizedLabel(isEn)),
                        if (!isAllowed) ...[
                          const SizedBox(width: 4),
                          Text(
                            '(+1)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  children: ProficiencyGroupTab.values.map((group) {
                    final isAllowed = allowedGroups.contains(group);
                    final filtered = group.entriesIn(widget.catalog).where((p) {
                      if (!widget.includeSettings && p.setting != null) {
                        return false;
                      }
                      if (_query.isEmpty) return true;
                      return p.name.toLowerCase().contains(_query);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          isEn
                              ? 'No proficiencies found in this group.'
                              : 'Nenhuma perícia encontrada neste grupo.',
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final def = filtered[index];
                        final finalSlots = ProficiencyGroupRules.effectiveSlots(
                          baseSlots: def.slots,
                          group: group,
                          allowedGroups: allowedGroups,
                        );
                        final extraParts = <String>[
                          _abilityLabel(def, isEn),
                          if (def.setting != null) def.setting!,
                        ];

                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(def.name),
                            subtitle: Text(extraParts.join(' • ')),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$finalSlots ${finalSlots == 1 ? 'pt' : 'pts'}',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isAllowed
                                        ? theme.colorScheme.primary
                                        : Colors.orange,
                                  ),
                                ),
                                if (!isAllowed)
                                  Text(
                                    isEn
                                        ? '+1 cross-class'
                                        : '+1 fora da classe',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.orange,
                                    ),
                                  ),
                              ],
                            ),
                            onTap: () => Navigator.of(context).pop(
                              ProficiencyEntry(
                                name: def.name,
                                ability: def.abilities.isNotEmpty
                                    ? def.abilities.first
                                    : 'intelligence',
                                modifier: def.modifier ?? 0,
                                slots: finalSlots,
                                description: def.requiresCheck
                                    ? ''
                                    : (isEn
                                        ? 'No check (N/A*)'
                                        : 'Sem teste (NN*)'),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}