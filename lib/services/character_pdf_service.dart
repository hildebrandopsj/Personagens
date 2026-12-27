import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/character/character.dart';
import '../models/rules/rules.dart';
import 'character_calculator.dart';
import 'combat_calculator.dart';
import 'multiclass_xp_service.dart';
import 'racial_abilities_pdf_section.dart';

/// Builds a printable, ink-friendly A4 PDF AD&D 2e character sheet.
///
/// Layout:
/// - Page 1: Identity, Characteristics, Combat (HP/Dmg/AC/Surprised AC/THAC0),
///   Abilities, Saves, Weapons (fixed slots with uniform attack matrix &
///   per-weapon Atk/Rd), Movement Rate & Encumbrance tiers alongside ruled
///   Event Log, and Experience box at the bottom.
/// - Page 2: Turn Undead (uniform columns), Thief Skills (uniform columns),
///   Ranger Skills, Proficiencies (fixed rows), Equipment & Load (fixed rows),
///   and Specific Abilities (racial abilities on filled sheet, ruled lines on blank).
/// - Page 3 (conditional, or always included in blank sheet): Spell Tome
///   filling the entire A4 sheet with a single-line 9-circle slots row for
///   manual tracking.
abstract final class CharacterPdfService {
  static const PdfColor _ink = PdfColors.black;
  static const PdfColor _borderColor = PdfColor.fromInt(0xFF4A4A4A);
  static const PdfColor _mutedText = PdfColor.fromInt(0xFF555555);

  static const int _fixedWeaponSlots = 4;
  static const int _fixedProficiencyRows = 8;
  static const int _fixedInventoryRows = 15;
  static const int _fixedSpellRows = 30;
  static const double _tableRowHeight = 14.5;
  static const double _fontSize = 7.2;

  static final Map<int, pw.TableColumnWidth> _uniformMatrixColumnWidths = {
    for (var i = 0; i < 21; i++) i: const pw.FlexColumnWidth(1.0),
  };

  static Map<int, pw.TableColumnWidth> _uniformColumnWidths(int count) => {
        for (var i = 0; i < count; i++) i: const pw.FlexColumnWidth(1.0),
      };

