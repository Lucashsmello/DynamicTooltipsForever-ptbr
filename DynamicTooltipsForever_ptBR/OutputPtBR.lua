-- DynamicTooltipsForever_ptBR: tradução das linhas de saída adicionadas ao tooltip
-- Preserva códigos de cor |cff...|r, valores numéricos, modo compacto e alinhamento à direita.

local _, DTP = ...

DTP.OutputPtBR = {}
local O = DTP.OutputPtBR

-- Pares ordenados (mais específicos primeiro) para substituir rótulos de saída do DynamicTooltipsForever
local REPLACEMENTS = {
    -- Dicas e cabeçalhos
    { "Alt: details", "Alt: detalhes" },
    { "GCD: none", "GCD: nenhum" },
    { " sec %(base%)", " s (base)" },
    { " sec%)", " s)" },
    { " sec$", " s" },
    -- Eficiência e custos
    { "Mana Efficiency:", "Eficiência de Mana:" },
    { "Cast Efficiency:", "Eficiência de Lançamento:" },
    { "Efficiency:", "Eficiência:" },
    { "per Mana", "por Mana" },
    { "per Energy", "por Energia" },
    { "direct %+ DoT", "direto + DoT" },
    { "direct %+ HoT", "direto + HoT" },
    { "Direct Damage per Second", "de Dano Direto por Segundo" },
    { "Direct Healing per Second", "de Cura Direta por Segundo" },
    { "Damage per Second", "de Dano por Segundo" },
    { "Healing per Second", "de Cura por Segundo" },
    { "sec global cooldown", "s de GCD" },
    { "sec cooldown", "s de recarga" },
    { "sec cast", "s de lançamento" },
    { "per 10 Spell Healing:", "a cada 10 de Poder de Cura:" },
    { "per 10 Spell Damage:", "a cada 10 de Poder Mágico:" },
    { "per 10 Attack Power:", "a cada 10 de Poder de Ataque:" },
    -- Totais e Base
    { "Base Damage:", "Dano Base:" },
    { "Base Healing:", "Cura Base:" },
    { "Base Absorb:", "Absorção Base:" },
    { "Total Damage:", "Dano Total:" },
    { "Total Healing:", "Cura Total:" },
    { "Total Absorb:", "Absorção Total:" },
    { "Damage per Tick:", "Dano por Pulso:" },
    { "Healing per Tick:", "Cura por Pulso:" },
    { "Per Tick:", "Por Pulso:" },
    { "Extra Damage:", "Dano Extra:" },
    { "vs%. normal swing", "vs. golpe normal" },
    { "2 targets:", "2 alvos:" },
    -- Auto attack / Ranged
    { "Auto Attack DPS:", "DPS de Ataque Automático:" },
    { "Main Hand:", "Mão Principal:" },
    { "Off Hand:", "Mão Secundária:" },
    { "Ranged DPS:", "DPS à Distância:" },
    { "Ranged:", "À Distância:" },
    { "per swing", "por golpe" },
    { "per shot", "por tiro" },
    { "with crits", "com críticos" },
    -- Crítico
    { "Crit Chance:", "Chance de Crítico:" },
    { "Crit Damage:", "Dano Crítico:" },
    { "Crit Healing:", "Cura Crítica:" },
    { "Crit:", "Crítico:" },
    -- Atributos / Coeficientes / Avisos
    { "Coefficient unknown", "Coeficiente desconhecido" },
    { "Spell Healing", "Poder de Cura" },
    { "Spell Damage", "Poder Mágico" },
    { "Attack Power", "Poder de Ataque" },
    { "Ranged AP", "PA à Distância" },
    { "Block Value", "Valor de Bloqueio" },
    { "Weapon Damage", "Dano da Arma" },
    { "Spell ID:", "ID do Feitiço:" },
    { "ticks", "pulsos" },
    { "tick", "pulso" },
    { "damage", "dano" },
    { "healing", "cura" },
}

function O.TranslateText(text)
    if type(text) ~= "string" or text == "" then return text end
    if DTP.DB and not DTP.DB.translateOutput then return text end
    local out = text
    for _, pair in ipairs(REPLACEMENTS) do
        out = out:gsub(pair[1], pair[2])
    end
    return out
end

-- Usado no Modo Bridge Fallback: traduz as linhas adicionadas pelo original após ProcessSpellTooltip
function O:TranslateTooltipLines(tooltip, fromLine)
    if not (DTP.DB and DTP.DB.translateOutput) then return end
    local name = tooltip and tooltip.GetName and tooltip:GetName()
    if not name or not tooltip.NumLines then return end
    local DT = DTP.GetDT()
    local isSecret = DT and DT.Math and DT.Math.IsSecretValue

    local startIdx = math.max(2, fromLine or 2)
    for i = startIdx, tooltip:NumLines() do
        local leftFS = _G[name .. "TextLeft" .. i]
        local rightFS = _G[name .. "TextRight" .. i]
        if leftFS and leftFS.GetText then
            local t = leftFS:GetText()
            if type(t) == "string" and t ~= "" and not (isSecret and isSecret(t)) then
                local tr = O.TranslateText(t)
                if tr ~= t then leftFS:SetText(tr) end
            end
        end
        if rightFS and rightFS.GetText then
            local t = rightFS:GetText()
            if type(t) == "string" and t ~= "" and not (isSecret and isSecret(t)) then
                local tr = O.TranslateText(t)
                if tr ~= t then rightFS:SetText(tr) end
            end
        end
    end
end

-- Anexa ao hook de saída no Modo Hook Limpo
function O:AttachToHook()
    local DT = DTP.GetDT()
    if not DT then return end
    DT.FormatOutputLine = function(text)
        return O.TranslateText(text)
    end
    DTP.Debug("OutputPtBR anexado em DT.FormatOutputLine (Modo Hook Limpo).")
end
