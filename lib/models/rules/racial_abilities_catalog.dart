import 'dart:convert';

import 'package:flutter/services.dart';

/// Represents a single special racial trait loaded from JSON.
class RacialAbility {
  /// Creates a [RacialAbility] with localized names and descriptions.
  const RacialAbility({
    required this.namePt,
    required this.nameEn,
    required this.descriptionPt,
    required this.descriptionEn,
    this.id = '',
    this.scenarios = const [],
  });

  /// Optional stable identifier for this trait.
  final String id;

  /// The Portuguese trait name.
  final String namePt;

  /// The English trait name.
  final String nameEn;

  /// The Portuguese trait description.
  final String descriptionPt;

  /// The English trait description.
  final String descriptionEn;

  /// Optional campaign scenario IDs restricting where this trait applies.
  final List<String> scenarios;

  /// Returns the trait name in English when [isEn] is `true`, otherwise Portuguese.
  String localizedName(bool isEn) => isEn ? nameEn : namePt;

  /// Returns the trait description in English when [isEn] is `true`, otherwise Portuguese.
  String localizedDescription(bool isEn) => isEn ? descriptionEn : descriptionPt;

  /// Whether this trait is available in [scenarioId].
  ///
  /// Returns `true` when [scenarioId] is `null`, empty, or when [scenarios]
  /// is unrestricted.
  bool isAvailableInScenario(String? scenarioId) {
    if (scenarioId == null || scenarioId.trim().isEmpty) return true;
    if (scenarios.isEmpty) return true;
    return scenarios.contains(scenarioId);
  }

  /// Creates a [RacialAbility] from a decoded JSON object.
  factory RacialAbility.fromJson(Map<String, dynamic> json) {
    final rawScenarios = json['scenarios'];
    final scenarios = rawScenarios is List
        ? rawScenarios.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return RacialAbility(
      id: (json['id'] as String? ?? '').trim(),
      namePt: (json['namePt'] as String? ?? '').trim(),
      nameEn: (json['nameEn'] as String? ?? '').trim(),
      descriptionPt: (json['descriptionPt'] as String? ?? '').trim(),
      descriptionEn: (json['descriptionEn'] as String? ?? '').trim(),
      scenarios: scenarios,
    );
  }
}

/// In-memory catalog of special racial abilities backed by JSON.
class RacialAbilitiesCatalog {
  /// Default asset path for the bundled racial abilities JSON file.
  static const String defaultAssetPath = 'assets/data/racial_abilities.json';

  static const Map<String, String> _aliases = {
    'halfelf': 'half_elf',
    'meio_elfo': 'half_elf',
    'half_elf': 'half_elf',
    'anão': 'dwarf',
    'anao': 'dwarf',
    'dwarf': 'dwarf',
    'elfo': 'elf',
    'elf': 'elf',
    'gnomo': 'gnome',
    'gnome': 'gnome',
    'halfling': 'halfling',
    'pequeno': 'halfling',
    'humano': 'human',
    'human': 'human',
  };

  static Map<String, List<RacialAbility>> _byRaceId = const {};
  static bool _isLoaded = false;
  static Future<void>? _inflightLoad;

  /// Whether the catalog has already been loaded into memory.
  static bool get isLoaded => _isLoaded;

  static String _normalizeRaceKey(String raceId) {
    final normalized = raceId
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s\-/]+'), '_');
    return _aliases[normalized] ?? normalized;
  }

  /// Parses [rawJson] and replaces the in-memory racial abilities map.
  ///
  /// Throws a [FormatException] if the root value is not a JSON object or
  /// lacks a `races` map.
  static void configureFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('JSON inválido: esperado um objeto raiz.');
    }

    final racesNode = decoded['races'];
    if (racesNode is! Map<String, dynamic>) {
      throw const FormatException('JSON inválido: campo "races" ausente.');
    }

    final parsed = <String, List<RacialAbility>>{};
    racesNode.forEach((key, value) {
      if (key.startsWith('_') || value is! List) return;

      final normalizedKey = _normalizeRaceKey(key);
      final abilities = <RacialAbility>[];
      for (final item in value) {
        if (item is Map) {
          abilities.add(
            RacialAbility.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
      parsed[normalizedKey] = List<RacialAbility>.unmodifiable(abilities);
    });

    _byRaceId = Map<String, List<RacialAbility>>.unmodifiable(parsed);
    _isLoaded = true;
  }

  /// Clears the cached racial abilities map and marks the catalog unloaded.
  static void clear() {
    _byRaceId = const {};
    _isLoaded = false;
  }

  /// Loads racial abilities from [assetPath] using [bundle] or `rootBundle`.
  ///
  /// Reuses the cached data unless [forceReload] is `true`.
  static Future<void> loadFromAsset({
    AssetBundle? bundle,
    String assetPath = defaultAssetPath,
    bool forceReload = false,
  }) async {
    if (!forceReload && _isLoaded) return;
    if (!forceReload && _inflightLoad != null) {
      await _inflightLoad;
      return;
    }

    final future = () async {
      try {
        final targetBundle = bundle ?? rootBundle;
        final rawJson = await targetBundle.loadString(assetPath);
        configureFromJsonString(rawJson);
      } finally {
        _inflightLoad = null;
      }
    }();

    _inflightLoad = future;
    await future;
  }

  /// Returns the abilities registered for [raceId], optionally filtered by [scenarioId].
  ///
  /// Falls back to `human` entries when [raceId] is not explicitly registered.
  static List<RacialAbility> forRaceId(
    String raceId, {
    String? scenarioId,
  }) {
    final key = _normalizeRaceKey(raceId);
    final abilities = _byRaceId[key] ?? _byRaceId['human'] ?? const [];

    if (scenarioId == null || scenarioId.trim().isEmpty) {
      return abilities;
    }

    return abilities
        .where((a) => a.isAvailableInScenario(scenarioId))
        .toList(growable: false);
  }

  /// Formats racial abilities for [raceId] as localized `Name: Description` lines.
  static List<String> formattedLinesForRace({
    required String raceId,
    required bool isEn,
    String? classId,
    String? scenarioId,
  }) {
    return forRaceId(raceId, scenarioId: scenarioId)
        .map((a) => '${a.localizedName(isEn)}: ${a.localizedDescription(isEn)}')
        .toList();
  }
}