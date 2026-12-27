// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'AD&D 2e Manager';

  @override
  String get loadingRules => 'Loading rule tables...';

  @override
  String errorLoadingRules(String error) {
    return 'Error loading JSON tables:\n$error';
  }

  @override
  String get retry => 'Try again';

  @override
  String get toggleLanguageTooltip => 'Switch language (PT/EN)';

  @override
  String get tabStatus => 'Status';

  @override
  String get tabSkills => 'Skills';

  @override
  String get tabMagic => 'Magic';

  @override
  String get tabInventory => 'Inventory';

  @override
  String get diceRollerTitle => 'Dice Roller';

  @override
  String get diceFormulaLabel => 'Formula (e.g. 2d10+4)';

  @override
  String get rollButton => 'Roll';

  @override
  String get raceLabel => 'Race';

  @override
  String get classLabel => 'Class';

  @override
  String levelLabel(int level) {
    return 'Lv. $level';
  }

  @override
  String levelAndXp(int level, int xp) {
    return 'Level $level  •  $xp XP';
  }

  @override
  String get xpButton => 'XP';

  @override
  String nextLevelAt(int xp) {
    return 'Next level at $xp XP';
  }

  @override
  String get addXpTitle => 'Add Experience (XP)';

  @override
  String get xpAmountLabel => 'XP amount';

  @override
  String get xpAmountHint => 'e.g. 2500';

  @override
  String xpAddedMessage(int delta, int total) {
    return '+$delta XP added! Total: $total';
  }

  @override
  String levelUpTitle(int level) {
    return 'Reached Level $level!';
  }

  @override
  String get levelUpSubtitle => 'What needs to be reviewed on the sheet:';

  @override
  String get gotIt => 'Got it';

  @override
  String get cancel => 'Cancel';

  @override
  String get apply => 'Apply';

  @override
  String get save => 'Save';

  @override
  String get add => 'Add';

  @override
  String get close => 'Close';

  @override
  String get hpShort => 'HP';

  @override
  String get acShort => 'AC';

  @override
  String acBase(int value) {
    return 'Base $value';
  }

  @override
  String get thac0Short => 'THAC0';

  @override
  String attacksPerRoundShort(String value) {
    return '$value atk/rd';
  }

  @override
  String babShort(int value) {
    return 'BAB +$value';
  }

  @override
  String get notAvailable => 'N/A';

  @override
  String get abilitiesTitle => 'Abilities';

  @override
  String get attrStrength => 'Strength';

  @override
  String get attrDexterity => 'Dexterity';

  @override
  String get attrConstitution => 'Constitution';

  @override
  String get attrIntelligence => 'Intelligence';

  @override
  String get attrWisdom => 'Wisdom';

  @override
  String get attrCharisma => 'Charisma';

  @override
  String strSummary(String hit, String dmg) {
    return 'Hit $hit • Dmg $dmg';
  }

  @override
  String dexSummary(String react, String def) {
    return 'React $react • Def $def';
  }

  @override
  String conSummary(String hp, int shock) {
    return 'HP $hp • Shock $shock%';
  }

  @override
  String intSummary(int langs, int learn) {
    return 'Lang $langs • Learn $learn%';
  }

  @override
  String wisSummary(String mdef, int fail) {
    return 'Magic Def $mdef • Fail $fail%';
  }

  @override
  String chaSummary(int allies, String react) {
    return 'Allies $allies • React $react';
  }

  @override
  String get savingThrowsTitle => 'Saving Throws';

  @override
  String get savingThrowsMissing =>
      'Saving throws not registered for this class/level.';

  @override
  String get weaponsTitle => 'Weapons & Attack Matrix';

  @override
  String get weaponsSubtitle =>
      'Tap a weapon to see required rolls against AC 10 to -10.';

  @override
  String get noWeapons => 'No weapons registered.';

  @override
  String get thac0Missing =>
      'Base THAC0 for this class is not yet registered in classes.json.';

  @override
  String get thac0MissingShort => 'Base THAC0 not registered for this class';

  @override
  String effectiveThac0(int value, String str) {
    return 'Effective THAC0: $value (STR $str)';
  }

  @override
  String weaponMatrixHeader(String weapon, int value) {
    return '$weapon — Effective THAC0: $value';
  }

  @override
  String get weaponMatrixSubtitle =>
      'Minimum d20 roll needed to hit each Armor Class (AC 10 to -10).';

  @override
  String armorClassRow(int ac) {
    return 'AC $ac';
  }

  @override
  String get critOnly => '20 (nat 20 only)';

  @override
  String get rangerSkillsTitle => 'Ranger Skills';

  @override
  String get hideInShadows => 'Hide in Shadows';

  @override
  String get moveSilently => 'Move Silently';

  @override
  String get proficienciesTitle => 'Proficiencies';

  @override
  String get proficienciesSubtitle =>
      'Tap a proficiency to read its description and roll a check (d20 ≤ target).';

  @override
  String get noProficiencies => 'No proficiencies registered.';

  @override
  String targetCheck(String ability, int target) {
    return '$ability • Target ≤ $target';
  }

  @override
  String abilityLabelValue(String ability, int score) {
    return 'Ability: $ability ($score)';
  }

  @override
  String modifierSuffix(String mod) {
    return '  •  Modifier: $mod';
  }

  @override
  String get noDescription => 'No description registered.';

  @override
  String get rollCheckButton => 'Roll Check';

  @override
  String checkResultSuccess(String name, int roll, int target) {
    return '$name: d20 = $roll (target ≤ $target) — SUCCESS!';
  }

  @override
  String checkResultFailure(String name, int roll, int target) {
    return '$name: d20 = $roll (target ≤ $target) — FAILURE.';
  }

  @override
  String get spellSlotsTitle => 'Spell Slots';

  @override
  String get restButton => 'Rest';

  @override
  String get addSpellTooltip => 'Add spell';

  @override
  String get noSpellSlots => 'This class/level has no registered spell slots.';

  @override
  String casterLevel(int level) {
    return 'Caster Level: $level';
  }

  @override
  String get spellbookTitle => 'Spellbook / Prayers';

  @override
  String get noSpells => 'No spells recorded in the spellbook.';

  @override
  String get addSpellTitle => 'Add Spell';

  @override
  String get spellNameLabel => 'Spell name';

  @override
  String get circleLabel => 'Circle';

  @override
  String circleOption(int circle) {
    return 'Circle $circle';
  }

  @override
  String get descriptionOptionalLabel => 'Description (optional)';

  @override
  String get memorizeSpell => 'Memorize spell';

  @override
  String get forgetSpell => 'Unmemorize';

  @override
  String get markCast => 'Mark as cast';

  @override
  String get restoreSpell => 'Restore spell';

  @override
  String get encumbranceLight => 'Light Load';

  @override
  String get encumbranceHeavy => 'Heavy Load';

  @override
  String get encumbranceOverloaded => 'Overloaded!';

  @override
  String carriedWeightLabel(String weight) {
    return 'Load: $weight kg';
  }

  @override
  String weightLimitsLabel(String allowance, String maxPress) {
    return 'Allowance: $allowance kg  •  Max Press: $maxPress kg';
  }

  @override
  String baseArmorAcLabel(int value) {
    return 'Base Armor AC: $value';
  }

  @override
  String effectiveAcLabel(int value) {
    return 'Effective AC (with Dexterity): $value';
  }

  @override
  String get equipmentTitle => 'Equipment';

  @override
  String get addItemTooltip => 'Add item';

  @override
  String get addItemTitle => 'Add Item';

  @override
  String get itemNameLabel => 'Item name';

  @override
  String get qtyLabel => 'Qty.';

  @override
  String get unitWeightLabel => 'Unit weight (kg)';

  @override
  String get noItems => 'No items in inventory.';

  @override
  String get equipItem => 'Equip';

  @override
  String get unequipItem => 'Unequip';

  @override
  String totalWeightLabel(String weight) {
    return 'Total weight: $weight kg';
  }

  @override
  String get removeItem => 'Remove';

  @override
  String get exportPdfTooltip => 'Export A4 PDF';

  @override
  String get pdfPreviewTitle => 'Character Sheet (A4 PDF)';

  @override
  String get editNameTitle => 'Edit Character Name';

  @override
  String get characterNameLabel => 'Character name';

  @override
  String get rollAbilitiesButton => 'Roll';

  @override
  String get rollAbilitiesTitle => 'Roll Ability Scores';

  @override
  String get rollMethodLabel => 'Generation method';

  @override
  String get method1Label => 'Method I — 3d6 in order';

  @override
  String get method2Label => 'Method II — 3d6 twice (best) in order';

  @override
  String get method3Label => 'Method III — 3d6 (assign freely)';

  @override
  String get method4Label => 'Method IV — 3d6 ×12 (best 6, assign)';

  @override
  String get method5Label => 'Method V — 4d6 drop lowest (assign)';

  @override
  String discardedRollsLabel(String values) {
    return 'Discarded: $values';
  }

  @override
  String get applyRacialModifiers => 'Apply racial modifiers';

  @override
  String get assignRollHint => 'Select rolled value';

  @override
  String get rollExceptionalStr => 'Roll 18/xx (d100)';

  @override
  String get exceptionalStrLabel => 'Exceptional STR (18/xx)';

  @override
  String get halflingNoExceptionalStr =>
      'Halflings cannot roll exceptional Strength.';

  @override
  String get editScoreLabel => 'Score';

  @override
  String get abilityHitProb => 'Hit Probability';

  @override
  String get abilityDamageAdj => 'Damage Adjustment';

  @override
  String get abilityWeightAllowance => 'Weight Allowance';

  @override
  String get abilityMaxPress => 'Max Press';

  @override
  String get abilityOpenDoors => 'Open Doors';

  @override
  String get abilityBendBars => 'Bend Bars / Lift Gates';

  @override
  String get abilityReactionAdj => 'Reaction Adjustment';

  @override
  String get abilityMissileAdj => 'Missile Attack Adj.';

  @override
  String get abilityDefensiveAdj => 'Defensive Adjustment';

  @override
  String get abilityHpAdj => 'HP Adjustment';

  @override
  String get abilityHpAdjWarrior => 'HP Adj. (Warrior)';

  @override
  String get abilitySystemShock => 'System Shock';

  @override
  String get abilityResurrection => 'Resurrection Survival';

  @override
  String get abilityPoisonSave => 'Poison Save Adj.';

  @override
  String get abilityRegeneration => 'Regeneration';

  @override
  String get abilityMinHpRoll => 'Min. Hit Die Roll';

  @override
  String get abilityLanguages => 'Languages';

  @override
  String get abilityMaxSpellLevel => 'Max Spell Level';

  @override
  String get abilityLearnSpell => 'Chance to Learn Spell';

  @override
  String get abilityMaxSpellsPerLevel => 'Max Spells / Level';

  @override
  String get abilityIllusionImmunity => 'Illusion Immunity';

  @override
  String get abilityMagicDefense => 'Magic Defense Adj.';

  @override
  String get abilityBonusSpells => 'Bonus Spells (Circles)';

  @override
  String get abilitySpellFailure => 'Spell Failure Chance';

  @override
  String get abilitySpellImmunity => 'Spell Immunity';

  @override
  String get abilityMaxHenchmen => 'Max Henchmen';

  @override
  String get abilityLoyaltyBase => 'Loyalty Base';

  @override
  String get abilityAll => 'All';

  @override
  String get abilityNone => 'None';

  @override
  String raceLimitWarning(int min, int max) {
    return 'Outside racial limits ($min–$max)';
  }

  @override
  String classRequirementNotMet(String cls) {
    return 'Does not meet $cls minimums';
  }

  @override
  String classRequirementMet(String cls) {
    return 'Meets $cls minimums';
  }

  @override
  String circlePrefix(int circle) {
    return 'Circle $circle';
  }

  @override
  String get notesLabel => 'Notes';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get addWeaponTitle => 'Add Weapon';

  @override
  String get weaponNameLabel => 'Weapon name';

  @override
  String get addProficiencyTitle => 'Add Proficiency';

  @override
  String get editProficiencyTitle => 'Edit Proficiency';

  @override
  String get proficiencyNameLabel => 'Proficiency name';

  @override
  String get abilityFieldLabel => 'Ability';

  @override
  String get modifierFieldLabel => 'Modifier';

  @override
  String get slotsFieldLabel => 'Slots';

  @override
  String get turnUndeadTitle => 'Turn Undead (Power of Faith)';

  @override
  String turnUndeadSubtitle(int level) {
    return 'Effective turning level: $level  •  Roll 1d20 (T = Turn, D = Destroy)';
  }

  @override
  String get turnUndeadAutoTurn => 'T (auto)';

  @override
  String get turnUndeadAutoDestroy => 'D (destroy)';

  @override
  String get turnUndeadAutoDestroyStar => 'D* (enhanced)';

  @override
  String turnUndeadResultSuccess(String undead, int roll, int target) {
    return 'Turn $undead: d20 = $roll (needed $target+) — SUCCESS!';
  }

  @override
  String turnUndeadResultFailure(String undead, int roll, int target) {
    return 'Turn $undead: d20 = $roll (needed $target+) — FAILURE.';
  }

  @override
  String get thiefSkillsTitle => 'Thief Skills';

  @override
  String thiefSkillsPoints(int spent, int budget) {
    return 'Points spent: $spent / $budget';
  }

  @override
  String thiefSkillBreakdown(int base, int points) {
    return 'Base $base% + $points pts';
  }

  @override
  String thiefSkillCheckSuccess(String skill, int roll, int target) {
    return '$skill: d100 = $roll (≤ $target%) — SUCCESS!';
  }

  @override
  String thiefSkillCheckFailure(String skill, int roll, int target) {
    return '$skill: d100 = $roll (≤ $target%) — FAILURE.';
  }

  @override
  String get physicalCharacteristicsTitle => 'Physical Characteristics';

  @override
  String get rollPhysicalButton => 'Roll Age/Height/Weight';

  @override
  String physicalRolledMessage(int age, int maxAge, int height, String weight) {
    return 'Rolled: Age $age (max ~$maxAge), $height cm, $weight kg';
  }

  @override
  String get genderLabel => 'Gender';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get ageLabel => 'Age';

  @override
  String get heightLabel => 'Height (cm)';

  @override
  String get weightLabel => 'Weight (kg)';

  @override
  String get eyeColorLabel => 'Eye color';

  @override
  String get hairColorLabel => 'Hair color';

  @override
  String get generalAppearanceLabel => 'General appearance';

  @override
  String get backstoryTitle => 'Backstory';

  @override
  String get backstoryHint =>
      'Write your character\'s history, origins, and motivations...';

  @override
  String get eventLogTitle => 'Event Log';

  @override
  String get eventLogHint =>
      'Record important sessions, quests, items found, and milestones...';

  @override
  String get specialistSchoolLabel => 'Specialist School';

  @override
  String oppositionSchoolsLabel(String schools) {
    return 'Opposition schools: $schools';
  }

  @override
  String get startingGoldTitle => 'Gold (gp)';

  @override
  String get rollGoldButton => 'Roll Starting';

  @override
  String goldRolledMessage(int gold) {
    return 'Rolled starting gold: $gold gp';
  }

  @override
  String get editGoldTitle => 'Edit Gold (gp)';

  @override
  String get armorTypeLabel => 'Armor (Thief Skills)';

  @override
  String proficiencySlotsSummary(
    int wUsed,
    int wMax,
    int pen,
    int nwUsed,
    int nwMax,
  ) {
    return 'Weapon slots: $wUsed/$wMax (pen. $pen)  •  Non-weapon: $nwUsed/$nwMax';
  }

  @override
  String get catalogTab => 'Catalog';

  @override
  String get manualTab => 'Manual';

  @override
  String get armorsTab => 'Armor';

  @override
  String get gearTab => 'Gear';

  @override
  String get animalsTab => 'Animals';

  @override
  String get clothingTab => 'Clothing';

  @override
  String get searchHint => 'Search...';

  @override
  String applyArmorAcButton(int ac) {
    return 'Set base AC $ac';
  }

  @override
  String get movementRateTitle => 'Movement Rate';

  @override
  String movementCurrent(int base, int outdoor, int indoor) {
    return 'Current: $base (Outdoor $outdoor m • Indoor/Combat $indoor m)';
  }

  @override
  String get movementVariationsLabel => 'Load variations:';

  @override
  String movementTierNone(String kg) {
    return 'Unencumbered (≤ $kg kg)';
  }

  @override
  String movementTierModerate(String kg) {
    return 'Moderate (≤ $kg kg)';
  }

  @override
  String movementTierHeavy(String kg) {
    return 'Heavy (≤ $kg kg)';
  }

  @override
  String movementTierOverloaded(String kg) {
    return 'Overloaded (> $kg kg)';
  }

  @override
  String weaponBonusesLabel(int thac0, String hit, String dmg) {
    return 'THAC0 $thac0 • Hit $hit • Dmg $dmg';
  }

  @override
  String weaponBonusesNoThac0(String hit, String dmg) {
    return 'Hit $hit • Dmg $dmg (base THAC0 missing)';
  }

  @override
  String get specialistChipLabel => 'Specialist (2 pts: +1 Hit / +2 Dmg)';

  @override
  String get rollD20Button => 'Roll d20';

  @override
  String attackHitAcResult(String weapon, int roll, int ac, String dmg) {
    return '$weapon: d20 = $roll → Hit AC $ac (Dmg $dmg)';
  }

  @override
  String attackCritResult(String weapon, int ac, String dmg) {
    return '$weapon: d20 = 20 (CRITICAL!) → Hits AC $ac or better (Dmg $dmg)';
  }

  @override
  String attackFumbleResult(String weapon) {
    return '$weapon: d20 = 1 → Automatic MISS!';
  }

  @override
  String get rosterTitle => 'Characters';

  @override
  String get newCharacterButton => 'New Character';

  @override
  String get createCharacterTitle => 'Create Character';

  @override
  String get alignmentLabel => 'Alignment (optional)';

  @override
  String get noCharactersSaved =>
      'No characters saved yet. Tap + to create one.';

  @override
  String get saveCharacterTooltip => 'Save character';

  @override
  String characterSavedMessage(String name) {
    return '$name saved!';
  }

  @override
  String get exportJsonAction => 'Export JSON';

  @override
  String get exportPdfAction => 'Export PDF (A4)';

  @override
  String get importJsonTooltip => 'Import character JSON';

  @override
  String get importJsonTitle => 'Import Character (JSON)';

  @override
  String get importJsonHint => 'Paste the exported character JSON here...';

  @override
  String get importButton => 'Import';

  @override
  String importSuccessMessage(String name) {
    return 'Imported $name!';
  }

  @override
  String importErrorMessage(String error) {
    return 'Failed to import JSON: $error';
  }

  @override
  String get copiedToClipboard => 'JSON copied to clipboard!';

  @override
  String get copyButton => 'Copy';

  @override
  String get duplicateAction => 'Duplicate';

  @override
  String get deleteCharacterTitle => 'Delete character?';

  @override
  String deleteCharacterBody(String name) {
    return 'Remove $name from saved characters?';
  }

  @override
  String get createButton => 'Create';

  @override
  String spellLimitReached(int circle, int max) {
    return 'Spell limit reached for Circle $circle (max $max).';
  }

  @override
  String proficiencySlotsSummaryWithLang(
    int wUsed,
    int wMax,
    int pen,
    int nwUsed,
    int nwMax,
    int base,
    int lang,
  ) {
    return 'Weapon slots: $wUsed/$wMax (pen. $pen)  •  General: $nwUsed/$nwMax ($base base + $lang INT)';
  }

  @override
  String get rollHitDiceTitle => 'Roll Hit Dice';

  @override
  String rollHitDiceBody(String die, String notation, String bonus) {
    return 'Hit Die: $die (current HD: $notation)  •  CON bonus/die: $bonus';
  }

  @override
  String get rollOneHitDieButton => '+1 Level';

  @override
  String get rollAllHitDiceButton => 'Reroll All';

  @override
  String get hitDieUnavailable => 'Hit Die not registered for this class.';

  @override
  String hitDieRolledOne(String die, int roll, String bonus, int gained) {
    return 'Rolled 1$die = $roll ($bonus CON) → +$gained HP!';
  }

  @override
  String hitDieRolledAll(String rolls, int total) {
    return 'Hit Dice rolled $rolls → Max HP: $total';
  }

  @override
  String get damageSmLabel => 'Dmg S/M';

  @override
  String get damageLLabel => 'Dmg L';

  @override
  String damageRolledResult(
    String weapon,
    String size,
    String detail,
    String bonus,
    int total,
  ) {
    return '$weapon ($size): $detail ($bonus) = $total dmg';
  }
}
