-- Testes automatizados para DynamicTooltipsForever_ptBR (executados via wow-ui-sim)

local function FakeTooltip(lines)
    return {
        DT_gameLines = lines,
        GetName = function() return nil end,
        NumLines = function() return #lines end,
    }
end

test("addon e dependencia carregam corretamente", function()
    assertNotNil(_G.DynamicTooltips)
    assertNotNil(_G.DynamicTooltipsPtBR)
    assertNotNil(_G.DynamicTooltipsPtBR.ParsePtBR)
    assertNotNil(_G.DynamicTooltipsPtBR.OutputPtBR)
    assertNotNil(_G.DynamicTooltipsPtBR.Bridge)
    assertNotNil(_G.DynamicTooltipsPtBR.Collector)
end)

test("CleanTooltipText normaliza milhares e decimais pt-BR e en-US", function()
    local clean = DynamicTooltipsPtBR.ParsePtBR.CleanTooltipText
    assertEquals(clean("|cff00ff001.234|r a |cff00ff002.567|r"), "1234 a 2567")
    assertEquals(clean("1.234.567 de dano"), "1234567 de dano")
    assertEquals(clean("1,5 s de lançamento"), "1.5 s de lançamento")
    assertEquals(clean("2,267 damage"), "2267 damage")
    assertEquals(clean("$w1 de dano"), "? de dano")
end)

test("ParsePtBR reconhece linhas de Meta em pt-BR", function()
    local P = DynamicTooltipsPtBR.ParsePtBR
    assertEquals(P.CostKind("298 de Mana"), "mana")
    assertEquals(P.CostKind("25 de Raiva"), "cost")
    assertEquals(P.CostKind("40 de Energia"), "cost")
    assertEquals(P.CostKind("1 a 5 Pontos de Combo"), "combo")
    assertTrue(P.IsRange("30 m de alcance"))
    assertTrue(P.IsRange("Alcance de 30 m"))
    assertTrue(P.IsRange("Inimigo: alcance de 36 m"))
    assertTrue(P.IsRange("Aliado: alcance de 40 m"))
    assertTrue(P.IsRange("8-25 m de alcance"))
    assertTrue(P.IsRange("Alcance de ataques corpo a corpo"))
    assertTrue(P.IsRange("Alcance ilimitado"))
    assertEquals(P.CostKind("50 de Concentração"), "cost")
    assertEquals(P.CostKind("62 pontos de vida, mais 47 por segundo"), "cost")
    assertTrue(P.IsCastTime("Lançamento de 1.5 s"))
    assertTrue(P.IsCastTime("Instantâneo"))
    assertTrue(P.IsCastTime("Canalizado"))
    assertTrue(P.IsCastTime("Próximo corpo a corpo"))
    assertTrue(P.IsCooldown("Recarga de 6 s"))
    assertTrue(P.IsCooldown("Recarga de 1.5 min"))
    assertTrue(P.IsCooldown("Recarga de 1 h"))
end)

test("ParsePtBR extrai dano direto, DoT, HoT, absorcao e arma", function()
    local P = DynamicTooltipsPtBR.ParsePtBR

    local mn, mx = P.ParseBaseDamageFromTooltip(FakeTooltip({ "Lança uma bola de fogo que causa 1.150 a 1.320 de dano de Fogo." }))
    assertEquals(mn, 1150)
    assertEquals(mx, 1320)

    local dotMin, dotMax = P.ParseBaseDamageFromTooltip(FakeTooltip({ "Corrompe o alvo, causando 666 de dano de Sombra ao longo de 18 s." }))
    assertEquals(dotMin, 666)
    assertEquals(dotMax, 666)
    assertEquals(P.ParsePeriodicDuration(FakeTooltip({ "Corrompe o alvo, causando 666 de dano de Sombra ao longo de 18 s." })), 18)

    local shMin = P.ParseBaseDamageFromTooltip(FakeTooltip({ "Absorve 1.265 de dano." }))
    assertEquals(shMin, 1265)

    local pct = P.ParseWeaponPercent(FakeTooltip({ "Causa 150% do dano da arma mais 68." }))
    assertEquals(pct, 150)

    local mut = P.ParsePerWeaponBonus(FakeTooltip({ "75% do dano da arma mais 19 com cada arma." }))
    assertEquals(mut, 19)
end)

