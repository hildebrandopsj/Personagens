import 'dart:io';

import 'package:adnd_manager/main.dart';
import 'package:adnd_manager/providers/characters_roster_provider.dart';
import 'package:adnd_manager/providers/rules_providers.dart';
import 'package:adnd_manager/services/character_storage.dart';
import 'package:adnd_manager/services/rules_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SyncFileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    final bytes = File(key).readAsBytesSync();
    return Future<ByteData>.value(ByteData.sublistView(bytes));
  }
}

void main() {
  testWidgets('Loads rules, displays roster, and opens character sheet', (
    WidgetTester tester,
  ) async {
    final repo = RulesRepository(bundle: _SyncFileAssetBundle());
    final storage = InMemoryCharacterStorage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          rulesRepositoryProvider.overrideWithValue(repo),
          characterStorageProvider.overrideWithValue(storage),
        ],
        child: const AdndManagerApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Personagens'), findsOneWidget);
    expect(find.text('Lyra Valen'), findsOneWidget);

    await tester.tap(find.text('Lyra Valen'));
    await tester.pumpAndSettle();

    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Perícias'), findsOneWidget);
    expect(find.text('Magia'), findsOneWidget);
    expect(find.text('Inventário'), findsOneWidget);
  });
}
