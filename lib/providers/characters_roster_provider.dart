import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/character/character.dart';
import '../services/character_calculator.dart';
import '../services/character_storage.dart';
import 'character_providers.dart';

/// Persistence backend provider (override with [InMemoryCharacterStorage] in tests).
final characterStorageProvider = Provider<CharacterStorage>(
  (ref) => SharedPrefsCharacterStorage(),
);

/// Manages the persisted list of characters shown on the home screen.
class CharactersRosterNotifier extends AsyncNotifier<List<Character>> {
  @override
  Future<List<Character>> build() async {
    final storage = ref.watch(characterStorageProvider);
    final loaded = await storage.loadCharacters();
    if (loaded.isNotEmpty) return loaded;

    // Seed with the starter character on first launch so the roster isn't blank.
    final starter = ref.read(characterProvider);
    await storage.saveCharacters([starter]);
    return [starter];
  }

  Future<void> _persist(List<Character> next) async {
    await ref.read(characterStorageProvider).saveCharacters(next);
    state = AsyncData(List<Character>.unmodifiable(next));
  }

  /// Returns true if [character] differs from the persisted roster snapshot
  /// (or is not yet present in the roster).
  bool hasUnsavedChanges(Character character) {
    final savedList = state.value;
    if (savedList == null) return true;

    Character? saved;
    for (final item in savedList) {
      if (item.id == character.id) {
        saved = item;
        break;
      }
    }
    if (saved == null) return true;

    return jsonEncode(saved.toJson()) != jsonEncode(character.toJson());
  }

  Future<void> saveCharacter(Character character) async {
    final current = List<Character>.from(state.value ?? await future);
    final index = current.indexWhere((c) => c.id == character.id);
    if (index == -1) {
      current.add(character);
    } else {
      current[index] = character;
    }
    await _persist(current);
  }

  /// Persists the currently active character (including manual XP/level adjustments).
  Future<void> persistActiveCharacter() async {
    final active = ref.read(characterProvider);
    await saveCharacter(active);
  }

  String _normalizeClassId(String rawClassId) {
    final parts = rawClassId
        .split(RegExp(r'[/+,&]+'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return rawClassId.trim();
    return parts.join('/');
  }

  Future<Character> createCharacter({
    required String name,
    required String raceId,
    required String classId,
    List<String>? multiclassIds,
    Iterable<int>? initialRolledDice,
    int constitutionBonus = 0,
    String gender = 'male',
    String alignment = '',
    int maxHp = 0,
  }) async {
    final resolvedClassId = (multiclassIds != null && multiclassIds.length > 1)
        ? multiclassIds
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .join('/')
        : _normalizeClassId(classId);

    final computedHp = (initialRolledDice != null && initialRolledDice.isNotEmpty)
        ? DerivedCharacterStats.initialMulticlassHp(
            rolledDice: initialRolledDice,
            constitutionBonus: constitutionBonus,
          )
        : (maxHp < 0 ? 0 : maxHp);

    final newId = 'char-${DateTime.now().microsecondsSinceEpoch}';
    final created = Character(
      id: newId,
      name: name.trim(),
      raceId: raceId,
      classId: resolvedClassId,
      gender: gender,
      alignment: alignment.trim(),
      maxHp: computedHp,
      currentHp: computedHp,
      abilities: const AbilityScores(
        strength: 10,
        dexterity: 10,
        constitution: 10,
        intelligence: 10,
        wisdom: 10,
        charisma: 10,
      ),
    );
    await saveCharacter(created);
    return created;
  }

  Future<Character> duplicateCharacter(
    Character source, {
    String copySuffix = '(Cópia)',
  }) async {
    final copy = source.copyWith(
      id: 'char-${DateTime.now().microsecondsSinceEpoch}',
      name: '${source.name} $copySuffix'.trim(),
    );
    await saveCharacter(copy);
    return copy;
  }

  Future<void> deleteCharacter(String id) async {
    final current = (state.value ?? await future)
        .where((c) => c.id != id)
        .toList(growable: false);
    await _persist(current);
  }

  String exportToJson(Character character) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(character.toJson());
  }

  Future<Character> importFromJson(String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('JSON inválido: esperado um objeto.');
    }
    final parsed = Character.fromJson(decoded);
    final normalized = parsed.copyWith(
      classId: _normalizeClassId(parsed.classId),
    );
    final current = state.value ?? await future;
    final needsNewId = current.any((c) => c.id == normalized.id);
    final toSave = needsNewId
        ? normalized.copyWith(
            id: 'char-${DateTime.now().microsecondsSinceEpoch}',
          )
        : normalized;
    await saveCharacter(toSave);
    return toSave;
  }
}

final charactersRosterProvider =
    AsyncNotifierProvider<CharactersRosterNotifier, List<Character>>(
  CharactersRosterNotifier.new,
);