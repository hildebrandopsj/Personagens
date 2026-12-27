import 'package:flutter/material.dart';

import '../../models/rules/racial_abilities_catalog.dart';
import '../../theme/app_theme.dart';

class RacialAbilitiesCard extends StatelessWidget {
  const RacialAbilitiesCard({
    super.key,
    required this.raceId,
    required this.isEn,
    this.classId,
  });

  final String raceId;
  final bool isEn;
  final String? classId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lines = RacialAbilitiesCatalog.formattedLinesForRace(
      raceId: raceId,
      isEn: isEn,
      classId: classId,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_fix_high_outlined,
                  size: 18,
                  color: AppTheme.primaryGold,
                ),
                const SizedBox(width: 8),
                Text(
                  isEn ? 'Racial Abilities' : 'Habilidades Específicas',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.primaryGold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (lines.isEmpty)
              Text(
                isEn
                    ? 'No racial abilities registered.'
                    : 'Nenhuma habilidade específica cadastrada.',
                style: theme.textTheme.bodySmall,
              )
            else
              for (var i = 0; i < lines.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '• ',
                        style: TextStyle(color: AppTheme.primaryGold),
                      ),
                      Expanded(
                        child: Text(
                          lines[i],
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < lines.length - 1) const Divider(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}