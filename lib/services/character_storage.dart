import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/character/character.dart';

/// Persistence contract for saving and loading the character roster.
abstract interface class CharacterStorage {
  Future<List<Character>> loadCharacters();
  Future<void> saveCharacters(List<Character> characters);
}

/// Cross-platform persistence backed by [SharedPreferencesAsync] (Android, Windows, etc.).
class SharedPrefsCharacterStorage implements CharacterStorage {
  static const String _storageKey = 'adnd_characters_v1';

  final SharedPreferencesAsync _prefs;

  SharedPrefsCharacterStorage({SharedPreferencesAsync? prefs})
      : _prefs = prefs ?? SharedPreferencesAsync();

  @override
  Future<List<Character>> loadCharacters() async {
    final raw = await _prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) return const [];
    return decoded
        .map((e) => Character.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> saveCharacters(List<Character> characters) async {
    final encoded = jsonEncode(
      characters.map((c) => c.toJson()).toList(growable: false),
    );
    await _prefs.setString(_storageKey, encoded);
  }
}

/// Simple in-memory [CharacterStorage] useful for tests and previews.
class InMemoryCharacterStorage implements CharacterStorage {
  List<Character> _items;

  InMemoryCharacterStorage([List<Character> initial = const []])
      : _items = List<Character>.from(initial);

  @override
  Future<List<Character>> loadCharacters() async =>
      List<Character>.unmodifiable(_items);

  @override
  Future<void> saveCharacters(List<Character> characters) async {
    _items = List<Character>.from(characters);
  }
}
