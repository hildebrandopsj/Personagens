import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/character/character.dart';
import '../../models/rules/rules.dart';
import '../../providers/character_providers.dart';
import '../../providers/rules_providers.dart';

/// Picker dialog connecting `weapons.json` with a manual entry fallback.
class AddWeaponCatalogDialog extends ConsumerStatefulWidget {
  const AddWeaponCatalogDialog({super.key});

  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const AddWeaponCatalogDialog(),
    );
  }

  @override
  ConsumerState<AddWeaponCatalogDialog> createState() =>
      _AddWeaponCatalogDialogState();
}

class _AddWeaponCatalogDialogState
    extends ConsumerState<AddWeaponCatalogDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _manualCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final weapons = ref.watch(rulesBundleProvider).value?.weapons ?? const [];
    final filtered = weapons
        .where(
          (w) =>
              _query.isEmpty ||
              w.name.toLowerCase().contains(_query) ||
              (w.category?.toLowerCase().contains(_query) ?? false),
        )
        .toList();

    return DefaultTabController(
      length: 2,
      child: AlertDialog(
        title: Text(l10n.addWeaponTitle),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: l10n.catalogTab),
                  Tab(text: l10n.manualTab),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TabBarView(
                  children: [
                    Column(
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
                              final w = filtered[index];
                              return ListTile(
                                dense: true,
                                title: Text(w.name),
                                subtitle: Text(
                                  '${w.cost} • ${w.damageSm}/${w.damageL}'
                                  '${w.weightKg != null ? ' • ${w.weightKg}kg' : ''}'
                                  '${w.speedFactor != null ? ' • FV ${w.speedFactor}' : ''}',
                                ),
                                onTap: () => Navigator.of(context).pop(w.name),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 12),
                        TextField(
                          controller: _manualCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.weaponNameLabel,
                            border: const OutlineInputBorder(),
                          ),
                          onSubmitted: (value) {
                            final trimmed = value.trim();
                            if (trimmed.isNotEmpty) {
                              Navigator.of(context).pop(trimmed);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () {
                            final trimmed = _manualCtrl.text.trim();
                            if (trimmed.isNotEmpty) {
                              Navigator.of(context).pop(trimmed);
                            }
                          },
                          child: Text(l10n.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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

/// Picker dialog listing non-weapon proficiencies filtered by Table 38 overlap.
class AddProficiencyCatalogDialog extends ConsumerStatefulWidget {
  const AddProficiencyCatalogDialog({super.key});

  static Future<ProficiencyEntry?> show(BuildContext context) {
    return showDialog<ProficiencyEntry>(
      context: context,
      builder: (_) => const AddProficiencyCatalogDialog(),
    );
  }

  @override
  ConsumerState<AddProficiencyCatalogDialog> createState() =>
      _AddProficiencyCatalogDialogState();
}

class _AddProficiencyCatalogDialogState
    extends ConsumerState<AddProficiencyCatalogDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _abilityLabel(AppLocalizations l10n, String key) {
    return switch (key) {
      'strength' => l10n.attrStrength,
      'dexterity' => l10n.attrDexterity,
      'constitution' => l10n.attrConstitution,
      'intelligence' => l10n.attrIntelligence,
      'wisdom' => l10n.attrWisdom,
      'charisma' => l10n.attrCharisma,
      _ => key,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final classId = ref.watch(characterProvider).classId;
    final catalog = ref.watch(rulesBundleProvider).value?.proficiencies;
    final available = catalog?.availableForClass(classId) ?? const [];
    final filtered = available
        .where(
          (p) => _query.isEmpty || p.name.toLowerCase().contains(_query),
        )
        .toList();

    return AlertDialog(
      title: Text(l10n.addProficiencyTitle),
      content: SizedBox(
        width: double.maxFinite,
        height: 360,
        child: Column(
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
                  final p = filtered[index];
                  final abilityText = p.abilities.isEmpty
                      ? 'NN'
                      : p.abilities
                          .map((a) => _abilityLabel(l10n, a))
                          .join('/');
                  final modText = p.modifier == null
                      ? ''
                      : ' (${p.modifier! >= 0 ? '+' : ''}${p.modifier})';
                  final settingText =
                      p.setting == null ? '' : ' • ${p.setting}';
                  return ListTile(
                    dense: true,
                    title: Text(p.name),
                    subtitle: Text(
                      '$abilityText$modText • ${p.slots} pt(s)$settingText',
                    ),
                    onTap: () => Navigator.of(context).pop(
                      ProficiencyEntry(
                        name: p.name,
                        ability: p.abilities.isEmpty
                            ? 'intelligence'
                            : p.abilities.first,
                        modifier: p.modifier ?? 0,
                        slots: p.slots,
                        description: p.setting == null ? '' : p.setting!,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

/// Picker dialog connecting `armors.json` and `equipment.json` + manual entry.
class AddEquipmentCatalogDialog extends ConsumerStatefulWidget {
  const AddEquipmentCatalogDialog({super.key});

  static Future<InventoryItem?> show(BuildContext context) {
    return showDialog<InventoryItem>(
      context: context,
      builder: (_) => const AddEquipmentCatalogDialog(),
    );
  }

  @override
  ConsumerState<AddEquipmentCatalogDialog> createState() =>
      _AddEquipmentCatalogDialogState();
}

class _AddEquipmentCatalogDialogState
    extends ConsumerState<AddEquipmentCatalogDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _qtyCtrl = TextEditingController(text: '1');
  final TextEditingController _weightCtrl = TextEditingController(text: '0.5');
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _addManual() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 1;
    final weight =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    Navigator.of(context).pop(
      InventoryItem(name: name, quantity: qty, weightKg: weight),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rules = ref.watch(rulesBundleProvider).value;
    final armors = rules?.armors ?? const <ArmorEntry>[];
    final eq = rules?.equipment;

    bool matches(String text) =>
        _query.isEmpty || text.toLowerCase().contains(_query);

    final filteredArmors = armors.where((a) => matches(a.name)).toList();
    final filteredMisc =
        (eq?.misc ?? const <EquipmentEntry>[]).where((e) => matches(e.name)).toList();
    final filteredAnimals =
        (eq?.animals ?? const <EquipmentEntry>[]).where((e) => matches(e.name)).toList();
    final filteredClothing = [
      ...?eq?.clothingSets,
      ...?eq?.clothingItems,
    ].where((e) => matches(e.name)).toList();

    Widget entryList(List<EquipmentEntry> list) {
      return ListView.builder(
        itemCount: list.length,
        itemBuilder: (_, index) {
          final item = list[index];
          final weightLabel = item.weightNote ??
              (item.weightKg != null
                  ? '${item.weightKg!.toStringAsFixed(2)} kg'
                  : '');
          return ListTile(
            dense: true,
            title: Text(item.name),
            subtitle: Text(
              '${item.cost}${weightLabel.isEmpty ? '' : ' • $weightLabel'}',
            ),
            onTap: () => Navigator.of(context).pop(
              InventoryItem(
                name: item.name,
                weightKg: item.weightKg ?? 0.0,
                notes: item.notes ?? '',
              ),
            ),
          );
        },
      );
    }

    return DefaultTabController(
      length: 5,
      child: AlertDialog(
        title: Text(l10n.addItemTitle),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: Column(
            children: [
              TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: l10n.armorsTab),
                  Tab(text: l10n.gearTab),
                  Tab(text: l10n.animalsTab),
                  Tab(text: l10n.clothingTab),
                  Tab(text: l10n.manualTab),
                ],
              ),
              const SizedBox(height: 8),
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
                child: TabBarView(
                  children: [
                    ListView.builder(
                      itemCount: filteredArmors.length,
                      itemBuilder: (_, index) {
                        final armor = filteredArmors[index];
                        final acInfo = armor.baseAc != null
                            ? ' • CA ${armor.baseAc}'
                            : (armor.acModifier != null
                                ? ' • CA ${armor.acModifier}'
                                : '');
                        return ListTile(
                          dense: true,
                          title: Text(armor.name),
                          subtitle: Text(
                            '${armor.cost} • ${armor.weightKg} kg$acInfo',
                          ),
                          onTap: () => Navigator.of(context).pop(
                            InventoryItem(
                              name: armor.name,
                              weightKg: armor.weightKg,
                              notes: armor.baseAc != null
                                  ? 'CA Base: ${armor.baseAc}'
                                  : (armor.acModifier != null
                                      ? 'Escudo: ${armor.acModifier} CA'
                                      : ''),
                            ),
                          ),
                        );
                      },
                    ),
                    entryList(filteredMisc),
                    entryList(filteredAnimals),
                    entryList(filteredClothing),
                    SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: l10n.itemNameLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _qtyCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: l10n.qtyLabel,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _weightCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: l10n.unitWeightLabel,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _addManual,
                            child: Text(l10n.add),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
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
