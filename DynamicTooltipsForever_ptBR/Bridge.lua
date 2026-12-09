-- DynamicTooltipsForever_ptBR: Modo Bridge Fallback (100% externo, zero edição no original)
-- Ativado automaticamente quando DT.LocaleHookVersion não está presente.
-- Estratégia:
--   1. Pré-hook em TooltipDataProcessor (registrado em ADDON_LOADED, antes do PLAYER_LOGIN do original):
--      normaliza data.lines em memória para formato compatível com o Parse.lua original,
--      sem alterar os FontStrings visíveis em português na tela.
--   2. Pós-hook (registrado após PLAYER_LOGIN do original):
--      trata linhas de Meta / Combo Points em pt-BR nos FontStrings visíveis e
--      traduz as linhas adicionadas pelo addon para pt-BR via OutputPtBR.

local _, DTP = ...

DTP.Bridge = {}
local B = DTP.Bridge

local preHooksRegistered = false
local postHooksRegistered = false

local function IsSecret(v)
    local DT = DTP.GetDT()
    if DT and DT.Math and DT.Math.IsSecretValue then
        return DT.Math.IsSecretValue(v)
    end
    return false
end

-- Normaliza uma linha de tooltip pt-BR para o formato esperado pelos regex de Parse.lua (en-US).
-- Roda apenas sobre data.lines em memória; o texto exibido na tela continua em português!
function B.NormalizeLineForOriginalParser(text)
    if type(text) ~= "string" or text == "" then return text end
    local P = DTP.ParsePtBR
    local s = P.CleanTooltipText(P.ResolveGrammar(text))

    -- Linhas de Meta inteiras
    if s:match("^%d+%s+de%s+[Mm]ana$") then
        return (s:gsub("^(%d+)%s+de%s+[Mm]ana$", "%1 Mana"))
    end
    if s:match("^%d+%s+de%s+[Rr]aiva$") or s:match("^%d+%s+[Rr]aiva$") then
        return (s:gsub("^(%d+).+$", "%1 Rage"))
    end
    if s:match("^%d+%s+de%s+[Ee]nergia$") or s:match("^%d+%s+[Ee]nergia$") then
        return (s:gsub("^(%d+).+$", "%1 Energy"))
    end
    if s:match("^%d+%s+de%s+[Cc]oncentração$") or s:match("^%d+%s+[Cc]oncentração$")
        or s:match("^%d+%s+de%s+[Ff]oco$") or s:match("^%d+%s+[Ff]oco$") then
        return (s:gsub("^(%d+).+$", "%1 Focus"))
    end
    if s:match("^%d+%s+pontos?%s+de%s+[Vv]ida,%s+mais%s+%d+%s+por%s+segundo$") then
        return (s:gsub("^(%d+)%s+pontos?%s+de%s+[Vv]ida,%s+mais%s+(%d+)%s+por%s+segundo$", "%1 Health, plus %2 per sec"))
    end
    if s:match("^%d+%s+pontos?%s+de%s+[Vv]ida$") then
        return (s:gsub("^(%d+).+$", "%1 Health"))
    end
    if s:match("^[%d%-]+%s*m%s+de%s+alcance$") then
        return (s:gsub("^([%d%-]+)%s*m%s+de%s+alcance$", "%1 yd range"))
    end
    if s:match("^[Aa]lcance%s+de%s+[%d%-]+%s*m$") then
        return (s:gsub("^[Aa]lcance%s+de%s+([%d%-]+)%s*m$", "%1 yd range"))
    end
    if s:match("^[^:]+:%s*[Aa]lcance%s+de%s+[%d%-]+%s*m$") then
        return (s:gsub("^[^:]+:%s*[Aa]lcance%s+de%s+([%d%-]+)%s*m$", "%1 yd range"))
    end
    if s:match("^[Aa]lcance%s+de%s+ataques%s+corpo%s+a%s+corpo$")
        or s:match("^[Aa]lcance%s+corpo%s+a%s+corpo$")
        or s:match("^[Cc]orpo%s+a%s+corpo$") then
        return "Melee Range"
    end
    if s:match("^[Aa]lcance%s+ilimitado$") then
        return "Unlimited range"
    end
    if s:match("^[Ll]ançamento%s+de%s+[%d%.]+%s+s$") then
        return (s:gsub("^[Ll]ançamento%s+de%s+([%d%.]+)%s+s$", "%1 sec cast"))
    end
    if s:match("^[%d%.]+%s+s%s+de%s+lançamento$") then
        return (s:gsub("^([%d%.]+)%s+s%s+de%s+lançamento$", "%1 sec cast"))
    end
    if s:match("^[Ii]nstantâne[oa]$") or s:match("^[Ll]ançamento%s+instantâneo$") then
        return "Instant"
    end
    if s:match("^[Cc]analizad[oa]$") then
        return "Channeled"
    end
    if s:match("^[Pp]róximo%s+corpo%s+a%s+corpo$")
        or s:match("^[Pp]róximo%s+ataque%s+corpo%s+a%s+corpo$")
        or s:match("^[Pp]róximo%s+golpe$") then
        return "Next melee"
    end
    if s:match("^[Rr]ecarga%s+de%s+[%d%.]+%s+s$") then
        return (s:gsub("^[Rr]ecarga%s+de%s+([%d%.]+)%s+s$", "%1 sec cooldown"))
    end
    if s:match("^[Rr]ecarga%s+de%s+[%d%.]+%s+min$") then
        return (s:gsub("^[Rr]ecarga%s+de%s+([%d%.]+)%s+min$", "%1 min cooldown"))
    end
    if s:match("^[Rr]ecarga%s+de%s+[%d%.]+%s+h$") then
        return (s:gsub("^[Rr]ecarga%s+de%s+([%d%.]+)%s+h$", "%1 hr cooldown"))
    end
    if s:match("^[%d%.]+%s+s%s+de%s+recarga$") then
        return (s:gsub("^([%d%.]+)%s+s%s+de%s+recarga$", "%1 sec cooldown"))
    end
    if s:match("^[%d%.]+%s+min%s+de%s+recarga$") then
        return (s:gsub("^([%d%.]+)%s+min%s+de%s+recarga$", "%1 min cooldown"))
    end
    if s:match("^[%d%.]+%s+h%s+de%s+recarga$") then
        return (s:gsub("^([%d%.]+)%s+h%s+de%s+recarga$", "%1 hr cooldown"))
    end

    -- Combo points (linhas de finisher e custo)
    s = s:gsub("(%d+)%s+a%s+(%d+)%s+[Pp]ontos?%s+de%s+[Cc]ombo", "%1 to %2 Combo Points")
    s = s:gsub("(%d+)%s+[Pp]ontos?%s*:", "%1 points:")

    -- Porcentagem de arma / bônus por arma
    s = s:gsub("(%d+)%%%s+do%s+dano%s+da%s+arma", "%1%% weapon damage")
    s = s:gsub("(%d+)%%%s+de%s+dano%s+da%s+arma", "%1%% weapon damage")
    s = s:gsub("(%d+)%%%s+do%s+dano%s+normal%s+mais%s+(%d+)", "%1%% normal damage plus %2")
    s = s:gsub("(%d+)%%%s+do%s+dano%s+normal", "%1%% normal damage")
    s = s:gsub("(%d+)%%%s+do%s+dano%s+mais%s+(%d+)", "%1%% damage plus %2")
    s = s:gsub("dano%s+da%s+sua%s+arma%s+mais%s+(%d+)", "weapon damage plus %1")
    s = s:gsub("dano%s+da%s+arma%s+corpo%s+a%s+corpo%s+mais%s+(%d+)", "weapon damage plus %1")
    s = s:gsub("dano%s+da%s+arma%s+mais%s+(%d+)", "weapon damage plus %1")
    s = s:gsub("[Aa]umenta%s+em%s+(%d+)%s+o%s+dano", "increases melee damage by %1")
    s = s:gsub("mais%s+(%d+)%s+com%s+cada%s+arma", "additional %1 with each weapon")

    -- Duração periódica e intervalos
    s = s:gsub("ao%s+longo%s+de%s+(%d+)%s+s%f[%A]", "over %1 sec")
    s = s:gsub("ao%s+longo%s+de%s+(%d+)%s+seg%.?", "over %1 sec")
    s = s:gsub("a%s+cada%s+(%d+)%s+s%f[%A]", "every %1 sec")
    s = s:gsub("(%d+)%s+a%s+(%d+)", "%1 to %2")

    -- Híbridos DoT/HoT e ações principais
    s = s:gsub("mais%s+(%d+)%s+de%s+dano%s+d[eo]%s+([%a]+)%s+over", "additional %1 %2 damage over")
    s = s:gsub("mais%s+(%d+)%s+de%s+dano%s+([%a]+)%s+over", "additional %1 %2 damage over")
    s = s:gsub("mais%s+(%d+)%s+de%s+dano%s+over", "additional %1 damage over")
    s = s:gsub("mais%s+(%d+)%s+de%s+vida%s+over", "additional %1 health over")
    s = s:gsub("mais%s+(%d+)%s+over", "another %1 over")
    s = s:gsub("(%d+)%s+de%s+dano%s+adicional", "additional %1 damage")
    s = s:gsub("mais%s+(%d+)%s+de%s+dano", "damage plus %1")
    s = s:gsub("(%d+)%s+de%s+dano", "%1 damage")
    s = s:gsub("(%d+)%s+de%s+cura", "%1 healing")
    s = s:gsub("cura%s+de%s+(%d+)", "heals for %1")
    s = s:gsub("[Rr]estaurar?%s+(%d+)%s+pontos?%s+de%s+mana", "restore %1 Mana")
    s = s:gsub("[Rr]estaurar?%s+(%d+)%s+pontos?%s+de%s+vida", "heals for %1")
    s = s:gsub("(%d+)%s+pontos?%s+de%s+vida", "%1 health")
    s = s:gsub("(%d+)%s+de%s+vida", "%1 health")
    s = s:gsub("[Cc]ausando%s+", "causing ")
    s = s:gsub("[Cc]ausa%s+", "causes ")
    s = s:gsub("[Ii]nflige%s+", "deals ")
    s = s:gsub("[Aa]bsorve%s+", "Absorbs ")
    s = s:gsub("[Aa]bsorvendo%s+", "absorbing ")
    s = s:gsub("[Cc]ura%s+(.-)%s+em%s+", "Heals %1 for ")
    s = s:gsub("[Cc]ura%s+(%d+)", "Heals %1")
    s = s:gsub("[Rr]estaura%s+", "Restores ")
    s = s:gsub("[Tt]ransfere%s+", "Transfers ")
    s = s:gsub("[Dd]rena%s+", "Drains ")
    s = s:gsub("[Oo]s%s+primeiros?%s+(%d+)%s+inimig%a*", "The first %1 enemies")

    return s
