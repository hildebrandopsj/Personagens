# Regras e Mecânicas AD&D 2e Implementadas

Este documento resume as regras implementadas nos serviços (`lib/services/`) e provedores (`lib/providers/`).

---

## 1. Atributos e Modificadores Raciais

- **Métodos de rolagem** (`AbilityGenerator`):
  1. `3d6` em ordem.
  2. Melhor de dois `3d6` em ordem.
  3. `3d6` distribuível entre os 6 atributos.
  4. Melhores 6 de 12 `3d6` distribuíveis.
  5. `4d6` descartando o menor dado (distribuível).
- **Força Extraordinária (`18/xx`)**: disponível quando a Força efetiva é `18` para classes do grupo `Warrior`, exceto `Halfling`.
- **Modificadores Raciais Dinâmicos**: `character.abilities` armazena sempre os valores **rolados/base**. `DerivedCharacterStats.compute` soma os modificadores da raça para produzir `effectiveAbilities`.

---

## 2. Classes e Multiclasse

- **Parser unificado**: `MulticlassOption.parseClassIds` e `CharacterCalculator._splitClassIds` aceitam formatos como `mc:Fighter+Mage`, `Fighter/Mage`, `Fighter+Cleric+Thief`.
- **Alias de Especialista**: `Illusionist` / `Ilusionista` em multiclasse de Gnomo é resolvido para `Specialist`.
- **Divisão de XP**: em multiclasse com `N` classes, o XP total é dividido igualmente (`xp ~/ N`) para determinar o nível de cada classe.
- **Pontos de Vida (PV)**:
  - **Nível 1 (classe única)**: dado de vida + bônus de Constituição (mínimo 1).
  - **Nível 1 (multiclasse)**: `((soma dos dados) ~/ N) + bônus de Constituição` (mínimo 1).
  - **Subida de nível (multiclasse)**: cada classe que sobe rola seu dado e soma `(dado ~/ N) + (bônus CON ~/ N)` (mínimo 1).
  - O histórico de rolagens é registrado em `hpRollsByLevel` e `hpRollDetailsByLevel`.
  - No diálogo **Histórico de PV por nível**, registros multiclasse separados por `|` são exibidos com uma linha por classe (`Nível X — Classe`), mostrando a fórmula e o ganho individual de PV de cada classe.
- **Salvaguardas e TAC0**: em multiclasse, o personagem usa automaticamente o melhor (menor) TAC0, o maior BBA e o melhor valor de cada salvaguarda entre suas classes.

---

## 3. Perícias e Especialização em Armas

- **Progressão de slots**:
  $$\text{slots} = \text{inicial} + \left\lfloor \frac{\text{nível} - 1}{\text{intervalo}} \right\rfloor$$
  - Aplicada de forma consistente em `ProgressionService`, `ProficiencyCatalog` e `CharacterCalculator`.
- **Idiomas bônus**: `bonusLanguageSlots` (`intelligence.numLanguages`) é somado ao total de pontos de perícias gerais (`maxGeneralProficiencies`).
- **Perícias fora da classe**: custam **+1 ponto** adicional no `AddProficiencyTabbedDialog`.
- **Especialização em Armas**:
  - **Exclusiva de `Fighter` puro** (`classId == 'Fighter'`).
  - Consome **2 slots** em `usedWeaponProficiencies`.
  - Concede **+1 ataque** e **+2 dano**.
  - Exibe a tabela de ataques extras por rodada da **Tabela 35** conforme o nível do guerreiro.

---

## 4. Talentos de Ladrão e Bardo

- Base, ajustes raciais (Tabela 27), ajustes de Destreza (Tabela 28) e ajustes de armadura (Tabela 29) vêm de `thief_skills.json`.
- O orçamento máximo de pontos distribuíveis segue `points_rule` por classe (`Thief`: `60 + 30/nível`, `Bard`: `20 + 15/nível`).

---

## 5. Magia Arcana e Divina

- O limite de memorização por círculo respeita `maxSpellSlotsForCircle`:
  - Base da classe e nível.
  - Sacerdotes somam magias bônus de **Sabedoria** (usando `effectiveAbilities.wisdom`) nos círculos já desbloqueados e respeitam o requisito de **Sabedoria 17** (6º círculo) e **18** (7º círculo).
  - Magos Especialistas recebem **+1 espaço** em cada círculo desbloqueado.
- Em personagens multiclasse com ambas as tradições (ex.: `Cleric/Mage`), o diálogo de adição de magias oferece abas separadas para **Arcanas**, **Divinas** e **Manual**.
- A ação **Descansar** (`restSpells()`) limpa o estado `memorized` e `cast`.

---

## 6. Combate, CA, Carga e Movimentação

- **Classe de Armadura**: `CA efetiva = CA base + ajuste defensivo de Destreza` (subtraindo bônus de escudo quando equipado).
- **Rolagem de ataque**: rola `1d20` e exibe qual CA foi acertada (com diálogos especiais para **Acerto Crítico 20** e **Erro Crítico 1**).
- **Dano**: botões separados para criaturas **P-M** e **G** com bônus aplicados.
- **Carga e Movimentação**: utiliza a **Tabela 64** (movimento base por raça) e a **Tabela 48** (redução por peso carregado e Força efetiva), com fallback proporcional quando fora da tabela.
