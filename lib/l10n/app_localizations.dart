import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'AD&D 2e Manager'**
  String get appTitle;

  /// No description provided for @loadingRules.
  ///
  /// In en, this message translates to:
  /// **'Loading rule tables...'**
  String get loadingRules;

  /// No description provided for @errorLoadingRules.
  ///
  /// In en, this message translates to:
  /// **'Error loading JSON tables:\n{error}'**
  String errorLoadingRules(String error);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @toggleLanguageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Switch language (PT/EN)'**
  String get toggleLanguageTooltip;

  /// No description provided for @tabStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tabStatus;

  /// No description provided for @tabSkills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get tabSkills;

  /// No description provided for @tabMagic.
  ///
  /// In en, this message translates to:
  /// **'Magic'**
  String get tabMagic;

  /// No description provided for @tabInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get tabInventory;

  /// No description provided for @diceRollerTitle.
  ///
  /// In en, this message translates to:
  /// **'Dice Roller'**
  String get diceRollerTitle;

  /// No description provided for @diceFormulaLabel.
  ///
  /// In en, this message translates to:
  /// **'Formula (e.g. 2d10+4)'**
  String get diceFormulaLabel;

  /// No description provided for @rollButton.
  ///
  /// In en, this message translates to:
  /// **'Roll'**
  String get rollButton;

  /// No description provided for @raceLabel.
  ///
  /// In en, this message translates to:
  /// **'Race'**
  String get raceLabel;

  /// No description provided for @classLabel.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get classLabel;

  /// No description provided for @levelLabel.
  ///
  /// In en, this message translates to:
  /// **'Lv. {level}'**
  String levelLabel(int level);

  /// No description provided for @levelAndXp.
  ///
  /// In en, this message translates to:
  /// **'Level {level}  •  {xp} XP'**
  String levelAndXp(int level, int xp);

  /// No description provided for @xpButton.
  ///
  /// In en, this message translates to:
  /// **'XP'**
  String get xpButton;

  /// No description provided for @nextLevelAt.
  ///
  /// In en, this message translates to:
  /// **'Next level at {xp} XP'**
  String nextLevelAt(int xp);

  /// No description provided for @addXpTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Experience (XP)'**
  String get addXpTitle;

  /// No description provided for @xpAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'XP amount'**
  String get xpAmountLabel;

  /// No description provided for @xpAmountHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2500'**
  String get xpAmountHint;

  /// No description provided for @xpAddedMessage.
  ///
  /// In en, this message translates to:
  /// **'+{delta} XP added! Total: {total}'**
  String xpAddedMessage(int delta, int total);

  /// No description provided for @levelUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Reached Level {level}!'**
  String levelUpTitle(int level);

  /// No description provided for @levelUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What needs to be reviewed on the sheet:'**
  String get levelUpSubtitle;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @hpShort.
  ///
  /// In en, this message translates to:
  /// **'HP'**
  String get hpShort;

  /// No description provided for @acShort.
  ///
  /// In en, this message translates to:
  /// **'AC'**
  String get acShort;

  /// No description provided for @acBase.
  ///
  /// In en, this message translates to:
  /// **'Base {value}'**
  String acBase(int value);

  /// No description provided for @thac0Short.
  ///
  /// In en, this message translates to:
  /// **'THAC0'**
  String get thac0Short;

  /// No description provided for @attacksPerRoundShort.
  ///
  /// In en, this message translates to:
  /// **'{value} atk/rd'**
  String attacksPerRoundShort(String value);

  /// No description provided for @babShort.
  ///
  /// In en, this message translates to:
  /// **'BAB +{value}'**
  String babShort(int value);

  /// No description provided for @notAvailable.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get notAvailable;

  /// No description provided for @abilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Abilities'**
  String get abilitiesTitle;

  /// No description provided for @attrStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get attrStrength;

  /// No description provided for @attrDexterity.
  ///
  /// In en, this message translates to:
  /// **'Dexterity'**
  String get attrDexterity;

  /// No description provided for @attrConstitution.
  ///
  /// In en, this message translates to:
  /// **'Constitution'**
  String get attrConstitution;

  /// No description provided for @attrIntelligence.
  ///
  /// In en, this message translates to:
  /// **'Intelligence'**
  String get attrIntelligence;

  /// No description provided for @attrWisdom.
  ///
  /// In en, this message translates to:
  /// **'Wisdom'**
  String get attrWisdom;

  /// No description provided for @attrCharisma.
  ///
  /// In en, this message translates to:
  /// **'Charisma'**
  String get attrCharisma;

  /// No description provided for @strSummary.
  ///
  /// In en, this message translates to:
  /// **'Hit {hit} • Dmg {dmg}'**
  String strSummary(String hit, String dmg);

  /// No description provided for @dexSummary.
  ///
  /// In en, this message translates to:
  /// **'React {react} • Def {def}'**
  String dexSummary(String react, String def);

  /// No description provided for @conSummary.
  ///
  /// In en, this message translates to:
  /// **'HP {hp} • Shock {shock}%'**
  String conSummary(String hp, int shock);

  /// No description provided for @intSummary.
  ///
  /// In en, this message translates to:
  /// **'Lang {langs} • Learn {learn}%'**
  String intSummary(int langs, int learn);

  /// No description provided for @wisSummary.
  ///
  /// In en, this message translates to:
  /// **'Magic Def {mdef} • Fail {fail}%'**
  String wisSummary(String mdef, int fail);

  /// No description provided for @chaSummary.
  ///
  /// In en, this message translates to:
  /// **'Allies {allies} • React {react}'**
  String chaSummary(int allies, String react);

  /// No description provided for @savingThrowsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saving Throws'**
  String get savingThrowsTitle;

  /// No description provided for @savingThrowsMissing.
  ///
  /// In en, this message translates to:
  /// **'Saving throws not registered for this class/level.'**
  String get savingThrowsMissing;

  /// No description provided for @weaponsTitle.
  ///
  /// In en, this message translates to:
  /// **'Weapons & Attack Matrix'**
  String get weaponsTitle;

  /// No description provided for @weaponsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a weapon to see required rolls against AC 10 to -10.'**
  String get weaponsSubtitle;

  /// No description provided for @noWeapons.
  ///
  /// In en, this message translates to:
  /// **'No weapons registered.'**
  String get noWeapons;

  /// No description provided for @thac0Missing.
  ///
  /// In en, this message translates to:
  /// **'Base THAC0 for this class is not yet registered in classes.json.'**
  String get thac0Missing;

  /// No description provided for @thac0MissingShort.
  ///
  /// In en, this message translates to:
  /// **'Base THAC0 not registered for this class'**
  String get thac0MissingShort;

  /// No description provided for @effectiveThac0.
  ///
  /// In en, this message translates to:
  /// **'Effective THAC0: {value} (STR {str})'**
  String effectiveThac0(int value, String str);

  /// No description provided for @weaponMatrixHeader.
  ///
  /// In en, this message translates to:
  /// **'{weapon} — Effective THAC0: {value}'**
  String weaponMatrixHeader(String weapon, int value);

  /// No description provided for @weaponMatrixSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Minimum d20 roll needed to hit each Armor Class (AC 10 to -10).'**
  String get weaponMatrixSubtitle;

  /// No description provided for @armorClassRow.
  ///
  /// In en, this message translates to:
  /// **'AC {ac}'**
  String armorClassRow(int ac);

  /// No description provided for @critOnly.
  ///
  /// In en, this message translates to:
  /// **'20 (nat 20 only)'**
  String get critOnly;

  /// No description provided for @rangerSkillsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ranger Skills'**
  String get rangerSkillsTitle;

  /// No description provided for @hideInShadows.
  ///
  /// In en, this message translates to:
  /// **'Hide in Shadows'**
  String get hideInShadows;

  /// No description provided for @moveSilently.
  ///
  /// In en, this message translates to:
  /// **'Move Silently'**
  String get moveSilently;

  /// No description provided for @proficienciesTitle.
  ///
  /// In en, this message translates to:
  /// **'Proficiencies'**
  String get proficienciesTitle;

  /// No description provided for @proficienciesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a proficiency to read its description and roll a check (d20 ≤ target).'**
  String get proficienciesSubtitle;

  /// No description provided for @noProficiencies.
  ///
  /// In en, this message translates to:
  /// **'No proficiencies registered.'**
  String get noProficiencies;

  /// No description provided for @targetCheck.
  ///
  /// In en, this message translates to:
  /// **'{ability} • Target ≤ {target}'**
  String targetCheck(String ability, int target);

  /// No description provided for @abilityLabelValue.
  ///
  /// In en, this message translates to:
  /// **'Ability: {ability} ({score})'**
  String abilityLabelValue(String ability, int score);

  /// No description provided for @modifierSuffix.
  ///
  /// In en, this message translates to:
  /// **'  •  Modifier: {mod}'**
  String modifierSuffix(String mod);

  /// No description provided for @noDescription.
  ///
  /// In en, this message translates to:
  /// **'No description registered.'**
  String get noDescription;

  /// No description provided for @rollCheckButton.
  ///
  /// In en, this message translates to:
  /// **'Roll Check'**
  String get rollCheckButton;

  /// No description provided for @checkResultSuccess.
  ///
  /// In en, this message translates to:
  /// **'{name}: d20 = {roll} (target ≤ {target}) — SUCCESS!'**
  String checkResultSuccess(String name, int roll, int target);

  /// No description provided for @checkResultFailure.
  ///
  /// In en, this message translates to:
  /// **'{name}: d20 = {roll} (target ≤ {target}) — FAILURE.'**
  String checkResultFailure(String name, int roll, int target);

  /// No description provided for @spellSlotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Spell Slots'**
  String get spellSlotsTitle;

  /// No description provided for @restButton.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get restButton;

  /// No description provided for @addSpellTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add spell'**
  String get addSpellTooltip;

  /// No description provided for @noSpellSlots.
  ///
  /// In en, this message translates to:
  /// **'This class/level has no registered spell slots.'**
  String get noSpellSlots;

  /// No description provided for @casterLevel.
  ///
  /// In en, this message translates to:
  /// **'Caster Level: {level}'**
  String casterLevel(int level);

  /// No description provided for @spellbookTitle.
  ///
  /// In en, this message translates to:
  /// **'Spellbook / Prayers'**
  String get spellbookTitle;

  /// No description provided for @noSpells.
  ///
  /// In en, this message translates to:
  /// **'No spells recorded in the spellbook.'**
  String get noSpells;

  /// No description provided for @addSpellTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Spell'**
  String get addSpellTitle;

  /// No description provided for @spellNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Spell name'**
  String get spellNameLabel;

  /// No description provided for @circleLabel.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get circleLabel;

  /// No description provided for @circleOption.
  ///
  /// In en, this message translates to:
  /// **'Circle {circle}'**
  String circleOption(int circle);

  /// No description provided for @descriptionOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptionalLabel;

  /// No description provided for @memorizeSpell.
  ///
  /// In en, this message translates to:
  /// **'Memorize spell'**
  String get memorizeSpell;

  /// No description provided for @forgetSpell.
  ///
  /// In en, this message translates to:
  /// **'Unmemorize'**
  String get forgetSpell;

  /// No description provided for @markCast.
  ///
  /// In en, this message translates to:
  /// **'Mark as cast'**
  String get markCast;

  /// No description provided for @restoreSpell.
  ///
  /// In en, this message translates to:
  /// **'Restore spell'**
  String get restoreSpell;

  /// No description provided for @encumbranceLight.
  ///
  /// In en, this message translates to:
  /// **'Light Load'**
  String get encumbranceLight;

  /// No description provided for @encumbranceHeavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy Load'**
  String get encumbranceHeavy;

  /// No description provided for @encumbranceOverloaded.
  ///
  /// In en, this message translates to:
  /// **'Overloaded!'**
  String get encumbranceOverloaded;

  /// No description provided for @carriedWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Load: {weight} kg'**
  String carriedWeightLabel(String weight);

  /// No description provided for @weightLimitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Allowance: {allowance} kg  •  Max Press: {maxPress} kg'**
  String weightLimitsLabel(String allowance, String maxPress);

  /// No description provided for @baseArmorAcLabel.
  ///
  /// In en, this message translates to:
  /// **'Base Armor AC: {value}'**
  String baseArmorAcLabel(int value);

  /// No description provided for @effectiveAcLabel.
  ///
  /// In en, this message translates to:
  /// **'Effective AC (with Dexterity): {value}'**
  String effectiveAcLabel(int value);

  /// No description provided for @equipmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get equipmentTitle;

  /// No description provided for @addItemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItemTooltip;

  /// No description provided for @addItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItemTitle;

  /// No description provided for @itemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemNameLabel;

  /// No description provided for @qtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty.'**
  String get qtyLabel;

  /// No description provided for @unitWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit weight (kg)'**
  String get unitWeightLabel;

  /// No description provided for @noItems.
  ///
  /// In en, this message translates to:
  /// **'No items in inventory.'**
  String get noItems;

  /// No description provided for @equipItem.
  ///
  /// In en, this message translates to:
  /// **'Equip'**
  String get equipItem;

  /// No description provided for @unequipItem.
  ///
  /// In en, this message translates to:
  /// **'Unequip'**
  String get unequipItem;

  /// No description provided for @totalWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Total weight: {weight} kg'**
  String totalWeightLabel(String weight);

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeItem;

  /// No description provided for @exportPdfTooltip.
  ///
  /// In en, this message translates to:
  /// **'Export A4 PDF'**
  String get exportPdfTooltip;

  /// No description provided for @pdfPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Character Sheet (A4 PDF)'**
  String get pdfPreviewTitle;

  /// No description provided for @editNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Character Name'**
  String get editNameTitle;

  /// No description provided for @characterNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Character name'**
  String get characterNameLabel;

  /// No description provided for @rollAbilitiesButton.
  ///
  /// In en, this message translates to:
  /// **'Roll'**
  String get rollAbilitiesButton;

  /// No description provided for @rollAbilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Roll Ability Scores'**
  String get rollAbilitiesTitle;

  /// No description provided for @rollMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Generation method'**
  String get rollMethodLabel;

  /// No description provided for @method1Label.
  ///
  /// In en, this message translates to:
  /// **'Method I — 3d6 in order'**
  String get method1Label;

  /// No description provided for @method2Label.
  ///
  /// In en, this message translates to:
  /// **'Method II — 3d6 twice (best) in order'**
  String get method2Label;

  /// No description provided for @method3Label.
  ///
  /// In en, this message translates to:
  /// **'Method III — 3d6 (assign freely)'**
  String get method3Label;

  /// No description provided for @method4Label.
  ///
  /// In en, this message translates to:
  /// **'Method IV — 3d6 ×12 (best 6, assign)'**
  String get method4Label;

  /// No description provided for @method5Label.
  ///
  /// In en, this message translates to:
  /// **'Method V — 4d6 drop lowest (assign)'**
  String get method5Label;

  /// No description provided for @discardedRollsLabel.
  ///
  /// In en, this message translates to:
  /// **'Discarded: {values}'**
  String discardedRollsLabel(String values);

  /// No description provided for @applyRacialModifiers.
  ///
  /// In en, this message translates to:
  /// **'Apply racial modifiers'**
  String get applyRacialModifiers;

  /// No description provided for @assignRollHint.
  ///
  /// In en, this message translates to:
  /// **'Select rolled value'**
  String get assignRollHint;

  /// No description provided for @rollExceptionalStr.
  ///
  /// In en, this message translates to:
  /// **'Roll 18/xx (d100)'**
  String get rollExceptionalStr;

  /// No description provided for @exceptionalStrLabel.
  ///
  /// In en, this message translates to:
  /// **'Exceptional STR (18/xx)'**
  String get exceptionalStrLabel;

  /// No description provided for @halflingNoExceptionalStr.
  ///
  /// In en, this message translates to:
  /// **'Halflings cannot roll exceptional Strength.'**
  String get halflingNoExceptionalStr;

  /// No description provided for @editScoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get editScoreLabel;

  /// No description provided for @abilityHitProb.
  ///
  /// In en, this message translates to:
  /// **'Hit Probability'**
  String get abilityHitProb;

  /// No description provided for @abilityDamageAdj.
  ///
  /// In en, this message translates to:
  /// **'Damage Adjustment'**
  String get abilityDamageAdj;

  /// No description provided for @abilityWeightAllowance.
  ///
  /// In en, this message translates to:
  /// **'Weight Allowance'**
  String get abilityWeightAllowance;

  /// No description provided for @abilityMaxPress.
  ///
  /// In en, this message translates to:
  /// **'Max Press'**
  String get abilityMaxPress;

  /// No description provided for @abilityOpenDoors.
  ///
  /// In en, this message translates to:
  /// **'Open Doors'**
  String get abilityOpenDoors;

  /// No description provided for @abilityBendBars.
  ///
  /// In en, this message translates to:
  /// **'Bend Bars / Lift Gates'**
  String get abilityBendBars;

  /// No description provided for @abilityReactionAdj.
  ///
  /// In en, this message translates to:
  /// **'Reaction Adjustment'**
  String get abilityReactionAdj;

  /// No description provided for @abilityMissileAdj.
  ///
  /// In en, this message translates to:
  /// **'Missile Attack Adj.'**
  String get abilityMissileAdj;

  /// No description provided for @abilityDefensiveAdj.
  ///
  /// In en, this message translates to:
  /// **'Defensive Adjustment'**
  String get abilityDefensiveAdj;

  /// No description provided for @abilityHpAdj.
  ///
  /// In en, this message translates to:
  /// **'HP Adjustment'**
  String get abilityHpAdj;

  /// No description provided for @abilityHpAdjWarrior.
  ///
  /// In en, this message translates to:
  /// **'HP Adj. (Warrior)'**
  String get abilityHpAdjWarrior;

  /// No description provided for @abilitySystemShock.
  ///
  /// In en, this message translates to:
  /// **'System Shock'**
  String get abilitySystemShock;

  /// No description provided for @abilityResurrection.
  ///
  /// In en, this message translates to:
  /// **'Resurrection Survival'**
  String get abilityResurrection;

  /// No description provided for @abilityPoisonSave.
  ///
  /// In en, this message translates to:
  /// **'Poison Save Adj.'**
  String get abilityPoisonSave;

  /// No description provided for @abilityRegeneration.
  ///
  /// In en, this message translates to:
  /// **'Regeneration'**
  String get abilityRegeneration;

  /// No description provided for @abilityMinHpRoll.
  ///
  /// In en, this message translates to:
  /// **'Min. Hit Die Roll'**
  String get abilityMinHpRoll;

  /// No description provided for @abilityLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get abilityLanguages;

  /// No description provided for @abilityMaxSpellLevel.
  ///
  /// In en, this message translates to:
  /// **'Max Spell Level'**
  String get abilityMaxSpellLevel;

  /// No description provided for @abilityLearnSpell.
  ///
  /// In en, this message translates to:
  /// **'Chance to Learn Spell'**
  String get abilityLearnSpell;

  /// No description provided for @abilityMaxSpellsPerLevel.
  ///
  /// In en, this message translates to:
  /// **'Max Spells / Level'**
  String get abilityMaxSpellsPerLevel;

  /// No description provided for @abilityIllusionImmunity.
  ///
  /// In en, this message translates to:
  /// **'Illusion Immunity'**
  String get abilityIllusionImmunity;

  /// No description provided for @abilityMagicDefense.
  ///
  /// In en, this message translates to:
  /// **'Magic Defense Adj.'**
  String get abilityMagicDefense;

  /// No description provided for @abilityBonusSpells.
  ///
  /// In en, this message translates to:
  /// **'Bonus Spells (Circles)'**
  String get abilityBonusSpells;

  /// No description provided for @abilitySpellFailure.
  ///
  /// In en, this message translates to:
  /// **'Spell Failure Chance'**
  String get abilitySpellFailure;

  /// No description provided for @abilitySpellImmunity.
  ///
  /// In en, this message translates to:
  /// **'Spell Immunity'**
  String get abilitySpellImmunity;

  /// No description provided for @abilityMaxHenchmen.
  ///
  /// In en, this message translates to:
  /// **'Max Henchmen'**
  String get abilityMaxHenchmen;

  /// No description provided for @abilityLoyaltyBase.
  ///
  /// In en, this message translates to:
  /// **'Loyalty Base'**
  String get abilityLoyaltyBase;

  /// No description provided for @abilityAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get abilityAll;

  /// No description provided for @abilityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get abilityNone;

  /// No description provided for @raceLimitWarning.
  ///
  /// In en, this message translates to:
  /// **'Outside racial limits ({min}–{max})'**
  String raceLimitWarning(int min, int max);

  /// No description provided for @classRequirementNotMet.
  ///
  /// In en, this message translates to:
  /// **'Does not meet {cls} minimums'**
  String classRequirementNotMet(String cls);

  /// No description provided for @classRequirementMet.
  ///
  /// In en, this message translates to:
  /// **'Meets {cls} minimums'**
  String classRequirementMet(String cls);

  /// No description provided for @circlePrefix.
  ///
  /// In en, this message translates to:
  /// **'Circle {circle}'**
  String circlePrefix(int circle);

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @addWeaponTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Weapon'**
  String get addWeaponTitle;

  /// No description provided for @weaponNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Weapon name'**
  String get weaponNameLabel;

  /// No description provided for @addProficiencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Proficiency'**
  String get addProficiencyTitle;

  /// No description provided for @editProficiencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Proficiency'**
  String get editProficiencyTitle;

  /// No description provided for @proficiencyNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Proficiency name'**
  String get proficiencyNameLabel;

  /// No description provided for @abilityFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Ability'**
  String get abilityFieldLabel;

  /// No description provided for @modifierFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Modifier'**
  String get modifierFieldLabel;

  /// No description provided for @slotsFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Slots'**
  String get slotsFieldLabel;

  /// No description provided for @turnUndeadTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn Undead (Power of Faith)'**
  String get turnUndeadTitle;

  /// No description provided for @turnUndeadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Effective turning level: {level}  •  Roll 1d20 (T = Turn, D = Destroy)'**
  String turnUndeadSubtitle(int level);

  /// No description provided for @turnUndeadAutoTurn.
  ///
  /// In en, this message translates to:
  /// **'T (auto)'**
  String get turnUndeadAutoTurn;

  /// No description provided for @turnUndeadAutoDestroy.
  ///
  /// In en, this message translates to:
  /// **'D (destroy)'**
  String get turnUndeadAutoDestroy;

  /// No description provided for @turnUndeadAutoDestroyStar.
  ///
  /// In en, this message translates to:
  /// **'D* (enhanced)'**
  String get turnUndeadAutoDestroyStar;

  /// No description provided for @turnUndeadResultSuccess.
  ///
  /// In en, this message translates to:
  /// **'Turn {undead}: d20 = {roll} (needed {target}+) — SUCCESS!'**
  String turnUndeadResultSuccess(String undead, int roll, int target);

  /// No description provided for @turnUndeadResultFailure.
  ///
  /// In en, this message translates to:
  /// **'Turn {undead}: d20 = {roll} (needed {target}+) — FAILURE.'**
  String turnUndeadResultFailure(String undead, int roll, int target);

  /// No description provided for @thiefSkillsTitle.
  ///
  /// In en, this message translates to:
  /// **'Thief Skills'**
  String get thiefSkillsTitle;

  /// No description provided for @thiefSkillsPoints.
  ///
  /// In en, this message translates to:
  /// **'Points spent: {spent} / {budget}'**
  String thiefSkillsPoints(int spent, int budget);

  /// No description provided for @thiefSkillBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Base {base}% + {points} pts'**
  String thiefSkillBreakdown(int base, int points);

  /// No description provided for @thiefSkillCheckSuccess.
  ///
  /// In en, this message translates to:
  /// **'{skill}: d100 = {roll} (≤ {target}%) — SUCCESS!'**
  String thiefSkillCheckSuccess(String skill, int roll, int target);

  /// No description provided for @thiefSkillCheckFailure.
  ///
  /// In en, this message translates to:
  /// **'{skill}: d100 = {roll} (≤ {target}%) — FAILURE.'**
  String thiefSkillCheckFailure(String skill, int roll, int target);

  /// No description provided for @physicalCharacteristicsTitle.
  ///
  /// In en, this message translates to:
  /// **'Physical Characteristics'**
  String get physicalCharacteristicsTitle;

  /// No description provided for @rollPhysicalButton.
  ///
  /// In en, this message translates to:
  /// **'Roll Age/Height/Weight'**
  String get rollPhysicalButton;

  /// No description provided for @physicalRolledMessage.
  ///
  /// In en, this message translates to:
  /// **'Rolled: Age {age} (max ~{maxAge}), {height} cm, {weight} kg'**
  String physicalRolledMessage(int age, int maxAge, int height, String weight);

  /// No description provided for @genderLabel.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get genderLabel;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @ageLabel.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageLabel;

  /// No description provided for @heightLabel.
  ///
  /// In en, this message translates to:
  /// **'Height (cm)'**
  String get heightLabel;

  /// No description provided for @weightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get weightLabel;

  /// No description provided for @eyeColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Eye color'**
  String get eyeColorLabel;

  /// No description provided for @hairColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Hair color'**
  String get hairColorLabel;

  /// No description provided for @generalAppearanceLabel.
  ///
  /// In en, this message translates to:
  /// **'General appearance'**
  String get generalAppearanceLabel;

  /// No description provided for @backstoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Backstory'**
  String get backstoryTitle;

  /// No description provided for @backstoryHint.
  ///
  /// In en, this message translates to:
  /// **'Write your character\'s history, origins, and motivations...'**
  String get backstoryHint;

  /// No description provided for @eventLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Event Log'**
  String get eventLogTitle;

  /// No description provided for @eventLogHint.
  ///
  /// In en, this message translates to:
  /// **'Record important sessions, quests, items found, and milestones...'**
  String get eventLogHint;

  /// No description provided for @specialistSchoolLabel.
  ///
  /// In en, this message translates to:
  /// **'Specialist School'**
  String get specialistSchoolLabel;

  /// No description provided for @oppositionSchoolsLabel.
  ///
  /// In en, this message translates to:
  /// **'Opposition schools: {schools}'**
  String oppositionSchoolsLabel(String schools);

  /// No description provided for @startingGoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold (gp)'**
  String get startingGoldTitle;

  /// No description provided for @rollGoldButton.
  ///
  /// In en, this message translates to:
  /// **'Roll Starting'**
  String get rollGoldButton;

  /// No description provided for @goldRolledMessage.
  ///
  /// In en, this message translates to:
  /// **'Rolled starting gold: {gold} gp'**
  String goldRolledMessage(int gold);

  /// No description provided for @editGoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Gold (gp)'**
  String get editGoldTitle;

  /// No description provided for @armorTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Armor (Thief Skills)'**
  String get armorTypeLabel;

  /// No description provided for @proficiencySlotsSummary.
  ///
  /// In en, this message translates to:
  /// **'Weapon slots: {wUsed}/{wMax} (pen. {pen})  •  Non-weapon: {nwUsed}/{nwMax}'**
  String proficiencySlotsSummary(
    int wUsed,
    int wMax,
    int pen,
    int nwUsed,
    int nwMax,
  );

  /// No description provided for @catalogTab.
  ///
  /// In en, this message translates to:
  /// **'Catalog'**
  String get catalogTab;

  /// No description provided for @manualTab.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manualTab;

  /// No description provided for @armorsTab.
  ///
  /// In en, this message translates to:
  /// **'Armor'**
  String get armorsTab;

  /// No description provided for @gearTab.
  ///
  /// In en, this message translates to:
  /// **'Gear'**
  String get gearTab;

  /// No description provided for @animalsTab.
  ///
  /// In en, this message translates to:
  /// **'Animals'**
  String get animalsTab;

  /// No description provided for @clothingTab.
  ///
  /// In en, this message translates to:
  /// **'Clothing'**
  String get clothingTab;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get searchHint;

  /// No description provided for @applyArmorAcButton.
  ///
  /// In en, this message translates to:
  /// **'Set base AC {ac}'**
  String applyArmorAcButton(int ac);

  /// No description provided for @movementRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Movement Rate'**
  String get movementRateTitle;

  /// No description provided for @movementCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current: {base} (Outdoor {outdoor} m • Indoor/Combat {indoor} m)'**
  String movementCurrent(int base, int outdoor, int indoor);

  /// No description provided for @movementVariationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Load variations:'**
  String get movementVariationsLabel;

  /// No description provided for @movementTierNone.
  ///
  /// In en, this message translates to:
  /// **'Unencumbered (≤ {kg} kg)'**
  String movementTierNone(String kg);

  /// No description provided for @movementTierModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate (≤ {kg} kg)'**
  String movementTierModerate(String kg);

  /// No description provided for @movementTierHeavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy (≤ {kg} kg)'**
  String movementTierHeavy(String kg);

  /// No description provided for @movementTierOverloaded.
  ///
  /// In en, this message translates to:
  /// **'Overloaded (> {kg} kg)'**
  String movementTierOverloaded(String kg);

  /// No description provided for @weaponBonusesLabel.
  ///
  /// In en, this message translates to:
  /// **'THAC0 {thac0} • Hit {hit} • Dmg {dmg}'**
  String weaponBonusesLabel(int thac0, String hit, String dmg);

  /// No description provided for @weaponBonusesNoThac0.
  ///
  /// In en, this message translates to:
  /// **'Hit {hit} • Dmg {dmg} (base THAC0 missing)'**
  String weaponBonusesNoThac0(String hit, String dmg);

  /// No description provided for @specialistChipLabel.
  ///
  /// In en, this message translates to:
  /// **'Specialist (2 pts: +1 Hit / +2 Dmg)'**
  String get specialistChipLabel;

  /// No description provided for @rollD20Button.
  ///
  /// In en, this message translates to:
  /// **'Roll d20'**
  String get rollD20Button;

  /// No description provided for @attackHitAcResult.
  ///
  /// In en, this message translates to:
  /// **'{weapon}: d20 = {roll} → Hit AC {ac} (Dmg {dmg})'**
  String attackHitAcResult(String weapon, int roll, int ac, String dmg);

  /// No description provided for @attackCritResult.
  ///
  /// In en, this message translates to:
  /// **'{weapon}: d20 = 20 (CRITICAL!) → Hits AC {ac} or better (Dmg {dmg})'**
  String attackCritResult(String weapon, int ac, String dmg);

  /// No description provided for @attackFumbleResult.
  ///
  /// In en, this message translates to:
  /// **'{weapon}: d20 = 1 → Automatic MISS!'**
  String attackFumbleResult(String weapon);

  /// No description provided for @rosterTitle.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get rosterTitle;

  /// No description provided for @newCharacterButton.
  ///
  /// In en, this message translates to:
  /// **'New Character'**
  String get newCharacterButton;

  /// No description provided for @createCharacterTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Character'**
  String get createCharacterTitle;

  /// No description provided for @alignmentLabel.
  ///
  /// In en, this message translates to:
  /// **'Alignment (optional)'**
  String get alignmentLabel;

  /// No description provided for @noCharactersSaved.
  ///
  /// In en, this message translates to:
  /// **'No characters saved yet. Tap + to create one.'**
  String get noCharactersSaved;

  /// No description provided for @saveCharacterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save character'**
  String get saveCharacterTooltip;

  /// No description provided for @characterSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} saved!'**
  String characterSavedMessage(String name);

  /// No description provided for @exportJsonAction.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get exportJsonAction;

  /// No description provided for @exportPdfAction.
  ///
  /// In en, this message translates to:
  /// **'Export PDF (A4)'**
  String get exportPdfAction;

  /// No description provided for @importJsonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import character JSON'**
  String get importJsonTooltip;

  /// No description provided for @importJsonTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Character (JSON)'**
  String get importJsonTitle;

  /// No description provided for @importJsonHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the exported character JSON here...'**
  String get importJsonHint;

  /// No description provided for @importButton.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importButton;

  /// No description provided for @importSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Imported {name}!'**
  String importSuccessMessage(String name);

  /// No description provided for @importErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to import JSON: {error}'**
  String importErrorMessage(String error);

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'JSON copied to clipboard!'**
  String get copiedToClipboard;

  /// No description provided for @copyButton.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyButton;

  /// No description provided for @duplicateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateAction;

  /// No description provided for @deleteCharacterTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete character?'**
  String get deleteCharacterTitle;

  /// No description provided for @deleteCharacterBody.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from saved characters?'**
  String deleteCharacterBody(String name);

  /// No description provided for @createButton.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createButton;

  /// No description provided for @spellLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Spell limit reached for Circle {circle} (max {max}).'**
  String spellLimitReached(int circle, int max);

  /// No description provided for @proficiencySlotsSummaryWithLang.
  ///
  /// In en, this message translates to:
  /// **'Weapon slots: {wUsed}/{wMax} (pen. {pen})  •  General: {nwUsed}/{nwMax} ({base} base + {lang} INT)'**
  String proficiencySlotsSummaryWithLang(
    int wUsed,
    int wMax,
    int pen,
    int nwUsed,
    int nwMax,
    int base,
    int lang,
  );

  /// No description provided for @rollHitDiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Roll Hit Dice'**
  String get rollHitDiceTitle;

  /// No description provided for @rollHitDiceBody.
  ///
  /// In en, this message translates to:
  /// **'Hit Die: {die} (current HD: {notation})  •  CON bonus/die: {bonus}'**
  String rollHitDiceBody(String die, String notation, String bonus);

  /// No description provided for @rollOneHitDieButton.
  ///
  /// In en, this message translates to:
  /// **'+1 Level'**
  String get rollOneHitDieButton;

  /// No description provided for @rollAllHitDiceButton.
  ///
  /// In en, this message translates to:
  /// **'Reroll All'**
  String get rollAllHitDiceButton;

  /// No description provided for @hitDieUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Hit Die not registered for this class.'**
  String get hitDieUnavailable;

  /// No description provided for @hitDieRolledOne.
  ///
  /// In en, this message translates to:
  /// **'Rolled 1{die} = {roll} ({bonus} CON) → +{gained} HP!'**
  String hitDieRolledOne(String die, int roll, String bonus, int gained);

  /// No description provided for @hitDieRolledAll.
  ///
  /// In en, this message translates to:
  /// **'Hit Dice rolled {rolls} → Max HP: {total}'**
  String hitDieRolledAll(String rolls, int total);

  /// No description provided for @damageSmLabel.
  ///
  /// In en, this message translates to:
  /// **'Dmg S/M'**
  String get damageSmLabel;

  /// No description provided for @damageLLabel.
  ///
  /// In en, this message translates to:
  /// **'Dmg L'**
  String get damageLLabel;

  /// No description provided for @damageRolledResult.
  ///
  /// In en, this message translates to:
  /// **'{weapon} ({size}): {detail} ({bonus}) = {total} dmg'**
  String damageRolledResult(
    String weapon,
    String size,
    String detail,
    String bonus,
    int total,
  );
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
