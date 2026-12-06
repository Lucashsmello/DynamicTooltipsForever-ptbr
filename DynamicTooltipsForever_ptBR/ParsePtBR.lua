-- DynamicTooltipsForever_ptBR: parser nativo de tooltips em pt-BR (com fallback en-US)
-- Usado diretamente no Modo Hook Limpo (DT.Parse.*) e também como base para o Modo Bridge.

local _, DTP = ...

DTP.ParsePtBR = {}
local P = DTP.ParsePtBR

local function IsSecret(v)
    local DT = DTP.GetDT()
    if DT and DT.Math and DT.Math.IsSecretValue then
        return DT.Math.IsSecretValue(v)
    end
    return false
end

local function SafeGetText(fs)
    if not fs or not fs.GetText then return "" end
    local text = fs:GetText()
    if type(text) ~= "string" or IsSecret(text) then return "" end
    return text
end

-- Remove códigos de cor, placeholders não preenchidos e separadores de milhar (pt-BR "." e en-US ",").
-- Preserva decimais ("1,5" -> "1.5" quando seguido de 1 ou 2 dígitos).
function P.CleanTooltipText(text)
    local clean = (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    clean = clean:gsub("%$%b{}", "?"):gsub("%$[%w%.]+", "?")
    -- Separador de milhar en-US: "1,234,567" -> "1234567"
    clean = clean:gsub("(%d),(%d%d%d)(%f[%D])", "%1%2"):gsub("(%d),(%d%d%d)(%f[%D])", "%1%2")
    -- Separador de milhar pt-BR: "1.234.567" -> "1234567"
    clean = clean:gsub("(%d)%.(%d%d%d)(%f[%D])", "%1%2"):gsub("(%d)%.(%d%d%d)(%f[%D])", "%1%2")
    -- Decimal pt-BR: "1,5" -> "1.5" (1 ou 2 casas decimais)
    clean = clean:gsub("(%d),(%d%d?)(%f[%D])", "%1.%2")
    return clean
end

-- Resolve códigos gramaticais da Blizzard: "|4singular:plural;" e remove escapes "|3-x(...)"
function P.ResolveGrammar(text)
    if type(text) ~= "string" then return "" end
    if text:find("|4", 1, true) then
        text = text:gsub("()|4([^:;]*):([^;]*);", function(pos, one, many)
            local last
            for n in text:sub(1, pos - 1):gmatch("%d+%.?%d*") do last = n end
            return (last and tonumber(last) == 1) and one or many
        end)
    end
    return text
end

-- ============================================================================
-- LINHAS DE META (Custo, Alcance, Tempo de Lançamento, Recarga) — pt-BR + en-US
-- ============================================================================

function P.CostKind(t)
    if type(t) ~= "string" or t == "" then return nil end
    -- Mana
    if t:match("^%d+%s+de%s+[Mm]ana$") or t:match("^%d+%s+[Mm]ana$") then return "mana" end
    -- Outros recursos (Raiva, Energia, Concentração/Foco / Rage, Energy, Focus)
    if t:match("^%d+%s+de%s+[Rr]aiva$") or t:match("^%d+%s+[Rr]aiva$")
        or t:match("^%d+%s+de%s+[Ee]nergia$") or t:match("^%d+%s+[Ee]nergia$")
        or t:match("^%d+%s+de%s+[Cc]oncentração$") or t:match("^%d+%s+[Cc]oncentração$")
        or t:match("^%d+%s+de%s+[Ff]oco$") or t:match("^%d+%s+[Ff]oco$")
        or t:match("^%d+%s+Rage$") or t:match("^%d+%s+Energy$") or t:match("^%d+%s+Focus$") then
        return "cost"
    end
    -- Vida (Health Funnel / Funil de Vida: "62 pontos de vida, mais 47 por segundo")
    if t:match("^%d+%s+pontos?%s+de%s+[Vv]ida") or t:match("^%d+%s+de%s+[Vv]ida$") or t:match("^%d+%s+[Vv]ida$")
        or t:match("^%d+%s+de%s+[Vv]ida,") or t:match("^%d+%s+[Vv]ida,")
        or t:match("^%d+%s+Health$") or t:match("^%d+%s+Health,%s+plus%s+%d+%s+per%s+sec$") then
        return "cost"
    end
    -- Pontos de Combo
    if t:match("^%d+%s+a%s+%d+%s+[Pp]ontos?%s+de%s+[Cc]ombo$")
        or t:match("^%d+%s+[Pp]ontos?%s+de%s+[Cc]ombo$")
        or t:match("^%d+%s+to%s+%d+%s+Combo%s+Points?$") then
        return "combo"
    end
    return nil
end

function P.CostParts(t)
    if type(t) ~= "string" or t == "" then return nil end
    local parts = {}
    for part in (t .. "\n"):gmatch("(.-)\n") do
        local kind = P.CostKind(part)
        if not kind then return nil end
        parts[#parts + 1] = { kind = kind, text = part }
    end
    return parts
end

function P.IsRange(t)
    if type(t) ~= "string" then return false end
    return (t:match("^[%d%-]+%s*m%s+de%s+alcance$") ~= nil)
        or (t:match("^[Aa]lcance%s+de%s+[%d%-]+%s*m$") ~= nil)
        or (t:match("^[^:]+:%s*[Aa]lcance%s+de%s+[%d%-]+%s*m$") ~= nil)
        or (t:match("^[Aa]lcance%s+de%s+ataques%s+corpo%s+a%s+corpo$") ~= nil)
        or (t:match("^[Aa]lcance%s+corpo%s+a%s+corpo$") ~= nil)
        or (t:match("^[Cc]orpo%s+a%s+corpo$") ~= nil)
        or (t:match("^[Aa]lcance%s+ilimitado$") ~= nil)
        or (t:match("^[%d%-]+%s+yd%s+range$") ~= nil)
        or (t:match("^Melee%s+[Rr]ange$") ~= nil)
        or (t:match("^Unlimited%s+range$") ~= nil)
end

function P.IsCastTime(t)
    if type(t) ~= "string" then return false end
    return (t:match("^[%d%.]+%s+s%s+de%s+lançamento$") ~= nil)
        or (t:match("^[%d%.]+%s+seg%.?%s+de%s+lançamento$") ~= nil)
        or (t:match("^[Ll]ançamento%s+de%s+[%d%.]+%s+s$") ~= nil)
        or (t:match("^[Ii]nstantâne[oa]$") ~= nil)
        or (t:match("^[Ll]ançamento%s+instantâneo$") ~= nil)
        or (t:match("^[Cc]analizad[oa]$") ~= nil)
        or (t:match("^[Pp]róximo%s+corpo%s+a%s+corpo$") ~= nil)
        or (t:match("^[Pp]róximo%s+ataque%s+corpo%s+a%s+corpo$") ~= nil)
        or (t:match("^[Pp]róximo%s+golpe$") ~= nil)
        or (t:match("^[%d%.]+%s+sec%s+cast$") ~= nil)
        or (t:match("^[Ii]nstant$") ~= nil)
        or (t:match("^[Ii]nstant%s+[Cc]ast$") ~= nil)
        or (t:match("^Channeled$") ~= nil)
        or (t:match("^Next%s+melee$") ~= nil)
end

function P.IsCooldown(t)
    if type(t) ~= "string" then return false end
    return (t:match("^[%d%.]+%s+s%s+de%s+recarga$") ~= nil)
        or (t:match("^[%d%.]+%s+seg%.?%s+de%s+recarga$") ~= nil)
        or (t:match("^[%d%.]+%s+min%s+de%s+recarga$") ~= nil)
        or (t:match("^[%d%.]+%s+h%s+de%s+recarga$") ~= nil)
        or (t:match("^[%d%.]+%s+hr%s+de%s+recarga$") ~= nil)
        or (t:match("^[Rr]ecarga%s+de%s+[%d%.]+%s+%a+") ~= nil)
        or (t:match("^[%d%.]+%s+sec%s+cooldown$") ~= nil)
        or (t:match("^[%d%.]+%s+min%s+cooldown$") ~= nil)
        or (t:match("^[%d%.]+%s+hr%s+cooldown$") ~= nil)
end

function P.SetGameLines(tooltip, data)
    tooltip.DT_gameLines = nil
    if not data and tooltip.GetPrimaryTooltipData then
        data = tooltip:GetPrimaryTooltipData()
    end
    if type(data) ~= "table" or type(data.lines) ~= "table" then return end
    local texts = {}
    for i, line in ipairs(data.lines) do
        local left = line.leftText
        if IsSecret(left) or IsSecret(line.rightText) then return end
        left = P.ResolveGrammar(left or "")
        local clean = P.CleanTooltipText(left)
        if P.CostParts(clean) or P.IsRange(clean) or P.IsCastTime(clean) or P.IsCooldown(clean) then
            left = ""
        end
        texts[i] = left
    end
    tooltip.DT_gameLines = texts
end

function P.GameLineTexts(tooltip)
    if tooltip.DT_gameLines then return tooltip.DT_gameLines end
    local texts = {}
    local name = tooltip.GetName and tooltip:GetName()
    if not name or not tooltip.NumLines then return texts end
    for i = 1, tooltip:NumLines() do
        texts[i] = SafeGetText(_G[name .. "TextLeft" .. i])
    end
    return texts
end

-- ============================================================================
-- PARSERS DE VALORES DE FEITIÇOS (pt-BR + en-US)
-- ============================================================================

function P.ParseWeaponPercent(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        local pct = clean:match("(%d+)%%%s+do%s+dano%s+da%s+arma")
            or clean:match("(%d+)%%%s+de%s+dano%s+da%s+arma")
            or clean:match("(%d+)%%%s+do%s+dano%s+normal")
            or clean:match("(%d+)%%%s+do%s+dano%s+mais")
            or clean:match("(%d+)%%%s+de%s+dano%s+mais")
            or clean:match("(%d+)%%%s+normal%s+damage")
            or clean:match("(%d+)%%%s+damage%s+plus")
            or clean:match("(%d+)%%%s+weapon%s+damage")
        if pct then return tonumber(pct) end
    end
    return nil
end

function P.ParsePerWeaponBonus(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        local n = clean:match("mais%s+(%d+)%s+com%s+cada%s+arma")
            or clean:match("(%d+)%s+de%s+dano%s+adicional%s+com%s+cada%s+arma")
            or clean:match("adicional%s+de%s+(%d+)%s+com%s+cada%s+arma")
            or clean:match("additional%s+(%d+)%s+with%s+each%s+weapon")
        if n then return tonumber(n) end
    end
    return nil
end

local PROC_PATTERNS = {
    -- pt-BR: "mais 59 de dano Sagrado", "59 de dano Sagrado adicional", "causa 10 a 20 de dano de Fogo adicional"
    { name = "ptbr proc range", pattern = "[Cc]ausa%s+(%d+)%s+a%s+(%d+)%s+de%s+dano.-adicional" },
    { name = "ptbr proc additional", pattern = "(%d+)%s+de%s+dano.-adicional" },
    { name = "ptbr proc mais", pattern = "mais%s+(%d+)%s+de%s+dano" },
    -- en-US fallback
    { name = "seal/enchant additional damage", pattern = "additional%s+(%d+)%s+%a*%s*[Dd]amage" },
    { name = "enchant range damage", pattern = "[Cc]auses%s+(%d+)%s+to%s+(%d+)%s+additional" },
}

local function RejectComboRange(clean, a, b)
    if clean:match(a .. "%s+a%s+" .. (b or "") .. "%s+[Pp]ontos?%s+de%s+[Cc]ombo") then
        return true
    end
    return false
end

local function RejectDuration(clean, value)
    return clean:match("por%s+" .. value .. "%s+s") ~= nil
        or clean:match("durante%s+" .. value .. "%s+s") ~= nil
        or clean:match("for%s+" .. value .. "%s+sec") ~= nil
end

local function RejectCausingPercent(clean)
    return clean:match("[Cc]ausando%s+%d+%%") ~= nil
        or clean:match("[Cc]ausa%s+%d+%%") ~= nil
        or clean:match("[Cc]ausing%s+%d+%%") ~= nil
        or clean:match("[Dd]eals%s+%d+%%") ~= nil
end

local BASE_PATTERNS = {
    -- Intervalo pt-BR: "150 a 200"
    { name = "ptbr range", pattern = "(%d+)%s+a%s+(%d+)", reject = RejectComboRange },
    -- Intervalo en-US: "150 to 200"
    { name = "range", pattern = "(%d+)%s*to%s*(%d+)" },
    -- Totem tick pt-BR: "em 18 a cada 2 s" / "18 de vida a cada"
    { name = "ptbr totem tick", pattern = "em%s+(%d+)%s+a%s+cada" },
    { name = "ptbr totem tick", pattern = "(%d+)%s+de%s+[%a]+%s+a%s+cada" },
    -- HoT/DoT pt-BR: "175 de dano ... ao longo de 15 s", "em 175 ao longo de 15 s"
    { name = "ptbr dot/hot", pattern = "em%s+(%d+)%s+ao%s+longo%s+de" },
    { name = "ptbr dot/hot", pattern = "(%d+)%s+de%s+dano.-ao%s+longo%s+de" },
    { name = "ptbr dot/hot", pattern = "(%d+)%s+pontos?%s+de%s+vida%s+ao%s+longo%s+de" },
    { name = "ptbr dot/hot", pattern = "(%d+)%s+de%s+cura.-ao%s+longo%s+de" },
    -- Dano direto / canalizado pt-BR
    { name = "ptbr causing", pattern = "[Cc]ausando%s+(%d+)", reject = RejectCausingPercent },
    { name = "ptbr causes", pattern = "[Cc]ausa%s+(%d+)", reject = RejectCausingPercent },
    { name = "ptbr inflige", pattern = "[Ii]nflige%s+(%d+)", reject = RejectCausingPercent },
    -- Bônus fixo de arma pt-BR
    { name = "ptbr wd bonus maul", pattern = "[Aa]umenta%s+em%s+(%d+)%s+o%s+dano" },
    { name = "ptbr wd bonus", pattern = "aumenta.-dano.-em%s+(%d+)" },
    { name = "ptbr wd weapon plus", pattern = "dano%s+da%s+.-arma.-mais%s+(%d+)" },
    { name = "ptbr wd normal plus", pattern = "dano%s+normal%s+mais%s+(%d+)" },
    { name = "ptbr wd do dano plus", pattern = "do%s+dano%s+mais%s+(%d+)" },
    { name = "ptbr wd bonus", pattern = "mais%s+(%d+)%s+de%s+dano" },
    { name = "ptbr wd bonus", pattern = "dano%s+mais%s+(%d+)" },
    { name = "ptbr wd bonus", pattern = "(%d+)%s+de%s+dano%s+adicional" },
    { name = "ptbr wd bonus", pattern = "além%s+de%s+(%d+)" },
    { name = "ptbr ap bonus", pattern = "[Pp]oder%s+de%s+[Aa]taque%s+mais%s+(%d+)" },
    -- Restauração de mana / vida pt-BR (Seal of Wisdom, Seal of Light)
    { name = "ptbr mana restore", pattern = "[Rr]estaurar?%s+(%d+).-[Mm]ana" },
    { name = "ptbr health restore", pattern = "[Rr]estaurar?%s+(%d+)%s+pontos?%s+de%s+vida" },
    -- Cura pt-BR
    { name = "ptbr heal every", pattern = "[Cc]ura.-(%d+)%s+de%s+vida%s+a%s+cada" },
    { name = "ptbr heal of", pattern = "cura%s+de%s+(%d+)" },
    { name = "ptbr heal for", pattern = "[Cc]ura.-em%s+(%d+)", reject = RejectDuration },
    { name = "ptbr heal direct", pattern = "[Cc]ura%s+(%d+)" },
    { name = "ptbr restore health", pattern = "[Rr]estaura%s+(%d+)%s+de%s+vida" },
    -- Escudos / Absorção pt-BR
    { name = "ptbr absorb", pattern = "[Aa]bsorve%s+(%d+)" },
    { name = "ptbr absorb", pattern = "[Aa]bsorvendo%s+(%d+)" },
    -- Transferência / Dreno pt-BR
    { name = "ptbr transfer", pattern = "[Tt]ransfere%s+(%d+)" },
    { name = "ptbr drain", pattern = "[Dd]rena%s+(%d+)" },
    -- Fallbacks en-US originais
    { name = "totem tick", pattern = "for%s+(%d+)%s+every" },
    { name = "HoT value", pattern = "for%s+(%d+)%s+over" },
    { name = "HoT value", pattern = "for%s+(%d+).-over%s+%d+", reject = RejectDuration },
    { name = "causing value", pattern = "[Cc]ausing%s+(%d+)", reject = RejectCausingPercent },
    { name = "single value", pattern = "[Dd]eals%s+(%d+)", reject = RejectCausingPercent },
    { name = "single value", pattern = "[Cc]auses%s+(%d+)" },
    { name = "WD bonus", pattern = "increases.-damage%s+by%s+(%d+)" },
    { name = "WD bonus", pattern = "additional%s+(%d+)%s+damage" },
    { name = "WD bonus", pattern = "damage%s+plus%s+(%d+)" },
    { name = "heal for", pattern = "[Hh]eals?%s.-for%s+(%d+)" },
    { name = "absorb", pattern = "[Aa]bsorbs?%s+(%d+)" },
    -- Último recurso pt-BR / en-US
    { name = "ptbr bare dano", pattern = "(%d+)%s+de%s+dano" },
    { name = "ptbr bare cura", pattern = "(%d+)%s+de%s+cura" },
    { name = "bare number", pattern = "(%d+)%s+%a*%s*[Dd]amage" },
    { name = "bare number", pattern = "(%d+)%s+%a*%s*[Hh]ealing" },
}

local function MatchFirst(texts, patterns)
    for _, text in ipairs(texts) do
        local clean = P.CleanTooltipText(text)
        for _, p in ipairs(patterns) do
            local a, b = clean:match(p.pattern)
            if a and not (p.reject and p.reject(clean, a, b)) then
                return tonumber(a), tonumber(b or a)
            end
        end
    end
    return nil
end

function P.ParseBaseDamageFromTooltip(tooltip, data)
    local texts = P.GameLineTexts(tooltip)
    if data and (data.weaponSpeedScaling or data.type == "Proc") then
        local mn, mx = MatchFirst(texts, PROC_PATTERNS)
        if mn then return mn, mx end
    end
    return MatchFirst(texts, BASE_PATTERNS)
end

local function ParseDotBaseDamageRaw(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        -- pt-BR: "mais 600 de dano Arcano ao longo de 12 s", "e 420 de dano de Fogo ao longo de 12 s", "600 de dano ... adicional ao longo de"
        local val = clean:match("mais%s+(%d+)%s+de%s+dano.-ao%s+longo%s+de")
            or clean:match("e%s+(%d+)%s+de%s+dano.-ao%s+longo%s+de")
            or clean:match("adicional%s+de%s+(%d+)%s+de%s+dano.-ao%s+longo%s+de")
            or clean:match("(%d+)%s+de%s+dano.-adicional%s+ao%s+longo%s+de")
            or clean:match("additional%s+(%d+)%s+%a+%s+damage%s+over")
            or clean:match("additional%s+(%d+)%s+damage%s+over")
            or clean:match("and%s+(%d+)%s+%a+%s+damage%s+over")
            or clean:match("and%s+(%d+)%s+damage%s+over")
        if val then return tonumber(val) end
    end
    return nil
end

function P.ParseHealingFromTooltip(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        local hMin, hMax = clean:match("(%d+)%s+a%s+(%d+)%s+de%s+cura")
            or clean:match("[Cc]ura.-(%d+)%s+a%s+(%d+)")
            or clean:match("(%d+)%s+to%s+(%d+)%s+healing")
            or clean:match("[Hh]eal[si]?n?g?.-(%d+)%s+to%s+(%d+)")
        if hMin and hMax then
            return tonumber(hMin), tonumber(hMax)
        end
        local single = clean:match("[Cc]ura.-em%s+(%d+)")
            or clean:match("[Cc]ura%s+(%d+)")
            or clean:match("(%d+)%s+de%s+cura")
            or clean:match("[Hh]eals.-for%s+(%d+)")
            or clean:match("(%d+)%s+healing")
        if single then
            local n = tonumber(single)
            return n, n
        end
    end
    return nil, nil
end

local function ParseHotBaseHealingRaw(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        local val = clean:match("mais%s+(%d+)%s+de%s+vida%s+ao%s+longo%s+de")
            or clean:match("mais%s+(%d+)%s+ao%s+longo%s+de")
            or clean:match("e%s+mais%s+(%d+).-ao%s+longo%s+de")
            or clean:match("[Rr]egenera%s+(%d+).-ao%s+longo%s+de")
            or clean:match("additional%s+(%d+)%s+health%s+over")
            or clean:match("another%s+(%d+)%s+over")
            or clean:match("[Rr]egenerates%s+(%d+)%s+over")
            or clean:match("and%s+(%d+)%s+health%s+over")
        if val then return tonumber(val) end
    end
    return nil
end

function P.ParsePeriodicDuration(tooltip)
    local found
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        for sec in clean:gmatch("ao%s+longo%s+de%s+(%d+)%s+s") do
            sec = tonumber(sec)
            if found and found ~= sec then return nil end
            found = sec
        end
        for sec in clean:gmatch("over%s+(%d+)%s+sec") do
            sec = tonumber(sec)
            if found and found ~= sec then return nil end
            found = sec
        end
    end
    return found
end

local function Memoized(tooltip, key, fn)
    local memo = tooltip.DT_parseMemo
    if not memo then return fn(tooltip) end
    if memo[key] == nil then memo[key] = fn(tooltip) or false end
    return memo[key] or nil
end

function P.ParseDotBaseDamageFromTooltip(tooltip)
    return Memoized(tooltip, "dot", ParseDotBaseDamageRaw)
end

function P.ParseHotBaseHealingFromTooltip(tooltip)
    return Memoized(tooltip, "hot", ParseHotBaseHealingRaw)
end

function P.ParseBloomHealFromTooltip(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        local bloom = clean:match("cura.-em%s+(%d+)")
            or clean:match("heals%s+%w+%s+for%s+(%d+)")
        if bloom then return tonumber(bloom) end
    end
    return nil
end

local COMBO_DASHES = { "%-", "\226\128\147" }

function P.ParseComboPointDamage(tooltip)
    local cpData = {}
    local found = false
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        for _, dash in ipairs(COMBO_DASHES) do
            for cp, mn, mx in clean:gmatch("(%d+)%s+[Pp]ontos?%s*:%s*(%d+)%s*" .. dash .. "%s*(%d+)") do
                cpData[tonumber(cp)] = { min = tonumber(mn), max = tonumber(mx) }
                found = true
            end
            for cp, mn, mx in clean:gmatch("(%d+)%s+points?%s*:%s*(%d+)%s*" .. dash .. "%s*(%d+)") do
                if not cpData[tonumber(cp)] then
                    cpData[tonumber(cp)] = { min = tonumber(mn), max = tonumber(mx) }
                    found = true
                end
            end
        end
        for cp, mn, mx in clean:gmatch("(%d+)%s+[Pp]ontos?%s*:%s*(%d+)%s+a%s+(%d+)") do
            if not cpData[tonumber(cp)] then
                cpData[tonumber(cp)] = { min = tonumber(mn), max = tonumber(mx) }
                found = true
            end
        end
        for cp, dmg in clean:gmatch("(%d+)%s+[Pp]ontos?%s*:%s*(%d+)%s+de%s+dano") do
            if not cpData[tonumber(cp)] then
                cpData[tonumber(cp)] = { min = tonumber(dmg), max = tonumber(dmg) }
                found = true
            end
        end
        for cp, sec in clean:gmatch("(%d+)%s+[Pp]ontos?%s*:[^:]-ao%s+longo%s+de%s+(%d+)%s+s") do
            local point = cpData[tonumber(cp)]
            if point then point.duration = tonumber(sec) end
        end
        -- en-US fallback
        for cp, dmg in clean:gmatch("(%d+)%s+points?%s*:%s*(%d+)%s+damage") do
            if not cpData[tonumber(cp)] then
                cpData[tonumber(cp)] = { min = tonumber(dmg), max = tonumber(dmg) }
                found = true
            end
        end
        for cp, sec in clean:gmatch("(%d+)%s+points?%s*:[^:]-damage%s+over%s+(%d+)%s+secs?") do
            local point = cpData[tonumber(cp)]
            if point then point.duration = tonumber(sec) end
        end
    end
    return found and cpData or nil
end

function P.HideComboPointTable(tooltip)
    local tooltipName = tooltip.GetName and tooltip:GetName()
    if not tooltipName then return end
    for i = 2, tooltip:NumLines() do
        local fs = _G[tooltipName .. "TextLeft" .. i]
        local text = fs and fs:GetText()
        if text and not IsSecret(text) and (text:find("%d+%s+[Pp]ontos?%s*:") or text:find("%d+%s+points?%s*:")) then
            local kept = {}
            for line in (text .. "\n"):gmatch("(.-)\n") do
                if not line:find("^%s*%d+%s+[Pp]ontos?%s*:") and not line:find("^%s*%d+%s+points?%s*:") then
                    kept[#kept + 1] = line
                end
            end
            local rest = table.concat(kept, "\n"):gsub("[%s\r]+$", ""):gsub(":$", ".")
            if rest == "" then
                fs:SetText("")
                fs:Hide()
            else
                fs:SetText(rest)
            end
        end
    end
end

function P.ParseAreaPart(tooltip)
    for _, text in ipairs(P.GameLineTexts(tooltip)) do
        local clean = P.CleanTooltipText(text)
        local area = clean:match("causando%s+(%d+)%s+de%s+dano.-ao%s+longo%s+de")
            or clean:match("doing%s+(%d+)%s+%a*%s*damage%s+over")
        if area then
            local first = clean:match("[Oo]s%s+primeiros?%s+(%d+)%s+inimig")
                or clean:match("[Tt]he%s+first%s+(%d+)%s+enem")
            return tonumber(area), tonumber(first)
        end
    end
    return nil
end

local function SecondarySpellName(data)
    if type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    local primarySeen = false
    for _, line in ipairs(data.lines) do
        local left, right = line.leftText, line.rightText
        if IsSecret(left) or IsSecret(right) or IsSecret(line.type) then return nil end
        if (type(left) == "string" and left ~= "") or (type(right) == "string" and right ~= "") then
            if line.type == 13 and primarySeen and type(left) == "string" and left ~= "" then
                return P.CleanTooltipText(left)
            end
            primarySeen = true
        end
    end
    return nil
end

-- Converte uma linha de Meta pt-BR para o formato canônico en-US exigido por Scaling.lua
-- (AddCastTimeDps, CooldownSeconds, CastTimeEfficiencySeconds, AddEfficiency, EnergyAbilityTime).
function P.CanonicalizeMeta(kind, text)
    if type(text) ~= "string" or text == "" then return text end
    local s = P.CleanTooltipText(P.ResolveGrammar(text))
    if kind == "mana" then
        local n = s:match("^(%d+)")
        return n and (n .. " Mana") or s
    elseif kind == "cost" then
        local n = s:match("^(%d+)")
        if not n then return s end
        if s:match("[Rr]aiva") then return n .. " Rage" end
        if s:match("[Ee]nergia") then return n .. " Energy" end
        if s:match("[Cc]oncentração") or s:match("[Ff]oco") then return n .. " Focus" end
        local a, b = s:match("^(%d+)%s+pontos?%s+de%s+[Vv]ida,%s+mais%s+(%d+)%s+por%s+segundo$")
        if a and b then return a .. " Health, plus " .. b .. " per sec" end
        if s:match("[Vv]ida") then return n .. " Health" end
        return s
    elseif kind == "combo" then
        local a, b = s:match("^(%d+)%s+a%s+(%d+)")
        if a and b then return a .. " to " .. b .. " Combo Points" end
        return s
    elseif kind == "range" then
        local r = s:match("^[^:]+:%s*[Aa]lcance%s+de%s+([%d%-]+)%s*m$")
            or s:match("^[Aa]lcance%s+de%s+([%d%-]+)%s*m$")
            or s:match("^([%d%-]+)%s*m%s+de%s+alcance$")
        if r then return r .. " yd range" end
        if s:match("[Cc]orpo%s+a%s+corpo") then return "Melee Range" end
        if s:match("[Ii]limitado") then return "Unlimited range" end
        return s
    elseif kind == "castTime" then
        local sec = s:match("^[Ll]ançamento%s+de%s+([%d%.]+)%s+s$")
            or s:match("^([%d%.]+)%s+s%s+de%s+lançamento$")
            or s:match("^([%d%.]+)%s+seg%.?%s+de%s+lançamento$")
        if sec then return sec .. " sec cast" end
        if s:match("^[Ii]nstantâne[oa]$") or s:match("^[Ll]ançamento%s+instantâneo$") then return "Instant" end
        if s:match("^[Cc]analizad[oa]$") then return "Channeled" end
        if s:match("^[Pp]róximo%s+corpo%s+a%s+corpo$")
            or s:match("^[Pp]róximo%s+ataque%s+corpo%s+a%s+corpo$")
            or s:match("^[Pp]róximo%s+golpe$") then
            return "Next melee"
        end
        return s
    elseif kind == "cooldown" then
        local sec = s:match("^[Rr]ecarga%s+de%s+([%d%.]+)%s+s$") or s:match("^([%d%.]+)%s+s%s+de%s+recarga$")
        if sec then return sec .. " sec cooldown" end
        local mn = s:match("^[Rr]ecarga%s+de%s+([%d%.]+)%s+min$") or s:match("^([%d%.]+)%s+min%s+de%s+recarga$")
        if mn then return mn .. " min cooldown" end
        local hr = s:match("^[Rr]ecarga%s+de%s+([%d%.]+)%s+h$") or s:match("^([%d%.]+)%s+h%s+de%s+recarga$")
        if hr then return hr .. " hr cooldown" end
        return s
    end
    return s
end

function P.ExtractAndHideBlizzardMeta(tooltip, data)
    local meta = { mana = nil, range = nil, castTime = nil, cooldown = nil }
    local tooltipName = tooltip.GetName and tooltip:GetName()
    if not tooltipName then return meta end
    local secondaryName = SecondarySpellName(data)

    for i = 2, tooltip:NumLines() do
        local leftFS  = _G[tooltipName .. "TextLeft" .. i]
        local rightFS = _G[tooltipName .. "TextRight" .. i]
        local leftRaw  = SafeGetText(leftFS)
        local rightRaw = SafeGetText(rightFS)
        local left  = P.CleanTooltipText(P.ResolveGrammar(leftRaw))
        local right = P.CleanTooltipText(P.ResolveGrammar(rightRaw))
        if secondaryName and left == secondaryName then break end

        local hideLine = false
        local isMetaLine = false

        local costParts = P.CostParts(left)
        if costParts then
            for _, part in ipairs(costParts) do
                if part.kind == "mana" then
                    meta.mana = part.text:match("(%d+)")
                elseif part.kind == "cost" then
                    meta.cost = P.CanonicalizeMeta("cost", part.text)
                    meta.displayCost = part.text
                else
                    meta.comboCost = P.CanonicalizeMeta("combo", part.text)
                    meta.displayComboCost = part.text
                end
            end
            hideLine = true
            isMetaLine = true
        end

        if P.IsRange(left) then
            meta.range = P.CanonicalizeMeta("range", left)
            meta.displayRange = leftRaw
            hideLine = true; isMetaLine = true
        end
        if P.IsRange(right) then
            meta.range = P.CanonicalizeMeta("range", right)
            meta.displayRange = rightRaw
            isMetaLine = true
            if rightFS then rightFS:SetText(""); rightFS:Hide() end
        end

        if P.IsCastTime(left) then
            meta.castTime = P.CanonicalizeMeta("castTime", left)
            meta.displayCastTime = leftRaw
            hideLine = true; isMetaLine = true
        end
        if P.IsCastTime(right) then
            meta.castTime = P.CanonicalizeMeta("castTime", right)
            meta.displayCastTime = rightRaw
            isMetaLine = true
            if rightFS then rightFS:SetText(""); rightFS:Hide() end
        end

        if P.IsCooldown(left) then
            meta.cooldown = P.CanonicalizeMeta("cooldown", left)
            meta.displayCooldown = leftRaw
            hideLine = true; isMetaLine = true
        end
        if P.IsCooldown(right) then
            meta.cooldown = P.CanonicalizeMeta("cooldown", right)
            meta.displayCooldown = rightRaw
            isMetaLine = true
            if rightFS then rightFS:SetText(""); rightFS:Hide() end
        end

        if hideLine and leftFS then
            leftFS:SetText("")
            leftFS:Hide()
        end

        if isMetaLine and not meta.firstLine then
            meta.firstLine = i
        end
    end

    return meta
end

function P.ShowMetaUnderName(tooltip, meta, manaCost)
    local DT = DTP.GetDT()
    if not meta or not meta.firstLine or not DT or not DT.Util then return end
    local tooltipName = tooltip.GetName and tooltip:GetName()
    local leftFS = tooltipName and _G[tooltipName .. "TextLeft" .. meta.firstLine]
    local rightFS = tooltipName and _G[tooltipName .. "TextRight" .. meta.firstLine]
    if not leftFS then return end

    local c = DT.Util.ThemedColors()
    local ColorText = DT.Util.ColorText
    local parts = {}
    local ptbr = DTP.DB and DTP.DB.translateOutput

    if DT.DB and DT.DB.showMana then
        if manaCost and manaCost > 0 then
            table.insert(parts, ColorText(manaCost .. (ptbr and " de Mana" or " Mana"), c.mana))
        elseif meta.displayCost or meta.cost then
            table.insert(parts, ColorText(ptbr and (meta.displayCost or meta.cost) or meta.cost, c.mana))
        end
        if meta.displayComboCost or meta.comboCost then
            table.insert(parts, ColorText(ptbr and (meta.displayComboCost or meta.comboCost) or meta.comboCost, c.mana))
        end
    end
    if meta.displayRange or meta.range then
        table.insert(parts, ColorText(ptbr and (meta.displayRange or meta.range) or meta.range, c.range))
    end
    if meta.displayCastTime or meta.castTime then
        table.insert(parts, ColorText(ptbr and (meta.displayCastTime or meta.castTime) or meta.castTime, c.castTime))
    end
    local cdDisplay = ptbr and (meta.displayCooldown or meta.cooldown) or meta.cooldown
    if #parts == 0 and not cdDisplay then return end

    leftFS:SetText(table.concat(parts, "    "))
    leftFS:Show()
    if rightFS then
        if cdDisplay then
            rightFS:SetText(ColorText(cdDisplay, c.cooldown or c.castTime))
            rightFS:Show()
        else
            rightFS:SetText("")
            rightFS:Hide()
        end
    end
    meta.shownUnderName = true
end

-- Anexa todos os parsers pt-BR diretamente em DT.Parse no Modo Hook Limpo
function P:AttachToHook()
    local DT = DTP.GetDT()
    if not (DT and DT.Parse) then return end
    DT.Parse.CleanTooltipText               = P.CleanTooltipText
    DT.Parse.SetGameLines                   = P.SetGameLines
    DT.Parse.GameLineTexts                  = P.GameLineTexts
    DT.Parse.ParseWeaponPercent             = P.ParseWeaponPercent
    DT.Parse.ParsePerWeaponBonus            = P.ParsePerWeaponBonus
    DT.Parse.ParseBaseDamageFromTooltip     = P.ParseBaseDamageFromTooltip
    DT.Parse.ParseHealingFromTooltip        = P.ParseHealingFromTooltip
    DT.Parse.ParseDotBaseDamageFromTooltip  = P.ParseDotBaseDamageFromTooltip
    DT.Parse.ParseHotBaseHealingFromTooltip = P.ParseHotBaseHealingFromTooltip
    DT.Parse.ParseBloomHealFromTooltip      = P.ParseBloomHealFromTooltip
    DT.Parse.ParseComboPointDamage          = P.ParseComboPointDamage
    DT.Parse.ParseAreaPart                  = P.ParseAreaPart
    DT.Parse.ParsePeriodicDuration          = P.ParsePeriodicDuration
    DT.Parse.ExtractAndHideBlizzardMeta     = P.ExtractAndHideBlizzardMeta
    DT.Parse.ShowMetaUnderName              = P.ShowMetaUnderName
    DT.Parse.HideComboPointTable            = P.HideComboPointTable
    DTP.Debug("ParsePtBR anexado em DT.Parse (Modo Hook Limpo).")
end
