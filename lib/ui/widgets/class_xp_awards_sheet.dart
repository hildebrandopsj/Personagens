import 'package:flutter/material.dart';

import '../../models/rules/multiclass_option.dart';
import '../../theme/app_theme.dart';

class ClassXpAwardItem {
  const ClassXpAwardItem({
    required this.actionPt,
    required this.actionEn,
    required this.rewardPt,
    required this.rewardEn,
  });

  final String actionPt;
  final String actionEn;
  final String rewardPt;
  final String rewardEn;

  String action(bool isEn) => isEn ? actionEn : actionPt;
  String reward(bool isEn) => isEn ? rewardEn : rewardPt;
}

class ClassXpAwardGroup {
  const ClassXpAwardGroup({
    required this.groupId,
    required this.titlePt,
    required this.titleEn,
    required this.items,
  });

  final String groupId;
  final String titlePt;
  final String titleEn;
  final List<ClassXpAwardItem> items;

  String title(bool isEn) => isEn ? titleEn : titlePt;
}

class ClassXpAwardsCatalog {
  static const List<ClassXpAwardGroup> groups = [
    ClassXpAwardGroup(
      groupId: 'warrior',
      titlePt: 'Guerreiro',
      titleEn: 'Warrior',
      items: [
        ClassXpAwardItem(
          actionPt: 'Por Dado de Vida de criatura derrotada',
          actionEn: 'Per Hit Die of defeated creature',
          rewardPt: '10 XP / nível',
          rewardEn: '10 XP / level',
        ),
      ],
    ),
    ClassXpAwardGroup(
      groupId: 'priest',
      titlePt: 'Clérigo',
      titleEn: 'Priest / Cleric',
      items: [
        ClassXpAwardItem(
          actionPt: 'Por uso bem-sucedido de um poder concedido',
          actionEn: 'Per successful use of a granted power',
          rewardPt: '100 XP',
          rewardEn: '100 XP',
        ),
        ClassXpAwardItem(
          actionPt: 'Feitiços lançados para promover o ethos',
          actionEn: 'Spells cast to further ethos',
          rewardPt: '100 XP / nível do feitiço*',
          rewardEn: '100 XP / spell level*',
        ),
        ClassXpAwardItem(
          actionPt: 'Criar poção ou pergaminho',
          actionEn: 'Create potion or scroll',
          rewardPt: 'Valor em XP do item',
          rewardEn: 'XP value of item',
        ),
        ClassXpAwardItem(
          actionPt: 'Criar item mágico permanente',
          actionEn: 'Create permanent magical item',
          rewardPt: 'Valor em XP do item',
          rewardEn: 'XP value of item',
        ),
      ],
    ),
    ClassXpAwardGroup(
      groupId: 'wizard',
      titlePt: 'Mago',
      titleEn: 'Wizard / Mage',
      items: [
        ClassXpAwardItem(
          actionPt: 'Feitiços lançados para superar inimigos ou problemas',
          actionEn: 'Spells cast to overcome foes or problems',
          rewardPt: '50 XP / nível do feitiço',
          rewardEn: '50 XP / spell level',
        ),
        ClassXpAwardItem(
          actionPt: 'Feitiços pesquisados com sucesso',
          actionEn: 'Spells successfully researched',
          rewardPt: '500 XP / nível do feitiço',
          rewardEn: '500 XP / spell level',
        ),
        ClassXpAwardItem(
          actionPt: 'Criar poção ou pergaminho',
          actionEn: 'Create potion or scroll',
          rewardPt: 'Valor em XP do item',
          rewardEn: 'XP value of item',
        ),
        ClassXpAwardItem(
          actionPt: 'Criar item mágico permanente',
          actionEn: 'Create permanent magical item',
          rewardPt: 'Valor em XP do item',
          rewardEn: 'XP value of item',
        ),
      ],
    ),
    ClassXpAwardGroup(
      groupId: 'rogue',
      titlePt: 'Ladino',
      titleEn: 'Rogue / Thief',
      items: [
        ClassXpAwardItem(
          actionPt: 'Por uso bem-sucedido de uma habilidade especial',
          actionEn: 'Per successful use of a special ability',
          rewardPt: '200 XP',
          rewardEn: '200 XP',
        ),
        ClassXpAwardItem(
          actionPt: 'Por valor em peças de ouro de tesouro obtido',
          actionEn: 'Per gold piece value of treasure obtained',
          rewardPt: '2 XP',
          rewardEn: '2 XP',
        ),
        ClassXpAwardItem(
          actionPt: 'Por Dado de Vida de criaturas derrotadas (apenas bardo)',
          actionEn: 'Per Hit Die of creatures defeated (bard only)',
          rewardPt: '5 XP',
          rewardEn: '5 XP',
        ),
      ],
    ),
    ClassXpAwardGroup(
      groupId: 'psionicist',
      titlePt: 'Psionista',
      titleEn: 'Psionicist',
      items: [
        ClassXpAwardItem(
          actionPt: 'Poder psiônico usado para atingir um objetivo',
          actionEn: 'Psionic power used to achieve a goal',
          rewardPt: '10 XP / PFP gasto',
          rewardEn: '10 XP / PSP spent',
        ),
        ClassXpAwardItem(
          actionPt: 'Poder psiônico usado para evitar combate',
          actionEn: 'Psionic power used to avoid combat',
          rewardPt: '15 XP / PFP gasto',
          rewardEn: '15 XP / PSP spent',
        ),
        ClassXpAwardItem(
          actionPt: 'Derrotar oponente psiônico',
          actionEn: 'Defeat psionic opponent',
          rewardPt: '100 XP / nível ou dado de vida',
          rewardEn: '100 XP / level or hit die',
        ),
        ClassXpAwardItem(
          actionPt: 'Criar item psiônico',
          actionEn: 'Create psionic item',
          rewardPt: '500 XP x nível do item',
          rewardEn: '500 XP x item level',
        ),
      ],
    ),
  ];

