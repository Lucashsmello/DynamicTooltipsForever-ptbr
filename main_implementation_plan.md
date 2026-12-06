# Plano de Implementação: `DynamicTooltipsForever_ptBR` (WoW Forever pt-BR)

## Objetivo

Viabilizar o funcionamento completo do addon [DynamicTooltipsForever](file:///E:/projects/wow-addons/DynamicTooltipsForever/DynamicTooltipsForever.toc) (v1.2.52, alvo exclusivo **WoW Forever — `Interface: 16001`**) no cliente **Português do Brasil (`ptBR`)**, com:

- **Motor de leitura e cálculo 100% funcional em `ptBR`** (parsing de valores base/DoT/HoT/absorção/combo points/área/velocidade de arma, detecção de talentos, buffs, sangramentos, macros e barra de ajudante).
- **Linhas adicionadas ao tooltip traduzidas para `ptBR`** (com opção de alternar entre saída em português ou inglês).
- **Arquitetura híbrida não intrusiva**: um segundo addon independente (`DynamicTooltipsForever_ptBR`) que usa **hooks limpos** quando um patch mínimo (PR upstream) está presente no original, e ativa automaticamente o **modo Bridge Fallback** (sem nenhuma edição no original) caso o `DynamicTooltipsForever` atualize antes da aprovação do PR.
- **Painel próprio em `Esc > Opções > AddOns`**, **coletor de dados reais in-game** (`/dtfptbr dump`) e **empacotamento CurseForge (`.pkgmeta`)**.

---

## Comparativo de Arquiteturas Avaliadas

| Critério | 1. Segundo Addon 100% Bridge | **2. Híbrido: Companion + Patch Mínimo/PR (Escolhida)** | 3. Fork / Patcher Completo | 4. `debug.setupvalue` (Descartada) |
| :--- | :--- | :--- | :--- | :--- |
| **Sobrevive a updates do original** | Sim (100%) | **Sim (100% via fallback automático)** | Não (exige merge/rebase) | N/A |
| **Precisão do parser `ptBR`** | Média-alta (traduz `data.lines` para pseudo-enUS) | **Máxima no modo Hook Limpo; alta no modo Bridge** | Máxima | Impossível no sandbox Lua do WoW (`debug` não existe) |
| **Manutenção ao longo do tempo** | Sensível a mudanças de regex no `Parse.lua` | **Baixa** (PR oficial elimina o fallback no longo prazo) | Alta (duplica ~5.500 linhas) | N/A |
| **Tradução de saída do tooltip** | Pós-processamento dos `FontString`s | **Nativa no modo Hook; pós-processamento no Bridge** | Nativa | N/A |
| **Tradução do painel do original** | Não | Painel próprio em `ptBR` (painel original opcional via PR futuro de `DT.L`) | Sim | N/A |

### Fluxo da Arquitetura Híbrida

```mermaid
flowchart TD
    A["Load: DynamicTooltipsForever (original)"] --> B["Load: DynamicTooltipsForever_ptBR (Dependencies)"]
    B --> C{"GetLocale() == 'ptBR'?"}
    C -- "Não" --> D["Inativo (apenas slash /dtfptbr status)"]
    C -- "Sim" --> E["Injeta RuntimeAliases em DT (1.252 spells, melee, ranged, bleeds, talentos)"]
    E --> F{"DT.LocaleHookVersion presente?"}
    F -- "Sim (Modo Hook Limpo)" --> G["Registra ParsePtBR + OutputPtBR diretamente nos hooks de DT"]
    F -- "Não (Modo Bridge Fallback)" --> H["Registra TooltipDataProcessor ANTES do PLAYER_LOGIN do original"]
    H --> I["Normaliza data.lines em memória (sem alterar texto visível ptBR)"]
    I --> J["Original calcula com DT.Scaling + DT.Math"]
    J --> K["Pós-passo: trata Meta/Combo ptBR e traduz linhas adicionadas"]
```

> [!NOTE]
> **Por que o modo Bridge funciona mesmo com os upvalues `local` do original?**
> 1. `_G.DynamicTooltips = DT` é exposto globalmente em [DynamicTooltipsForever.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/DynamicTooltipsForever.lua#L792).
> 2. Tabelas e métodos como `DT.SpellDataByName`, `DT.SpellRanksByName`, `DT.Math:GetBaseWeaponSpeed`, `DT.Modifiers:GetTalentModifiers`, `DT.Modifiers:GetPlayerTalentRanks`, `DT.Modifiers:TargetIsBleeding`, `DT.Melee.NEXT_SWING_ABILITIES` e `DT.Melee.RANGED_AUTO_ATTACKS` são acessados dinamicamente via tabela.
> 3. O original só chama `HookTooltips()` no evento `PLAYER_LOGIN` ([DynamicTooltipsForever.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/DynamicTooltipsForever.lua#L622-L669)). Ao registrar nosso `TooltipDataProcessor.AddTooltipPostCall` no `ADDON_LOADED`, ele executa **antes** de `ProcessSpellTooltip`, permitindo normalizar `data.lines` antes que `SetGameLines` os leia.

---

## Inventário Completo: O que Precisa Ser Feito e O que Precisa Ser Coletado

### A. Resolvido Automaticamente em Runtime (Zero Coleta Manual)

| Item | Onde quebra no original | Como resolvemos em runtime |
| :--- | :--- | :--- |
| **1.252 feitiços por nome** (Macros, Pet Bar, fallback de rank) | `DT.SpellDataByName` e `DT.SpellRanksByName` em [SpellData.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/Data/SpellData.lua#L49-L66) | Iterar `DT.SpellData` no `PLAYER_LOGIN` e registrar `C_Spell.GetSpellName(spellID):lower()` como alias nas duas tabelas |
| **Auto Attack / Next Swing / Ranged** | `NEXT_SWING_ABILITIES` (`Heroic Strike`, `Cleave`), `RANGED_AUTO_ATTACKS` (`Auto Shot`, `Throw`, `Shoot`) em [Melee.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/Melee.lua#L25-L36) | Resolver via `C_Spell.GetSpellName(id)` para IDs `6603`, `78`, `845`, `75`, `2764`, `5019` e inserir nas tabelas `DT.Melee.*` |
| **Sangramentos (`BLEED_EFFECTS`)** | `Rake`, `Rip`, `Lacerate`, `Pounce Bleed` em [Math.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/Math.lua#L1187-L1199) | Resolver nomes localizados via `C_Spell.GetSpellName` dos spellIDs canônicos (`1822`, `1079`, `33745`, `9007`, etc.) + verificar por `auraID` quando disponível |
| **Deep Wounds (`AddTalentComputedValues`)** | `spellName == "Deep Wounds"` em [Scaling.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/Scaling.lua#L2256) | Resolver nome localizado do `spellID` (`12834`) via `C_Spell.GetSpellName` |
| **Linhas de Meta padrão da Blizzard** | `CostKind`, `IsRange`, `IsCastTime`, `IsCooldown`, `Speed` em [Parse.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/Parse.lua#L54-L97) e [Math.lua](file:///E:/projects/wow-addons/DynamicTooltipsForever/Math.lua#L441) | Derivar padrões primários das `GlobalStrings` do cliente (`SPELL_COST_MANA`, `SPELL_CAST_TIME_SEC`, `SPELL_CAST_TIME_INSTANT`, `SPELL_RANGE`, `MELEE_RANGE`, `SPELL_COOLDOWN_TIME_SEC`, `SPEED`, `LARGE_NUMBER_SEPERATOR`, `DECIMAL_SEPERATOR`, etc.) + overrides validados no dump |

### B. O que PRECISA Ser Coletado no Cliente WoW Forever `ptBR`

Usaremos o comando embutido **`/dtfptbr dump`** (Fase 1) rodando no cliente real WoW Forever `ptBR` para gravar em `DynamicTooltipsPtBRDB.dump` (SavedVariables):

1. **Corpus completo dos 1.252 feitiços em `ptBR`**:
   - Com **apenas 1 personagem logado**, chamamos `C_TooltipInfo.GetSpellByID(spellID)` em lotes assíncronos (`C_Timer.After`) para TODOS os 1.252 `spellID`s de `DT.SpellData`.
   - Isso nos entrega o texto **exato, real e completo** de cada categoria em `ptBR` (dano direto, range `"X a Y"`, DoT `"ao longo de"`, HoT, híbridos, canalizados, absorção, bônus de arma, `%` de arma, Mutilate, selos/encantamentos, finishers de pontos de combo, totens, drenar/transferir vida, restaurar mana, Consecration).
2. **GlobalStrings reais do WoW Forever `ptBR`**:
   - Separadores (`LARGE_NUMBER_SEPERATOR`, `DECIMAL_SEPERATOR`), custos (`MANA`, `RAGE`, `ENERGY`, `FOCUS`, `HEALTH`, `COMBO_POINTS*`), alcance, tempo de lançamento, recarga, `SPEED`, `RANK`.
3. **Mapeamento das 96 entradas nomeadas de `Math.lua` (Talentos e Buffs) + `GcdData.lua`**:
   - Como `TalentDB`, `CritChanceTalentDB`, `CritDamageTalentDB` e `GcdData.modifiers` não armazenam `spellID` (apenas o nome em inglês), precisamos mapear `def.spellID -> nome enUS` (preferencial, imune a mudanças de tradução) e/ou `nome ptBR -> nome enUS`.
   - O coletor exporta automaticamente todos os nós de `C_Traits` da classe logada (`nodeID`, `def.spellID`, `namePtBR`), e também permite complementar/cruzar com o DB2/WoWHead pt-BR para as classes em que o usuário não tiver personagem criado.
4. **Tooltips de armas equipadas (slots 16, 17, 18)**:
   - Confirma o formato exato da linha direita `"Velocidade X,XX"` / `"Velocidade X.XX"` no Forever `ptBR`.
5. **Log automático de falhas de parse**:
   - Enquanto joga normalmente, se algum tooltip falhar na extração de valor base ou meta, `/dtfptbr dump failed` salva apenas esses casos para correção incremental.

---

## User Review Required

> [!IMPORTANT]
> **Fluxo em duas etapas com sua participação in-game:**
> 1. Primeiro implementaremos a estrutura do addon + o **Coletor (`/dtfptbr dump`)** e um conjunto inicial de padrões `ptBR` + o patch mínimo upstream.
> 2. Em seguida, você rodará `/dtfptbr dump` no cliente WoW Forever `ptBR` e nos enviará o arquivo `SavedVariables/DynamicTooltipsForever_ptBR.lua` gerado — com esse corpus real dos 1.252 feitiços, calibraremos 100% dos regex de `ParsePtBR.lua`, validaremos todos os 96 talentos/buffs e criaremos uma suíte de regressão automatizada cobrindo todos os feitiços!

> [!WARNING]
> **Sobre o Patch Mínimo / PR Upstream (`patches/upstream-locale-hooks.patch`):**
> O patch no `DynamicTooltipsForever` será intencionalmente enxuto (~25–40 linhas) para maximizar a chance de aceitação pelo autor: apenas troca as chamadas a upvalues locais de `Parse.lua` por chamadas via `DT.Parse.*`, expõe `DT.LocaleHookVersion = 1` e adiciona um hook opcional `DT.TranslateOutputLine(text)` no `CreateSectionProxy`. **Nenhuma mudança de comportamento para usuários em inglês (`enUS`).**

---

## Mudanças Propostas

### Componente 1 — Estrutura do Addon Companion (`DynamicTooltipsForever_ptBR`)

Criaremos o addon na raiz de [DynamicTooltipsForever-ptbr](file:///e:/projects/wow-addons/DynamicTooltipsForever-ptbr) dentro da subpasta `DynamicTooltipsForever_ptBR/` (ou raiz empacotável via `.pkgmeta` para CurseForge):

#### [NEW] `DynamicTooltipsForever_ptBR.toc`
- `## Interface: 16001`
- `## Title: |cff66ccffDynamicTooltips Forever|r |cff00cc66(pt-BR)|r`
- `## Dependencies: DynamicTooltipsForever`
- `## SavedVariables: DynamicTooltipsPtBRDB`
- Ordem de carga: `Core.lua`, `LocaleData.lua`, `RuntimeAliases.lua`, `ParsePtBR.lua`, `OutputPtBR.lua`, `Bridge.lua`, `Collector.lua`, `Options.lua`.

#### [NEW] `Core.lua`
- Inicializa namespace `DTP`, `DynamicTooltipsPtBRDB` (defaults: `enabled = true`, `translateOutput = true`, `debugMode = false`, `collectFailed = false`).
- Detecta `GetLocale() == "ptBR"` (com flag opcional de teste `forceEnable` para testes no `WowSim`).
- Detecta automaticamente o modo de operação:
  - `DT.LocaleHookVersion >= 1` → **Modo Hook Limpo** (`mode = "hook"`).
  - Ausente → **Modo Bridge Fallback** (`mode = "bridge"`).
- Registra slash command `/dtfptbr` (`status`, `on`, `off`, `output ptbr|enus`, `dump [all|spells|talents|globals|weapons|failed]`, `clear`).

---

### Componente 2 — Coletor de Dados Real pt-BR

#### [NEW] `Collector.lua`
- `/dtfptbr dump globals`: exporta todas as `GlobalStrings` relevantes de feitiço, custo, alcance, tempo de lançamento, recarga, arma e separadores numéricos.
- `/dtfptbr dump spells`: percorre todos os `spellID`s de `DT.SpellData` em lotes de 50 por frame (evitando travamento) chamando `C_TooltipInfo.GetSpellByID(id)` e salvando `{ name, lines }` em `DynamicTooltipsPtBRDB.dump.spells`.
- `/dtfptbr dump talents`: lê a árvore `C_Traits` ativa (`nodeID`, `entryID`, `definitionID`, `def.spellID`, `C_Spell.GetSpellName(def.spellID)`) e salva em `DynamicTooltipsPtBRDB.dump.talents[classFile]`.
- `/dtfptbr dump weapons`: lê `C_TooltipInfo.GetInventoryItem("player", 16/17/18)` para confirmar a linha de velocidade da arma.
- `/dtfptbr dump all`: executa todos em sequência e imprime resumo no chat pedindo `/reload` para gravar o arquivo em `WTF/Account/.../SavedVariables/DynamicTooltipsForever_ptBR.lua`.

---

### Componente 3 — Aliases em Runtime, Parser `ptBR` e Tradução de Saída

#### [NEW] `LocaleData.lua`
- Tabela `DTP.TalentSpellIDToEn` (`[spellID] = "English Talent Name"`) e `DTP.TalentPtToEn` (`["Nome ptBR"] = "English Talent Name"`) cobrindo todas as entradas de `TalentDB`, `CritChanceTalentDB`, `CritDamageTalentDB` e `GcdData.modifiers`.
- Tabela `DTP.BleedSpellIDs` e `DTP.SpecialSpellIDs` (Auto Attack, Heroic Strike, Cleave, Auto Shot, Throw, Shoot, Deep Wounds).
- Dicionário de termos de saída `ptBR` (escolas de magia, rótulos de seções, dicas de rank, avisos, `Alt: detalhes`, `GCD: nenhum`, etc.).

#### [NEW] `RuntimeAliases.lua`
- No `PLAYER_LOGIN` (após `MergeClassData` do original):
  - Popula `DT.SpellDataByName` e `DT.SpellRanksByName` com os nomes localizados (`C_Spell.GetSpellName(spellID):lower()`).
  - Adiciona chaves localizadas em `DT.Melee.NEXT_SWING_ABILITIES` e `DT.Melee.RANGED_AUTO_ATTACKS`.
  - Substitui `DT.Math:GetBaseWeaponSpeed` por versão compatível com `"Velocidade 2,60"` / `"Velocidade 2.60"` (e `SPEED` GlobalString).
  - Substitui `DT.Modifiers:GetTalentModifiers`, `DT.Modifiers:GetPlayerTalentRanks` e `DT.Modifiers:TargetIsBleeding` para mapear talentos por `def.spellID` (fallback `TalentPtToEn`) e sangramentos por `auraID`/nome localizado, mantendo 100% da lógica de cache e secret-value guards do original.

#### [NEW] `ParsePtBR.lua`
- `CleanTooltipText`: normaliza separadores brasileiros (`"1.234"` → `"1234"`, `"1,5"` → `"1.5"` em contextos numéricos), remove códigos de cor e resolve códigos gramaticais `|4...;` e `|3-...`.
- `CostKind`, `IsRange`, `IsCastTime`, `IsCooldown`: reconhecimento nativo em `ptBR` (Mana, Raiva, Energia, Foco, Vida, Pontos de Combo, alcance em metros/corpo a corpo/ilimitado, lançamento em segundos/instantâneo/canalizado/próximo ataque corpo a corpo, recarga em s/min/h).
- `PROC_PATTERNS`, `BASE_PATTERNS`, `ParseWeaponPercent`, `ParsePerWeaponBonus`, `ParseDotBaseDamageRaw`, `ParseHealingFromTooltip`, `ParseHotBaseHealingRaw`, `ParseBloomHealFromTooltip`, `ParsePeriodicDuration`, `ParseComboPointDamage`, `HideComboPointTable`, `ParseAreaPart`: todos calibrados e validados contra o corpus real dos 1.252 feitiços coletados.

#### [NEW] `OutputPtBR.lua`
- Traduz os rótulos de saída adicionados pelo addon ao tooltip para português natural do Brasil (ex.: `"Base Damage"` → `"Dano Base"`, `"Total Damage"` → `"Dano Total"`, `"Crit Chance"` → `"Chance de Crítico"`, `"Per Tick"` → `"Por Pulso"`, `"Mana Efficiency"` → `"Eficiência de Mana"`, `"Alt: details"` → `"Alt: detalhes"`, `"GCD: none"` → `"GCD: nenhum"`, nomes das escolas de magia, etc.), preservando códigos de cor `|cff...|r`, alinhamento à direita (`AddDoubleLine`) e modo compacto.

---

### Componente 4 — Modo Bridge Fallback Automático

#### [NEW] `Bridge.lua`
- Ativado automaticamente **apenas** quando `DT.LocaleHookVersion` não é detectado.
- Registra `TooltipDataProcessor.AddTooltipPostCall` no `ADDON_LOADED` (antes do `PLAYER_LOGIN` do original) para `Spell`, `UnitAura`, `PetAction` e `Macro`:
  1. Salva os textos originais de `data.lines` e normaliza a cópia de trabalho para padrões reconhecidos pelo `Parse.lua` do original (sem tocar nos `FontString`s visíveis em português!).
  2. Restaura `data.lines` imediatamente após `ProcessSpellTooltip` (ou usa cópia segura), aplica `ExtractAndHideBlizzardMeta` / `ShowMetaUnderName` e `HideComboPointTable` em `ptBR` nos `FontString`s reais.
  3. Se `translateOutput` estiver ativo, traduz as linhas adicionadas a partir de `firstAddonLine` usando `OutputPtBR.lua`.

---

### Componente 5 — Painel de Opções Próprio e Empacotamento CurseForge

#### [NEW] `Options.lua`
- Registra categoria em `Esc > Opções > AddOns` via `Settings.RegisterCanvasLayoutCategory` (padrão Forever/Mainline).
- Controles nativos (acessíveis via mouse, teclado e gamepad/controlador, com foco visível e hints):
  - Status do modo ativo (`Hook Limpo (PR ativo)` vs `Bridge Fallback (sem patch)`).
  - Checkbox: Ativar suporte `pt-BR`.
  - Checkbox: Traduzir linhas adicionadas ao tooltip para `pt-BR`.
  - Checkbox: Registrar falhas de leitura para diagnóstico.
  - Botão para executar coleta (`/dtfptbr dump all`) e indicador de quantos feitiços/talentos foram coletados.

#### [NEW] `patches/upstream-locale-hooks.patch` + `scripts/apply-upstream-patch.ps1`
- Diff mínimo (~30 linhas) para submeter como PR no `DynamicTooltipsForever`:
  - Troca os upvalues locais de `DT.Parse.*` em `Scaling.lua` e `DynamicTooltipsForever.lua` por chamadas via tabela `DT.Parse.*`.
  - Adiciona `DT.LocaleHookVersion = 1` em `Core.lua`.
  - Adiciona hook opcional `DT.FormatOutputLine` em `CreateSectionProxy` (`Scaling.lua`) e `AddTalentComputedValues` compatível com `spellID`.
- Script opcional `scripts/apply-upstream-patch.ps1` para aplicar/reverter esse patch localmente na instalação de `DynamicTooltipsForever` com backup automático.

#### [NEW] `.pkgmeta`
- Configuração padrão CurseForge empacotando `DynamicTooltipsForever_ptBR` de forma limpa (ignorando `tests/`, `scripts/`, `patches/`, `.agents/`).

---

## Plano de Verificação

### Testes Automatizados (`wow-ui-sim` + Regressão de Corpus)

1. **Adaptar `scripts/wow-sim.ps1`** para montar junctions de `DynamicTooltipsForever` e `DynamicTooltipsForever_ptBR` juntos no diretório temporário de addons do `wow-ui-sim`.
2. **Verificação de erros Lua na inicialização**:
   ```powershell
   .\scripts\wow-sim.ps1 -NoSavedVars lua-errors
   ```
3. **Suíte de testes unitários e de integração (`tests/*.lua`)**:
   ```powershell
   .\scripts\wow-sim.ps1 -NoSavedVars run-tests DynamicTooltipsForever_ptBR
   ```
   - Testa `ParsePtBR.lua` contra o corpus real coletado dos 1.252 feitiços (verificando taxa de sucesso de extração de dano/cura/DoT/HoT/combo/meta/arma).
   - Testa **Modo Hook Limpo** (simulando `DT.LocaleHookVersion = 1`).
   - Testa **Modo Bridge Fallback** (sem patch no original).
   - Testa `OutputPtBR.lua` (modo normal, alinhado à direita e compacto).
   - Testa criação e abertura do painel de opções em `Options.lua`.

### Validação Manual In-Game (Cliente WoW Forever `ptBR`)

1. Instalar `DynamicTooltipsForever` + `DynamicTooltipsForever_ptBR` e testar **sem o patch** (confirmando que o Modo Bridge funciona).
2. Rodar `/dtfptbr dump all`, dar `/reload` e calibrar os regex com o corpus real coletado.
3. Aplicar o patch mínimo e testar no **Modo Hook Limpo**:
   - Feitiços diretos, DoTs, HoTs, híbridos (Moonfire, Regrowth, Immolate), canalizados, escudos, selos/encantamentos, golpes corpo a corpo (`Heroic Strike`, `Cleave`), ataques à distância (`Auto Shot`, `Shoot`, `Throw`), finishers de pontos de combo (ocultação da tabela original + tabela do addon), macros `#showtooltip` e habilidades de ajudante.
   - Talentos ativos (verificar se porcentagens e notas aparecem no tooltip) e buffs/sangramentos.
   - Alternar modo `Alt: detalhes` e `Shift` (mostrar tudo), alinhamento à direita e modo compacto.
   - Testar abertura e navegação no painel `Esc > Opções > AddOns` (mouse, teclado e gamepad se aplicável).