test("ParsePtBR extrai pontos de combo e parte periodica de hibridos", function()
    local P = DynamicTooltipsPtBR.ParsePtBR

    local tipHybrid = FakeTooltip({ "Causa 220 a 260 de dano Arcano e mais 480 de dano Arcano ao longo de 12 s." })
    assertEquals(P.ParseDotBaseDamageFromTooltip(tipHybrid), 480)

    local tipRegrowth = FakeTooltip({ "Cura o alvo em 1.003 a 1.119 e mais 1.064 de vida ao longo de 21 s." })
    assertEquals(P.ParseHotBaseHealingFromTooltip(tipRegrowth), 1064)

    local tipCP = FakeTooltip({
        "Golpe finalizador que causa dano por ponto de combo:",
        "1 ponto: 45-60 de dano",
        "5 pontos: 225-300 de dano",
    })
    local cp = P.ParseComboPointDamage(tipCP)
    assertNotNil(cp)
    assertEquals(cp[1].min, 45)
    assertEquals(cp[1].max, 60)
    assertEquals(cp[5].min, 225)
    assertEquals(cp[5].max, 300)
end)

test("Bridge normaliza texto pt-BR para o parser original en-US", function()
    local norm = DynamicTooltipsPtBR.Bridge.NormalizeLineForOriginalParser
    assertEquals(norm("298 de Mana"), "298 Mana")
    assertEquals(norm("30 m de alcance"), "30 yd range")
    assertEquals(norm("1,5 s de lançamento"), "1.5 sec cast")
    assertEquals(norm("Instantâneo"), "Instant")
    assertEquals(norm("7 s de recarga"), "7 sec cooldown")
    assertContains(norm("Causa 1.150 a 1.320 de dano de Fogo."), "1150 to 1320")
    assertContains(norm("mais 480 de dano Arcano ao longo de 12 s."), "over 12 sec")
end)

test("OutputPtBR traduz rotulos preservando codigos de cor", function()
    local O = DynamicTooltipsPtBR.OutputPtBR
    DynamicTooltipsPtBR.DB.translateOutput = true
    assertEquals(O.TranslateText("Base Damage: |cff00d900150-200|r"), "Dano Base: |cff00d900150-200|r")
    assertEquals(O.TranslateText("Crit Chance: |cffff595912.5%|r"), "Chance de Crítico: |cffff595912.5%|r")
    assertEquals(O.TranslateText("Alt: details"), "Alt: detalhes")
    assertEquals(O.TranslateText("GCD: none"), "GCD: nenhum")
end)

test("deteccao de modo hibrido alterna entre bridge e hook", function()
    local DTP = DynamicTooltipsPtBR
    local DT = DynamicTooltips
    local prevForce = DTP.DB.forceEnable
    local prevHook = DT.LocaleHookVersion

    DTP.DB.forceEnable = true
    DT.LocaleHookVersion = nil
    assertEquals(DTP.GetMode(), "bridge")

    DT.LocaleHookVersion = 1
    assertEquals(DTP.GetMode(), "hook")

    DT.LocaleHookVersion = prevHook
    DTP.DB.forceEnable = prevForce
end)

test("LocaleData mapeia talentos coletados de Paladin e Priest por spellID e nome pt-BR", function()
    local LD = DynamicTooltipsPtBR.LocaleData
    assertEquals(LD.TalentSpellIDToEn[1311087], "Sacred Arbiter")
    assertEquals(LD.TalentSpellIDToEn[20127], "Bastion")
    assertEquals(LD.TalentSpellIDToEn[15259], "Darkness")
    assertEquals(LD.TalentSpellIDToEn[14748], "Improved Power Word: Shield")
    assertEquals(LD.TalentSpellIDToEn[14889], "Holy Specialization")
    assertEquals(LD.TalentPtToEn["trevas"], "Darkness")
    assertEquals(LD.TalentPtToEn["palavra de poder aprimorada: escudo"], "Improved Power Word: Shield")
    assertEquals(LD.TalentPtToEn["especialização sagrada"], "Holy Specialization")
    assertEquals(LD.TalentPtToEn["arbítrio sagrado"], "Sacred Arbiter")
    assertEquals(LD.TalentPtToEn["reduto"], "Bastion")
end)

