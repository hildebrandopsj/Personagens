import 'package:flutter_test/flutter_test.dart';
import 'package:adnd_manager/models/rules/racial_abilities_catalog.dart';

void main() {
  tearDown(() {
    RacialAbilitiesCatalog.clear();
  });

  test('ignora chaves de metadados e carrega habilidades por raça', () {
    const sampleJson = '''
{
  "_comment": "Regras de formação",
  "_version": 1,
  "races": {
    "_meta": [{"id": "ignored"}],
    "dwarf": [
      {
        "id": "infravision",
        "namePt": "Infravisão",
        "nameEn": "Infravision",
        "descriptionPt": "Até 18 m.",
        "descriptionEn": "Up to 60 ft.",
        "scenarios": ["core"]
      }
    ],
    "human": [
      {
        "id": "versatility",
        "namePt": "Versatilidade",
        "nameEn": "Versatility",
        "descriptionPt": "Sem restrições.",
        "descriptionEn": "No restrictions."
      }
    ]
  }
}
''';

    RacialAbilitiesCatalog.configureFromJsonString(sampleJson);

    expect(RacialAbilitiesCatalog.isLoaded, isTrue);
    expect(RacialAbilitiesCatalog.forRaceId('anão').length, 1);
    expect(RacialAbilitiesCatalog.forRaceId('DWARF').first.id, 'infravision');
    expect(
      RacialAbilitiesCatalog.formattedLinesForRace(
        raceId: 'human',
        isEn: false,
      ),
      ['Versatilidade: Sem restrições.'],
    );
  });

  test('filtra habilidades por scenarioId quando informado', () {
    const sampleJson = '''
{
  "races": {
    "elf": [
      {
        "id": "core_only",
        "namePt": "Base",
        "nameEn": "Core",
        "descriptionPt": "Desc",
        "descriptionEn": "Desc",
        "scenarios": ["core"]
      },
      {
        "id": "all_scenarios",
        "namePt": "Global",
        "nameEn": "Global",
        "descriptionPt": "Desc",
        "descriptionEn": "Desc"
      }
    ]
  }
}
''';

    RacialAbilitiesCatalog.configureFromJsonString(sampleJson);

    final darkSunIds = RacialAbilitiesCatalog.forRaceId(
      'elf',
      scenarioId: 'dark_sun',
    ).map((a) => a.id).toList();

    expect(darkSunIds, ['all_scenarios']);
  });
}