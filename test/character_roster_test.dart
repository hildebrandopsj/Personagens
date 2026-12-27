import 'package:adnd_manager/providers/characters_roster_provider.dart';
import 'package:adnd_manager/services/character_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates, duplicates, exports, imports, and deletes characters', () async {
    final storage = InMemoryCharacterStorage();
    final container = ProviderContainer(
      overrides: [
        characterStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);

    // Wait for initial roster seed (Lyra Valen).
    final initial = await container.read(charactersRosterProvider.future);
    expect(initial, hasLength(1));

    final notifier = container.read(charactersRosterProvider.notifier);

    final created = await notifier.createCharacter(
      name: 'Thorin',
      raceId: 'Dwarf',
      classId: 'Fighter',
      maxHp: 12,
    );
    expect(created.name, 'Thorin');
    expect(container.read(charactersRosterProvider).value, hasLength(2));

    final duplicated = await notifier.duplicateCharacter(created);
    expect(duplicated.id, isNot(created.id));
    expect(container.read(charactersRosterProvider).value, hasLength(3));

    final exportedJson = notifier.exportToJson(created);
    final imported = await notifier.importFromJson(exportedJson);
    expect(imported.name, 'Thorin');
    expect(imported.id, isNot(created.id));
    expect(container.read(charactersRosterProvider).value, hasLength(4));

    await notifier.deleteCharacter(duplicated.id);
    expect(container.read(charactersRosterProvider).value, hasLength(3));
  });
}
