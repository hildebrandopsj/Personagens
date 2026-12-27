import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/character_providers.dart';
import '../../providers/rules_providers.dart';

/// Editable physical characteristics card connected to racial Age/Height/Weight
/// tables (`races.json`, Tables 10 & 11).
class PhysicalCharacteristicsCard extends ConsumerStatefulWidget {
  const PhysicalCharacteristicsCard({super.key});

  @override
  ConsumerState<PhysicalCharacteristicsCard> createState() =>
      _PhysicalCharacteristicsCardState();
}

class _PhysicalCharacteristicsCardState
    extends ConsumerState<PhysicalCharacteristicsCard> {
  late final TextEditingController _ageCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _eyeCtrl;
  late final TextEditingController _hairCtrl;
  late final TextEditingController _appearanceCtrl;

  @override
  void initState() {
    super.initState();
    final c = ref.read(characterProvider);
    _ageCtrl = TextEditingController(text: '${c.age}');
    _heightCtrl = TextEditingController(text: '${c.heightCm}');
    _weightCtrl = TextEditingController(text: c.weightKg.toStringAsFixed(1));
    _eyeCtrl = TextEditingController(text: c.eyeColor);
    _hairCtrl = TextEditingController(text: c.hairColor);
    _appearanceCtrl = TextEditingController(text: c.generalAppearance);
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _eyeCtrl.dispose();
    _hairCtrl.dispose();
    _appearanceCtrl.dispose();
    super.dispose();
  }

  void _rollPhysical(BuildContext context, AppLocalizations l10n) {
    final rolled =
        ref.read(characterProvider.notifier).rollPhysicalCharacteristics();
    if (rolled == null) return;
    _ageCtrl.text = '${rolled.age}';
    _heightCtrl.text = '${rolled.heightCm}';
    _weightCtrl.text = rolled.weightKg.toStringAsFixed(1);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.physicalRolledMessage(
            rolled.age,
            rolled.maxAge,
            rolled.heightCm,
            rolled.weightKg.toStringAsFixed(1),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final character = ref.watch(characterProvider);
    final race = ref.watch(rulesBundleProvider).value?.races[character.raceId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l10n.physicalCharacteristicsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: () => _rollPhysical(context, l10n),
              icon: const Icon(Icons.casino_outlined, size: 18),
              label: Text(l10n.rollPhysicalButton),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue:
                      character.gender == 'female' ? 'female' : 'male',
                  decoration: InputDecoration(
                    labelText: l10n.genderLabel,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'male',
                      child: Text(l10n.genderMale),
                    ),
                    DropdownMenuItem(
                      value: 'female',
                      child: Text(l10n.genderFemale),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(characterProvider.notifier).updateGender(value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.ageLabel,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) {
                          final parsed = int.tryParse(value.trim());
                          if (parsed != null && parsed >= 0) {
                            ref
                                .read(characterProvider.notifier)
                                .updatePhysicalDetails(age: parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _heightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.heightLabel,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) {
                          final parsed = int.tryParse(value.trim());
                          if (parsed != null && parsed > 0) {
                            ref
                                .read(characterProvider.notifier)
                                .updatePhysicalDetails(heightCm: parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.weightLabel,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) {
                          final parsed = double.tryParse(
                            value.trim().replaceAll(',', '.'),
                          );
                          if (parsed != null && parsed > 0) {
                            ref
                                .read(characterProvider.notifier)
                                .updatePhysicalDetails(weightKg: parsed);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (race != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Base: ${race.age.base}+${race.age.variation} | '
                    '${character.gender == 'female' ? race.height.baseFemale : race.height.baseMale}+${race.height.modifier} cm | '
                    '${character.gender == 'female' ? race.weight.baseFemale : race.weight.baseMale}+${race.weight.modifier} kg',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _eyeCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.eyeColorLabel,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) => ref
                            .read(characterProvider.notifier)
                            .updatePhysicalDetails(eyeColor: value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _hairCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.hairColorLabel,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) => ref
                            .read(characterProvider.notifier)
                            .updatePhysicalDetails(hairColor: value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _appearanceCtrl,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: l10n.generalAppearanceLabel,
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => ref
                      .read(characterProvider.notifier)
                      .updatePhysicalDetails(generalAppearance: value),
                ),
                if (race != null && race.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...race.notes.map(
                    (note) => Text(
                      '• $note',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Multi-line boxes for character Backstory and session Event Log.
class BackstoryAndEventsCard extends ConsumerStatefulWidget {
  const BackstoryAndEventsCard({super.key});

  @override
  ConsumerState<BackstoryAndEventsCard> createState() =>
      _BackstoryAndEventsCardState();
}

class _BackstoryAndEventsCardState
    extends ConsumerState<BackstoryAndEventsCard> {
  late final TextEditingController _backstoryCtrl;
  late final TextEditingController _eventLogCtrl;

  @override
  void initState() {
    super.initState();
    final c = ref.read(characterProvider);
    _backstoryCtrl = TextEditingController(text: c.backstory);
    _eventLogCtrl = TextEditingController(text: c.eventLog);
  }

  @override
  void dispose() {
    _backstoryCtrl.dispose();
    _eventLogCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.backstoryTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _backstoryCtrl,
              minLines: 4,
              maxLines: 10,
              decoration: InputDecoration(
                hintText: l10n.backstoryHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  ref.read(characterProvider.notifier).updateBackstory(value),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.eventLogTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _eventLogCtrl,
              minLines: 4,
              maxLines: 12,
              decoration: InputDecoration(
                hintText: l10n.eventLogHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) =>
                  ref.read(characterProvider.notifier).updateEventLog(value),
            ),
          ),
        ),
      ],
    );
  }
}
