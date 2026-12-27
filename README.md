# AD&D 2e Character Manager (`adnd_manager`)

Gerenciador completo de fichas de personagens para **Advanced Dungeons & Dragons (2ª Edição)**, construído em **Flutter** com **Riverpod 3**, suporte a **Windows** e **Android**, localização **PT-BR / EN** e exportação de ficha em **PDF A4**.

---

## Principais Funcionalidades

- **Gerenciamento de Personagens (Roster)**
  - Criação, edição, seleção, salvamento local (`SharedPreferences`), exportação e exclusão de fichas.
  - Exibição rápida de raça, classe (incluindo multiclasse), nível, PV e pontos de perícias.
- **Atributos e Rolagem Clássica AD&D 2e**
  - Os 5 métodos clássicos de rolagem de atributos (`3d6` em ordem, melhor de dois `3d6`, `3d6` distribuível, melhores 6 de 12 e `4d6` descarta menor).
  - Força extraordinária (`18/01`–`18/00`) para classes guerreiras (bloqueada para Halflings).
  - Modificadores raciais aplicados **dinamicamente** pelo calculador (os valores base permanecem preservados na ficha).
- **Classes, Multiclasse e Progressão**
  - 9 classes base (`Fighter`, `Paladin`, `Ranger`, `Mage`, `Specialist`, `Cleric`, `Druid`, `Thief`, `Bard`) + suporte a **multiclasse** (`mc:ClasseA+ClasseB`, `ClasseA/ClasseB`, inclusive triplas).
  - Alias automático para `Illusionist` / `Ilusionista` mapeado para `Specialist`.
  - Cálculo automático de nível por XP, TAC0, BBA, Salvaguardas (melhor valor entre classes), Dados de Vida e lembretes de subida de nível.
  - Tabela de prêmios individuais de XP por classe (PT/EN).
  - Histórico de PV por nível com uma linha por classe em personagens multiclasse.
  - Habilidades específicas de raça carregadas via JSON (`racial_abilities.json`).
- **Combate, Perícias e Talentos**
  - Perícias com armas e perícias gerais (catálogo em abas por grupo, indicando `+1 pt` para perícias fora do grupo da classe).
  - Bônus de idiomas (`Inteligência`) somado aos pontos de perícias gerais.
  - **Especialização em armas exclusiva de `Fighter` puro** (+1 ataque, +2 dano, custo de 2 pontos) com ataques extras da **Tabela 35**.
  - Matriz de acerto (`CA 10` a `-10`), botão de rolagem de `d20` e rolagem de dano **P-M** e **G** já com bônus aplicados.
  - **Poder da Fé** (*Turn Undead*) para Clérigos e Paladinos.
  - **Talentos de Ladrão e Bardo** com ajustes raciais, por Destreza e por armadura, respeitando o orçamento de `thief_skills.json`.
- **Magia Arcana e Divina**
  - Controle de espaços por círculo, memorização respeitando o limite de classe/nível, bônus de Sabedoria para sacerdotes (incluindo travas de Sabedoria 17/18 para 6º/7º círculo) e +1 espaço para Magos Especialistas.
  - Suporte a múltiplas tradições em multiclasse (ex.: Clérigo/Mago exibe catálogos **Arcanas**, **Divinas** e cadastro **Manual**).
  - Botão **Descansar** para restaurar espaços/magias.
- **Inventário, Moedas e Carga**
  - Abas separadas para Armas, Armaduras, Escudos e Equipamentos variados.
  - Cálculo de peso carregado, status de carga, CA efetiva (corpo a corpo / distância / surpreendido / flanqueado) e taxa de movimentação modificada (**Tabelas 48 e 64**).
  - Controle de moedas (`PO`, `PP`, `PC`, `PE`, `PL`), rolagem de ouro inicial (**Tabela 43**) e rações/água.
- **Exportação em PDF A4**
  - Geração e pré-visualização de ficha completa em formato **A4** em Português ou Inglês via `pdf` e `printing`, incluindo habilidades raciais, alinhamento localizado e XP detalhado por classe em personagens multiclasse.

---

## Stack Técnica

| Tecnologia | Versão / Uso |
| :--- | :--- |
| **Dart SDK** | `^3.12.2` |
| **Flutter** | Material 3 (`uses-material-design: true`, `generate: true`) |
| **flutter_riverpod** | `^3.4.2` — gerenciamento de estado (`Notifier` / `Provider` / `FutureProvider`) |
| **pdf** & **printing** | `^3.12.0` / `^5.15.1` — geração e pré-visualização de ficha A4 |
| **shared_preferences** | `^2.5.6` — persistência local de personagens |
| **intl** & **flutter_localizations** | `0.20.2` — internacionalização PT-BR / EN |
| **google_fonts** | `^6.2.1` — tipografia do tema escuro (`Cinzel` e `Inter` empacotadas offline) |
| **flutter_launcher_icons** | `^0.14.3` — ícone Android (`assets/icon/app_icon.png`) |

---

## Estrutura do Projeto

```text
assets/
  data/          # 21 tabelas de regras AD&D 2e em JSON
  google_fonts/  # Fontes Cinzel e Inter (Regular, SemiBold e Bold) para uso offline
  icon/          # Ícone do aplicativo (Android)
docs/
  arquitetura.md
  tabelas_e_dados.md
  regras_e_mecanicas.md
  guia_de_uso_e_testes.md
lib/
  core/constants/   # Caminhos dos assets (asset_paths.dart)
  l10n/             # ARBs e classes geradas (PT/EN)
  models/
    character/      # Modelo Character, AbilityScores, InventoryItem, CharacterSpell...
    rules/          # 19 modelos das tabelas de regras + multiclass_option + racial_abilities
  providers/        # Riverpod: character, roster, rules, locale, roll_log
  services/         # Regras, cálculos, rolagem de dados, persistência e PDF
  theme/            # Tema visual (AppTheme)
  ui/
    tabs/           # StatsTab, SkillsCombatTab, MagicTab, InventoryTab
    widgets/        # Diálogos, pickers, bio cards, XP multiclasse, rolador de dados
test/               # 9 arquivos de testes unitários e de widget
```

---

## Documentação Detalhada

- [Arquitetura do Software](docs/arquitetura.md)
- [Tabelas e Estrutura de Dados (JSON)](docs/tabelas_e_dados.md)
- [Regras e Mecânicas AD&D 2e Implementadas](docs/regras_e_mecanicas.md)
- [Guia de Uso, Build e Testes](docs/guia_de_uso_e_testes.md)

---

## Como Executar

```powershell
# Instalar dependências
flutter pub get

# Gerar arquivos de localização (caso altere .arb)
flutter gen-l10n

# Executar no Windows ou dispositivo Android conectado
flutter run -d windows
flutter run

# Análise estática e testes
dart analyze lib test
flutter test
```

## Build

```powershell
# Windows Release
flutter build windows --release

# Android APK Release
flutter build apk --release
```

> **Nota sobre `google_fonts`:** as fontes `Cinzel` e `Inter` (`Regular`, `SemiBold` e `Bold`) estão empacotadas em `assets/google_fonts/` com `GoogleFonts.config.allowRuntimeFetching = false` em `lib/main.dart`, garantindo uso 100% offline.
