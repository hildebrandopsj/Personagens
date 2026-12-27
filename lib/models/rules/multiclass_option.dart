import 'rules.dart';

/// Describes an AD&D 2e multiclass combination available to a race.
class MulticlassOption {
  /// The encoded identifier using [prefix], such as `mc:Fighter+Mage`.
  final String id;

  /// The canonical identifiers of the component classes.
  final List<String> classIds;

  /// The Portuguese display label.
  final String labelPt;

  /// The English display label.
  final String labelEn;

  /// Optional Portuguese rules note for this combination.
  final String? notePt;

  /// Optional English rules note for this combination.
  final String? noteEn;

  /// Creates a [MulticlassOption].
  const MulticlassOption({
    required this.id,
    required this.classIds,
    required this.labelPt,
    required this.labelEn,
    this.notePt,
    this.noteEn,
  });

  /// Returns the display label matching [languageCode].
  String localizedLabel(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? labelEn : labelPt;

  /// Returns the optional rules note matching [languageCode].
  String? localizedNote(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? noteEn : notePt;

  /// The prefix used to identify encoded multiclass IDs.
  static const String prefix = 'mc:';

  /// Whether [classId] starts with the multiclass [prefix].
  static bool isMulticlassId(String classId) => classId.startsWith(prefix);

  /// Parses component class IDs from [classId].
  ///
  /// Strips [prefix] if present and splits on `/`, `+`, `,`, or `&`,
  /// trimming empty tokens.
  static List<String> parseClassIds(String classId) {
    final raw =
        isMulticlassId(classId) ? classId.substring(prefix.length) : classId;
    return raw
        .split(RegExp(r'[/+,&]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Encodes a list of component class [ids] using [prefix].
  static String encodeClassIds(List<String> ids) => '$prefix${ids.join('+')}';
}

/// Static catalog of allowed AD&D 2e multiclass options grouped by race.
class MulticlassCatalog {
  static const Map<String, List<MulticlassOption>> byRaceId = {
    'dwarf': [
      MulticlassOption(
        id: 'mc:Fighter+Thief',
        classIds: ['Fighter', 'Thief'],
        labelPt: 'Guerreiro/Ladrão',
        labelEn: 'Fighter/Thief',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Cleric',
        classIds: ['Fighter', 'Cleric'],
        labelPt: 'Guerreiro/Clérigo',
        labelEn: 'Fighter/Cleric',
      ),
    ],
    'halfling': [
      MulticlassOption(
        id: 'mc:Fighter+Thief',
        classIds: ['Fighter', 'Thief'],
        labelPt: 'Guerreiro/Ladrão',
        labelEn: 'Fighter/Thief',
      ),
    ],
    'elf': [
      MulticlassOption(
        id: 'mc:Fighter+Mage',
        classIds: ['Fighter', 'Mage'],
        labelPt: 'Guerreiro/Mago',
        labelEn: 'Fighter/Mage',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Thief',
        classIds: ['Fighter', 'Thief'],
        labelPt: 'Guerreiro/Ladrão',
        labelEn: 'Fighter/Thief',
      ),
      MulticlassOption(
        id: 'mc:Mage+Thief',
        classIds: ['Mage', 'Thief'],
        labelPt: 'Mago/Ladrão',
        labelEn: 'Mage/Thief',
      ),
    ],
    'half_elf': [
      MulticlassOption(
        id: 'mc:Fighter+Cleric',
        classIds: ['Fighter', 'Cleric'],
        labelPt: 'Guerreiro/Clérigo',
        labelEn: 'Fighter/Cleric',
        notePt: 'Também pode ser Druida no lugar de Clérigo',
        noteEn: 'May also be Druid instead of Cleric',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Druid',
        classIds: ['Fighter', 'Druid'],
        labelPt: 'Guerreiro/Druida',
        labelEn: 'Fighter/Druid',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Thief',
        classIds: ['Fighter', 'Thief'],
        labelPt: 'Guerreiro/Ladrão',
        labelEn: 'Fighter/Thief',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Mage',
        classIds: ['Fighter', 'Mage'],
        labelPt: 'Guerreiro/Mago',
        labelEn: 'Fighter/Mage',
      ),
      MulticlassOption(
        id: 'mc:Cleric+Ranger',
        classIds: ['Cleric', 'Ranger'],
        labelPt: 'Clérigo/Ranger',
        labelEn: 'Cleric/Ranger',
      ),
      MulticlassOption(
        id: 'mc:Cleric+Mage',
        classIds: ['Cleric', 'Mage'],
        labelPt: 'Clérigo/Mago',
        labelEn: 'Cleric/Mage',
      ),
      MulticlassOption(
        id: 'mc:Thief+Mage',
        classIds: ['Thief', 'Mage'],
        labelPt: 'Ladrão/Mago',
        labelEn: 'Thief/Mage',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Mage+Cleric',
        classIds: ['Fighter', 'Mage', 'Cleric'],
        labelPt: 'Guerreiro/Mago/Clérigo',
        labelEn: 'Fighter/Mage/Cleric',
        notePt: 'Também pode ser Druida no lugar de Clérigo',
        noteEn: 'May also be Druid instead of Cleric',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Mage+Druid',
        classIds: ['Fighter', 'Mage', 'Druid'],
        labelPt: 'Guerreiro/Mago/Druida',
        labelEn: 'Fighter/Mage/Druid',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Mage+Thief',
        classIds: ['Fighter', 'Mage', 'Thief'],
        labelPt: 'Guerreiro/Mago/Ladrão',
        labelEn: 'Fighter/Mage/Thief',
      ),
    ],
    'gnome': [
      MulticlassOption(
        id: 'mc:Fighter+Cleric',
        classIds: ['Fighter', 'Cleric'],
        labelPt: 'Guerreiro/Clérigo',
        labelEn: 'Fighter/Cleric',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Illusionist',
        classIds: ['Fighter', 'Illusionist'],
        labelPt: 'Guerreiro/Ilusionista',
        labelEn: 'Fighter/Illusionist',
      ),
      MulticlassOption(
        id: 'mc:Fighter+Thief',
        classIds: ['Fighter', 'Thief'],
        labelPt: 'Guerreiro/Ladrão',
        labelEn: 'Fighter/Thief',
      ),
      MulticlassOption(
        id: 'mc:Cleric+Illusionist',
        classIds: ['Cleric', 'Illusionist'],
        labelPt: 'Clérigo/Ilusionista',
        labelEn: 'Cleric/Illusionist',
      ),
      MulticlassOption(
        id: 'mc:Cleric+Thief',
        classIds: ['Cleric', 'Thief'],
        labelPt: 'Clérigo/Ladrão',
        labelEn: 'Cleric/Thief',
      ),
      MulticlassOption(
        id: 'mc:Illusionist+Thief',
        classIds: ['Illusionist', 'Thief'],
        labelPt: 'Ilusionista/Ladrão',
        labelEn: 'Illusionist/Thief',
      ),
    ],
  };

  static List<MulticlassOption> optionsForRace(String raceId) {
    final normalized =
        raceId.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    return byRaceId[normalized] ?? const [];
  }

  static MulticlassOption? findById(String id) {
    for (final list in byRaceId.values) {
      for (final opt in list) {
        if (opt.id == id) return opt;
      }
    }
    return null;
  }

  static String formatClassIds(
    List<String> classIds,
    Map<String, ClassRule> classes,
    String lang,
  ) {
    return classIds
        .map((id) => classes[id]?.localizedName(lang) ?? id)
        .join('/');
  }
}