  static Set<String> matchingGroupIds(String characterClassId) {
    final ids = MulticlassOption.parseClassIds(characterClassId)
        .map((e) => e.toLowerCase())
        .toSet();
    final matched = <String>{};

    for (final id in ids) {
      if (id.contains('fighter') ||
          id.contains('ranger') ||
          id.contains('paladin') ||
          id.contains('guerreiro')) {
        matched.add('warrior');
      }
      if (id.contains('cleric') ||
          id.contains('druid') ||
          id.contains('priest') ||
          id.contains('clérigo') ||
          id.contains('druida')) {
        matched.add('priest');
      }
      if (id.contains('mage') ||
          id.contains('wizard') ||
          id.contains('illusionist') ||
          id.contains('specialist') ||
          id.contains('mago') ||
          id.contains('ilusionista')) {
        matched.add('wizard');
      }
      if (id.contains('thief') ||
          id.contains('bard') ||
          id.contains('rogue') ||
          id.contains('ladino') ||
          id.contains('bardo')) {
        matched.add('rogue');
      }
      if (id.contains('psionic') || id.contains('psionista')) {
        matched.add('psionicist');
      }
    }

    return matched;
  }
}

class ClassXpAwardsSheet extends StatefulWidget {
  const ClassXpAwardsSheet({
    super.key,
    required this.characterClassId,
    required this.isEn,
  });

  final String characterClassId;
  final bool isEn;

  static Future<void> show(
    BuildContext context, {
    required String characterClassId,
    required bool isEn,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: AppTheme.primaryGold, width: 1),
      ),
      builder: (_) => ClassXpAwardsSheet(
        characterClassId: characterClassId,
        isEn: isEn,
      ),
    );
  }

  @override
  State<ClassXpAwardsSheet> createState() => _ClassXpAwardsSheetState();
}

class _ClassXpAwardsSheetState extends State<ClassXpAwardsSheet> {
  late bool _onlyMyClass;

  @override
  void initState() {
    super.initState();
    final matched = ClassXpAwardsCatalog.matchingGroupIds(
      widget.characterClassId,
    );
    _onlyMyClass = matched.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matchedIds = ClassXpAwardsCatalog.matchingGroupIds(
      widget.characterClassId,
    );
    final visibleGroups = _onlyMyClass && matchedIds.isNotEmpty
        ? ClassXpAwardsCatalog.groups
            .where((g) => matchedIds.contains(g.groupId))
            .toList()
        : ClassXpAwardsCatalog.groups;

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
                    widget.isEn
                        ? 'Individual XP Awards'
                        : 'Prémios Individuais por Classe',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (matchedIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(
                      widget.isEn ? 'My class' : 'Minha classe',
                    ),
                    selected: _onlyMyClass,
                    onSelected: (_) => setState(() => _onlyMyClass = true),
                  ),
                  ChoiceChip(
                    label: Text(
                      widget.isEn ? 'All classes' : 'Todas as classes',
                    ),
                    selected: !_onlyMyClass,
                    onSelected: (_) => setState(() => _onlyMyClass = false),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.62,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: visibleGroups.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final group = visibleGroups[index];
                  final isHighlighted = matchedIds.contains(group.groupId);

                  return Card(
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isHighlighted
                            ? AppTheme.primaryGold
                            : const Color(0xFF2E3B4E),
                        width: isHighlighted ? 1.2 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.title(widget.isEn),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppTheme.primaryGold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final item in group.items) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.action(widget.isEn),
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    item.reward(widget.isEn),
                                    textAlign: TextAlign.right,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppTheme.primaryGold,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item != group.items.last)
                              const Divider(height: 1),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.isEn
                  ? '*Subject to DM/ethos approval.'
                  : '*Sujeito à avaliação do Mestre conforme o ethos.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}