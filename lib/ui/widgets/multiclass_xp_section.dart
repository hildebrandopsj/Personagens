import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/multiclass_xp_service.dart';
import '../../theme/app_theme.dart';

class MulticlassXpSection extends StatelessWidget {
  const MulticlassXpSection({
    super.key,
    required this.entries,
    required this.isEn,
    required this.localeName,
  });

  final List<ClassXpProgress> entries;
  final bool isEn;
  final String localeName;

  @override
  Widget build(BuildContext context) {
    if (entries.length < 2) return const SizedBox.shrink();

    final formatter = NumberFormat.decimalPattern(localeName);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        for (final entry in entries) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEn
                    ? '${entry.className} — Lv. ${entry.level}'
                    : '${entry.className} — Nív. ${entry.level}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                entry.nextLevelXp != null
                    ? '${formatter.format(entry.xp)} / ${formatter.format(entry.nextLevelXp!)} XP'
                    : '${formatter.format(entry.xp)} XP',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: entry.progress ?? 0,
            color: AppTheme.primaryGold,
            backgroundColor: AppTheme.surfaceLight,
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in entries)
              OutlinedButton.icon(
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                label: Text(
                  isEn
                      ? 'XP: ${entry.className}'
                      : 'Tabela XP: ${entry.className}',
                ),
                onPressed: () => _openXpSheet(context, entry, formatter),
              ),
          ],
        ),
      ],
    );
  }

  void _openXpSheet(
    BuildContext context,
    ClassXpProgress entry,
    NumberFormat formatter,
  ) {
    final levels = entry.progression.keys.toList()..sort();
    final hasThac0 = entry.progression.values.any((e) => e.thac0 != null);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: AppTheme.primaryGold, width: 1),
      ),
      builder: (sheetContext) => SafeArea(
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
                      isEn
                          ? 'XP Table — ${entry.className}'
                          : 'Tabela de XP — ${entry.className}',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              Text(
                isEn
                    ? 'Level ${entry.level} • Shared XP: ${formatter.format(entry.xp)}'
                    : 'Nível ${entry.level} • XP compartilhado: ${formatter.format(entry.xp)}',
                style: Theme.of(sheetContext).textTheme.bodySmall,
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
                    maxHeight: MediaQuery.of(sheetContext).size.height * 0.55,
                  ),
                  child: SingleChildScrollView(
                    child: DataTable(
                      headingRowColor:
                          const WidgetStatePropertyAll(AppTheme.surfaceLight),
                      columns: [
                        DataColumn(label: Text(isEn ? 'Lv.' : 'Nív.')),
                        const DataColumn(label: Text('XP'), numeric: true),
                        DataColumn(label: Text(isEn ? 'HD' : 'DV')),
                        if (hasThac0)
                          const DataColumn(label: Text('THAC0'), numeric: true),
                      ],
                      rows: [
                        for (final lvl in levels)
                          DataRow(
                            color: lvl == entry.level
                                ? WidgetStatePropertyAll(
                                    AppTheme.primaryGold.withValues(alpha: 0.14),
                                  )
                                : null,
                            cells: [
                              DataCell(Text('$lvl')),
                              DataCell(
                                Text(
                                  formatter.format(entry.progression[lvl]!.xp),
                                ),
                              ),
                              DataCell(Text(entry.progression[lvl]!.hitDice)),
                              if (hasThac0)
                                DataCell(
                                  Text(
                                    entry.progression[lvl]!.thac0?.toString() ??
                                        '—',
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}