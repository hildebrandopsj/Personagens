import 'dart:io';

import 'package:adnd_manager/models/character/character.dart';
import 'package:adnd_manager/models/rules/rules.dart';
import 'package:adnd_manager/services/character_pdf_service.dart';
import 'package:adnd_manager/services/rules_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    final bytes = File(key).readAsBytesSync();
    return Future<ByteData>.value(ByteData.sublistView(bytes));
  }
}

void main() {
  late RulesBundle rules;

  setUpAll(() async {
    rules = await RulesRepository(bundle: _FileAssetBundle()).loadAll();
  });

  test('generates a valid non-empty A4 PDF in Portuguese and English', () async {
    const character = Character(
      id: 'pdf-1',
      name: 'Lyra Valen',
      raceId: 'Elf',
      classId: 'Mage',
      alignment: 'Neutro e Bom',
      level: 3,
      experience: 5000,
      maxHp: 11,
      currentHp: 11,
      baseArmorClass: 10,
      abilities: AbilityScores(
        strength: 10,
        dexterity: 16,
        constitution: 12,
        intelligence: 17,
        wisdom: 13,
        charisma: 14,
      ),
      inventory: [
        InventoryItem(name: 'Grimório', weightKg: 1.5, equipped: true),
        InventoryItem(name: 'Rações', quantity: 5, weightKg: 0.5),
      ],
      spells: [
        CharacterSpell(
          name: 'Mísseis Mágicos',
          circle: 1,
          memorized: true,
          description: 'Projéteis de energia arcana.',
        ),
      ],
      proficiencies: [
        ProficiencyEntry(
          name: 'Conhecimento Arcano',
          ability: 'intelligence',
          description: 'Identifica escolas mágicas.',
        ),
      ],
      weaponProficiencies: ['Adaga', 'Cajado'],
    );

    final ptBytes = await CharacterPdfService.generateA4Sheet(
      character: character,
      rules: rules,
      languageCode: 'pt',
    );
    final enBytes = await CharacterPdfService.generateA4Sheet(
      character: character,
      rules: rules,
      languageCode: 'en',
    );

    expect(ptBytes, isNotEmpty);
    expect(String.fromCharCodes(ptBytes.take(5)), '%PDF-');
    expect(enBytes, isNotEmpty);
    expect(String.fromCharCodes(enBytes.take(5)), '%PDF-');
  });
}
