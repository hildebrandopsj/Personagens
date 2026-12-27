import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/character_providers.dart';
import '../../providers/roll_log_provider.dart';

/// Modal bottom sheet for rolling standard RPG dice expressions.
class DiceRollerSheet extends ConsumerStatefulWidget {
  const DiceRollerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const DiceRollerSheet(),
    );
  }

  @override
  ConsumerState<DiceRollerSheet> createState() => _DiceRollerSheetState();
}

class _DiceRollerSheetState extends ConsumerState<DiceRollerSheet> {
  final TextEditingController _controller = TextEditingController(text: '1d20');
  String? _lastResult;
  String? _error;

  static const List<({String label, String formula})> _presets = [
    (label: '1d4', formula: '1d4'),
    (label: '1d6', formula: '1d6'),
    (label: '1d8', formula: '1d8'),
    (label: '1d10', formula: '1d10'),
    (label: '1d12', formula: '1d12'),
    (label: '1d20', formula: '1d20'),
    (label: '1d100', formula: '1d100'),
    (label: '2d10', formula: '2d10'),
    (label: '1d8+1d12 (2-20)', formula: '1d8+1d12'),
    (label: '3d6', formula: '3d6'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _rollFormula(String formula) {
    final roller = ref.read(diceRollerProvider);
    final trimmed = formula.trim();
    try {
      final result = roller.roll(trimmed);
      final text = result.toString();
      ref.read(rollLogProvider.notifier).add('$trimmed → $text');
      setState(() {
        _controller.text = trimmed;
        _lastResult = text;
        _error = null;
      });
    } on FormatException catch (e) {
      setState(() {
        _error = e.message;
        _lastResult = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.diceRollerTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presets
                .map(
                  (preset) => ActionChip(
                    label: Text(preset.label),
                    onPressed: () => _rollFormula(preset.formula),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    labelText: l10n.diceFormulaLabel,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: _rollFormula,
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => _rollFormula(_controller.text),
                icon: const Icon(Icons.casino),
                label: Text(l10n.rollButton),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          if (_lastResult != null) ...[
            const SizedBox(height: 16),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _lastResult!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}