test("ParsePtBR.CanonicalizeMeta converte meta pt-BR para formato exigido por Scaling.lua", function()
    local C = DynamicTooltipsPtBR.ParsePtBR.CanonicalizeMeta
    assertEquals(C("mana", "150 de Mana"), "150 Mana")
    assertEquals(C("cost", "40 de Energia"), "40 Energy")
    assertEquals(C("cost", "25 de Raiva"), "25 Rage")
    assertEquals(C("cost", "50 de Concentração"), "50 Focus")
    assertEquals(C("castTime", "Lançamento de 1,3 s"), "1.3 sec cast")
    assertEquals(C("castTime", "Instantâneo"), "Instant")
    assertEquals(C("castTime", "Canalizado"), "Channeled")
    assertEquals(C("castTime", "Próximo corpo a corpo"), "Next melee")
    assertEquals(C("cooldown", "Recarga de 8 s"), "8 sec cooldown")
    assertEquals(C("cooldown", "Recarga de 1,5 min"), "1.5 min cooldown")
    assertEquals(C("range", "Alcance de 30 m"), "30 yd range")
    assertEquals(C("range", "Alcance de ataques corpo a corpo"), "Melee Range")
end)

test("OutputPtBR traduz linhas de eficiencia e DPS por lancamento/recarga", function()
    local O = DynamicTooltipsPtBR.OutputPtBR
    DynamicTooltipsPtBR.DB.translateOutput = true
    assertEquals(O.TranslateText("Efficiency: |cff80ccff1.25|r damage per Mana"), "Eficiência: |cff80ccff1.25|r dano por Mana")
    assertEquals(O.TranslateText("|cffffa600115.4|r Damage per Second (1.3 sec cast)"), "|cffffa600115.4|r de Dano por Segundo (1.3 s de lançamento)")
    assertEquals(O.TranslateText("|cffffa60018.9|r Damage per Second (8 sec cooldown)"), "|cffffa60018.9|r de Dano por Segundo (8 s de recarga)")
end)

test("LocaleData e parsers cobrem talentos e feiticos coletados de Mage", function()
    local LD = DynamicTooltipsPtBR.LocaleData
    local P = DynamicTooltipsPtBR.ParsePtBR
    local norm = DynamicTooltipsPtBR.Bridge.NormalizeLineForOriginalParser

    assertEquals(LD.TalentSpellIDToEn[11124], "Fire Power")
    assertEquals(LD.TalentSpellIDToEn[11242], "Arcane Impact")
    assertEquals(LD.TalentSpellIDToEn[400574], "Arcane Blast")
    assertEquals(LD.TalentSpellIDToEn[18459], "Incineration")
    assertEquals(LD.TalentSpellIDToEn[11190], "Improved Cone of Cold")
    assertEquals(LD.TalentPtToEn["poder de fogo"], "Fire Power")

    local tipFireball = FakeTooltip({ "Lança uma bola flamejante que causa 131 a 175 de dano de Fogo e mais 24 de dano de Fogo ao longo de 8 s." })
    local mn, mx = P.ParseBaseDamageFromTooltip(tipFireball)
    assertEquals(mn, 131)
    assertEquals(mx, 175)
    assertEquals(P.ParseDotBaseDamageFromTooltip(tipFireball), 24)
    assertEquals(P.ParsePeriodicDuration(tipFireball), 8)
    assertContains(norm("Lança uma bola flamejante que causa 131 a 175 de dano de Fogo e mais 24 de dano de Fogo ao longo de 8 s."), "additional 24 Fogo damage over 8 sec")

    local tipFFB = FakeTooltip({ "Lança uma seta de fogofrio contra o inimigo, causando de 92 a 108 de dano de Fogofrio, reduzindo em 40% a velocidade de movimento e causando mais 27 de dano de Fogofrio ao longo de 9 s." })
    local fMin, fMax = P.ParseBaseDamageFromTooltip(tipFFB)
    assertEquals(fMin, 92)
    assertEquals(fMax, 108)
    assertEquals(P.ParseDotBaseDamageFromTooltip(tipFFB), 27)
    assertEquals(P.ParsePeriodicDuration(tipFFB), 9)

    local tipBarrier = FakeTooltip({ "Você se protege, absorvendo 811 de dano e aumentando em 15% seu dano de Gelo por 1 min." })
    local bMin = P.ParseBaseDamageFromTooltip(tipBarrier)
    assertEquals(bMin, 811)

    local tipMissiles = FakeTooltip({ "Dispara Mísseis Arcanos contra o inimigo, causando 130 de dano Arcano a cada segundo por 5 s." })
    local mMin = P.ParseBaseDamageFromTooltip(tipMissiles)
    assertEquals(mMin, 130)
end)
