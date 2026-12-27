# Arquitetura do Software

O projeto `adnd_manager` segue uma arquitetura em camadas orientada a estado reativo com **Riverpod 3**, separando claramente dados estáticos de regras (JSON), estado do personagem, cálculos puros e interface Flutter.

---

## Visão Geral em Camadas

```mermaid
flowchart TD
    UI["UI Layer (lib/ui/)"] --> Providers["Providers Layer (lib/providers/)"]
    Providers --> Services["Services Layer (lib/services/)"]
    Services --> Models["Models Layer (lib/models/)"]
    Services --> Assets["Assets JSON (assets/data/)"]
    Providers --> Storage["SharedPreferences (CharacterStorage)"]
    UI --> L10n["Localização (lib/l10n/)"]
```

---

## Descrição de Cada Camada

### 1. `lib/core/constants/`
- `asset_paths.dart`: centraliza os caminhos dos arquivos JSON em `assets/data/`.

### 2. `lib/models/`
- **`character/character.dart`**: modelos imutáveis serializáveis (`fromJson`/`toJson`) para:
  - `Character` (identidade, bio, raça, classe, nível, XP, PV, histórico de rolagens de PV por nível, CA base, moedas, rações/água, perícias, armas especializadas, munição, magias, inventário, talentos de ladrão e escola especialista).
  - `AbilityScores` (valores **base** dos 6 atributos + `exceptionalStrength`).
  - `InventoryItem`, `CharacterSpell`, `ProficiencyEntry`.
- **`rules/`**: modelos fortemente tipados para todas as tabelas de regras:
  - `rules.dart` (barrel export) e `rules_bundle.dart` (`RulesBundle`).
  - `ability_tables.dart`, `race_rule.dart`, `class_rule.dart`, `saving_throw_table.dart`, `followers_table.dart`, `turn_undead_table.dart`, `thief_skills_table.dart`.
  - `weapon_entry.dart`, `armor_entry.dart`, `equipment_entry.dart`, `proficiency_catalog.dart`, `specialist_school.dart`, `spell_entry.dart`, `starting_wealth_table.dart`, `encumbrance_movement_table.dart`.
  - `multiclass_option.dart` (`MulticlassOption`, `MulticlassCatalog`, parser unificado `RegExp(r'[/+,&]+')`).
  - `racial_abilities_catalog.dart` (`RacialAbilitiesCatalog` carregado de `assets/data/racial_abilities.json`).

### 3. `lib/services/`
Serviços puros e desacoplados da UI:
- **`rules_repository.dart`**: carrega e faz cache de todos os JSONs via `AssetBundle` injetável (expondo o getter `bundle` para catálogos auxiliares como `RacialAbilitiesCatalog` e facilitando testes offline).
- **`character_calculator.dart`**: calcula o snapshot imutável `DerivedCharacterStats` a partir de `Character` + `RulesBundle`:
  - Aplica modificadores raciais **dinamicamente** em `effectiveAbilities`.
  - Resolve classes simples e multiclasses (incluindo alias `illusionist` → `Specialist`).
  - Calcula `baseThac0`, `baseBab`, melhores salvaguardas, slots de perícias (incluindo `bonusLanguageSlots`), uso de 2 slots para armas especializadas de `Fighter` puro, CA efetiva, carga e movimentação.
- **`progression_service.dart`**: avalia ganhos de XP, subidas de nível, slots ganhos (`initial + ((level - 1) ~/ everyLevels)`) e gera `LevelUpReport` com lembretes.
- **`multiclass_xp_service.dart`**: divide XP entre classes componentes, calcula progresso individual por classe e identifica deltas de nível.
- **`combat_calculator.dart`**: matriz de acerto (`CA 10` a `-10`) e cálculo de CA no padrão AD&D 2e.
- **`ability_generator.dart`**: implementa os 5 métodos clássicos de rolagem de atributos e `1d100` para Força extraordinária.
- **`dice_roller.dart`**: parser e rolador determinístico (`NdS+M`, `NdS-M`, `dS`, `rollDie`, `checkAgainst`).
- **`character_storage.dart`**: abstração de persistência (`SharedPreferences` em produção e `InMemoryCharacterStorage` em testes).
- **`character_pdf_service.dart`** e **`racial_abilities_pdf_section.dart`**: geração de ficha completa em **PDF A4** (PT/EN).

### 4. `lib/providers/` (Riverpod 3)
- **`rules_providers.dart`**: `rulesRepositoryProvider` e `rulesBundleProvider` (também recarrega `RacialAbilitiesCatalog` usando `repository.bundle`).
- **`character_providers.dart`**: `diceRollerProvider`, `characterProvider` (`CharacterNotifier`) e `derivedStatsProvider`.
- **`characters_roster_provider.dart`**: gerencia a lista persistida de personagens (criar, salvar, alternar ativo, exportar, excluir).
- **`locale_provider.dart`**: controla o idioma ativo (`pt` / `en`).
- **`roll_log_provider.dart`**: mantém o histórico recente de rolagens exibido no app.

### 5. `lib/ui/`
- **`app_shell.dart`**: estrutura principal com barra de abas, ações de idioma, rolador de dados e pré-visualização de PDF.
- **`character_roster_page.dart`**: tela inicial de gerenciamento de personagens.
- **`pdf_preview_page.dart`**: pré-visualização e impressão/compartilhamento do PDF A4.
- **`tabs/`**:
  - `stats_tab.dart`: identidade, características físicas, atributos, XP/nível, salvaguardas, habilidades raciais e escola especialista.
  - `skills_combat_tab.dart`: perícias com armas, especialização (somente `Fighter`), ataques/rodada (Tabela 35), perícias gerais, Poder da Fé e talentos de Ladrão/Bardo.
  - `magic_tab.dart`: espaços de magia por círculo, memorização, descanso e adição por tradição/manual.
  - `inventory_tab.dart`: armas, armaduras, escudos, equipamentos, moedas, suprimentos, carga e movimentação.
- **`widgets/`**:
  - `ability_roller_dialog.dart`, `ability_detail_dialog.dart`, `add_proficiency_dialog.dart`, `catalog_pickers.dart`, `character_bio_cards.dart`, `class_xp_awards_sheet.dart`, `dice_roller_sheet.dart`, `multiclass_xp_section.dart`, `racial_abilities_card.dart`.

---

## Fluxo de Atributos e Modificadores Raciais

1. `AbilityRollerDialog` rola os valores e exibe uma prévia com ou sem modificador racial.
2. Ao clicar em **Aplicar**, são salvos apenas os **valores base (rolados)** em `character.abilities`.
3. `DerivedCharacterStats.compute` aplica `race.modifierFor(...)` dinamicamente para gerar `effectiveAbilities`.
4. Toda a lógica derivada (bônus de Força/Destreza/Constituição/Inteligência/Sabedoria/Carisma, espaços bônus de magia, limites e rolagens) lê de `effectiveAbilities` (ou das entradas já consultadas a partir dele).
