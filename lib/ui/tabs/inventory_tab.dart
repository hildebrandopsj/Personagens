import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../models/character/character.dart';
import '../../models/rules/rules.dart';
import '../../providers/character_providers.dart';
import '../../providers/locale_provider.dart';
import '../../providers/roll_log_provider.dart';
import '../../providers/rules_providers.dart';
import '../../services/character_calculator.dart';
import '../../services/combat_calculator.dart';
import '../../theme/app_theme.dart';
import '../widgets/catalog_pickers.dart';

/// Inventory separated into tabs: Weapons (catalog list + manual registration,
/// attack with critical hit/fumble dialogs, custom attack/damage bonuses, ammo,
/// damage P-M & G with non-proficiency penalty), Armors (catalog list + manual
/// registration, auto-adjusting AC on equip/unequip/remove), Shields (catalog
/// list + manual registration, melee & ranged AC bonuses), and Equipment, plus
/// coin manager (PO/PP/PC/PE/PL), food/water supplies, and Strength-based
/// encumbrance.
class InventoryTab extends ConsumerStatefulWidget {
  const InventoryTab({super.key});

  static final RegExp _customWeaponPattern = RegExp(
    r'^\[weapon\|pm=([^|]*)\|g=([^|]*)\|ranged=([01])(?:\|atk=(-?\d+)\|dmg=(-?\d+))?\]\s*',
  );
  static final RegExp _customArmorPattern = RegExp(
    r'^\[armor\|ac=(-?\d+)\]\s*',
  );
  static final RegExp _customShieldPattern = RegExp(
    r'^\[shield\|melee=(\d+)\|ranged=(\d+)\]\s*',
  );

  static ({
    String damageSm,
    String damageL,
    bool isRanged,
    int atkBonus,
    int dmgBonus,
  })? _parseCustomWeapon(String notes) {
    final match = _customWeaponPattern.firstMatch(notes);
    if (match == null) return null;
    final pm = match.group(1)?.trim() ?? '';
    final g = match.group(2)?.trim() ?? '';
    return (
      damageSm: pm.isEmpty ? '—' : pm,
      damageL: g.isEmpty ? '—' : g,
      isRanged: match.group(3) == '1',
      atkBonus: int.tryParse(match.group(4) ?? '') ?? 0,
      dmgBonus: int.tryParse(match.group(5) ?? '') ?? 0,
    );
  }

  static String _stripWeaponHeader(String notes) {
    return notes.replaceFirst(_customWeaponPattern, '').trim();
  }

  static ({int baseAc})? _parseCustomArmor(String notes) {
    final match = _customArmorPattern.firstMatch(notes);
    if (match == null) return null;
    final ac = int.tryParse(match.group(1) ?? '');
    if (ac == null) return null;
    return (baseAc: ac);
  }

  static ({int meleeBonus, int rangedBonus})? _parseCustomShield(String notes) {
    final match = _customShieldPattern.firstMatch(notes);
    if (match == null) return null;
    final melee = int.tryParse(match.group(1) ?? '');
    final ranged = int.tryParse(match.group(2) ?? '');
    if (melee == null || ranged == null) return null;
    return (meleeBonus: melee, rangedBonus: ranged);
  }

  static ({int meleeBonus, int rangedBonus})? _inferShieldFromName(String name) {
    final lower = name.toLowerCase();
    final isShield = lower.contains('escudo') ||
        lower.contains('shield') ||
        lower.contains('broquel') ||
        lower.contains('buckler');
    if (!isShield) return null;

    final isLarge = lower.contains('grande') ||
        lower.contains('large') ||
        lower.contains('corpo') ||
        lower.contains('body') ||
        lower.contains('torre') ||
        lower.contains('tower');
    return isLarge
        ? (meleeBonus: 1, rangedBonus: 2)
        : (meleeBonus: 1, rangedBonus: 1);
  }

  static String _encodeCustomWeapon({
    required String damageSm,
    required String damageL,
    required bool isRanged,
    int atkBonus = 0,
    int dmgBonus = 0,
    String extraNotes = '',
  }) {
    final pm = damageSm.trim().isEmpty ? '—' : damageSm.trim();
    final g = damageL.trim().isEmpty ? '—' : damageL.trim();
    final flag = isRanged ? '1' : '0';
    final suffix = extraNotes.trim();
    final header =
        '[weapon|pm=$pm|g=$g|ranged=$flag|atk=$atkBonus|dmg=$dmgBonus]';
    return suffix.isEmpty ? header : '$header $suffix';
  }

  static String _encodeCustomArmor({
    required int baseAc,
    String extraNotes = '',
  }) {
    final suffix = extraNotes.trim();
    return suffix.isEmpty ? '[armor|ac=$baseAc]' : '[armor|ac=$baseAc] $suffix';
  }

  static String _encodeCustomShield({
    required int meleeBonus,
    required int rangedBonus,
    String extraNotes = '',
  }) {
    final suffix = extraNotes.trim();
    final header = '[shield|melee=$meleeBonus|ranged=$rangedBonus]';
    return suffix.isEmpty ? header : '$header $suffix';
  }

