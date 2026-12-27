// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'AD&D 2e Manager';

  @override
  String get loadingRules => 'Carregando tabelas de regras...';

  @override
  String errorLoadingRules(String error) {
    return 'Erro ao carregar as tabelas JSON:\n$error';
  }

  @override
  String get retry => 'Tentar novamente';

  @override
  String get toggleLanguageTooltip => 'Alternar idioma (PT/EN)';

  @override
  String get tabStatus => 'Status';

  @override
  String get tabSkills => 'Perícias';

  @override
  String get tabMagic => 'Magia';

  @override
  String get tabInventory => 'Inventário';

  @override
  String get diceRollerTitle => 'Rolador de Dados';

  @override
  String get diceFormulaLabel => 'Fórmula (ex: 2d10+4)';

  @override
  String get rollButton => 'Rolar';

  @override
  String get raceLabel => 'Raça';

  @override
  String get classLabel => 'Classe';

  @override
  String levelLabel(int level) {
    return 'Nív. $level';
  }

  @override
  String levelAndXp(int level, int xp) {
    return 'Nível $level  •  $xp XP';
  }

  @override
  String get xpButton => 'XP';

  @override
  String nextLevelAt(int xp) {
    return 'Próximo nível em $xp XP';
  }

  @override
  String get addXpTitle => 'Adicionar Experiência (XP)';

  @override
  String get xpAmountLabel => 'Quantidade de XP';

  @override
  String get xpAmountHint => 'Ex: 2500';

  @override
  String xpAddedMessage(int delta, int total) {
    return '+$delta XP adicionados! Total: $total';
  }

  @override
  String levelUpTitle(int level) {
    return 'Subiu para o Nível $level!';
  }

  @override
  String get levelUpSubtitle => 'O que precisa ser revisado na ficha:';

  @override
  String get gotIt => 'Entendi';

  @override
  String get cancel => 'Cancelar';

  @override
  String get apply => 'Aplicar';

  @override
  String get save => 'Salvar';

  @override
  String get add => 'Adicionar';

  @override
  String get close => 'Fechar';

  @override
  String get hpShort => 'PV';

  @override
  String get acShort => 'CA';

  @override
  String acBase(int value) {
    return 'Base $value';
  }

  @override
  String get thac0Short => 'TAC0';

  @override
  String attacksPerRoundShort(String value) {
    return '$value atq/rod';
  }

  @override
  String babShort(int value) {
    return 'BBA +$value';
  }

  @override
  String get notAvailable => 'N/D';

  @override
  String get abilitiesTitle => 'Atributos';

  @override
  String get attrStrength => 'Força';

  @override
  String get attrDexterity => 'Destreza';

  @override
  String get attrConstitution => 'Constituição';

  @override
  String get attrIntelligence => 'Inteligência';

  @override
  String get attrWisdom => 'Sabedoria';

  @override
  String get attrCharisma => 'Carisma';

  @override
  String strSummary(String hit, String dmg) {
    return 'Acerto $hit • Dano $dmg';
  }

  @override
  String dexSummary(String react, String def) {
    return 'Reação $react • Def $def';
  }

  @override
  String conSummary(String hp, int shock) {
    return 'PV $hp • Colapso $shock%';
  }

  @override
  String intSummary(int langs, int learn) {
    return 'Línguas $langs • Aprender $learn%';
  }

  @override
  String wisSummary(String mdef, int fail) {
    return 'Def. Magia $mdef • Falha $fail%';
  }

  @override
  String chaSummary(int allies, String react) {
    return 'Aliados $allies • Reação $react';
  }

  @override
  String get savingThrowsTitle => 'Salvaguardas';

  @override
  String get savingThrowsMissing =>
      'Salvaguardas não cadastradas para esta classe/nível.';

  @override
  String get weaponsTitle => 'Armas & Matriz de Ataque';

  @override
  String get weaponsSubtitle =>
      'Toque em uma arma para ver os resultados necessários contra CA 10 a -10.';

  @override
  String get noWeapons => 'Nenhuma arma cadastrada.';

  @override
  String get thac0Missing =>
      'TAC0 base desta classe ainda não está cadastrado em classes.json.';

  @override
  String get thac0MissingShort => 'TAC0 base não cadastrado para esta classe';

  @override
  String effectiveThac0(int value, String str) {
    return 'TAC0 efetivo: $value (Força $str)';
  }

  @override
  String weaponMatrixHeader(String weapon, int value) {
    return '$weapon — TAC0 Efetivo: $value';
  }

  @override
  String get weaponMatrixSubtitle =>
      'Resultado mínimo no d20 para acertar cada Classe de Armadura (CA 10 a -10).';

  @override
  String armorClassRow(int ac) {
    return 'CA $ac';
  }

  @override
  String get critOnly => '20 (só crítico)';

  @override
  String get rangerSkillsTitle => 'Talentos de Ranger';

  @override
  String get hideInShadows => 'Esconder-se nas Sombras';

  @override
  String get moveSilently => 'Mover-se em Silêncio';

  @override
  String get proficienciesTitle => 'Perícias';

  @override
  String get proficienciesSubtitle =>
      'Toque em uma perícia para ler a descrição e rolar o teste (d20 ≤ alvo).';

  @override
  String get noProficiencies => 'Nenhuma perícia cadastrada.';

  @override
  String targetCheck(String ability, int target) {
    return '$ability • Alvo ≤ $target';
  }

  @override
  String abilityLabelValue(String ability, int score) {
    return 'Atributo: $ability ($score)';
  }

  @override
  String modifierSuffix(String mod) {
    return '  •  Modificador: $mod';
  }

  @override
  String get noDescription => 'Sem descrição cadastrada.';

  @override
  String get rollCheckButton => 'Rolar Teste';

  @override
  String checkResultSuccess(String name, int roll, int target) {
    return '$name: d20 = $roll (alvo ≤ $target) — SUCESSO!';
  }

  @override
  String checkResultFailure(String name, int roll, int target) {
    return '$name: d20 = $roll (alvo ≤ $target) — FALHA.';
  }

  @override
  String get spellSlotsTitle => 'Espaços de Magia';

  @override
  String get restButton => 'Descansar';

  @override
  String get addSpellTooltip => 'Adicionar magia';

  @override
  String get noSpellSlots =>
      'Esta classe/nível não possui espaços de magia cadastrados.';

  @override
  String casterLevel(int level) {
    return 'Nível de Formulação: $level';
  }

  @override
  String get spellbookTitle => 'Grimório / Orações';

  @override
  String get noSpells => 'Nenhuma magia registrada no grimório.';

  @override
  String get addSpellTitle => 'Adicionar Magia';

  @override
  String get spellNameLabel => 'Nome da magia';

  @override
  String get circleLabel => 'Círculo';

  @override
  String circleOption(int circle) {
    return '$circleº Círculo';
  }

  @override
  String get descriptionOptionalLabel => 'Descrição (opcional)';

  @override
  String get memorizeSpell => 'Memorizar magia';

  @override
  String get forgetSpell => 'Desmemorizar';

  @override
  String get markCast => 'Marcar como conjurada';

  @override
  String get restoreSpell => 'Restaurar magia';

  @override
  String get encumbranceLight => 'Carga Leve';

  @override
  String get encumbranceHeavy => 'Carga Pesada';

  @override
  String get encumbranceOverloaded => 'Sobrecarregado!';

  @override
  String carriedWeightLabel(String weight) {
    return 'Carga: $weight kg';
  }

  @override
  String weightLimitsLabel(String allowance, String maxPress) {
    return 'Permitida: $allowance kg  •  Máxima: $maxPress kg';
  }

  @override
  String baseArmorAcLabel(int value) {
    return 'CA Base da Armadura: $value';
  }

  @override
  String effectiveAcLabel(int value) {
    return 'CA Efetiva (com Destreza): $value';
  }

  @override
  String get equipmentTitle => 'Equipamento';

  @override
  String get addItemTooltip => 'Adicionar item';

  @override
  String get addItemTitle => 'Adicionar Item';

  @override
  String get itemNameLabel => 'Nome do item';

  @override
  String get qtyLabel => 'Qtd.';

  @override
  String get unitWeightLabel => 'Peso unit. (kg)';

  @override
  String get noItems => 'Nenhum item no inventário.';

  @override
  String get equipItem => 'Equipar';

  @override
  String get unequipItem => 'Desequipar';

  @override
  String totalWeightLabel(String weight) {
    return 'Peso total: $weight kg';
  }

  @override
  String get removeItem => 'Remover';

  @override
  String get exportPdfTooltip => 'Exportar ficha em PDF (A4)';

  @override
  String get pdfPreviewTitle => 'Ficha em PDF (A4)';

  @override
  String get editNameTitle => 'Editar Nome do Personagem';

  @override
  String get characterNameLabel => 'Nome do personagem';

  @override
  String get rollAbilitiesButton => 'Rolar';

  @override
  String get rollAbilitiesTitle => 'Rolar Atributos';

  @override
  String get rollMethodLabel => 'Método de geração';

  @override
  String get method1Label => 'Método I — 3d6 em ordem';

  @override
  String get method2Label => 'Método II — 3d6 duas vezes (maior) em ordem';

  @override
  String get method3Label => 'Método III — 3d6 (livre atribuição)';

  @override
  String get method4Label => 'Método IV — 3d6 ×12 (6 maiores, livre)';

  @override
  String get method5Label => 'Método V — 4d6 descarta o menor (livre)';

  @override
  String discardedRollsLabel(String values) {
    return 'Descartados: $values';
  }

  @override
  String get applyRacialModifiers => 'Aplicar modificadores raciais';

  @override
  String get assignRollHint => 'Escolha o valor rolado';

  @override
  String get rollExceptionalStr => 'Rolar 18/xx (d100)';

  @override
  String get exceptionalStrLabel => 'Força Extraordinária (18/xx)';

  @override
  String get halflingNoExceptionalStr =>
      'Halflings não rolam Força extraordinária.';

  @override
  String get editScoreLabel => 'Valor';

  @override
  String get abilityHitProb => 'Prob. de Acerto';

  @override
  String get abilityDamageAdj => 'Ajuste de Dano';

  @override
  String get abilityWeightAllowance => 'Carga Permitida';

  @override
  String get abilityMaxPress => 'Carga Máxima';

  @override
  String get abilityOpenDoors => 'Abrir Portas';

  @override
  String get abilityBendBars => 'Dobrar Barras / Portões';

  @override
  String get abilityReactionAdj => 'Ajuste de Reação';

  @override
  String get abilityMissileAdj => 'Ataque à Distância';

  @override
  String get abilityDefensiveAdj => 'Ajuste Defensivo';

  @override
  String get abilityHpAdj => 'Ajuste de PV';

  @override
  String get abilityHpAdjWarrior => 'Ajuste de PV (Homem de Armas)';

  @override
  String get abilitySystemShock => 'Colapso';

  @override
  String get abilityResurrection => 'Chance de Ressurreição';

  @override
  String get abilityPoisonSave => 'Resistência a Veneno';

  @override
  String get abilityRegeneration => 'Regeneração';

  @override
  String get abilityMinHpRoll => 'Mínimo no Dado de Vida';

  @override
  String get abilityLanguages => 'Nº de Línguas';

  @override
  String get abilityMaxSpellLevel => 'Círculo Máximo de Magia';

  @override
  String get abilityLearnSpell => 'Chance de Aprender Magia';

  @override
  String get abilityMaxSpellsPerLevel => 'Máx. Magias / Círculo';

  @override
  String get abilityIllusionImmunity => 'Imunidade a Ilusão';

  @override
  String get abilityMagicDefense => 'Defesa contra Magia';

  @override
  String get abilityBonusSpells => 'Magias Extras (Círculos)';

  @override
  String get abilitySpellFailure => 'Chance da Magia Falhar';

  @override
  String get abilitySpellImmunity => 'Imunidade à Magia';

  @override
  String get abilityMaxHenchmen => 'Nº Máx. de Aliados';

  @override
  String get abilityLoyaltyBase => 'Fator de Lealdade';

  @override
  String get abilityAll => 'Todas';

  @override
  String get abilityNone => 'Nenhuma';

  @override
  String raceLimitWarning(int min, int max) {
    return 'Fora dos limites da raça ($min–$max)';
  }

  @override
  String classRequirementNotMet(String cls) {
    return 'Não atende mínimos de $cls';
  }

  @override
  String classRequirementMet(String cls) {
    return 'Atende mínimos de $cls';
  }

  @override
  String circlePrefix(int circle) {
    return '$circleº Círculo';
  }

  @override
  String get notesLabel => 'Notas';

  @override
  String get edit => 'Editar';

  @override
  String get delete => 'Excluir';

  @override
  String get addWeaponTitle => 'Adicionar Arma';

  @override
  String get weaponNameLabel => 'Nome da arma';

  @override
  String get addProficiencyTitle => 'Adicionar Perícia';

  @override
  String get editProficiencyTitle => 'Editar Perícia';

  @override
  String get proficiencyNameLabel => 'Nome da perícia';

  @override
  String get abilityFieldLabel => 'Atributo';

  @override
  String get modifierFieldLabel => 'Modificador';

  @override
  String get slotsFieldLabel => 'Espaços';

  @override
  String get turnUndeadTitle => 'Poder da Fé (Afastar Mortos-Vivos)';

  @override
  String turnUndeadSubtitle(int level) {
    return 'Nível efetivo: $level  •  Role 1d20 (T = Expulsar, D = Destruir)';
  }

  @override
  String get turnUndeadAutoTurn => 'T (expulsar)';

  @override
  String get turnUndeadAutoDestroy => 'D (destruir)';

  @override
  String get turnUndeadAutoDestroyStar => 'D* (ampliado)';

  @override
  String turnUndeadResultSuccess(String undead, int roll, int target) {
    return 'Afastar $undead: d20 = $roll (alvo $target+) — SUCESSO!';
  }

  @override
  String turnUndeadResultFailure(String undead, int roll, int target) {
    return 'Afastar $undead: d20 = $roll (alvo $target+) — FALHA.';
  }

  @override
  String get thiefSkillsTitle => 'Talentos Ladinos';

  @override
  String thiefSkillsPoints(int spent, int budget) {
    return 'Pontos gastos: $spent / $budget';
  }

  @override
  String thiefSkillBreakdown(int base, int points) {
    return 'Base $base% + $points pts';
  }

  @override
  String thiefSkillCheckSuccess(String skill, int roll, int target) {
    return '$skill: d100 = $roll (≤ $target%) — SUCESSO!';
  }

  @override
  String thiefSkillCheckFailure(String skill, int roll, int target) {
    return '$skill: d100 = $roll (≤ $target%) — FALHA.';
  }

  @override
  String get physicalCharacteristicsTitle => 'Características Físicas';

  @override
  String get rollPhysicalButton => 'Rolar Idade/Altura/Peso';

  @override
  String physicalRolledMessage(int age, int maxAge, int height, String weight) {
    return 'Rolado: Idade $age (máx ~$maxAge), $height cm, $weight kg';
  }

  @override
  String get genderLabel => 'Sexo';

  @override
  String get genderMale => 'Masculino';

  @override
  String get genderFemale => 'Feminino';

  @override
  String get ageLabel => 'Idade';

  @override
  String get heightLabel => 'Altura (cm)';

  @override
  String get weightLabel => 'Peso (kg)';

  @override
  String get eyeColorLabel => 'Cor dos olhos';

  @override
  String get hairColorLabel => 'Cor dos cabelos';

  @override
  String get generalAppearanceLabel => 'Aparência geral';

  @override
  String get backstoryTitle => 'Passado';

  @override
  String get backstoryHint =>
      'Escreva a história, origem e motivações do personagem...';

  @override
  String get eventLogTitle => 'Registro de Eventos';

  @override
  String get eventLogHint =>
      'Anote sessões, missões, descobertas e acontecimentos importantes...';

  @override
  String get specialistSchoolLabel => 'Escola Especialista';

  @override
  String oppositionSchoolsLabel(String schools) {
    return 'Escolas opostas: $schools';
  }

  @override
  String get startingGoldTitle => 'Ouro (po)';

  @override
  String get rollGoldButton => 'Rolar Inicial';

  @override
  String goldRolledMessage(int gold) {
    return 'Capital inicial rolado: $gold po';
  }

  @override
  String get editGoldTitle => 'Editar Ouro (po)';

  @override
  String get armorTypeLabel => 'Armadura (Talentos Ladinos)';

  @override
  String proficiencySlotsSummary(
    int wUsed,
    int wMax,
    int pen,
    int nwUsed,
    int nwMax,
  ) {
    return 'Espaços Bélicos: $wUsed/$wMax (pen. $pen)  •  Comuns: $nwUsed/$nwMax';
  }

  @override
  String get catalogTab => 'Catálogo';

  @override
  String get manualTab => 'Manual';

  @override
  String get armorsTab => 'Armaduras';

  @override
  String get gearTab => 'Equipamento';

  @override
  String get animalsTab => 'Animais';

  @override
  String get clothingTab => 'Vestuário';

  @override
  String get searchHint => 'Buscar...';

  @override
  String applyArmorAcButton(int ac) {
    return 'Usar CA base $ac';
  }

  @override
  String get movementRateTitle => 'Taxa de Movimentação';

  @override
  String movementCurrent(int base, int outdoor, int indoor) {
    return 'Atual: $base (Externo $outdoor m • Interno/Combate $indoor m)';
  }

  @override
  String get movementVariationsLabel => 'Variações por carga:';

  @override
  String movementTierNone(String kg) {
    return 'Sem Carga (≤ $kg kg)';
  }

  @override
  String movementTierModerate(String kg) {
    return 'Moderada (≤ $kg kg)';
  }

  @override
  String movementTierHeavy(String kg) {
    return 'Pesada (≤ $kg kg)';
  }

  @override
  String movementTierOverloaded(String kg) {
    return 'Sobrecarregado (> $kg kg)';
  }

  @override
  String weaponBonusesLabel(int thac0, String hit, String dmg) {
    return 'TAC0 $thac0 • Atq $hit • Dano $dmg';
  }

  @override
  String weaponBonusesNoThac0(String hit, String dmg) {
    return 'Atq $hit • Dano $dmg (sem TAC0 base)';
  }

  @override
  String get specialistChipLabel => 'Especialista (2 pts: +1 Atq / +2 Dano)';

  @override
  String get rollD20Button => 'Rolar d20';

  @override
  String attackHitAcResult(String weapon, int roll, int ac, String dmg) {
    return '$weapon: d20 = $roll → Acertou CA $ac (Dano $dmg)';
  }

  @override
  String attackCritResult(String weapon, int ac, String dmg) {
    return '$weapon: d20 = 20 (CRÍTICO!) → Acerta CA $ac ou melhor (Dano $dmg)';
  }

  @override
  String attackFumbleResult(String weapon) {
    return '$weapon: d20 = 1 → ERRO automático!';
  }

  @override
  String get rosterTitle => 'Personagens';

  @override
  String get newCharacterButton => 'Novo Personagem';

  @override
  String get createCharacterTitle => 'Criar Personagem';

  @override
  String get alignmentLabel => 'Alinhamento (opcional)';

  @override
  String get noCharactersSaved =>
      'Nenhum personagem salvo ainda. Toque em + para criar.';

  @override
  String get saveCharacterTooltip => 'Salvar personagem';

  @override
  String characterSavedMessage(String name) {
    return '$name salvo!';
  }

  @override
  String get exportJsonAction => 'Exportar JSON';

  @override
  String get exportPdfAction => 'Exportar PDF (A4)';

  @override
  String get importJsonTooltip => 'Importar personagem (JSON)';

  @override
  String get importJsonTitle => 'Importar Personagem (JSON)';

  @override
  String get importJsonHint => 'Cole aqui o JSON exportado do personagem...';

  @override
  String get importButton => 'Importar';

  @override
  String importSuccessMessage(String name) {
    return '$name importado!';
  }

  @override
  String importErrorMessage(String error) {
    return 'Erro ao importar JSON: $error';
  }

  @override
  String get copiedToClipboard => 'JSON copiado para a área de transferência!';

  @override
  String get copyButton => 'Copiar';

  @override
  String get duplicateAction => 'Duplicar';

  @override
  String get deleteCharacterTitle => 'Excluir personagem?';

  @override
  String deleteCharacterBody(String name) {
    return 'Remover $name dos personagens salvos?';
  }

  @override
  String get createButton => 'Criar';

  @override
  String spellLimitReached(int circle, int max) {
    return 'Limite de magias memorizadas atingido para o $circleº círculo (máx. $max).';
  }

  @override
  String proficiencySlotsSummaryWithLang(
    int wUsed,
    int wMax,
    int pen,
    int nwUsed,
    int nwMax,
    int base,
    int lang,
  ) {
    return 'Espaços Bélicos: $wUsed/$wMax (pen. $pen)  •  Gerais: $nwUsed/$nwMax ($base base + $lang línguas)';
  }

  @override
  String get rollHitDiceTitle => 'Rolar Dados de Vida';

  @override
  String rollHitDiceBody(String die, String notation, String bonus) {
    return 'Dado de Vida: $die (DV atual: $notation)  •  Bônus CON/dado: $bonus';
  }

  @override
  String get rollOneHitDieButton => '+1 Nível';

  @override
  String get rollAllHitDiceButton => 'Rolar Todos';

  @override
  String get hitDieUnavailable =>
      'Dado de Vida não cadastrado para esta classe.';

  @override
  String hitDieRolledOne(String die, int roll, String bonus, int gained) {
    return 'Rolou 1$die = $roll ($bonus CON) → +$gained PV!';
  }

  @override
  String hitDieRolledAll(String rolls, int total) {
    return 'Dados de Vida $rolls → PV Máx.: $total';
  }

  @override
  String get damageSmLabel => 'Dano P/M';

  @override
  String get damageLLabel => 'Dano G';

  @override
  String damageRolledResult(
    String weapon,
    String size,
    String detail,
    String bonus,
    int total,
  ) {
    return '$weapon ($size): $detail ($bonus) = $total de dano';
  }
}