end

-- Converte temporariamente apenas as linhas de Meta visíveis nos FontStrings (ex.: "150 de Mana",
-- "Lançamento de 1,3 s", "Recarga de 8 s", "Alcance de 30 m") para en-US canônico ANTES de
-- ProcessSpellTooltip rodar, para que ExtractAndHideBlizzardMeta e Scaling.lua (DPS, Cooldown DPS,
-- Eficiência de Mana/Energia/Lançamento) recebam `meta` completo. Guarda os textos originais pt-BR
-- para restaurar a exibição em português no pós-hook.
local function PrepareMetaFontStrings(tooltip)
    local P = DTP.ParsePtBR
    local name = tooltip.GetName and tooltip:GetName()
    if not name or not tooltip.NumLines then return nil end

    local saved = {
        lines = {},
        firstLine = nil,
        mana = nil,
        displayCost = nil,
        displayComboCost = nil,
        displayRange = nil,
        displayCastTime = nil,
        displayCooldown = nil,
    }

    local function TranslateMetaText(raw)
        if type(raw) ~= "string" or raw == "" or IsSecret(raw) then return nil, nil end
        local clean = P.CleanTooltipText(P.ResolveGrammar(raw))
        local parts = P.CostParts(clean)
        if parts then
            local enParts = {}
            for _, part in ipairs(parts) do
                if part.kind == "mana" then
                    saved.mana = part.text:match("(%d+)")
                    enParts[#enParts + 1] = P.CanonicalizeMeta("mana", part.text)
                elseif part.kind == "cost" then
                    saved.displayCost = part.text
                    enParts[#enParts + 1] = P.CanonicalizeMeta("cost", part.text)
                else
                    saved.displayComboCost = part.text
                    enParts[#enParts + 1] = P.CanonicalizeMeta("combo", part.text)
                end
            end
            return table.concat(enParts, "\n"), "cost"
        end
        if P.IsRange(clean) then
            saved.displayRange = raw
            return P.CanonicalizeMeta("range", clean), "range"
        end
        if P.IsCastTime(clean) then
            saved.displayCastTime = raw
            return P.CanonicalizeMeta("castTime", clean), "castTime"
        end
        if P.IsCooldown(clean) then
            saved.displayCooldown = raw
            return P.CanonicalizeMeta("cooldown", clean), "cooldown"
        end
        return nil, nil
    end

    for i = 2, tooltip:NumLines() do
        local leftFS = _G[name .. "TextLeft" .. i]
        local rightFS = _G[name .. "TextRight" .. i]
        local leftRaw = leftFS and leftFS.GetText and leftFS:GetText()
        local rightRaw = rightFS and rightFS.GetText and rightFS:GetText()

        local leftEn = TranslateMetaText(leftRaw)
        local rightEn = TranslateMetaText(rightRaw)

        if leftEn or rightEn then
            saved.lines[i] = { left = leftRaw, right = rightRaw }
            if not saved.firstLine then saved.firstLine = i end
            if leftEn and leftFS then leftFS:SetText(leftEn) end
            if rightEn and rightFS then rightFS:SetText(rightEn) end
        end
    end

    return saved.firstLine and saved or nil
end

local function OnPreSpellData(tooltip, data)
    if DTP.GetMode() ~= "bridge" then return end
    if not tooltip or type(data) ~= "table" or type(data.lines) ~= "table" then return end

    tooltip._ptbrPreLineCount = tooltip.NumLines and tooltip:NumLines() or 1
    tooltip._ptbrNormalized = true
    tooltip._ptbrOrigMeta = PrepareMetaFontStrings(tooltip)

    for _, line in ipairs(data.lines) do
        local left = line.leftText
        if type(left) == "string" and left ~= "" and not IsSecret(left) then
            line.leftText = B.NormalizeLineForOriginalParser(left)
        end
    end
end

local function OnPostSpellData(tooltip, data)
    if DTP.GetMode() ~= "bridge" then return end
    if not tooltip then return end

    local DT = DTP.GetDT()
    local P = DTP.ParsePtBR
    local origMeta = tooltip._ptbrOrigMeta
    tooltip._ptbrOrigMeta = nil

    -- Se DynamicTooltipsForever não processou este tooltip (ex.: desativado ou texto secreto),
    -- restaura os FontStrings originais de meta em português sem deixar nada em inglês.
    if not tooltip.DT_isSpellTooltip then
        if origMeta and tooltip.GetName then
            local name = tooltip:GetName()
            for i, pair in pairs(origMeta.lines) do
                local leftFS = _G[name .. "TextLeft" .. i]
                local rightFS = _G[name .. "TextRight" .. i]
                if leftFS and pair.left then leftFS:SetText(pair.left); leftFS:Show() end
                if rightFS and pair.right then rightFS:SetText(pair.right); rightFS:Show() end
            end
        end
        return
    end

    -- Restaura a linha compacta de meta sob o nome em português (com cores do tema)
    if origMeta and P and P.ShowMetaUnderName then
        local spellID = tooltip.DT_processedSpell
        local manaCost = origMeta.mana and tonumber(origMeta.mana)
            or (DT and DT.Parse and DT.Parse.GetSpellManaCost and DT.Parse.GetSpellManaCost(spellID))
        P.ShowMetaUnderName(tooltip, origMeta, manaCost)
    end

    -- Oculta tabela de pontos de combo em pt-BR quando Shift não está pressionado
    if P and DT and not (DT.ShowAll and DT.ShowAll()) then
        P.HideComboPointTable(tooltip)
    end

    -- Traduz as linhas adicionadas pelo DynamicTooltipsForever para pt-BR
    if DTP.OutputPtBR and DTP.OutputPtBR.TranslateTooltipLines then
        local fromLine = (tooltip._ptbrPreLineCount or 1) + 1
        DTP.OutputPtBR:TranslateTooltipLines(tooltip, fromLine)
    end
end

local function RegisterTooltipTypes(callback)
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType) then
        return
    end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, callback)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.UnitAura, callback)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.PetAction, callback)
    if Enum.TooltipDataType.Macro ~= nil then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Macro, callback)
    end
end

function B:RegisterPreHooks()
    if preHooksRegistered then return end
    RegisterTooltipTypes(OnPreSpellData)
    preHooksRegistered = true
    DTP.Debug("Bridge: pré-hooks registrados antes do PLAYER_LOGIN.")
end

function B:Activate()
    if postHooksRegistered then return end
    -- Agenda para o próximo frame garantindo registro DEPOIS do HookTooltips() do original
    local function RegisterPost()
        if postHooksRegistered then return end
        RegisterTooltipTypes(OnPostSpellData)
        postHooksRegistered = true
        DTP.Debug("Bridge: pós-hooks registrados após DynamicTooltipsForever.")
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0, RegisterPost)
    else
        RegisterPost()
    end
end
