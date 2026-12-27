# Tabelas e Estrutura de Dados (JSON)

Todas as tabelas de regras do AD&D 2e ficam em `assets/data/` e são carregadas pelo `RulesRepository` (e pelo `RacialAbilitiesCatalog` para habilidades raciais).

---

## Catálogo de Arquivos (`assets/data/`)

| Arquivo JSON | Modelo Dart | Conteúdo |
| :--- | :--- | :--- |
| `strength.json` | `StrengthEntry` | Tabela de Força (1–25 e `18/01`–`18/00`): acerto, dano, carga, abrir portas, dobrar barras. |
| `dexterity.json` | `DexterityEntry` | Tabela de Destreza (1–25): reação, ataque à distância, ajuste defensivo (CA). |
| `constitution.json` | `ConstitutionEntry` | Tabela de Constituição (1–25): ajuste de PV (normal e guerreiro), colapso, ressurreição, veneno, regeneração, dado mínimo. |
| `intelligence.json` | `IntelligenceEntry` | Tabela de Inteligência (1–25): nº de línguas (bônus em perícias gerais), círculo máximo, chance de aprender, máx./círculo, imunidade a ilusão. |
| `wisdom.json` | `WisdomEntry` | Tabela de Sabedoria (1–25): defesa contra magia, magias extras de sacerdote, chance de falha, imunidades. |
| `charisma.json` | `CharismaEntry` | Tabela de Carisma (1–25): máx. de aliados, lealdade, reação. |
| `races.json` | `RaceRule` | 6 raças base (`Dwarf`, `Elf`, `Gnome`, `Half-Elf`, `Halfling`, `Human`): limites, modificadores, idade, altura, peso e movimentação (Tabela 64). |
| `classes.json` | `ClassRule` | 9 classes (`Fighter`, `Paladin`, `Ranger`, `Mage`, `Specialist`, `Cleric`, `Druid`, `Thief`, `Bard`): progressão de XP, DV, TAC0, BBA, magias, ataques/rodada (Tabelas 15 e 35) e talentos de Ranger. |
| `saving_throws.json` | `SavingThrowTable` | Faixas de salvaguardas para `Priest`, `Rogue`, `Warrior`, `Wizard`. |
| `followers.json` | `FollowersTable` | Tabelas de seguidores para Guerreiro (Tabela 16) e Ranger (Tabela 19). |
| `turn_undead.json` | `TurnUndeadTable` | Tabela de Poder da Fé para Clérigos e Paladinos. |
| `thief_skills.json` | `ThiefSkillsTable` | Talentos de Ladrão e Bardo, ajustes raciais (Tab. 27), Destreza (Tab. 28), armadura (Tab. 29) e regra de pontos (`points_rule`). |
| `proficiencies.json` | `ProficiencyCatalog` | Perícias não relacionadas a armas por grupo (`General`, `Priest`, `Warrior`, `Wizard`, `Rogue`), sobreposição de classes (Tab. 38) e slots iniciais/progressão. |
| `specialist_schools.json` | `SpecialistSchoolRule` | As 8 escolas de especialização arcana, raças permitidas, atributo mínimo e escolas opostas (Tab. 22). |
| `weapons.json` | `WeaponEntry` | Catálogo de armas (custo, peso, tamanho, tipo, fator de velocidade, dano P-M e G). |
| `armors.json` | `ArmorEntry` | Armaduras, elmos e escudos com CA base e modificadores. |
| `equipment.json` | `EquipmentCatalog` | Equipamentos variados, animais, conjuntos e peças de vestuário. |
| `starting_wealth.json` | `StartingWealthTable` | Capital inicial por grupo de classe (Tabela 43). |
| `encumbrance_movement.json` | `EncumbranceMovementTable` | Taxa de movimentação modificada pela carga (Tabela 48). |
| `spells.json` | `SpellCatalog` | Catálogo de magias **arcanas** e **divinas**. |
| `racial_abilities.json` | `RacialAbilitiesCatalog` | Habilidades raciais bilíngues (PT/EN) com suporte opcional a filtros por cenário (`scenarios`). |

---

## Como Adicionar Magias Manualmente (`assets/data/spells.json`)

O arquivo possui duas listas principais: `arcane` e `divine`.

```json
{
  "arcane": [
    {
      "id": "magic_missile",
      "name_pt": "Mísseis Mágicos",
      "name_en": "Magic Missile",
      "circle": 1,
      "school": "Evocação",
      "description_pt": "Dispara projéteis de energia arcana que acertam automaticamente.",
      "description_en": "Launches bolts of arcane energy that strike automatically."
    }
  ],
  "divine": [
    {
      "id": "cure_light_wounds",
      "name_pt": "Curar Ferimentos Leves",
      "name_en": "Cure Light Wounds",
      "circle": 1,
      "sphere": "Cura",
      "reversible": true,
      "description_pt": "Cura 1d8 pontos de vida.",
      "description_en": "Heals 1d8 hit points."
    }
  ]
}
```

---

## Regra de Pontos de Talentos (`assets/data/thief_skills.json`)

O campo `points_rule` controla dinamicamente o orçamento total distribuível na interface e em `CharacterNotifier.updateThiefSkillPoints`:

```json
"points_rule": {
  "Thief": { "initial_points": 60, "per_level": 30 },
  "Bard": { "initial_points": 20, "per_level": 15 }
}
```

---

## Riqueza Inicial (`assets/data/starting_wealth.json`)

Cada grupo define `formula`, `multiplier`, `display` e `note` opcional:

```json
"Warrior": {
  "name_pt": "Guerreiro",
  "name_en": "Warrior",
  "formula": "5d4",
  "multiplier": 10,
  "display": "5d4 x 10 po"
}
```

Para personagens multiclasse, `CharacterNotifier.rollStartingGold()` seleciona a regra de maior média esperada (`StartingWealthRule.averageGold`).
