# Guia de Uso, Build e Testes

---

## Fluxo de Uso do Aplicativo

1. **Roster de Personagens (`CharacterRosterPage`)**
   - Tela inicial para criar, selecionar, editar, exportar e remover personagens salvos localmente.
2. **Aba Atributos (`StatsTab`)**
   - Edição do nome, raça, classe (travadas após o nível 1), alinhamento, características físicas, aparência, passado e registro de eventos.
   - Botão para rolar atributos pelos 5 métodos clássicos e visualizar o detalhe de cada atributo.
   - Controle de XP (individual ou multiclasse), botão de prêmios de XP por classe, rolagem inicial de PV, histórico de PV por nível (com uma linha por classe em multiclasse) e exibição de habilidades raciais e escola especialista (para `Specialist`).
3. **Aba Perícias e Combate (`SkillsCombatTab`)**
   - Gestão de perícias com armas e perícias gerais (catálogo por grupo com indicação de `+1` fora da classe).
   - Toggle de especialização (apenas `Fighter` puro) e resumo de ataques/rodada (Tabela 35).
   - Poder da Fé (Clérigo/Paladino) e distribuição de pontos de talentos ladinos (Ladrão/Bardo).
4. **Aba Magia (`MagicTab`)**
   - Resumo de espaços por círculo (`usados/máximo`).
   - Adição de magias do catálogo arcano/divino ou cadastro manual.
   - Botões para memorizar/esquecer, marcar como conjurada e descansar.
5. **Aba Inventário (`InventoryTab`)**
   - Sub-abas para **Armas**, **Armaduras**, **Escudos** e **Equipamentos**.
   - Rolagem de ataque (`d20`), dano (`P-M` / `G`), controle de munição e bônus mágicos personalizados por arma.
   - Controle de moedas (`PO/PP/PC/PE/PL`), rolagem de ouro inicial, suprimentos diários, peso carregado e movimentação.
6. **Rolador de Dados (`DiceRollerSheet`)**
   - Acesso rápido para rolagens livres e consulta ao log recente de rolagens.
7. **Exportar PDF A4 (`PdfPreviewPage`)**
   - Gera a ficha formatada em A4 no idioma selecionado (PT-BR ou EN), pronta para impressão ou compartilhamento.

---

## Suíte de Testes (`test/`)

O projeto conta com 9 arquivos de teste:

| Arquivo | Escopo |
| :--- | :--- |
| `rules_repository_test.dart` | Carregamento e integridade das tabelas JSON e serialização de `Character`. |
| `core_logic_test.dart` | `DiceRoller`, `CombatCalculator`, `ProgressionService`, `DerivedCharacterStats`, `AbilityGenerator`. |
| `multiclass_calculator_test.dart` | Regras de cálculo para personagens multiclasse. |
| `multiclass_hp_progression_test.dart` | Subida de nível independente e soma de PV em multiclasses. |
| `progression_xp_adjustment_test.dart` | Ajuste manual de XP, slots ganhos em subida de nível (níveis 4, 7, 10…) e persistência. |
| `racial_abilities_catalog_test.dart` | Carregamento e consulta do catálogo de habilidades raciais. |
| `character_pdf_service_test.dart` | Geração de PDF A4 válido em português e inglês. |
| `character_roster_test.dart` | Operações do roster e persistência local. |
| `widget_test.dart` | Smoke test da interface principal com abas. |

---

## Comandos Úteis (PowerShell)

```powershell
# Atualizar dependências
flutter pub get

# Gerar localização a partir dos arquivos .arb
flutter gen-l10n

# Análise estática
dart analyze lib test

# Executar todos os testes
flutter test

# Executar um teste específico
flutter test test/multiclass_hp_progression_test.dart

# Build de produção
flutter build windows --release
flutter build apk --release
```

---

## Internacionalização (PT-BR / EN)

- Os textos localizados ficam em:
  - `lib/l10n/app_pt.arb`
  - `lib/l10n/app_en.arb`
- O idioma ativo pode ser alternado diretamente no aplicativo via `localeProvider`.
- Após editar os arquivos `.arb`, execute `flutter gen-l10n` para atualizar `app_localizations*.dart`.