  @override
  ConsumerState<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends ConsumerState<InventoryTab> {
  int _selectedTabIndex = 0;

  String _encumbranceLabel(AppLocalizations l10n, EncumbranceStatus status) {
    return switch (status) {
      EncumbranceStatus.light => l10n.encumbranceLight,
      EncumbranceStatus.heavy => l10n.encumbranceHeavy,
      EncumbranceStatus.overloaded => l10n.encumbranceOverloaded,
    };
  }

  bool _isRangedOrThrownWeapon(String weaponName, {String? category}) {
    final cat = (category ?? '').toLowerCase();
    if (cat.contains('missile') ||
        cat.contains('ranged') ||
        cat.contains('thrown') ||
        cat.contains('proj') ||
        cat.contains('arremess') ||
        cat.contains('distân') ||
        cat.contains('distan')) {
      return true;
    }

    final name = weaponName.toLowerCase();
    const keywords = [
      'arco', 'bow', 'besta', 'crossbow', 'funda', 'sling',
      'dardo', 'dart', 'azagaia', 'javelin', 'zarabatana', 'blowgun',
      'arremesso', 'thrown', 'shuriken', 'pedra', 'stone',
      'lança', 'spear', 'adaga', 'dagger', 'machadinha', 'hand axe',
    ];
    return keywords.any(name.contains);
  }

  int? _resolveArmorBaseAc(InventoryItem item, List<ArmorEntry> armors) {
    final custom = InventoryTab._parseCustomArmor(item.notes);
    if (custom != null) return custom.baseAc;

    if (InventoryTab._parseCustomShield(item.notes) != null ||
        InventoryTab._inferShieldFromName(item.name) != null) {
      return null;
    }

    final matches = armors.where(
      (a) => a.name.toLowerCase() == item.name.toLowerCase(),
    );
    if (matches.isEmpty) return null;
    return matches.first.baseAc;
  }

  void _recalculateBaseAcAfterArmorChange(
    BuildContext context, {
    required List<InventoryItem> inventory,
    required List<ArmorEntry> armors,
    required bool isEn,
    int? excludeIndex,
    int? toggleIndex,
  }) {
    int? bestAc;

    for (var i = 0; i < inventory.length; i++) {
      if (i == excludeIndex) continue;
      final item = inventory[i];
      final isEquipped = i == toggleIndex ? !item.equipped : item.equipped;
      if (!isEquipped) continue;

      final ac = _resolveArmorBaseAc(item, armors);
      if (ac == null) continue;
      if (bestAc == null || ac < bestAc) {
        bestAc = ac;
      }
    }

    final targetAc = bestAc ?? 10;
    ref.read(characterProvider.notifier).updateBaseArmorClass(targetAc);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEn
              ? 'Base AC updated to $targetAc.'
              : 'CA base ajustada para $targetAc.',
        ),
      ),
    );
  }

  Future<void> _showAddItemDialog(BuildContext context) async {
    final item = await AddEquipmentCatalogDialog.show(context);
    if (item != null) {
      ref.read(characterProvider.notifier).addItem(item);
    }
  }

  Future<void> _showAddWeaponFromCatalogDialog(
    BuildContext context, {
    required List<WeaponEntry> weapons,
    required bool isEn,
  }) async {
    final item = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _AddWeaponCatalogListDialog(
        weapons: weapons,
        isEn: isEn,
      ),
    );
    if (item != null) {
      ref.read(characterProvider.notifier).addItem(item);
    }
  }

  Future<void> _showAddArmorFromCatalogDialog(
    BuildContext context, {
    required List<ArmorEntry> armors,
    required bool isEn,
  }) async {
    final item = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _AddArmorCatalogListDialog(
        armors: armors,
        isEn: isEn,
      ),
    );
    if (item == null || !context.mounted) return;

    final notifier = ref.read(characterProvider.notifier);
    notifier.addItem(item);

    if (item.equipped) {
      final current = ref.read(characterProvider);
      if (current.inventory.isNotEmpty) {
        _recalculateBaseAcAfterArmorChange(
          context,
          inventory: current.inventory,
          armors: armors,
          isEn: isEn,
        );
      }
    }
  }

  Future<void> _showAddShieldFromCatalogDialog(
    BuildContext context, {
    required List<ArmorEntry> armors,
    required bool isEn,
  }) async {
    final item = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _AddShieldCatalogListDialog(
        armors: armors,
        isEn: isEn,
      ),
    );
    if (item != null) {
      ref.read(characterProvider.notifier).addItem(item);
    }
  }

  Future<void> _showAddManualWeaponDialog(
    BuildContext context, {
    required bool isEn,
  }) async {
    final result = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _AddManualWeaponDialog(isEn: isEn),
    );
    if (result != null) {
      ref.read(characterProvider.notifier).addItem(result);
    }
  }

  Future<void> _showEditWeaponBonusesDialog(
    BuildContext context, {
    required Character character,
    required int itemIndex,
    required InventoryItem item,
    required String defaultDamageSm,
    required String defaultDamageL,
    required bool defaultIsRanged,
    required int currentAtkBonus,
    required int currentDmgBonus,
    required bool isEn,
  }) async {
    final result = await showDialog<({int atkBonus, int dmgBonus})>(
      context: context,
      builder: (_) => _EditWeaponBonusDialog(
        weaponName: item.name,
        initialAtkBonus: currentAtkBonus,
        initialDmgBonus: currentDmgBonus,
        isEn: isEn,
      ),
    );
    if (result == null) return;

    final updatedNotes = InventoryTab._encodeCustomWeapon(
      damageSm: defaultDamageSm,
      damageL: defaultDamageL,
      isRanged: defaultIsRanged,
      atkBonus: result.atkBonus,
      dmgBonus: result.dmgBonus,
      extraNotes: InventoryTab._stripWeaponHeader(item.notes),
    );

    final updatedInventory = [...character.inventory];
    updatedInventory[itemIndex] = item.copyWith(notes: updatedNotes);
    ref
        .read(characterProvider.notifier)
        .loadCharacter(character.copyWith(inventory: updatedInventory));
  }

  Future<void> _showAddManualArmorDialog(
    BuildContext context, {
    required bool isEn,
  }) async {
    final result = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _AddManualArmorDialog(isEn: isEn),
    );
    if (result != null) {
      ref.read(characterProvider.notifier).addItem(result);
    }
  }

  Future<void> _showAddManualShieldDialog(
    BuildContext context, {
    required bool isEn,
  }) async {
    final result = await showDialog<InventoryItem>(
      context: context,
      builder: (_) => _AddManualShieldDialog(isEn: isEn),
    );
    if (result != null) {
      ref.read(characterProvider.notifier).addItem(result);
    }
  }

  Future<void> _showEditNumberDialog(
    BuildContext context, {
    required String title,
    required String label,
    required int initialValue,
    required ValueChanged<int> onSave,
  }) async {
    final updated = await showDialog<int>(
      context: context,
      builder: (_) => _EditNumberDialog(
        title: title,
        label: label,
        initialValue: initialValue,
      ),
    );
    if (updated != null) {
      onSave(updated);
    }
  }

  ({int total, String detail}) _rollCriticalDamage({
    required String formula,
    required int totalBonus,
  }) {
    final roller = ref.read(diceRollerProvider);
    final trimmed = formula.trim();

    int diceTotal;
    int formulaMod = 0;
    String diceText;

    final fixed = int.tryParse(trimmed);
    if (fixed != null) {
      diceTotal = fixed * 2;
      diceText = '2×$fixed';
    } else {
      final first = roller.roll(trimmed);
      final second = roller.roll(trimmed);
      final allRolls = [...first.rolls, ...second.rolls];
      diceTotal = allRolls.fold<int>(0, (sum, value) => sum + value);
      formulaMod = first.modifier;
      final modPart = switch (formulaMod) {
        > 0 => '+$formulaMod',
        < 0 => '$formulaMod',
        _ => '',
      };
      diceText = '[${allRolls.join(', ')}]$modPart';
    }

    final rawTotal = diceTotal + formulaMod + totalBonus;
    final finalTotal = rawTotal < 1 ? 1 : rawTotal;
    final bonusText = totalBonus >= 0 ? '+$totalBonus' : '$totalBonus';

    return (
      total: finalTotal,
      detail: '$diceText $bonusText = $finalTotal',
    );
  }

  Future<void> _showCriticalFumbleDialog(
    BuildContext context, {
    required String weaponName,
    required bool isEn,
    String ammoSuffix = '',
  }) {
    final theme = Theme.of(context);
    final logMessage = isEn
        ? '$weaponName: Critical Fumble (1 on d20)!$ammoSuffix'
        : '$weaponName: Erro Crítico (1 no d20)!$ammoSuffix';
    ref.read(rollLogProvider.notifier).add(logMessage);

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          size: 40,
          color: theme.colorScheme.error,
        ),
        title: Text(isEn ? 'Critical Fumble!' : 'Erro Crítico!'),
        content: Text(
          isEn
              ? 'You rolled a natural 1 with $weaponName!$ammoSuffix'
              : 'Você tirou 1 natural no d20 com $weaponName!$ammoSuffix',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCriticalHitDialog(
    BuildContext context, {
    required String weaponName,
    required int acHit,
    required String damageSm,
    required String damageL,
    required int totalDmgAdj,
    required bool isEn,
    String ammoSuffix = '',
  }) {
    final theme = Theme.of(context);
    final smCrit = damageSm == '—'
        ? null
        : _rollCriticalDamage(formula: damageSm, totalBonus: totalDmgAdj);
    final lCrit = damageL == '—'
        ? null
        : _rollCriticalDamage(formula: damageL, totalBonus: totalDmgAdj);
    final bonusLabel = totalDmgAdj >= 0 ? '+$totalDmgAdj' : '$totalDmgAdj';

    final critParts = <String>[
      if (smCrit != null) 'P-M: ${smCrit.total}',
      if (lCrit != null) 'G: ${lCrit.total}',
    ];
    final dmgSummary = critParts.isEmpty ? '' : ' • ${critParts.join(' / ')}';
    ref.read(rollLogProvider.notifier).add(
          isEn
              ? '$weaponName: Critical Hit (20 on d20, hits AC $acHit)$dmgSummary$ammoSuffix'
              : '$weaponName: Acerto Crítico (20 no d20, acerta CA $acHit)$dmgSummary$ammoSuffix',
        );

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.auto_awesome,
          size: 40,
          color: Colors.amber,
        ),
        title: Text(isEn ? 'Critical Hit!' : 'Acerto Crítico!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEn
                  ? 'Natural 20 with $weaponName! (Hits AC $acHit)$ammoSuffix'
                  : '20 natural no d20 com $weaponName! (Acerta CA $acHit)$ammoSuffix',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              isEn
                  ? 'Double dice + Str/bonuses ($bonusLabel):'
                  : 'Dobro de dados + Força/bônus ($bonusLabel):',
              style: theme.textTheme.labelLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            if (smCrit != null)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      'P-M ($damageSm)',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      smCrit.detail,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            if (lCrit != null)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      'G ($damageL)',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lCrit.detail,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            if (smCrit == null && lCrit == null)
              Text(
                isEn
                    ? 'No damage formula registered for this weapon.'
                    : 'Nenhuma fórmula de dano cadastrada para esta arma.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _rollWeaponDamage(
    BuildContext context, {
    required String weaponName,
    required String sizeLabel,
    required String formula,
    required int totalBonus,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final roller = ref.read(diceRollerProvider);
    final trimmed = formula.trim();

    int baseRoll;
    String detail;
    final fixed = int.tryParse(trimmed);
    if (fixed != null) {
      baseRoll = fixed;
      detail = '$fixed';
    } else {
      final result = roller.roll(trimmed);
      baseRoll = result.total;
      final modPart = switch (result.modifier) {
        > 0 => '+${result.modifier}',
        < 0 => '${result.modifier}',
        _ => '',
      };
      detail = '[${result.rolls.join(', ')}]$modPart';
    }

    final finalTotal = (baseRoll + totalBonus) < 1 ? 1 : (baseRoll + totalBonus);
    final bonusText = totalBonus >= 0 ? '+$totalBonus' : '$totalBonus';

    ref.read(rollLogProvider.notifier).add(
          l10n.damageRolledResult(
            weaponName,
            sizeLabel,
            detail,
            bonusText,
            finalTotal,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEn =
        ref.watch(localeProvider).languageCode.toLowerCase().startsWith('en');
    final character = ref.watch(characterProvider);
    final rules = ref.watch(rulesBundleProvider).value;
    final stats = ref.watch(derivedStatsProvider);

    if (rules == null || stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final notifier = ref.read(characterProvider.notifier);
    final allowance = stats.strength?.weightAllowance ?? 1.0;
    final maxPress = stats.strength?.maxPress ?? 1.0;
    final ratio = (stats.carriedWeightKg / allowance).clamp(0.0, 1.0);
    final barColor = switch (stats.encumbrance) {
      EncumbranceStatus.light => theme.colorScheme.primary,
      EncumbranceStatus.heavy => Colors.orange,
      EncumbranceStatus.overloaded => theme.colorScheme.error,
    };
    final wealthRule =
        rules.startingWealth.forGroup(stats.characterClass?.group);
    final slotRule = rules.proficiencies.slotRuleForGroup(
      stats.characterClass?.group,
    );

    final weaponEntries = <({
      int index,
      InventoryItem item,
      WeaponEntry? data,
      ({
        String damageSm,
        String damageL,
        bool isRanged,
        int atkBonus,
        int dmgBonus,
      })? custom,
    })>[];
    final armorEntries = <({
      int index,
      InventoryItem item,
      ArmorEntry? data,
      int? baseAc,
    })>[];
    final shieldEntries = <({
      int index,
      InventoryItem item,
      int meleeBonus,
      int rangedBonus,
    })>[];
    final equipmentEntries = <({int index, InventoryItem item})>[];

    for (var i = 0; i < character.inventory.length; i++) {
      final item = character.inventory[i];
      final lowerName = item.name.toLowerCase();

      final customWeapon = InventoryTab._parseCustomWeapon(item.notes);
      final weaponMatches = rules.weapons.where(
        (w) => w.name.toLowerCase() == lowerName,
      );
      final isProfWeapon = character.weaponProficiencies.any(
        (w) => w.toLowerCase() == lowerName,
      );
      if (customWeapon != null || weaponMatches.isNotEmpty || isProfWeapon) {
        weaponEntries.add((
          index: i,
          item: item,
          data: weaponMatches.isEmpty ? null : weaponMatches.first,
          custom: customWeapon,
        ));
        continue;
      }

      final customShield = InventoryTab._parseCustomShield(item.notes);
      final inferredShield = InventoryTab._inferShieldFromName(item.name);
      if (customShield != null || inferredShield != null) {
        final s = customShield ?? inferredShield!;
        shieldEntries.add((
          index: i,
          item: item,
          meleeBonus: s.meleeBonus,
          rangedBonus: s.rangedBonus,
        ));
        continue;
      }

      final customArmor = InventoryTab._parseCustomArmor(item.notes);
      final armorMatches = rules.armors.where(
        (a) => a.name.toLowerCase() == lowerName,
      );
      if (customArmor != null || armorMatches.isNotEmpty) {
        armorEntries.add((
          index: i,
          item: item,
          data: armorMatches.isEmpty ? null : armorMatches.first,
          baseAc: customArmor?.baseAc ??
              (armorMatches.isEmpty ? null : armorMatches.first.baseAc),
        ));
        continue;
      }

      equipmentEntries.add((index: i, item: item));
    }

    int shieldMeleeBonus = 0;
    int shieldRangedBonus = 0;
    for (final s in shieldEntries) {
      if (!s.item.equipped) continue;
      if (s.meleeBonus > shieldMeleeBonus) shieldMeleeBonus = s.meleeBonus;
      if (s.rangedBonus > shieldRangedBonus) shieldRangedBonus = s.rangedBonus;
    }

    final meleeAc = (stats.effectiveArmorClass - shieldMeleeBonus).clamp(-10, 10);
    final rangedAc =
        (stats.effectiveArmorClass - shieldRangedBonus).clamp(-10, 10);
    final surprisedMeleeAc =
        (character.baseArmorClass - shieldMeleeBonus).clamp(-10, 10);
    final surprisedRangedAc =
        (character.baseArmorClass - shieldRangedBonus).clamp(-10, 10);
    final surprisedValueText = surprisedMeleeAc == surprisedRangedAc
        ? '$surprisedMeleeAc'
        : '$surprisedMeleeAc / $surprisedRangedAc';
    final flankedAc = stats.effectiveArmorClass.clamp(-10, 10);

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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.carriedWeightLabel(
                        stats.carriedWeightKg.toStringAsFixed(1),
                      ),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      _encumbranceLabel(l10n, stats.encumbrance),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: barColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: ratio, color: barColor),
                const SizedBox(height: 4),
                Text(
                  l10n.weightLimitsLabel(
                    allowance.toStringAsFixed(1),
                    maxPress.toStringAsFixed(1),
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                const Divider(height: 20),
                Text(
                  l10n.movementRateTitle,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.movementCurrent(
                    stats.currentMovement.base,
                    stats.currentMovement.outdoorM,
                    stats.currentMovement.indoorCombatM,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: barColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.movementVariationsLabel,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Builder(
                  builder: (_) {
                    final steps = rules.encumbranceMovement.stepsFor(
                      strengthKey: stats.strength?.score,
                      baseMove: stats.baseMovement.base,
                    );
                    if (steps.isEmpty) {
                      final midKg = (allowance + maxPress) / 2;
                      final modMove = MovementRates.scaled(
                        stats.baseMovement,
                        2 / 3,
                      );
                      final heavyMove = MovementRates.scaled(
                        stats.baseMovement,
                        1 / 3,
                      );
                      Widget row(String label, MovementRates m) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(label, style: theme.textTheme.bodySmall),
                                Text(
                                  '${m.base} • ${m.outdoorM} m / ${m.indoorCombatM} m',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                      return Column(
                        children: [
                          row(
                            l10n.movementTierNone(allowance.toStringAsFixed(1)),
                            MovementRates(
                              base: stats.baseMovement.base,
                              outdoorM: stats.baseMovement.outdoorM,
                              indoorCombatM: stats.baseMovement.indoorCombatM,
                            ),
                          ),
                          row(
                            l10n.movementTierModerate(midKg.toStringAsFixed(1)),
                            modMove,
                          ),
                          row(
                            l10n.movementTierHeavy(maxPress.toStringAsFixed(1)),
                            heavyMove,
                          ),
                          row(
                            l10n.movementTierOverloaded(
                              maxPress.toStringAsFixed(1),
                            ),
                            const MovementRates(
                              base: 1,
                              outdoorM: 10,
                              indoorCombatM: 3,
                            ),
                          ),
                        ],
                      );
                    }

                    return Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: steps.map((step) {
                        final active =
                            step.movementBase == stats.currentMovement.base;
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          showCheckmark: false,
                          selected: active,
                          onSelected: null,
                          selectedColor:
                              AppTheme.primaryGold.withValues(alpha: 0.16),
                          backgroundColor: AppTheme.surface,
                          disabledColor: active
                              ? AppTheme.primaryGold.withValues(alpha: 0.16)
                              : AppTheme.surface,
                          side: BorderSide(
                            color: active
                                ? AppTheme.primaryGold
                                : const Color(0xFF2E3B4E),
                            width: active ? 1.5 : 1,
                          ),
                          label: Text(
                            '≤ ${step.maxWeightKg.toStringAsFixed(step.maxWeightKg % 1 == 0 ? 0 : 1)} kg → ${step.movementBase}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: active
                                  ? AppTheme.primaryGold
                                  : const Color(0xFFCFD8DC),
                              fontWeight:
                                  active ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _CoinsCard(
          character: character,
          wealthRule: wealthRule,
          isEn: isEn,
          onEditCoin: (coinKey, label, currentValue) => _showEditNumberDialog(
            context,
            title: isEn ? 'Edit $label' : 'Editar $label',
            label: label,
            initialValue: currentValue,
            onSave: (value) => notifier.updateCoin(coinKey, value),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.shield_outlined),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.baseArmorAcLabel(character.baseArmorClass),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _AcMetricBox(
                        label: isEn ? 'Melee AC' : 'CA Corpo a Corpo',
                        valueText: '$meleeAc',
                        detail: shieldMeleeBonus > 0
                            ? (isEn
                                ? 'Shield -$shieldMeleeBonus'
                                : 'Escudo -$shieldMeleeBonus')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AcMetricBox(
                        label: isEn ? 'Ranged AC' : 'CA Distância',
                        valueText: '$rangedAc',
                        detail: shieldRangedBonus > 0
                            ? (isEn
                                ? 'Shield -$shieldRangedBonus'
                                : 'Escudo -$shieldRangedBonus')
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _AcMetricBox(
                        label: isEn
                            ? 'Surprised (no Dex)'
                            : 'Surpreso (sem Des)',
                        valueText: surprisedValueText,
                        detail: surprisedMeleeAc != surprisedRangedAc
                            ? (isEn
                                ? 'Melee / Ranged'
                                : 'Corpo a Corpo / Distância')
                            : (isEn ? 'Base + Shield' : 'Base + Escudo'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AcMetricBox(
                        label: isEn
                            ? 'Back / Flank (no shield)'
                            : 'Costas / Flanco (sem escudo)',
                        valueText: '$flankedAc',
                        detail: isEn ? 'Base + Dex' : 'Base + Destreza',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const _SuppliesCard(),
        const SizedBox(height: 16),
        Text(
          isEn ? 'Inventory Items' : 'Itens do Inventário',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        DefaultTabController(
          length: 4,
          initialIndex: _selectedTabIndex,
          child: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            onTap: (index) => setState(() => _selectedTabIndex = index),
            tabs: [
              Tab(
                text: '${isEn ? 'Weapons' : 'Armas'} (${weaponEntries.length})',
              ),
              Tab(
                text: '${isEn ? 'Armors' : 'Armaduras'} (${armorEntries.length})',
              ),
              Tab(
                text:
                    '${isEn ? 'Shields' : 'Escudos'} (${shieldEntries.length})',
              ),
              Tab(
                text: '${l10n.equipmentTitle} (${equipmentEntries.length})',
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        const SizedBox(height: 10),
        if (_selectedTabIndex == 0) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _showAddWeaponFromCatalogDialog(
                  context,
                  weapons: rules.weapons,
                  isEn: isEn,
                ),
                icon: const Icon(Icons.list_alt, size: 18),
                label: Text(isEn ? 'From catalog' : 'Lista de armas'),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    _showAddManualWeaponDialog(context, isEn: isEn),
                icon: const Icon(Icons.add, size: 18),
                label: Text(isEn ? 'Add manually' : 'Cadastrar arma'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (weaponEntries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  isEn
                      ? 'No weapons in inventory.'
                      : 'Nenhuma arma no inventário.',
                ),
              ),
            )
          else
            ...weaponEntries.map((entry) {
              final item = entry.item;
              final weaponData = entry.data;
              final custom = entry.custom;
              final damageSm = custom?.damageSm ?? weaponData?.damageSm ?? '—';
              final damageL = custom?.damageL ?? weaponData?.damageL ?? '—';
              final customAtkBonus = custom?.atkBonus ?? 0;
              final customDmgBonus = custom?.dmgBonus ?? 0;
              final isProficient = character.weaponProficiencies.any(
                (w) => w.toLowerCase() == item.name.toLowerCase(),
              );
              final nonProfPenalty =
                  isProficient ? 0 : (slotRule?.nonProficiencyPenalty ?? 0);
              final isFighter = character.classId == 'Fighter';
              final isSpecialized = isFighter &&
                  isProficient &&
                  character.specializedWeapons.any(
                    (w) => w.toLowerCase() == item.name.toLowerCase(),
                  );
              final specHit = isSpecialized ? 1 : 0;
              final specDmg = isSpecialized ? 2 : 0;
              final totalHitAdj = (stats.strength?.hitProb ?? 0) +
                  specHit +
                  nonProfPenalty +
                  customAtkBonus;
              final totalDmgAdj =
                  (stats.strength?.damageAdj ?? 0) + specDmg + customDmgBonus;
              final hitText = totalHitAdj >= 0 ? '+$totalHitAdj' : '$totalHitAdj';
              final dmgText = totalDmgAdj >= 0 ? '+$totalDmgAdj' : '$totalDmgAdj';
              final effective = stats.baseThac0 == null
                  ? null
                  : CombatCalculator.calculateWeaponThac0(
                      baseThac0: stats.baseThac0!,
                      abilityHitAdj: (stats.strength?.hitProb ?? 0) +
                          nonProfPenalty +
                          customAtkBonus,
                      specializationBonus: specHit,
                    );
              final isRanged = (custom?.isRanged ?? false) ||
                  _isRangedOrThrownWeapon(
                    item.name,
                    category: weaponData?.category,
                  );
              final ammoCount = character.weaponAmmo[item.name] ?? 0;
              final nonProfTag = !isProficient
                  ? (nonProfPenalty != 0
                      ? (isEn
                          ? ' • Non-prof. ($nonProfPenalty)'
                          : ' • Não prof. ($nonProfPenalty)')
                      : (isEn ? ' • Non-prof.' : ' • Não prof.'))
                  : '';
              final magicBonusTag = (customAtkBonus != 0 || customDmgBonus != 0)
                  ? ' • Bônus ${customAtkBonus >= 0 ? '+$customAtkBonus' : customAtkBonus}/${customDmgBonus >= 0 ? '+$customDmgBonus' : customDmgBonus}'
                  : '';

              return Card(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: IconButton(
                        tooltip:
                            item.equipped ? l10n.unequipItem : l10n.equipItem,
                        icon: Icon(
                          item.equipped
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                        ),
                        onPressed: () =>
                            notifier.toggleItemEquipped(entry.index),
                      ),
                      title: Text('${item.name} (x${item.quantity})'),
                      subtitle: Text(
                        '${l10n.totalWeightLabel(item.totalWeightKg.toStringAsFixed(1))}'
                        '${effective != null ? ' • TAC0 $effective ($hitText/$dmgText)' : ''}'
                        '$magicBonusTag'
                        '$nonProfTag',
                        style: !isProficient
                            ? TextStyle(color: Colors.orange.shade300)
                            : null,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: isEn
                                ? 'Edit attack/damage bonuses'
                                : 'Editar bônus de ataque/dano',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _showEditWeaponBonusesDialog(
                              context,
                              character: character,
                              itemIndex: entry.index,
                              item: item,
                              defaultDamageSm: damageSm,
                              defaultDamageL: damageL,
                              defaultIsRanged: isRanged,
                              currentAtkBonus: customAtkBonus,
                              currentDmgBonus: customDmgBonus,
                              isEn: isEn,
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.removeItem,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => notifier.removeItemAt(entry.index),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isRanged)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    size: 18,
                                  ),
                                  onPressed: ammoCount > 0
                                      ? () => notifier.adjustWeaponAmmo(
                                            item.name,
                                            -1,
                                          )
                                      : null,
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => _showEditNumberDialog(
                                    context,
                                    title: isEn
                                        ? 'Edit ammo — ${item.name}'
                                        : 'Editar munição — ${item.name}',
                                    label: isEn ? 'Quantity' : 'Quantidade',
                                    initialValue: ammoCount,
                                    onSave: (value) => notifier.setWeaponAmmo(
                                      item.name,
                                      value,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      '${isEn ? 'Ammo' : 'Mun.'}: $ammoCount',
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        color: ammoCount == 0
                                            ? theme.colorScheme.error
                                            : null,
                                        fontWeight: FontWeight.bold,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      notifier.adjustWeaponAmmo(item.name, 1),
                                ),
                              ],
                            ),
                          FilledButton.tonalIcon(
                            onPressed: effective == null
                                ? () => ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.thac0Missing),
                                      ),
                                    )
                                : () {
                                    if (isRanged &&
                                        !notifier
                                            .consumeWeaponAmmo(item.name)) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            isEn
                                                ? 'Out of ammo for ${item.name}!'
                                                : 'Sem munição para ${item.name}!',
                                          ),
                                        ),
                                      );
                                      return;
                                    }

                                    final roll = ref
                                        .read(diceRollerProvider)
                                        .rollD20();
                                    final attackTotal = roll + totalHitAdj;
                                    final acHit = stats.baseThac0 != null
                                        ? stats.baseThac0! - attackTotal
                                        : effective - roll;
                                    final ammoSuffix = isRanged
                                        ? (isEn
                                            ? ' (Ammo left: ${ammoCount - 1})'
                                            : ' (Mun. restante: ${ammoCount - 1})')
                                        : '';

                                    if (roll == 1) {
                                      _showCriticalFumbleDialog(
                                        context,
                                        weaponName: item.name,
                                        isEn: isEn,
                                        ammoSuffix: ammoSuffix,
                                      );
                                      return;
                                    }

                                    if (roll == 20) {
                                      _showCriticalHitDialog(
                                        context,
                                        weaponName: item.name,
                                        acHit: acHit,
                                        damageSm: damageSm,
                                        damageL: damageL,
                                        totalDmgAdj: totalDmgAdj,
                                        isEn: isEn,
                                        ammoSuffix: ammoSuffix,
                                      );
                                      return;
                                    }

                                    final baseMessage = l10n.attackHitAcResult(
                                      item.name,
                                      roll,
                                      acHit,
                                      dmgText,
                                    );
                                    final totalLabel = isEn
                                        ? 'Total $attackTotal ($hitText)'
                                        : 'Total $attackTotal ($hitText)';
                                    final penaltySuffix =
                                        (!isProficient && nonProfPenalty != 0)
                                            ? (isEn
                                                ? ' [Non-prof. $nonProfPenalty]'
                                                : ' [Não prof. $nonProfPenalty]')
                                            : '';
                                    ref.read(rollLogProvider.notifier).add(
                                          '$baseMessage • $totalLabel$penaltySuffix$ammoSuffix',
                                        );
                                  },
                            icon: const Icon(Icons.casino, size: 18),
                            label: Text(l10n.rollD20Button),
                          ),
                          if (damageSm != '—')
                            OutlinedButton.icon(
                              onPressed: () => _rollWeaponDamage(
                                context,
                                weaponName: item.name,
                                sizeLabel: 'P-M',
                                formula: damageSm,
                                totalBonus: totalDmgAdj,
                              ),
                              icon: const Icon(Icons.flash_on, size: 16),
                              label: Text('Dano P-M ($damageSm)'),
                            ),
                          if (damageL != '—')
                            OutlinedButton.icon(
                              onPressed: () => _rollWeaponDamage(
                                context,
                                weaponName: item.name,
                                sizeLabel: 'G',
                                formula: damageL,
                                totalBonus: totalDmgAdj,
                              ),
                              icon: const Icon(Icons.flash_on, size: 16),
                              label: Text('Dano G ($damageL)'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ] else if (_selectedTabIndex == 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _showAddArmorFromCatalogDialog(
                  context,
                  armors: rules.armors,
                  isEn: isEn,
                ),
                icon: const Icon(Icons.list_alt, size: 18),
                label: Text(isEn ? 'From catalog' : 'Lista de armaduras'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showAddManualArmorDialog(context, isEn: isEn),
                icon: const Icon(Icons.add, size: 18),
                label: Text(isEn ? 'Add manually' : 'Cadastrar armadura'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (armorEntries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  isEn
                      ? 'No armors in inventory.'
                      : 'Nenhuma armadura no inventário.',
                ),
              ),
            )
          else
            ...armorEntries.map((entry) {
              final item = entry.item;
              final baseAc = entry.baseAc;

              void equipAndApplyAc() {
                notifier.toggleItemEquipped(entry.index);
                _recalculateBaseAcAfterArmorChange(
                  context,
                  inventory: character.inventory,
                  armors: rules.armors,
                  isEn: isEn,
                  toggleIndex: entry.index,
                );
              }

              void removeAndRecalculateAc() {
                final wasEquipped = item.equipped;
                notifier.removeItemAt(entry.index);
                if (wasEquipped) {
                  _recalculateBaseAcAfterArmorChange(
                    context,
                    inventory: character.inventory,
                    armors: rules.armors,
                    isEn: isEn,
                    excludeIndex: entry.index,
                  );
                }
              }

              return Card(
                child: ListTile(
                  leading: IconButton(
                    tooltip: item.equipped ? l10n.unequipItem : l10n.equipItem,
                    icon: Icon(
                      item.equipped
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                    ),
                    onPressed: equipAndApplyAc,
                  ),
                  title: Text('${item.name} (x${item.quantity})'),
                  subtitle: Text(
                    '${l10n.totalWeightLabel(item.totalWeightKg.toStringAsFixed(1))}'
                    '${baseAc != null ? ' • CA Base $baseAc' : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (baseAc != null && !item.equipped)
                        TextButton(
                          onPressed: equipAndApplyAc,
                          child:
                              Text(isEn ? 'Use AC $baseAc' : 'Usar CA $baseAc'),
                        ),
                      IconButton(
                        tooltip: l10n.removeItem,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: removeAndRecalculateAc,
                      ),
                    ],
                  ),
                ),
              );
            }),
        ] else if (_selectedTabIndex == 2) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _showAddShieldFromCatalogDialog(
                  context,
                  armors: rules.armors,
                  isEn: isEn,
                ),
                icon: const Icon(Icons.list_alt, size: 18),
                label: Text(isEn ? 'From catalog' : 'Lista de escudos'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showAddManualShieldDialog(context, isEn: isEn),
                icon: const Icon(Icons.add, size: 18),
                label: Text(isEn ? 'Add manually' : 'Cadastrar escudo'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (shieldEntries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  isEn
                      ? 'No shields in inventory.'
                      : 'Nenhum escudo no inventário.',
                ),
              ),
            )
          else
            ...shieldEntries.map((entry) {
              final item = entry.item;
              return Card(
                child: ListTile(
                  leading: IconButton(
                    tooltip: item.equipped ? l10n.unequipItem : l10n.equipItem,
                    icon: Icon(
                      item.equipped
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                    ),
                    onPressed: () => notifier.toggleItemEquipped(entry.index),
                  ),
                  title: Text('${item.name} (x${item.quantity})'),
                  subtitle: Text(
                    '${l10n.totalWeightLabel(item.totalWeightKg.toStringAsFixed(1))}'
                    ' • ${isEn ? 'Melee' : 'Corpo a Corpo'} -${entry.meleeBonus}'
                    ' / ${isEn ? 'Ranged' : 'Distância'} -${entry.rangedBonus}',
                  ),
                  trailing: IconButton(
                    tooltip: l10n.removeItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => notifier.removeItemAt(entry.index),
                  ),
                ),
              );
            }),
        ] else ...[
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: () => _showAddItemDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.addItemTooltip),
            ),
          ),
          const SizedBox(height: 8),
          if (equipmentEntries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(l10n.noItems),
              ),
            )
          else
            ...equipmentEntries.map((entry) {
              final item = entry.item;
              return Card(
                child: ListTile(
                  leading: IconButton(
                    tooltip: item.equipped ? l10n.unequipItem : l10n.equipItem,
                    icon: Icon(
                      item.equipped
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                    ),
                    onPressed: () => notifier.toggleItemEquipped(entry.index),
                  ),
                  title: Text('${item.name} (x${item.quantity})'),
                  subtitle: Text(
                    l10n.totalWeightLabel(
                      item.totalWeightKg.toStringAsFixed(1),
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: l10n.removeItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => notifier.removeItemAt(entry.index),
                  ),
                ),
              );
            }),
        ],
      ],
    );
  }
}

class _AddArmorCatalogListDialog extends StatefulWidget {
  final List<ArmorEntry> armors;
  final bool isEn;

  const _AddArmorCatalogListDialog({
    required this.armors,
    required this.isEn,
  });

  @override
  State<_AddArmorCatalogListDialog> createState() =>
      _AddArmorCatalogListDialogState();
}

class _AddArmorCatalogListDialogState
    extends State<_AddArmorCatalogListDialog> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEn = widget.isEn;
    final catalogArmors = widget.armors
        .where((a) => InventoryTab._inferShieldFromName(a.name) == null)
        .where((a) => _query.isEmpty || a.name.toLowerCase().contains(_query))
        .toList();

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 520),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEn ? 'Select Armor' : 'Selecionar Armadura',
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
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: isEn ? 'Search armor...' : 'Buscar armadura...',
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: catalogArmors.isEmpty
                  ? Center(
                      child: Text(
                        isEn
                            ? 'No armor found.'
                            : 'Nenhuma armadura encontrada.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: catalogArmors.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final armor = catalogArmors[index];
                        final resolvedAc = armor.baseAc ?? 10;
                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(armor.name),
                            subtitle: Text(
                              '${isEn ? 'Base AC' : 'CA Base'}: $resolvedAc',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(
                                    InventoryItem(
                                      name: armor.name,
                                      quantity: 1,
                                      weightKg: 5.0,
                                      equipped: true,
                                      notes: InventoryTab._encodeCustomArmor(
                                        baseAc: resolvedAc,
                                      ),
                                    ),
                                  ),
                                  child: Text(isEn ? 'Equip' : 'Equipar'),
                                ),
                                const Icon(Icons.add_circle_outline),
                              ],
                            ),
                            onTap: () => Navigator.of(context).pop(
                              InventoryItem(
                                name: armor.name,
                                quantity: 1,
                                weightKg: 5.0,
                                notes: InventoryTab._encodeCustomArmor(
                                  baseAc: resolvedAc,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddShieldCatalogListDialog extends StatefulWidget {
  final List<ArmorEntry> armors;
  final bool isEn;

  const _AddShieldCatalogListDialog({
    required this.armors,
    required this.isEn,
  });

  @override
  State<_AddShieldCatalogListDialog> createState() =>
      _AddShieldCatalogListDialogState();
}

class _AddShieldCatalogListDialogState
    extends State<_AddShieldCatalogListDialog> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEn = widget.isEn;
    final catalogShields = widget.armors
        .map(
          (a) => (
            armor: a,
            bonus: InventoryTab._inferShieldFromName(a.name),
          ),
        )
        .where((e) => e.bonus != null)
        .where(
          (e) =>
              _query.isEmpty || e.armor.name.toLowerCase().contains(_query),
        )
        .toList();

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 520),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEn ? 'Select Shield' : 'Selecionar Escudo',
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
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: isEn ? 'Search shield...' : 'Buscar escudo...',
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: catalogShields.isEmpty
                  ? Center(
                      child: Text(
                        isEn
                            ? 'No shield found in catalog.'
                            : 'Nenhum escudo encontrado no catálogo.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: catalogShields.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final entry = catalogShields[index];
                        final shield = entry.armor;
                        final bonus = entry.bonus!;
                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(shield.name),
                            subtitle: Text(
                              '${isEn ? 'Melee' : 'Corpo a Corpo'} -${bonus.meleeBonus} '
                              '/ ${isEn ? 'Ranged' : 'Distância'} -${bonus.rangedBonus}',
                            ),
                            trailing: const Icon(Icons.add_circle_outline),
                            onTap: () => Navigator.of(context).pop(
                              InventoryItem(
                                name: shield.name,
                                quantity: 1,
                                weightKg: 3.0,
                                notes: InventoryTab._encodeCustomShield(
                                  meleeBonus: bonus.meleeBonus,
                                  rangedBonus: bonus.rangedBonus,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AcMetricBox extends StatelessWidget {
  final String label;
  final String valueText;
  final String? detail;

  const _AcMetricBox({
    required this.label,
    required this.valueText,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            valueText,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
          if (detail != null)
            Text(
              detail!,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}

class _AddWeaponCatalogListDialog extends StatefulWidget {
  final List<WeaponEntry> weapons;
  final bool isEn;

  const _AddWeaponCatalogListDialog({
    required this.weapons,
    required this.isEn,
  });

  @override
  State<_AddWeaponCatalogListDialog> createState() =>
      _AddWeaponCatalogListDialogState();
}

class _AddWeaponCatalogListDialogState
    extends State<_AddWeaponCatalogListDialog> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEn = widget.isEn;
    final filtered = widget.weapons.where((w) {
      if (_query.isEmpty) return true;
      return w.name.toLowerCase().contains(_query);
    }).toList();

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 520),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEn ? 'Select Weapon' : 'Selecionar Arma',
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
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: isEn ? 'Search weapon...' : 'Buscar arma...',
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        isEn
                            ? 'No weapon found.'
                            : 'Nenhuma arma encontrada.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final w = filtered[index];
                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            title: Text(w.name),
                            subtitle: Text(
                              'P-M: ${w.damageSm} • G: ${w.damageL}',
                            ),
                            trailing: const Icon(Icons.add_circle_outline),
                            onTap: () => Navigator.of(context).pop(
                              InventoryItem(
                                name: w.name,
                                quantity: 1,
                                weightKg: 1.0,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddManualWeaponDialog extends StatefulWidget {
  final bool isEn;

  const _AddManualWeaponDialog({required this.isEn});

  @override
  State<_AddManualWeaponDialog> createState() => _AddManualWeaponDialogState();
}

class _AddManualWeaponDialogState extends State<_AddManualWeaponDialog> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _weightCtrl = TextEditingController(text: '1.0');
  final _damageSmCtrl = TextEditingController(text: '1d6');
  final _damageLCtrl = TextEditingController(text: '1d8');
  final _atkBonusCtrl = TextEditingController(text: '0');
  final _dmgBonusCtrl = TextEditingController(text: '0');
  bool _isRanged = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _weightCtrl.dispose();
    _damageSmCtrl.dispose();
    _damageLCtrl.dispose();
    _atkBonusCtrl.dispose();
    _dmgBonusCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final qty = (int.tryParse(_qtyCtrl.text.trim()) ?? 1).clamp(1, 999);
    final weight =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final atkBonus = int.tryParse(_atkBonusCtrl.text.trim()) ?? 0;
    final dmgBonus = int.tryParse(_dmgBonusCtrl.text.trim()) ?? 0;

    Navigator.of(context).pop(
      InventoryItem(
        name: name,
        quantity: qty,
        weightKg: weight < 0 ? 0.0 : weight,
        notes: InventoryTab._encodeCustomWeapon(
          damageSm: _damageSmCtrl.text,
          damageL: _damageLCtrl.text,
          isRanged: _isRanged,
          atkBonus: atkBonus,
          dmgBonus: dmgBonus,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEn = widget.isEn;

    return AlertDialog(
      title: Text(isEn ? 'Add Weapon' : 'Cadastrar Arma'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: isEn ? 'Weapon name' : 'Nome da arma',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isEn ? 'Qty.' : 'Qtd.',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isEn ? 'Weight (kg)' : 'Peso (kg)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _damageSmCtrl,
                    decoration: InputDecoration(
                      labelText: 'Dano P-M (ex: 1d6)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _damageLCtrl,
                    decoration: InputDecoration(
                      labelText: 'Dano G (ex: 1d8)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _atkBonusCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isEn ? 'Attack bonus' : 'Bônus Ataque',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _dmgBonusCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isEn ? 'Damage bonus' : 'Bônus Dano',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                isEn
                    ? 'Ranged / thrown (ammo)'
                    : 'À distância / arremesso (munição)',
              ),
              value: _isRanged,
              onChanged: (v) => setState(() => _isRanged = v ?? false),
            ),
          ],
        ),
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

class _EditWeaponBonusDialog extends StatefulWidget {
  final String weaponName;
  final int initialAtkBonus;
  final int initialDmgBonus;
  final bool isEn;

  const _EditWeaponBonusDialog({
    required this.weaponName,
    required this.initialAtkBonus,
    required this.initialDmgBonus,
    required this.isEn,
  });

  @override
  State<_EditWeaponBonusDialog> createState() => _EditWeaponBonusDialogState();
}

class _EditWeaponBonusDialogState extends State<_EditWeaponBonusDialog> {
  late final TextEditingController _atkCtrl = TextEditingController(
    text: '${widget.initialAtkBonus}',
  );
  late final TextEditingController _dmgCtrl = TextEditingController(
    text: '${widget.initialDmgBonus}',
  );

  @override
  void dispose() {
    _atkCtrl.dispose();
    _dmgCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final atkBonus = int.tryParse(_atkCtrl.text.trim()) ?? 0;
    final dmgBonus = int.tryParse(_dmgCtrl.text.trim()) ?? 0;
    Navigator.of(context).pop((atkBonus: atkBonus, dmgBonus: dmgBonus));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEn = widget.isEn;

    return AlertDialog(
      title: Text(
        isEn
            ? 'Bonuses — ${widget.weaponName}'
            : 'Bônus — ${widget.weaponName}',
      ),
      content: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _atkCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
              ),
              decoration: InputDecoration(
                labelText: isEn ? 'Attack bonus' : 'Bônus Ataque',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _dmgCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
              ),
              decoration: InputDecoration(
                labelText: isEn ? 'Damage bonus' : 'Bônus Dano',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _save(),
            ),
          ),
        ],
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

class _AddManualArmorDialog extends StatefulWidget {
  final bool isEn;

  const _AddManualArmorDialog({required this.isEn});

  @override
  State<_AddManualArmorDialog> createState() => _AddManualArmorDialogState();
}

class _AddManualArmorDialogState extends State<_AddManualArmorDialog> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _weightCtrl = TextEditingController(text: '5.0');
  final _baseAcCtrl = TextEditingController(text: '8');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _weightCtrl.dispose();
    _baseAcCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final qty = (int.tryParse(_qtyCtrl.text.trim()) ?? 1).clamp(1, 999);
    final weight =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final baseAc = (int.tryParse(_baseAcCtrl.text.trim()) ?? 10).clamp(-10, 10);

    Navigator.of(context).pop(
      InventoryItem(
        name: name,
        quantity: qty,
        weightKg: weight < 0 ? 0.0 : weight,
        notes: InventoryTab._encodeCustomArmor(baseAc: baseAc),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEn = widget.isEn;

    return AlertDialog(
      title: Text(isEn ? 'Add Armor' : 'Cadastrar Armadura'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: isEn ? 'Armor name' : 'Nome da armadura',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isEn ? 'Qty.' : 'Qtd.',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isEn ? 'Weight (kg)' : 'Peso (kg)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _baseAcCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: InputDecoration(
                labelText: isEn ? 'Base AC (-10 to 10)' : 'CA Base (-10 a 10)',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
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

class _AddManualShieldDialog extends StatefulWidget {
  final bool isEn;

  const _AddManualShieldDialog({required this.isEn});

  @override
  State<_AddManualShieldDialog> createState() => _AddManualShieldDialogState();
}

class _AddManualShieldDialogState extends State<_AddManualShieldDialog> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _weightCtrl = TextEditingController(text: '3.0');
  final _meleeCtrl = TextEditingController(text: '1');
  final _rangedCtrl = TextEditingController(text: '2');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _weightCtrl.dispose();
    _meleeCtrl.dispose();
    _rangedCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final qty = (int.tryParse(_qtyCtrl.text.trim()) ?? 1).clamp(1, 999);
    final weight =
        double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
    final melee = (int.tryParse(_meleeCtrl.text.trim()) ?? 1).clamp(0, 10);
    final ranged = (int.tryParse(_rangedCtrl.text.trim()) ?? melee).clamp(0, 10);

    Navigator.of(context).pop(
      InventoryItem(
        name: name,
        quantity: qty,
        weightKg: weight < 0 ? 0.0 : weight,
        notes: InventoryTab._encodeCustomShield(
          meleeBonus: melee,
          rangedBonus: ranged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEn = widget.isEn;

    return AlertDialog(
      title: Text(isEn ? 'Add Shield' : 'Cadastrar Escudo'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: isEn
                    ? 'Shield name (e.g. Large Shield)'
                    : 'Nome do escudo (ex: Escudo Grande)',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isEn ? 'Qty.' : 'Qtd.',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isEn ? 'Weight (kg)' : 'Peso (kg)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _meleeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText:
                          isEn ? 'Melee bonus (AC -)' : 'Bônus Corpo a Corpo',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _rangedCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isEn ? 'Ranged bonus (AC -)' : 'Bônus Distância',
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _save(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isEn
                  ? 'Tip: in AD&D 2e, a Large Shield gives 1 melee / 2 ranged.'
                  : 'Dica: no AD&D 2e, o Escudo Grande dá 1 corpo a corpo / 2 distância.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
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

class _CoinsCard extends ConsumerWidget {
  final Character character;
  final StartingWealthRule? wealthRule;
  final bool isEn;
  final void Function(String coinKey, String label, int currentValue)
      onEditCoin;

  const _CoinsCard({
    required this.character,
    required this.wealthRule,
    required this.isEn,
    required this.onEditCoin,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(characterProvider.notifier);
    final theme = Theme.of(context);

    Widget coinChip({
      required String coinKey,
      required String shortLabel,
      required String fullLabel,
      required int value,
    }) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$shortLabel:',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.remove_circle_outline, size: 17),
              onPressed:
                  value > 0 ? () => notifier.adjustCoin(coinKey, -1) : null,
            ),
            InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: () => onEditCoin(coinKey, fullLabel, value),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  '$value',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.add_circle_outline, size: 17),
              onPressed: () => notifier.adjustCoin(coinKey, 1),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.monetization_on_outlined, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      isEn ? 'Coins' : 'Moedas',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                if (wealthRule != null)
                  TextButton.icon(
                    onPressed: () {
                      final rolled = notifier.rollStartingGold();
                      if (rolled != null) {
                        ref
                            .read(rollLogProvider.notifier)
                            .add(l10n.goldRolledMessage(rolled));
                      }
                    },
                    icon: const Icon(Icons.casino_outlined, size: 18),
                    label: Text(l10n.rollGoldButton),
                  ),
              ],
            ),
            if (wealthRule?.note case final note?)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(note, style: theme.textTheme.bodySmall),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                coinChip(
                  coinKey: 'po',
                  shortLabel: 'PO',
                  fullLabel: isEn ? 'Gold (PO)' : 'Ouro (PO)',
                  value: character.goldPieces,
                ),
                coinChip(
                  coinKey: 'pp',
                  shortLabel: 'PP',
                  fullLabel: isEn ? 'Silver (PP)' : 'Prata (PP)',
                  value: character.silverPieces,
                ),
                coinChip(
                  coinKey: 'pc',
                  shortLabel: 'PC',
                  fullLabel: isEn ? 'Copper (PC)' : 'Cobre (PC)',
                  value: character.copperPieces,
                ),
                coinChip(
                  coinKey: 'pe',
                  shortLabel: 'PE',
                  fullLabel: isEn ? 'Electrum (PE)' : 'Electro (PE)',
                  value: character.electrumPieces,
                ),
                coinChip(
                  coinKey: 'pl',
                  shortLabel: 'PL',
                  fullLabel: isEn ? 'Platinum (PL)' : 'Platina (PL)',
                  value: character.platinumPieces,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SuppliesCard extends ConsumerWidget {
  const _SuppliesCard();

  Future<void> _showEditSupplyDialog(
    BuildContext context, {
    required String title,
    required int initialValue,
    required ValueChanged<int> onSave,
  }) async {
    final updated = await showDialog<int>(
      context: context,
      builder: (_) => _EditNumberDialog(
        title: title,
        label: 'Quantidade',
        initialValue: initialValue,
      ),
    );
    if (updated != null) {
      onSave(updated);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final character = ref.watch(characterProvider);
    final notifier = ref.read(characterProvider.notifier);
    final theme = Theme.of(context);

    Widget counterRow({
      required IconData icon,
      required String label,
      required int value,
      required VoidCallback onDecrement,
      required VoidCallback onIncrement,
      required VoidCallback onEdit,
    }) {
      return Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: theme.textTheme.bodyMedium),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > 0 ? onDecrement : null,
          ),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: value == 0 ? theme.colorScheme.error : null,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline),
            onPressed: onIncrement,
          ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Água & Comida',
                  style: theme.textTheme.titleMedium,
                ),
                TextButton.icon(
                  onPressed:
                      (character.rationsDays > 0 || character.waterDays > 0)
                          ? notifier.consumeDailySupplies
                          : null,
                  icon: const Icon(Icons.nights_stay_outlined, size: 18),
                  label: const Text('Passar 1 dia'),
                ),
              ],
            ),
            const Divider(height: 12),
            counterRow(
              icon: Icons.restaurant_outlined,
              label: 'Comida (dias/rações)',
              value: character.rationsDays,
              onDecrement: () => notifier.adjustRations(-1),
              onIncrement: () => notifier.adjustRations(1),
              onEdit: () => _showEditSupplyDialog(
                context,
                title: 'Editar Comida (dias)',
                initialValue: character.rationsDays,
                onSave: notifier.setRations,
              ),
            ),
            counterRow(
              icon: Icons.water_drop_outlined,
              label: 'Água (dias/cantis)',
              value: character.waterDays,
              onDecrement: () => notifier.adjustWater(-1),
              onIncrement: () => notifier.adjustWater(1),
              onEdit: () => _showEditSupplyDialog(
                context,
                title: 'Editar Água (dias)',
                initialValue: character.waterDays,
                onSave: notifier.setWater,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditNumberDialog extends StatefulWidget {
  final String title;
  final String label;
  final int initialValue;

  const _EditNumberDialog({
    required this.title,
    required this.label,
    required this.initialValue,
  });

  @override
  State<_EditNumberDialog> createState() => _EditNumberDialogState();
}

class _EditNumberDialogState extends State<_EditNumberDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: '${widget.initialValue}',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null) return;
    Navigator.of(context).pop(parsed < 0 ? 0 : parsed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: widget.label,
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