  static bool _isRangedOrThrownWeapon(String weaponName, {String? category}) {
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

  static bool _hasSpellTome(
    Character character,
    DerivedCharacterStats stats,
  ) {
    if (character.spells.isNotEmpty) return true;
    final prog = stats.spellProgression;
    return prog != null && prog.spellsPerLevel.any((slots) => slots > 0);
  }

  /// Generates a completely blank 3-page A4 PDF AD&D 2e character sheet
  /// ready for manual tabletop printing and filling.
  static Future<Uint8List> generateBlankA4Sheet({
    required RulesBundle rules,
    String languageCode = 'pt',
  }) async {
    final isEn = languageCode.toLowerCase().startsWith('en');
    final doc = pw.Document(
      title: _pdfSafe(
        isEn ? 'AD&D 2e Blank Character Sheet' : 'Ficha AD&D 2e em Branco',
      ),
      author: 'AD&D 2e Manager',
    );

    pw.Widget footerBuilder(pw.Context context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 5),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _borderColor, width: 0.4),
            ),
          ),
          child: pw.Text(
            'AD&D 2e',
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        );

    final blankSaveRows = rules.savingThrows.categories.entries
        .map(
          (entry) => [
            _pdfSafe(entry.value.localizedName(languageCode)),
            ' ',
          ],
        )
        .toList();

    final blankAbilityRows = <List<String>>[
      [isEn ? 'Strength' : 'Força', ' ', ' '],
      [isEn ? 'Dexterity' : 'Destreza', ' ', ' '],
      [isEn ? 'Constitution' : 'Constituição', ' ', ' '],
      [isEn ? 'Intelligence' : 'Inteligência', ' ', ' '],
      [isEn ? 'Wisdom' : 'Sabedoria', ' ', ' '],
      [isEn ? 'Charisma' : 'Carisma', ' ', ' '],
    ];

    final acHeaders = List.generate(21, (i) => '${10 - i}');
    final turnEntries = rules.turnUndead.entriesFor('Cleric', 1);
    final thiefSkills = rules.thiefSkills.skillsForClass('Thief');

    // -------------------------------------------------------------------------
    // Página 1 (em branco)
    // -------------------------------------------------------------------------
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(22),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildBlankHeader(isEn),
            pw.SizedBox(height: 8),
            _buildBlankCharacteristicsSection(isEn),
            pw.SizedBox(height: 8),
            _buildBlankCombatStrip(isEn),
            pw.SizedBox(height: 8),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _sectionTitle(isEn ? 'Abilities' : 'Atributos'),
                      pw.TableHelper.fromTextArray(
                        headerDecoration: const pw.BoxDecoration(),
                        border: pw.TableBorder.all(
                          color: _borderColor,
                          width: 0.5,
                        ),
                        headerStyle: pw.TextStyle(
                          fontSize: _fontSize,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink,
                        ),
                        cellStyle: const pw.TextStyle(
                          fontSize: _fontSize,
                          color: _ink,
                        ),
                        cellPadding: const pw.EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 3.5,
                        ),
                        columnWidths: {
                          0: const pw.FlexColumnWidth(2.2),
                          1: const pw.FlexColumnWidth(1.1),
                          2: const pw.FlexColumnWidth(4.5),
                        },
                        headers: [
                          isEn ? 'Ability' : 'Atributo',
                          isEn ? 'Score' : 'Valor',
                          isEn ? 'Modifiers' : 'Modificadores',
                        ],
                        data: blankAbilityRows,
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  flex: 2,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _sectionTitle(isEn ? 'Saving Throws' : 'Salvaguardas'),
                      pw.TableHelper.fromTextArray(
                        headerDecoration: const pw.BoxDecoration(),
                        border: pw.TableBorder.all(
                          color: _borderColor,
                          width: 0.5,
                        ),
                        headerStyle: pw.TextStyle(
                          fontSize: _fontSize,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink,
                        ),
                        cellStyle: const pw.TextStyle(
                          fontSize: _fontSize,
                          color: _ink,
                        ),
                        cellAlignments: {
                          0: pw.Alignment.centerLeft,
                          1: pw.Alignment.center,
                        },
                        cellPadding: const pw.EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 3.5,
                        ),
                        columnWidths: {
                          0: const pw.FlexColumnWidth(3.5),
                          1: const pw.FlexColumnWidth(1.0),
                        },
                        headers: [
                          isEn ? 'Category' : 'Categoria',
                          isEn ? 'Target' : 'Alvo',
                        ],
                        data: blankSaveRows,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            _sectionTitle(
              isEn
                  ? 'Weapons & Attack Matrix (AC 10 to -10)'
                  : 'Armas & Matriz de Ataque (CA 10 a -10)',
            ),
            ...List.generate(
              _fixedWeaponSlots,
              (_) => pw.Container(
                margin: const pw.EdgeInsets.only(top: 5),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    pw.Text(
                      _pdfSafe(
                        '${isEn ? 'Weapon' : 'Arma'}: ___________________  |  '
                        '${isEn ? 'THAC0' : 'TAC0'}: ____  |  '
                        '${isEn ? 'Hit' : 'Atq'}: ____  |  '
                        '${isEn ? 'Dmg' : 'Dano'}: ____  |  '
                        '${isEn ? 'Atk/Rd' : 'Atq/Rod'}: ____  |  '
                        '${isEn ? 'Ammo' : 'Mun.'}: ____',
                      ),
                      style: const pw.TextStyle(
                        fontSize: _fontSize,
                        color: _mutedText,
                      ),
                    ),
                    pw.SizedBox(height: 1.5),
                    _buildUniformAttackMatrixTable(
                      headers: acHeaders,
                      values: List.filled(21, '0'),
                      textColor: _mutedText,
                      blankValues: true,
                    ),
                  ],
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Expanded(
                    child: _buildBlankMovementEncumbranceSection(isEn),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: _buildRuledTextBlockSection(
                      isEn ? 'Event Log' : 'Registro de Eventos',
                      '',
                      lineCount: 15,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 8),
            _buildBlankExperienceBox(isEn),
            pw.SizedBox(height: 4),
            footerBuilder(context),
          ],
        ),
      ),
    );

    // -------------------------------------------------------------------------
    // Página 2 (em branco)
    // -------------------------------------------------------------------------
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(22),
        footer: footerBuilder,
        build: (_) => [
          _buildBlankPageSubHeader(
            title: isEn
                ? 'SKILLS, TALENTS & EQUIPMENT'
                : 'PERÍCIAS, TALENTOS & EQUIPAMENTO',
            isEn: isEn,
          ),
          pw.SizedBox(height: 8),
          _sectionTitle(
            isEn
                ? 'Turn Undead (Power of Faith)'
                : 'Poder da Fé (Afastar Mortos-Vivos)',
          ),
          if (turnEntries.isEmpty)
            _emptyBox(
              isEn ? 'Turn Undead table unavailable.' : 'Tabela indisponível.',
            )
          else
            _buildUniformGridTable(
              headers: turnEntries
                  .map((e) => e.row.localizedName(languageCode))
                  .toList(),
              values: List.filled(turnEntries.length, '0'),
              blankValues: true,
            ),
          pw.SizedBox(height: 8),
          _sectionTitle(isEn ? 'Thief Skills' : 'Talentos Ladinos'),
          if (thiefSkills.isEmpty)
            _emptyBox(
              isEn ? 'Thief Skills table unavailable.' : 'Tabela indisponível.',
            )
          else
            _buildUniformGridTable(
              headers: thiefSkills
                  .map((s) => s.localizedName(languageCode))
                  .toList(),
              values: List.filled(thiefSkills.length, '0'),
              blankValues: true,
            ),
          pw.SizedBox(height: 8),
          _sectionTitle(isEn ? 'Proficiencies' : 'Perícias'),
          pw.TableHelper.fromTextArray(
            headerDecoration: const pw.BoxDecoration(),
            border: pw.TableBorder.all(color: _borderColor, width: 0.5),
            headerStyle: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
            cellStyle: const pw.TextStyle(fontSize: _fontSize, color: _ink),
            cellHeight: _tableRowHeight,
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            columnWidths: {
              0: const pw.FlexColumnWidth(2.4),
              1: const pw.FlexColumnWidth(1.0),
              2: const pw.FlexColumnWidth(1.0),
              3: const pw.FlexColumnWidth(4.2),
            },
            headers: [
              isEn ? 'Name' : 'Nome',
              isEn ? 'Ability' : 'Atributo',
              isEn ? 'Target' : 'Alvo',
              isEn ? 'Description' : 'Descrição',
            ],
            data: List.generate(
              _fixedProficiencyRows,
              (_) => [' ', ' ', ' ', ' '],
            ),
          ),
          pw.SizedBox(height: 8),
          ..._buildBlankInventorySection(isEn),
          pw.SizedBox(height: 8),
          _buildBlankSpecificAbilitiesSection(isEn),
        ],
      ),
    );

    // -------------------------------------------------------------------------
    // Página 3 (Tomo de Magia em branco)
    // -------------------------------------------------------------------------
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(22),
        footer: footerBuilder,
        build: (_) => [
          _buildBlankPageSubHeader(
            title: isEn ? 'SPELL TOME' : 'TOMO DE MAGIA',
            isEn: isEn,
          ),
          pw.SizedBox(height: 8),
          _sectionTitle(
            isEn
                ? 'Spell Slots (Caster Level: ____)'
                : 'Espaços de Magia (Nível de Conjuração: ____)',
          ),
          _buildUniformGridTable(
            headers: List.generate(
              9,
              (i) => isEn ? 'C${i + 1}' : '${i + 1}o',
            ),
            values: List.filled(9, '___ / ___'),
          ),
          pw.SizedBox(height: 8),
          _sectionTitle(isEn ? 'Registered Spells' : 'Magias Cadastradas'),
          _buildSpellTable(
            spells: const [],
            rowCount: _fixedSpellRows,
            isEn: isEn,
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Generates the A4 PDF bytes for [character] using loaded [rules].
  static Future<Uint8List> generateA4Sheet({
    required Character character,
    required RulesBundle rules,
    String languageCode = 'pt',
  }) async {
    final isEn = languageCode.toLowerCase().startsWith('en');
    final stats = DerivedCharacterStats.compute(
      character: character,
      rules: rules,
    );
    final doc = pw.Document(
      title: _pdfSafe('${character.name} - AD&D 2e'),
      author: 'AD&D 2e Manager',
    );

    final raceName =
        stats.race?.localizedName(languageCode) ?? character.raceId;
    final displayClass = stats.classDisplayName(languageCode);
    final className = displayClass.isNotEmpty
        ? displayClass
        : (stats.characterClass?.localizedName(languageCode) ??
            character.classId);
    final includeSpellTome = _hasSpellTome(character, stats);

    pw.Widget footerBuilder(pw.Context context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 5),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _borderColor, width: 0.4),
            ),
          ),
          child: pw.Text(
            _pdfSafe('${character.name} | AD&D 2e'),
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        );

    // -------------------------------------------------------------------------
    // Página 1: Identidade, Atributos, Salvaguardas, Armas, Movimento, Eventos e XP
    // -------------------------------------------------------------------------
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(22),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeader(character, raceName, className, isEn),
            pw.SizedBox(height: 8),
            _buildCharacteristicsSection(character, isEn),
            pw.SizedBox(height: 8),
            _buildCombatStrip(character, stats, isEn),
            pw.SizedBox(height: 8),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 3,
                  child: _buildAbilitiesSection(stats, isEn),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  flex: 2,
                  child: _buildSavingThrowsSection(
                    stats,
                    rules.savingThrows,
                    languageCode,
                    isEn,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            ..._buildWeaponsSection(character, rules, stats, isEn),
            pw.SizedBox(height: 8),
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Expanded(
                    child: _buildMovementEncumbranceSection(
                      stats,
                      rules,
                      isEn,
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: _buildRuledTextBlockSection(
                      isEn ? 'Event Log' : 'Registro de Eventos',
                      character.eventLog,
                      lineCount: 15,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 8),
            _buildExperienceBox(character, rules, stats, isEn),
            pw.SizedBox(height: 4),
            footerBuilder(context),
          ],
        ),
      ),
    );

    // -------------------------------------------------------------------------
    // Página 2: Poder da Fé, Talentos, Perícias, Equipamentos e Hab. Específicas
    // -------------------------------------------------------------------------
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(22),
        footer: footerBuilder,
        build: (_) => [
          _buildPageSubHeader(
            title: isEn
                ? 'SKILLS, TALENTS & EQUIPMENT'
                : 'PERÍCIAS, TALENTOS & EQUIPAMENTO',
            character: character,
            raceName: raceName,
            className: className,
            isEn: isEn,
          ),
          pw.SizedBox(height: 8),
          _buildTurnUndeadSection(
            character,
            rules.turnUndead,
            languageCode,
            isEn,
          ),
          pw.SizedBox(height: 8),
          _buildThiefSkillsSection(
            character,
            stats,
            rules.thiefSkills,
            languageCode,
            isEn,
          ),
          if (stats.rangerSkills != null) ...[
            pw.SizedBox(height: 8),
            _buildRangerSkillsSection(stats.rangerSkills!, isEn),
          ],
          pw.SizedBox(height: 8),
          ..._buildProficienciesSection(character, stats, isEn),
          pw.SizedBox(height: 8),
          ..._buildInventorySection(character, stats, isEn),
          pw.SizedBox(height: 8),
          _buildSpecificAbilitiesSection(
            raceId: character.raceId,
            classId: character.classId,
            isEn: isEn,
          ),
        ],
      ),
    );

    // -------------------------------------------------------------------------
    // Página 3 (condicional): Tomo de Magia (folha inteira)
    // -------------------------------------------------------------------------
    if (includeSpellTome) {
      final sortedSpells = [...character.spells]
        ..sort((a, b) {
          final byCircle = a.circle.compareTo(b.circle);
          return byCircle != 0 ? byCircle : a.name.compareTo(b.name);
        });

      final firstPageSpells = sortedSpells.take(_fixedSpellRows).toList();
      final overflowSpells = sortedSpells.length > _fixedSpellRows
          ? sortedSpells.sublist(_fixedSpellRows)
          : const <CharacterSpell>[];

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(22),
          footer: footerBuilder,
          build: (_) => _buildSpellTomePage(
            character: character,
            raceName: raceName,
            className: className,
            stats: stats,
            spells: firstPageSpells,
            isEn: isEn,
          ),
        ),
      );

      if (overflowSpells.isNotEmpty) {
        doc.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(22),
            footer: footerBuilder,
            build: (_) => _buildSpellTomeOverflowPage(
              character: character,
              raceName: raceName,
              className: className,
              spells: overflowSpells,
              isEn: isEn,
            ),
          ),
        );
      }
    }

    return doc.save();
  }

  static String _signed(int value) => value >= 0 ? '+$value' : '$value';

  static String _pdfSafe(String text) {
    return text
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('→', '->')
        .replaceAll('≤', '<=')
        .replaceAll('≥', '>=')
        .replaceAll('•', '|')
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('…', '...');
  }

  static pw.Widget _sectionTitle(String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _ink, width: 1.0),
          bottom: pw.BorderSide(color: _ink, width: 0.8),
          left: pw.BorderSide(color: _borderColor, width: 0.6),
          right: pw.BorderSide(color: _borderColor, width: 0.6),
        ),
      ),
      child: pw.Text(
        _pdfSafe(text.toUpperCase()),
        style: pw.TextStyle(
          fontSize: _fontSize,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  static pw.Widget _emptyCheckbox() {
    return pw.Center(
      child: pw.Container(
        width: 9,
        height: 9,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _ink, width: 0.8),
        ),
      ),
    );
  }

  static pw.Widget _blankField(
    String label, {
    int flex = 1,
    double fontSize = _fontSize,
    bool boldLabel = false,
  }) {
    return pw.Expanded(
      flex: flex,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            _pdfSafe('$label '),
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: boldLabel ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: _ink,
            ),
          ),
          pw.Expanded(
            child: pw.Container(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _borderColor, width: 0.6),
                ),
              ),
              child: pw.Text(
                ' ',
                style: pw.TextStyle(fontSize: fontSize),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBlankHeader(bool isEn) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 1.1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              _blankField(
                isEn ? 'Name:' : 'Nome:',
                fontSize: 12,
                boldLabel: true,
              ),
              pw.SizedBox(width: 12),
              pw.Text(
                'AD&D 2e',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _mutedText,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Container(
            width: double.infinity,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _borderColor, width: 0.5),
              ),
            ),
            padding: const pw.EdgeInsets.only(top: 5),
            child: pw.Row(
              children: [
                _blankField(isEn ? 'Race:' : 'Raça:', flex: 3),
                pw.SizedBox(width: 8),
                _blankField(isEn ? 'Class:' : 'Classe:', flex: 3),
                pw.SizedBox(width: 8),
                _blankField(isEn ? 'Level:' : 'Nível:', flex: 1),
                pw.SizedBox(width: 8),
                _blankField(isEn ? 'Alignment:' : 'Alinhamento:', flex: 3),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBlankPageSubHeader({
    required String title,
    required bool isEn,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 1.0),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            _pdfSafe(title),
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
              letterSpacing: 0.5,
            ),
          ),
          pw.Text(
            _pdfSafe(
              isEn
                  ? 'Name: ________________________  |  Lv.: ____'
                  : 'Nome: ________________________  |  Nív.: ____',
            ),
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildBlankCharacteristicsSection(bool isEn) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn ? 'Character Characteristics' : 'Características do Personagem',
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: _borderColor, width: 0.6),
              right: pw.BorderSide(color: _borderColor, width: 0.6),
              bottom: pw.BorderSide(color: _borderColor, width: 0.6),
            ),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  _blankField(isEn ? 'Sex:' : 'Sexo:', flex: 2),
                  pw.SizedBox(width: 8),
                  _blankField(isEn ? 'Age:' : 'Idade:', flex: 1),
                  pw.SizedBox(width: 8),
                  _blankField(isEn ? 'Height:' : 'Altura:', flex: 2),
                  pw.SizedBox(width: 8),
                  _blankField(isEn ? 'Weight:' : 'Peso:', flex: 2),
                  pw.SizedBox(width: 8),
                  _blankField(isEn ? 'Eyes:' : 'Olhos:', flex: 2),
                  pw.SizedBox(width: 8),
                  _blankField(isEn ? 'Hair:' : 'Cabelo:', flex: 2),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.only(top: 4),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    top: pw.BorderSide(color: _borderColor, width: 0.3),
                  ),
                ),
                child: pw.Row(
                  children: [
                    _blankField(
                      isEn ? 'General Appearance:' : 'Aparência Geral:',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildBlankCombatStrip(bool isEn) {
    pw.Widget box({
      required String label,
      int flex = 2,
    }) {
      return pw.Expanded(
        flex: flex,
        child: pw.Container(
          height: 44,
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 0.7),
          ),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.start,
            children: [
              pw.Text(
                _pdfSafe(label),
                style: pw.TextStyle(
                  fontSize: _fontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return pw.Row(
      children: [
        box(label: isEn ? 'HP' : 'PV', flex: 2),
        pw.SizedBox(width: 6),
        box(label: isEn ? 'DAMAGE' : 'DANO', flex: 3),
        pw.SizedBox(width: 6),
        box(label: isEn ? 'AC' : 'CA', flex: 2),
        pw.SizedBox(width: 6),
        box(label: isEn ? 'SURPRISED AC' : 'CA SURPRESA', flex: 2),
        pw.SizedBox(width: 6),
        box(label: isEn ? 'THAC0' : 'TAC0', flex: 2),
      ],
    );
  }

  static pw.Widget _buildBlankMovementEncumbranceSection(bool isEn) {
    final labels = isEn
        ? ['Light', 'Moderate', 'Tier 3', 'Tier 4', 'Heavy', 'Overloaded']
        : ['Leve', 'Moderada', 'Faixa 3', 'Faixa 4', 'Pesada', 'Excesso'];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn ? 'Movement Rate & Encumbrance' : 'Taxa de Movimento & Carga',
        ),
        pw.Expanded(
          child: pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: _borderColor, width: 0.6),
                right: pw.BorderSide(color: _borderColor, width: 0.6),
                bottom: pw.BorderSide(color: _borderColor, width: 0.6),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  _pdfSafe(
                    isEn
                        ? 'Base: _____  |  Current: _____ (_____ / _____)'
                        : 'Base: _____  |  Atual: _____ (_____ / _____)',
                  ),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.TableHelper.fromTextArray(
                  headerDecoration: const pw.BoxDecoration(),
                  border: pw.TableBorder.all(color: _borderColor, width: 0.45),
                  headerStyle: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                  cellStyle: const pw.TextStyle(
                    fontSize: _fontSize,
                    color: _ink,
                  ),
                  cellAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.center,
                    2: pw.Alignment.center,
                    3: pw.Alignment.center,
                  },
                  headerAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.center,
                    2: pw.Alignment.center,
                    3: pw.Alignment.center,
                  },
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4.5,
                  ),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2.1),
                    1: const pw.FlexColumnWidth(2.1),
                    2: const pw.FlexColumnWidth(0.9),
                    3: const pw.FlexColumnWidth(1.8),
                  },
                  headers: [
                    isEn ? 'Load' : 'Carga',
                    isEn ? 'Range' : 'Limite',
                    isEn ? 'Move' : 'Mov.',
                    isEn ? 'Out / In' : 'Ext / Int',
                  ],
                  data: labels.map((label) => [label, ' ', ' ', ' ']).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildBlankExperienceBox(bool isEn) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 0.8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _pdfSafe(
              isEn
                  ? 'EXPERIENCE POINTS (XP): ________________________'
                  : 'PONTOS DE EXPERIÊNCIA (XP): ________________________',
            ),
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
          pw.Text(
            _pdfSafe(
              isEn ? 'Next Level: ____________' : 'Próximo Nível: ____________',
            ),
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  static List<pw.Widget> _buildBlankInventorySection(bool isEn) {
    pw.Widget coinBox(String code) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 0.4),
          ),
          child: pw.Text(
            _pdfSafe('$code: _______'),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
        ),
      );
    }

    pw.Widget emptyBoxes() {
      pw.Widget group() {
        return pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: List.generate(
            10,
            (i) => pw.Padding(
              padding: pw.EdgeInsets.only(right: i == 9 ? 0 : 3),
              child: pw.Container(
                width: 8,
                height: 8,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: _mutedText, width: 0.4),
                ),
              ),
            ),
          ),
        );
      }

      return pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          group(),
          pw.SizedBox(width: 2 * PdfPageFormat.cm),
          group(),
        ],
      );
    }

    pw.Widget invCell(
      String text, {
      bool bold = false,
      pw.TextAlign align = pw.TextAlign.left,
    }) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
        child: pw.Align(
          alignment: switch (align) {
            pw.TextAlign.center => pw.Alignment.center,
            pw.TextAlign.right => pw.Alignment.centerRight,
            _ => pw.Alignment.centerLeft,
          },
          child: pw.Text(
            _pdfSafe(text),
            textAlign: align,
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: _ink,
            ),
          ),
        ),
      );
    }

    return [
      _sectionTitle(isEn ? 'Equipment & Load' : 'Equipamento & Carga'),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            left: pw.BorderSide(color: _borderColor, width: 0.6),
            right: pw.BorderSide(color: _borderColor, width: 0.6),
            bottom: pw.BorderSide(color: _borderColor, width: 0.6),
          ),
        ),
        child: pw.Text(
          _pdfSafe(
            isEn
                ? 'Total Load: _______ kg  |  Allowance: _______ kg  |  Max Press: _______ kg  |  Move: _____ (____/____)'
                : 'Carga Total: _______ kg  |  Permitida: _______ kg  |  Máxima: _______ kg  |  Mov.: _____ (____/____)',
          ),
          style: pw.TextStyle(
            fontSize: _fontSize,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
        ),
      ),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            left: pw.BorderSide(color: _borderColor, width: 0.6),
            right: pw.BorderSide(color: _borderColor, width: 0.6),
            bottom: pw.BorderSide(color: _borderColor, width: 0.6),
          ),
        ),
        child: pw.Row(
          children: [
            pw.SizedBox(
              width: 44,
              child: pw.Text(
                isEn ? 'COINS:' : 'MOEDAS:',
                style: pw.TextStyle(
                  fontSize: _fontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _ink,
                ),
              ),
            ),
            coinBox('PO'),
            pw.SizedBox(width: 4),
            coinBox('PP'),
            pw.SizedBox(width: 4),
            coinBox('PC'),
            pw.SizedBox(width: 4),
            coinBox('PE'),
            pw.SizedBox(width: 4),
            coinBox('PL'),
          ],
        ),
      ),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            left: pw.BorderSide(color: _borderColor, width: 0.6),
            right: pw.BorderSide(color: _borderColor, width: 0.6),
            bottom: pw.BorderSide(color: _borderColor, width: 0.6),
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.SizedBox(
                  width: 48,
                  child: pw.Text(
                    _pdfSafe(isEn ? 'Food:' : 'Comida:'),
                    style: pw.TextStyle(
                      fontSize: _fontSize,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                ),
                pw.Expanded(child: emptyBoxes()),
              ],
            ),
            pw.SizedBox(height: 3),
            pw.Row(
              children: [
                pw.SizedBox(
                  width: 48,
                  child: pw.Text(
                    _pdfSafe(isEn ? 'Water:' : 'Água:'),
                    style: pw.TextStyle(
                      fontSize: _fontSize,
                      fontWeight: pw.FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                ),
                pw.Expanded(child: emptyBoxes()),
              ],
            ),
          ],
        ),
      ),
      pw.Table(
        border: pw.TableBorder.all(color: _borderColor, width: 0.5),
        columnWidths: const {
          0: pw.FlexColumnWidth(4.0),
          1: pw.FlexColumnWidth(0.9),
          2: pw.FlexColumnWidth(1.2),
          3: pw.FlexColumnWidth(1.3),
          4: pw.FlexColumnWidth(1.0),
        },
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          pw.TableRow(
            children: [
              invCell('Item', bold: true),
              invCell(
                isEn ? 'Qty.' : 'Qtd.',
                bold: true,
                align: pw.TextAlign.center,
              ),
              invCell(
                isEn ? 'Unit (kg)' : 'Unit. (kg)',
                bold: true,
                align: pw.TextAlign.right,
              ),
              invCell(
                isEn ? 'Total (kg)' : 'Total (kg)',
                bold: true,
                align: pw.TextAlign.right,
              ),
              invCell('Eq.', bold: true, align: pw.TextAlign.center),
            ],
          ),
          ...List.generate(
            _fixedInventoryRows,
            (_) => pw.TableRow(
              children: [
                invCell(' '),
                invCell(' ', align: pw.TextAlign.center),
                invCell(' ', align: pw.TextAlign.right),
                invCell(' ', align: pw.TextAlign.right),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  child: _emptyCheckbox(),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  static pw.Widget _buildHeader(
    Character character,
    String raceName,
    String className,
    bool isEn,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 1.1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                _pdfSafe(character.name),
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  color: _ink,
                ),
              ),
              pw.Text(
                'AD&D 2e',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _mutedText,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Container(
            width: double.infinity,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _borderColor, width: 0.5),
              ),
            ),
            padding: const pw.EdgeInsets.only(top: 3),
            child: pw.Text(
              _pdfSafe(
                '$raceName | $className | '
                '${isEn ? 'Level' : 'Nível'} ${character.level}'
                '${character.alignment.isEmpty ? '' : ' | ${isEn ? 'Alignment' : 'Alinhamento'}: ${_localizedAlignment(character.alignment, isEn)}'}',
              ),
              style: const pw.TextStyle(fontSize: _fontSize, color: _ink),
            ),
          ),
        ],
      ),
    );
  }

  static String _localizedAlignment(String raw, bool isEn) {
    final lower = raw.toLowerCase();
    final isLawful = lower.contains('ordeiro') ||
        lower.contains('leal') ||
        lower.contains('lawful');
    final isChaotic = lower.contains('caótico') ||
        lower.contains('caotico') ||
        lower.contains('chaotic');
    final isGood = lower.contains('bom') || lower.contains('good');
    final isEvil = lower.contains('mau') ||
        lower.contains('mal') ||
        lower.contains('evil');

    if (isLawful && isGood) return isEn ? 'Lawful Good' : 'Ordeiro e Bom';
    if (isChaotic && isGood) return isEn ? 'Chaotic Good' : 'Caótico e Bom';
    if (isLawful && isEvil) return isEn ? 'Lawful Evil' : 'Ordeiro e Mau';
    if (isChaotic && isEvil) return isEn ? 'Chaotic Evil' : 'Caótico e Mau';
    if (isGood) return isEn ? 'Neutral Good' : 'Neutro e Bom';
    if (isEvil) return isEn ? 'Neutral Evil' : 'Neutro e Mau';
    if (isLawful) return isEn ? 'Lawful Neutral' : 'Ordeiro e Neutro';
    if (isChaotic) return isEn ? 'Chaotic Neutral' : 'Caótico e Neutro';
    return isEn ? 'True Neutral' : 'Neutro';
  }

  static pw.Widget _buildExperienceBox(
    Character character,
    RulesBundle rules,
    DerivedCharacterStats stats,
    bool isEn,
  ) {
    final lang = isEn ? 'en' : 'pt';
    if (stats.isMulticlass) {
      final mcProgress = MulticlassXpService.computeProgress(
        characterClassId: character.classId,
        totalXp: character.experience,
        fallbackLevel: character.level,
        classes: rules.classes,
        lang: lang,
      );

      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _ink, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  _pdfSafe(
                    isEn
                        ? 'EXPERIENCE POINTS (XP) BY CLASS'
                        : 'PONTOS DE EXPERIÊNCIA (XP) POR CLASSE',
                  ),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.Text(
                  _pdfSafe(
                    isEn
                        ? 'Total XP: ${character.experience}'
                        : 'XP Total: ${character.experience}',
                  ),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            for (final entry in mcProgress) ...[
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        _pdfSafe(
                          isEn
                              ? '${entry.className} (Lv. ${entry.level})'
                              : '${entry.className} (Nv. ${entry.level})',
                        ),
                        style: pw.TextStyle(
                          fontSize: _fontSize - 0.2,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        _pdfSafe('XP: ${entry.xp}'),
                        style: pw.TextStyle(
                          fontSize: _fontSize - 0.2,
                          color: _ink,
                        ),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        _pdfSafe(
                          isEn
                              ? 'Next Level: ${entry.nextLevelXp ?? '-'}'
                              : 'Próximo Nível: ${entry.nextLevelXp ?? '-'}',
                        ),
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontSize: _fontSize - 0.2,
                          color: _mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    final nextXp = stats.nextLevelXp?.toString() ?? '-';
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 0.8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _pdfSafe(
              isEn
                  ? 'EXPERIENCE POINTS (XP): ${character.experience}'
                  : 'PONTOS DE EXPERIÊNCIA (XP): ${character.experience}',
            ),
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
          pw.Text(
            _pdfSafe(
              isEn ? 'Next Level: $nextXp' : 'Próximo Nível: $nextXp',
            ),
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildMovementEncumbranceSection(
    DerivedCharacterStats stats,
    RulesBundle rules,
    bool isEn,
  ) {
    final allowance = stats.strength?.weightAllowance ?? 0.0;
    final maxPress = stats.strength?.maxPress ?? 0.0;
    final midKg = (allowance + maxPress) / 2;
    final baseMove = stats.baseMovement;
    final currentMove = stats.currentMovement;
    final steps = rules.encumbranceMovement.stepsFor(
      strengthKey: stats.strength?.score,
      baseMove: baseMove.base,
    );

    String fmtKg(double v) => v.toStringAsFixed(v % 1 == 0 ? 0 : 1);

    final rows = <List<String>>[];
    if (steps.isNotEmpty) {
      double prev = 0;
      for (var i = 0; i < steps.length; i++) {
        final step = steps[i];
        final factor =
            baseMove.base > 0 ? step.movementBase / baseMove.base : 1.0;
        final scaled = MovementRates.scaled(baseMove, factor);
        final label = i == 0
            ? (isEn ? 'Light' : 'Leve')
            : i == 1
                ? (isEn ? 'Moderate' : 'Moderada')
                : i == steps.length - 1
                    ? (isEn ? 'Heavy' : 'Pesada')
                    : (isEn ? 'Tier ${i + 1}' : 'Faixa ${i + 1}');
        rows.add([
          label,
          '${fmtKg(prev)} - ${fmtKg(step.maxWeightKg)} kg',
          '${step.movementBase}',
          '${scaled.outdoorM}m / ${scaled.indoorCombatM}m',
        ]);
        prev = step.maxWeightKg;
      }
      rows.add([
        isEn ? 'Overloaded' : 'Excesso de carga',
        '> ${fmtKg(prev)} kg',
        '1',
        '10m / 3m',
      ]);
    } else {
      final modMove = MovementRates.scaled(baseMove, 2 / 3);
      final heavyMove = MovementRates.scaled(baseMove, 1 / 3);
      rows.addAll([
        [
          isEn ? 'Light' : 'Leve',
          '0 - ${fmtKg(allowance)} kg',
          '${baseMove.base}',
          '${baseMove.outdoorM}m / ${baseMove.indoorCombatM}m',
        ],
        [
          isEn ? 'Moderate' : 'Moderada',
          '${fmtKg(allowance)} - ${fmtKg(midKg)} kg',
          '${modMove.base}',
          '${modMove.outdoorM}m / ${modMove.indoorCombatM}m',
        ],
        [
          isEn ? 'Heavy' : 'Pesada',
          '${fmtKg(midKg)} - ${fmtKg(maxPress)} kg',
          '${heavyMove.base}',
          '${heavyMove.outdoorM}m / ${heavyMove.indoorCombatM}m',
        ],
        [
          isEn ? 'Overloaded' : 'Excesso de carga',
          '> ${fmtKg(maxPress)} kg',
          '1',
          '10m / 3m',
        ],
      ]);
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn ? 'Movement Rate & Encumbrance' : 'Taxa de Movimento & Carga',
        ),
        pw.Expanded(
          child: pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(6),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: _borderColor, width: 0.6),
                right: pw.BorderSide(color: _borderColor, width: 0.6),
                bottom: pw.BorderSide(color: _borderColor, width: 0.6),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  _pdfSafe(
                    '${isEn ? 'Base' : 'Base'}: ${baseMove.base}  |  '
                    '${isEn ? 'Current' : 'Atual'}: ${currentMove.base} '
                    '(${currentMove.outdoorM}m / ${currentMove.indoorCombatM}m)',
                  ),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.TableHelper.fromTextArray(
                  headerDecoration: const pw.BoxDecoration(),
                  border: pw.TableBorder.all(color: _borderColor, width: 0.45),
                  headerStyle: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                  cellStyle: const pw.TextStyle(
                    fontSize: _fontSize,
                    color: _ink,
                  ),
                  cellAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.center,
                    2: pw.Alignment.center,
                    3: pw.Alignment.center,
                  },
                  headerAlignments: {
                    0: pw.Alignment.centerLeft,
                    1: pw.Alignment.center,
                    2: pw.Alignment.center,
                    3: pw.Alignment.center,
                  },
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(2.1),
                    1: const pw.FlexColumnWidth(2.1),
                    2: const pw.FlexColumnWidth(0.9),
                    3: const pw.FlexColumnWidth(1.8),
                  },
                  headers: [
                    isEn ? 'Load' : 'Carga',
                    isEn ? 'Range' : 'Limite',
                    isEn ? 'Move' : 'Mov.',
                    isEn ? 'Out / In' : 'Ext / Int',
                  ],
                  data: rows,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildPageSubHeader({
    required String title,
    required Character character,
    required String raceName,
    required String className,
    required bool isEn,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _ink, width: 1.0),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            _pdfSafe(title),
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
              letterSpacing: 0.5,
            ),
          ),
          pw.Text(
            _pdfSafe(
              '${character.name} | $raceName | $className '
              '${isEn ? 'Lv.' : 'Nív.'} ${character.level}',
            ),
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildCharacteristicsSection(
    Character character,
    bool isEn,
  ) {
    final genderLabel = character.gender == 'female'
        ? (isEn ? 'Female' : 'Feminino')
        : (isEn ? 'Male' : 'Masculino');
    final eyeText = character.eyeColor.trim().isEmpty ? '-' : character.eyeColor;
    final hairText =
        character.hairColor.trim().isEmpty ? '-' : character.hairColor;
    final appearanceText = character.generalAppearance.trim().isEmpty
        ? (isEn ? 'Not specified.' : 'Não informada.')
        : character.generalAppearance;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn ? 'Character Characteristics' : 'Características do Personagem',
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: _borderColor, width: 0.6),
              right: pw.BorderSide(color: _borderColor, width: 0.6),
              bottom: pw.BorderSide(color: _borderColor, width: 0.6),
            ),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    _pdfSafe('${isEn ? 'Sex' : 'Sexo'}: $genderLabel'),
                    style: const pw.TextStyle(fontSize: _fontSize),
                  ),
                  pw.Text(
                    _pdfSafe('${isEn ? 'Age' : 'Idade'}: ${character.age}'),
                    style: const pw.TextStyle(fontSize: _fontSize),
                  ),
                  pw.Text(
                    _pdfSafe(
                      '${isEn ? 'Height' : 'Altura'}: ${character.heightCm} cm',
                    ),
                    style: const pw.TextStyle(fontSize: _fontSize),
                  ),
                  pw.Text(
                    _pdfSafe(
                      '${isEn ? 'Weight' : 'Peso'}: ${character.weightKg.toStringAsFixed(1)} kg',
                    ),
                    style: const pw.TextStyle(fontSize: _fontSize),
                  ),
                  pw.Text(
                    _pdfSafe('${isEn ? 'Eyes' : 'Olhos'}: $eyeText'),
                    style: const pw.TextStyle(fontSize: _fontSize),
                  ),
                  pw.Text(
                    _pdfSafe('${isEn ? 'Hair' : 'Cabelo'}: $hairText'),
                    style: const pw.TextStyle(fontSize: _fontSize),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.only(top: 2.5),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    top: pw.BorderSide(color: _borderColor, width: 0.3),
                  ),
                ),
                child: pw.Text(
                  _pdfSafe(
                    '${isEn ? 'General Appearance' : 'Aparência Geral'}: $appearanceText',
                  ),
                  style: const pw.TextStyle(fontSize: _fontSize),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildCombatStrip(
    Character character,
    DerivedCharacterStats stats,
    bool isEn,
  ) {
    pw.Widget box({
      required String label,
      required String value,
      String? sub,
      int flex = 2,
    }) {
      return pw.Expanded(
        flex: flex,
        child: pw.Container(
          height: 44,
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 0.7),
          ),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.start,
            children: [
              pw.Text(
                _pdfSafe(label),
                style: pw.TextStyle(
                  fontSize: _fontSize,
                  fontWeight: pw.FontWeight.bold,
                  color: _mutedText,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                _pdfSafe(value),
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: _ink,
                ),
              ),
              if (sub != null)
                pw.Text(
                  _pdfSafe(sub),
                  style: const pw.TextStyle(
                    fontSize: _fontSize,
                    color: _mutedText,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return pw.Row(
      children: [
        box(
          label: isEn ? 'HP' : 'PV',
          value: '${character.maxHp}',
          flex: 2,
        ),
        pw.SizedBox(width: 6),
        box(
          label: isEn ? 'DAMAGE' : 'DANO',
          value: ' ',
          flex: 3,
        ),
        pw.SizedBox(width: 6),
        box(
          label: isEn ? 'AC' : 'CA',
          value: '${stats.effectiveArmorClass}',
          sub: '${isEn ? 'Base' : 'Base'} ${character.baseArmorClass}',
          flex: 2,
        ),
        pw.SizedBox(width: 6),
        box(
          label: isEn ? 'SURPRISED AC' : 'CA SURPRESA',
          value: '${character.baseArmorClass}',
          sub: isEn ? 'No Dex' : 'Sem Des',
          flex: 2,
        ),
        pw.SizedBox(width: 6),
        box(
          label: isEn ? 'THAC0' : 'TAC0',
          value: stats.baseThac0?.toString() ?? '-',
          flex: 2,
        ),
      ],
    );
  }

  static pw.Widget _buildAbilitiesSection(
    DerivedCharacterStats stats,
    bool isEn,
  ) {
    final eff = stats.effectiveAbilities;
    final rows = <List<String>>[
      [
        isEn ? 'Strength' : 'Força',
        eff.formattedStrength,
        stats.strength == null
            ? '-'
            : _pdfSafe(
                '${isEn ? 'Hit' : 'Ac'} ${_signed(stats.strength!.hitProb)}, '
                '${isEn ? 'Dmg' : 'Dn'} ${_signed(stats.strength!.damageAdj)}, '
                '${isEn ? 'Allow' : 'Carga'} ${stats.strength!.weightAllowance}kg',
              ),
      ],
      [
        isEn ? 'Dexterity' : 'Destreza',
        '${eff.dexterity}',
        stats.dexterity == null
            ? '-'
            : _pdfSafe(
                '${isEn ? 'React' : 'Reaç'} ${_signed(stats.dexterity!.reactionAdj)}, '
                '${isEn ? 'Miss' : 'Dist'} ${_signed(stats.dexterity!.missileAttackAdj)}, '
                '${isEn ? 'Def' : 'Def'} ${_signed(stats.dexterity!.defensiveAdj)}',
              ),
      ],
      [
        isEn ? 'Constitution' : 'Constituição',
        '${eff.constitution}',
        stats.constitution == null
            ? '-'
            : _pdfSafe(
                '${isEn ? 'HP' : 'PV'} ${_signed(stats.constitutionHpBonus)}, '
                '${isEn ? 'Shock' : 'Col'} ${stats.constitution!.systemShock}%, '
                '${isEn ? 'Res' : 'Ress'} ${stats.constitution!.resurrectionSurvival}%',
              ),
      ],
      [
        isEn ? 'Intelligence' : 'Inteligência',
        '${eff.intelligence}',
        stats.intelligence == null
            ? '-'
            : _pdfSafe(
                '${isEn ? 'Lang' : 'Líng'} ${stats.intelligence!.numLanguages}, '
                '${isEn ? 'Learn' : 'Apr'} ${stats.intelligence!.chanceToLearnSpell}%',
              ),
      ],
      [
        isEn ? 'Wisdom' : 'Sabedoria',
        '${eff.wisdom}',
        stats.wisdom == null
            ? '-'
            : _pdfSafe(
                '${isEn ? 'M.Def' : 'D.Mag'} ${_signed(stats.wisdom!.magicDefenseAdj)}, '
                '${isEn ? 'Fail' : 'Falha'} ${stats.wisdom!.spellFailureChance}%',
              ),
      ],
      [
        isEn ? 'Charisma' : 'Carisma',
        '${eff.charisma}',
        stats.charisma == null
            ? '-'
            : _pdfSafe(
                '${isEn ? 'Allies' : 'Aliad'} ${stats.charisma!.maxHenchmen}, '
                '${isEn ? 'Loy' : 'Leal'} ${_signed(stats.charisma!.loyaltyBase)}, '
                '${isEn ? 'React' : 'Reaç'} ${_signed(stats.charisma!.reactionAdj)}',
              ),
      ],
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(isEn ? 'Abilities' : 'Atributos'),
        pw.TableHelper.fromTextArray(
          headerDecoration: const pw.BoxDecoration(),
          border: pw.TableBorder.all(color: _borderColor, width: 0.5),
          headerStyle: pw.TextStyle(
            fontSize: _fontSize,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
          cellStyle: const pw.TextStyle(fontSize: _fontSize, color: _ink),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 3.5,
          ),
          columnWidths: {
            0: const pw.FlexColumnWidth(2.2),
            1: const pw.FlexColumnWidth(1.1),
            2: const pw.FlexColumnWidth(4.5),
          },
          headers: [
            isEn ? 'Ability' : 'Atributo',
            isEn ? 'Score' : 'Valor',
            isEn ? 'Modifiers' : 'Modificadores',
          ],
          data: rows,
        ),
      ],
    );
  }

  static pw.Widget _buildSavingThrowsSection(
    DerivedCharacterStats stats,
    SavingThrowTable table,
    String languageCode,
    bool isEn,
  ) {
    final saves = stats.savingThrows;
    final rows = table.categories.entries
        .map(
          (entry) => [
            _pdfSafe(entry.value.localizedName(languageCode)),
            saves == null ? '-' : '${saves.valueForCategory(entry.key)}',
          ],
        )
        .toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(isEn ? 'Saving Throws' : 'Salvaguardas'),
        pw.TableHelper.fromTextArray(
          headerDecoration: const pw.BoxDecoration(),
          border: pw.TableBorder.all(color: _borderColor, width: 0.5),
          headerStyle: pw.TextStyle(
            fontSize: _fontSize,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
          cellStyle: const pw.TextStyle(fontSize: _fontSize, color: _ink),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.center,
          },
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 3.5,
          ),
          columnWidths: {
            0: const pw.FlexColumnWidth(3.5),
            1: const pw.FlexColumnWidth(1.0),
          },
          headers: [
            isEn ? 'Category' : 'Categoria',
            isEn ? 'Target' : 'Alvo',
          ],
          data: rows,
        ),
      ],
    );
  }

  static pw.Widget _buildUniformAttackMatrixTable({
    required List<String> headers,
    required List<String> values,
    required PdfColor textColor,
    bool blankValues = false,
  }) {
    pw.Widget matrixCell(
      String text, {
      bool bold = false,
      bool invisible = false,
      required double verticalPadding,
    }) {
      return pw.Padding(
        padding: pw.EdgeInsets.symmetric(
          horizontal: 1,
          vertical: verticalPadding,
        ),
        child: pw.Center(
          child: pw.Text(
            _pdfSafe(invisible ? '0' : text),
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: invisible ? PdfColors.white : textColor,
            ),
          ),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.4),
      columnWidths: _uniformMatrixColumnWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          children: headers
              .map((h) => matrixCell(h, bold: true, verticalPadding: 2.5))
              .toList(),
        ),
        pw.TableRow(
          children: values
              .map(
                (v) => matrixCell(
                  v,
                  invisible: blankValues,
                  verticalPadding: 4.5,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  static List<pw.Widget> _buildWeaponsSection(
    Character character,
    RulesBundle rules,
    DerivedCharacterStats stats,
    bool isEn,
  ) {
    final baseThac0 = stats.baseThac0;
    final hitAdj = stats.strength?.hitProb ?? 0;
    final visibleWeapons =
        character.weaponProficiencies.take(_fixedWeaponSlots).toList();
    final overflowCount =
        character.weaponProficiencies.length - visibleWeapons.length;

    final acHeaders = List.generate(21, (i) => '${10 - i}');

    final widgets = <pw.Widget>[
      _sectionTitle(
        isEn
            ? 'Weapons & Attack Matrix (AC 10 to -10)'
            : 'Armas & Matriz de Ataque (CA 10 a -10)',
      ),
    ];

    for (var slot = 0; slot < _fixedWeaponSlots; slot++) {
      if (slot < visibleWeapons.length && baseThac0 != null) {
        final weapon = visibleWeapons[slot];
        final isSpecialized = character.classId == 'Fighter' &&
            character.specializedWeapons.contains(weapon);
        final specHit = isSpecialized ? 1 : 0;
        final specDmg = isSpecialized ? 2 : 0;
        final totalHit = hitAdj + specHit;
        final totalDmg = (stats.strength?.damageAdj ?? 0) + specDmg;
        final effective = CombatCalculator.calculateWeaponThac0(
          baseThac0: baseThac0,
          abilityHitAdj: hitAdj,
          specializationBonus: specHit,
        );
        final matrix = CombatCalculator.buildAttackMatrix(
          thac0: baseThac0,
          abilityHitAdj: hitAdj,
          specializationBonus: specHit,
        );
        final weaponMatches = rules.weapons.where((w) => w.name == weapon);
        final weaponData = weaponMatches.isEmpty ? null : weaponMatches.first;
        final dmgDice = weaponData != null && weaponData.damageSm != '—'
            ? ' (${_pdfSafe(weaponData.damageSm)}/${_pdfSafe(weaponData.damageL)})'
            : '';
        final specTag = isSpecialized ? (isEn ? ' (Spec.)' : ' (Esp.)') : '';
        final apr = stats.characterClass?.attacksForWeapon(
              level: character.level,
              weaponName: weapon,
              specialized: isSpecialized,
            ) ??
            stats.attacksPerRound ??
            '1';
        final aprText = '  |  ${isEn ? 'Atk/Rd' : 'Atq/Rod'}: $apr';
        final isRanged = _isRangedOrThrownWeapon(
          weapon,
          category: weaponData?.category,
        );
        final ammoCount = character.weaponAmmo[weapon] ?? 0;
        final ammoText = !isRanged
            ? ''
            : '  |  ${isEn ? 'Ammo' : 'Mun.'}: $ammoCount (_____)';

        widgets.add(
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 5),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  _pdfSafe(
                    '$weapon$specTag$dmgDice  |  '
                    '${isEn ? 'Effective THAC0' : 'TAC0 Efetivo'}: $effective  |  '
                    '${isEn ? 'Hit' : 'Atq'} ${_signed(totalHit)}  |  '
                    '${isEn ? 'Dmg' : 'Dano'} ${_signed(totalDmg)}$aprText$ammoText',
                  ),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
                pw.SizedBox(height: 1.5),
                _buildUniformAttackMatrixTable(
                  headers: matrix.map((r) => '${r.armorClass}').toList(),
                  values: matrix
                      .map(
                        (r) => r.isAutoMissOnly
                            ? '20*'
                            : r.isGuaranteedExceptOne
                                ? '2'
                                : '${r.targetRoll}',
                      )
                      .toList(),
                  textColor: _ink,
                ),
              ],
            ),
          ),
        );
      } else {
        widgets.add(
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 5),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(
                  _pdfSafe(
                    '${isEn ? 'Weapon' : 'Arma'}: ___________________  |  '
                    '${isEn ? 'THAC0' : 'TAC0'}: ____  |  '
                    '${isEn ? 'Hit' : 'Atq'}: ____  |  '
                    '${isEn ? 'Dmg' : 'Dano'}: ____  |  '
                    '${isEn ? 'Atk/Rd' : 'Atq/Rod'}: ____  |  '
                    '${isEn ? 'Ammo' : 'Mun.'}: ____',
                  ),
                  style: const pw.TextStyle(
                    fontSize: _fontSize,
                    color: _mutedText,
                  ),
                ),
                pw.SizedBox(height: 1.5),
                _buildUniformAttackMatrixTable(
                  headers: acHeaders,
                  values: List.filled(21, '0'),
                  textColor: _mutedText,
                  blankValues: true,
                ),
              ],
            ),
          ),
        );
      }
    }

    if (overflowCount > 0) {
      widgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3),
          child: pw.Text(
            _pdfSafe(
              isEn
                  ? '+$overflowCount additional weapon(s) not shown in fixed slots.'
                  : '+$overflowCount arma(s) adicional(is) fora dos espaços fixos.',
            ),
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        ),
      );
    }

    return widgets;
  }

  /// Renders a uniform-column horizontal table (used by Turn Undead, Thief Skills,
  /// Ranger Skills, and Spell Tome slots).
  static pw.Widget _buildUniformGridTable({
    required List<String> headers,
    required List<String> values,
    bool blankValues = false,
  }) {
    pw.Widget cell(
      String text, {
      bool bold = false,
      bool invisible = false,
      double verticalPadding = 3,
    }) {
      return pw.Padding(
        padding: pw.EdgeInsets.symmetric(
          horizontal: 2,
          vertical: verticalPadding,
        ),
        child: pw.Center(
          child: pw.Text(
            _pdfSafe(invisible ? '0' : text),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: invisible ? PdfColors.white : _ink,
            ),
          ),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: _uniformColumnWidths(headers.length),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          children: headers.map((h) => cell(h, bold: true)).toList(),
        ),
        pw.TableRow(
          children: values
              .map(
                (v) => cell(
                  v,
                  invisible: blankValues,
                  verticalPadding: blankValues ? 5.0 : 3.0,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  static pw.Widget _buildTurnUndeadSection(
    Character character,
    TurnUndeadTable table,
    String languageCode,
    bool isEn,
  ) {
    final effective = table.effectiveLevelFor(
      character.classId,
      character.level,
    );
    final characterEntries = table.entriesFor(
      character.classId,
      character.level,
    );
    final hasPower = characterEntries.isNotEmpty;
    final entries =
        hasPower ? characterEntries : table.entriesFor('Cleric', 1);

    final titleSuffix = hasPower
        ? (isEn ? ' - Eff. Lv. $effective' : ' - Nív. Ef. $effective')
        : (isEn ? ' - N/A' : ' - N/A');

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn
              ? 'Turn Undead (Power of Faith$titleSuffix)'
              : 'Poder da Fé (Afastar Mortos-Vivos$titleSuffix)',
        ),
        if (entries.isEmpty)
          _emptyBox(
            isEn ? 'Turn Undead table unavailable.' : 'Tabela indisponível.',
          )
        else
          _buildUniformGridTable(
            headers: entries
                .map((e) => e.row.localizedName(languageCode))
                .toList(),
            values: entries
                .map((e) => !hasPower || e.result == '-' ? '-' : e.result)
                .toList(),
          ),
      ],
    );
  }

  static pw.Widget _buildThiefSkillsSection(
    Character character,
    DerivedCharacterStats stats,
    ThiefSkillsTable table,
    String languageCode,
    bool isEn,
  ) {
    final hasSkills = table.supportsClass(character.classId);
    final skills = hasSkills
        ? table.skillsForClass(character.classId)
        : table.skillsForClass('Thief');

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          hasSkills
              ? (isEn ? 'Thief Skills' : 'Talentos Ladinos')
              : (isEn ? 'Thief Skills (N/A)' : 'Talentos Ladinos (N/A)'),
        ),
        if (skills.isEmpty)
          _emptyBox(
            isEn ? 'Thief Skills table unavailable.' : 'Tabela indisponível.',
          )
        else
          _buildUniformGridTable(
            headers: skills.map((s) => s.localizedName(languageCode)).toList(),
            values: skills.map((s) {
              if (!hasSkills) return '-';
              final base = table.baseValueFor(character.classId, s.id);
              final racial = table.racialModifierFor(character.raceId, s.id);
              final dexMod = table.dexterityModifierFor(
                stats.effectiveAbilities.dexterity,
                s.id,
              );
              final armorMod = table
                      .armorModifiers[character.thiefArmorId]
                      ?.modifierFor(s.id) ??
                  0;
              final pts = character.thiefSkillPoints[s.id] ?? 0;
              return '${(base + racial + dexMod + armorMod + pts).clamp(0, 99)}%';
            }).toList(),
          ),
      ],
    );
  }

  static pw.Widget _buildRangerSkillsSection(
    RangerSkillEntry skills,
    bool isEn,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(isEn ? 'Ranger Skills' : 'Talentos de Ranger'),
        _buildUniformGridTable(
          headers: [
            isEn ? 'Hide in Shadows' : 'Esconder-se nas Sombras',
            isEn ? 'Move Silently' : 'Mover-se em Silêncio',
          ],
          values: [
            '${skills.hideInShadows}%',
            '${skills.moveSilently}%',
          ],
        ),
      ],
    );
  }

  static List<pw.Widget> _buildProficienciesSection(
    Character character,
    DerivedCharacterStats stats,
    bool isEn,
  ) {
    final map = stats.effectiveAbilities.asMap();
    String attrName(String key) {
      return switch (key) {
        'strength' => isEn ? 'STR' : 'FOR',
        'dexterity' => isEn ? 'DEX' : 'DES',
        'constitution' => isEn ? 'CON' : 'CON',
        'intelligence' => isEn ? 'INT' : 'INT',
        'wisdom' => isEn ? 'WIS' : 'SAB',
        'charisma' => isEn ? 'CHA' : 'CAR',
        _ => key,
      };
    }

    final visible =
        character.proficiencies.take(_fixedProficiencyRows).toList();
    final overflowCount = character.proficiencies.length - visible.length;

    final rows = List.generate(_fixedProficiencyRows, (index) {
      if (index < visible.length) {
        final prof = visible[index];
        final target = (map[prof.ability] ?? 10) + prof.modifier;
        return [
          _pdfSafe(prof.name),
          attrName(prof.ability),
          '<= $target',
          _pdfSafe(prof.description),
        ];
      }
      return [' ', ' ', ' ', ' '];
    });

    return [
      _sectionTitle(isEn ? 'Proficiencies' : 'Perícias'),
      pw.TableHelper.fromTextArray(
        headerDecoration: const pw.BoxDecoration(),
        border: pw.TableBorder.all(color: _borderColor, width: 0.5),
        headerStyle: pw.TextStyle(
          fontSize: _fontSize,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
        ),
        cellStyle: const pw.TextStyle(fontSize: _fontSize, color: _ink),
        cellHeight: _tableRowHeight,
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        columnWidths: {
          0: const pw.FlexColumnWidth(2.4),
          1: const pw.FlexColumnWidth(1.0),
          2: const pw.FlexColumnWidth(1.0),
          3: const pw.FlexColumnWidth(4.2),
        },
        headers: [
          isEn ? 'Name' : 'Nome',
          isEn ? 'Ability' : 'Atributo',
          isEn ? 'Target' : 'Alvo',
          isEn ? 'Description' : 'Descrição',
        ],
        data: rows,
      ),
      if (overflowCount > 0)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 2),
          child: pw.Text(
            _pdfSafe(
              isEn
                  ? '+$overflowCount additional proficiency(ies) not shown.'
                  : '+$overflowCount perícia(s) adicional(is) fora da tabela fixa.',
            ),
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        ),
    ];
  }

  static pw.Widget _buildCoinsPdfRow(Character character, bool isEn) {
    pw.Widget coinBox(String code, int value) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borderColor, width: 0.4),
          ),
          child: pw.Text(
            _pdfSafe('$code: $value (_____)'),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
        ),
      );
    }

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          left: pw.BorderSide(color: _borderColor, width: 0.6),
          right: pw.BorderSide(color: _borderColor, width: 0.6),
          bottom: pw.BorderSide(color: _borderColor, width: 0.6),
        ),
      ),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 44,
            child: pw.Text(
              isEn ? 'COINS:' : 'MOEDAS:',
              style: pw.TextStyle(
                fontSize: _fontSize,
                fontWeight: pw.FontWeight.bold,
                color: _ink,
              ),
            ),
          ),
          coinBox('PO', character.goldPieces),
          pw.SizedBox(width: 4),
          coinBox('PP', character.silverPieces),
          pw.SizedBox(width: 4),
          coinBox('PC', character.copperPieces),
          pw.SizedBox(width: 4),
          coinBox('PE', character.electrumPieces),
          pw.SizedBox(width: 4),
          coinBox('PL', character.platinumPieces),
        ],
      ),
    );
  }

  static pw.Widget _buildSuppliesPdfRow(Character character, bool isEn) {
    pw.Widget supplyBoxes(int count) {
      pw.Widget group(int start) {
        return pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: List.generate(10, (i) {
            final index = start + i;
            return pw.Padding(
              padding: pw.EdgeInsets.only(right: i == 9 ? 0 : 3),
              child: pw.Container(
                width: 8,
                height: 8,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: index < count ? _ink : _mutedText,
                    width: index < count ? 0.9 : 0.4,
                  ),
                ),
              ),
            );
          }),
        );
      }

      return pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          group(0),
          pw.SizedBox(width: 2 * PdfPageFormat.cm),
          group(10),
        ],
      );
    }

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          left: pw.BorderSide(color: _borderColor, width: 0.6),
          right: pw.BorderSide(color: _borderColor, width: 0.6),
          bottom: pw.BorderSide(color: _borderColor, width: 0.6),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.SizedBox(
                width: 48,
                child: pw.Text(
                  _pdfSafe(isEn ? 'Food:' : 'Comida:'),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
              ),
              pw.Expanded(child: supplyBoxes(character.rationsDays)),
            ],
          ),
          pw.SizedBox(height: 3),
          pw.Row(
            children: [
              pw.SizedBox(
                width: 48,
                child: pw.Text(
                  _pdfSafe(isEn ? 'Water:' : 'Água:'),
                  style: pw.TextStyle(
                    fontSize: _fontSize,
                    fontWeight: pw.FontWeight.bold,
                    color: _ink,
                  ),
                ),
              ),
              pw.Expanded(child: supplyBoxes(character.waterDays)),
            ],
          ),
        ],
      ),
    );
  }

  static List<pw.Widget> _buildInventorySection(
    Character character,
    DerivedCharacterStats stats,
    bool isEn,
  ) {
    final allowance = stats.strength?.weightAllowance ?? 0;
    final maxPress = stats.strength?.maxPress ?? 0;
    final visible = character.inventory.take(_fixedInventoryRows).toList();
    final overflowCount = character.inventory.length - visible.length;

    pw.Widget invCell(
      String text, {
      bool bold = false,
      pw.TextAlign align = pw.TextAlign.left,
    }) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
        child: pw.Align(
          alignment: switch (align) {
            pw.TextAlign.center => pw.Alignment.center,
            pw.TextAlign.right => pw.Alignment.centerRight,
            _ => pw.Alignment.centerLeft,
          },
          child: pw.Text(
            _pdfSafe(text),
            textAlign: align,
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: _ink,
            ),
          ),
        ),
      );
    }

    return [
      _sectionTitle(isEn ? 'Equipment & Load' : 'Equipamento & Carga'),
      pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            left: pw.BorderSide(color: _borderColor, width: 0.6),
            right: pw.BorderSide(color: _borderColor, width: 0.6),
            bottom: pw.BorderSide(color: _borderColor, width: 0.6),
          ),
        ),
        child: pw.Text(
          _pdfSafe(
            '${isEn ? 'Total Load' : 'Carga Total'}: '
            '${stats.carriedWeightKg.toStringAsFixed(1)} kg  |  '
            '${isEn ? 'Allowance' : 'Permitida'}: '
            '${allowance.toStringAsFixed(1)} kg  |  '
            '${isEn ? 'Max Press' : 'Máxima'}: '
            '${maxPress.toStringAsFixed(1)} kg  |  '
            '${isEn ? 'Move' : 'Mov.'}: ${stats.currentMovement.base} '
            '(${stats.currentMovement.outdoorM}m/${stats.currentMovement.indoorCombatM}m)',
          ),
          style: pw.TextStyle(
            fontSize: _fontSize,
            fontWeight: pw.FontWeight.bold,
            color: _ink,
          ),
        ),
      ),
      _buildCoinsPdfRow(character, isEn),
      _buildSuppliesPdfRow(character, isEn),
      pw.Table(
        border: pw.TableBorder.all(color: _borderColor, width: 0.5),
        columnWidths: const {
          0: pw.FlexColumnWidth(4.0),
          1: pw.FlexColumnWidth(0.9),
          2: pw.FlexColumnWidth(1.2),
          3: pw.FlexColumnWidth(1.3),
          4: pw.FlexColumnWidth(1.0),
        },
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          pw.TableRow(
            children: [
              invCell('Item', bold: true),
              invCell(
                isEn ? 'Qty.' : 'Qtd.',
                bold: true,
                align: pw.TextAlign.center,
              ),
              invCell(
                isEn ? 'Unit (kg)' : 'Unit. (kg)',
                bold: true,
                align: pw.TextAlign.right,
              ),
              invCell(
                isEn ? 'Total (kg)' : 'Total (kg)',
                bold: true,
                align: pw.TextAlign.right,
              ),
              invCell('Eq.', bold: true, align: pw.TextAlign.center),
            ],
          ),
          ...List.generate(_fixedInventoryRows, (index) {
            if (index < visible.length) {
              final item = visible[index];
              return pw.TableRow(
                children: [
                  invCell(item.name),
                  invCell('${item.quantity}', align: pw.TextAlign.center),
                  invCell(
                    item.weightKg.toStringAsFixed(1),
                    align: pw.TextAlign.right,
                  ),
                  invCell(
                    item.totalWeightKg.toStringAsFixed(1),
                    align: pw.TextAlign.right,
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 3),
                    child: _emptyCheckbox(),
                  ),
                ],
              );
            }
            return pw.TableRow(
              children: [
                invCell(' '),
                invCell(' ', align: pw.TextAlign.center),
                invCell(' ', align: pw.TextAlign.right),
                invCell(' ', align: pw.TextAlign.right),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  child: _emptyCheckbox(),
                ),
              ],
            );
          }),
        ],
      ),
      if (overflowCount > 0)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 2),
          child: pw.Text(
            _pdfSafe(
              isEn
                  ? '+$overflowCount additional item(s) not shown.'
                  : '+$overflowCount item(ns) adicional(is) fora da tabela fixa.',
            ),
            style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
          ),
        ),
    ];
  }

  /// Dedicated notes table on Page 2 for blank sheets,
  /// with row height matching the equipment table checkbox row (9 + 3 + 3 = 15 pt).
  static pw.Widget _buildBlankSpecificAbilitiesSection(bool isEn) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn ? 'Specific Abilities' : 'Habilidades Específicas',
        ),
        pw.Table(
          border: pw.TableBorder.all(color: _borderColor, width: 0.5),
          columnWidths: const {0: pw.FlexColumnWidth(1.0)},
          children: List.generate(
            5,
            (_) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  child: pw.SizedBox(height: 9),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Dedicated section on Page 2 for racial/class/special abilities on filled sheets.
  static pw.Widget _buildSpecificAbilitiesSection({
    required String raceId,
    required bool isEn,
    String? classId,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(
          isEn ? 'Specific Abilities' : 'Habilidades Específicas',
        ),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(color: _borderColor, width: 0.6),
              right: pw.BorderSide(color: _borderColor, width: 0.6),
              bottom: pw.BorderSide(color: _borderColor, width: 0.6),
            ),
          ),
          child: buildRacialAbilitiesPdfSection(
            raceId: raceId,
            classId: classId,
            isEn: isEn,
            titleStyle: const pw.TextStyle(
              fontSize: 0.1,
              color: PdfColors.white,
            ),
            bodyStyle: const pw.TextStyle(
              fontSize: _fontSize,
              color: _ink,
            ),
          ),
        ),
      ],
    );
  }

  /// Dedicated page titled "Tomo de Magia" / "Spell Tome" (Page 3, conditional).
  ///
  /// Uses a single-line 9-circle slots row for manual tracking and fills the
  /// entire A4 sheet with the spell table.
  static List<pw.Widget> _buildSpellTomePage({
    required Character character,
    required String raceName,
    required String className,
    required DerivedCharacterStats stats,
    required List<CharacterSpell> spells,
    required bool isEn,
  }) {
    final prog = stats.spellProgression;
    final wisdomScore = stats.effectiveAbilities.wisdom;

    final circleHeaders = List.generate(
      9,
      (i) => isEn ? 'C${i + 1}' : '${i + 1}o',
    );
    final circleValues = List.generate(9, (i) {
      final circle = i + 1;
      final maxSlots = prog == null
          ? 0
          : stats.maxSpellSlotsForCircle(
              circle,
              wisdomScore: wisdomScore,
            );
      return maxSlots > 0 ? '___ / $maxSlots' : '___';
    });

    final casterLevelText = prog == null
        ? (isEn ? 'Caster Level: -' : 'Nível de Conjuração: -')
        : (isEn
            ? 'Caster Level: ${prog.casterLevel}'
            : 'Nível de Conjuração: ${prog.casterLevel}');

    return [
      _buildPageSubHeader(
        title: isEn ? 'SPELL TOME' : 'TOMO DE MAGIA',
        character: character,
        raceName: raceName,
        className: className,
        isEn: isEn,
      ),
      pw.SizedBox(height: 8),
      _sectionTitle(
        isEn
            ? 'Spell Slots ($casterLevelText)'
            : 'Espaços de Magia ($casterLevelText)',
      ),
      _buildUniformGridTable(
        headers: circleHeaders,
        values: circleValues,
      ),
      pw.SizedBox(height: 8),
      _sectionTitle(isEn ? 'Registered Spells' : 'Magias Cadastradas'),
      _buildSpellTable(
        spells: spells,
        rowCount: _fixedSpellRows,
        isEn: isEn,
      ),
    ];
  }

  static List<pw.Widget> _buildSpellTomeOverflowPage({
    required Character character,
    required String raceName,
    required String className,
    required List<CharacterSpell> spells,
    required bool isEn,
  }) {
    return [
      _buildPageSubHeader(
        title: isEn ? 'SPELL TOME (CONT.)' : 'TOMO DE MAGIA (CONT.)',
        character: character,
        raceName: raceName,
        className: className,
        isEn: isEn,
      ),
      pw.SizedBox(height: 8),
      _sectionTitle(isEn ? 'Registered Spells' : 'Magias Cadastradas'),
      _buildSpellTable(
        spells: spells,
        rowCount: spells.length,
        isEn: isEn,
      ),
    ];
  }

  static pw.Widget _buildSpellTable({
    required List<CharacterSpell> spells,
    required int rowCount,
    required bool isEn,
  }) {
    pw.Widget cellText(
      String text, {
      bool bold = false,
      pw.TextAlign align = pw.TextAlign.left,
      double verticalPadding = 4.5,
    }) {
      return pw.Padding(
        padding: pw.EdgeInsets.symmetric(
          horizontal: 4,
          vertical: verticalPadding,
        ),
        child: pw.Align(
          alignment: switch (align) {
            pw.TextAlign.center => pw.Alignment.center,
            pw.TextAlign.right => pw.Alignment.centerRight,
            _ => pw.Alignment.centerLeft,
          },
          child: pw.Text(
            _pdfSafe(text),
            textAlign: align,
            maxLines: 2,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: _fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: _ink,
            ),
          ),
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      columnWidths: const {
        0: pw.FlexColumnWidth(0.65),
        1: pw.FlexColumnWidth(2.4),
        2: pw.FlexColumnWidth(0.75),
        3: pw.FlexColumnWidth(0.75),
        4: pw.FlexColumnWidth(4.1),
      },
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          children: [
            cellText(
              isEn ? 'Circ.' : 'Círc.',
              bold: true,
              align: pw.TextAlign.center,
              verticalPadding: 3,
            ),
            cellText(
              isEn ? 'Spell' : 'Magia',
              bold: true,
              verticalPadding: 3,
            ),
            cellText(
              'Mem.',
              bold: true,
              align: pw.TextAlign.center,
              verticalPadding: 3,
            ),
            cellText(
              isEn ? 'Cast' : 'Conj.',
              bold: true,
              align: pw.TextAlign.center,
              verticalPadding: 3,
            ),
            cellText(
              isEn ? 'Description' : 'Descrição',
              bold: true,
              verticalPadding: 3,
            ),
          ],
        ),
        ...List.generate(rowCount, (index) {
          if (index < spells.length) {
            final spell = spells[index];
            return pw.TableRow(
              children: [
                cellText('${spell.circle}', align: pw.TextAlign.center),
                cellText(spell.name, bold: true),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: _emptyCheckbox(),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: _emptyCheckbox(),
                ),
                cellText(spell.description),
              ],
            );
          }
          return pw.TableRow(
            children: [
              cellText(' ', align: pw.TextAlign.center),
              cellText(' '),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: _emptyCheckbox(),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: _emptyCheckbox(),
              ),
              cellText(' '),
            ],
          );
        }),
      ],
    );
  }

  /// Notes section with ruled horizontal lines for manual tabletop writing.
  static pw.Widget _buildRuledTextBlockSection(
    String title,
    String content, {
    required int lineCount,
  }) {
    final trimmed = content.trim();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(title),
        pw.Expanded(
          child: pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.fromLTRB(6, 2, 6, 2),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(color: _borderColor, width: 0.6),
                right: pw.BorderSide(color: _borderColor, width: 0.6),
                bottom: pw.BorderSide(color: _borderColor, width: 0.6),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                if (trimmed.isNotEmpty) ...[
                  pw.Text(
                    _pdfSafe(trimmed),
                    style: const pw.TextStyle(fontSize: _fontSize, color: _ink),
                  ),
                  pw.SizedBox(height: 2),
                ],
                ...List.generate(
                  lineCount,
                  (index) => pw.Expanded(
                    child: pw.Container(
                      width: double.infinity,
                      decoration: index == lineCount - 1
                          ? null
                          : const pw.BoxDecoration(
                              border: pw.Border(
                                bottom: pw.BorderSide(
                                  color: _borderColor,
                                  width: 0.35,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _emptyBox(String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(5),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          left: pw.BorderSide(color: _borderColor, width: 0.6),
          right: pw.BorderSide(color: _borderColor, width: 0.6),
          bottom: pw.BorderSide(color: _borderColor, width: 0.6),
        ),
      ),
      child: pw.Text(
        _pdfSafe(text),
        style: const pw.TextStyle(fontSize: _fontSize, color: _mutedText),
      ),
    );
  }
}