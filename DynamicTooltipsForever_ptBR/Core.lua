-- DynamicTooltipsForever_ptBR: núcleo, detecção de modo híbrido e comandos /dtfptbr

local addonName, DTP = ...

DTP.addonName = addonName
DTP.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version")) or "0.1.0"
DTP.PREFIX = "|cff66ccffDynamicTooltips Forever|r |cff00cc66(pt-BR)|r"

DTP.Defaults = {
    enabled = true,
    translateOutput = true,
    debugMode = false,
    collectFailed = false,
    forceEnable = false,
}

function DTP.Print(msg)
    print(DTP.PREFIX .. ": " .. tostring(msg))
end

function DTP.Debug(...)
    if DTP.DB and DTP.DB.debugMode then
        print("|cffff9900[DTF pt-BR Debug]|r", ...)
    end
end

function DTP.GetDT()
    return _G.DynamicTooltips
end

function DTP.IsPtBRLocale()
    return (GetLocale and GetLocale() == "ptBR") or false
end

function DTP.IsActive()
    if not DTP.DB or not DTP.DB.enabled then return false end
    return DTP.IsPtBRLocale() or (DTP.DB.forceEnable == true)
end

-- Retorna: "hook" (patch/PR upstream presente), "bridge" (fallback sem edição), "inactive" ou "missing_dt"
function DTP.GetMode()
    local DT = DTP.GetDT()
    if not DT then return "missing_dt" end
    if not DTP.IsActive() then return "inactive" end
    if type(DT.LocaleHookVersion) == "number" and DT.LocaleHookVersion >= 1 then
        return "hook"
    end
    return "bridge"
end

function DTP.GetModeLabel()
    local mode = DTP.GetMode()
    if mode == "hook" then
        return "|cff00ff00Hook Limpo (PR upstream ativo)|r"
    elseif mode == "bridge" then
        return "|cffffcc00Bridge Fallback (sem patch no original)|r"
    elseif mode == "missing_dt" then
        return "|cffff4444DynamicTooltipsForever não encontrado|r"
    else
        return "|cff999999Inativo (cliente não é ptBR ou desativado)|r"
    end
end

local function InitDatabase()
    if type(DynamicTooltipsPtBRDB) ~= "table" then
        DynamicTooltipsPtBRDB = {}
    end
    for k, v in pairs(DTP.Defaults) do
        if DynamicTooltipsPtBRDB[k] == nil then
            DynamicTooltipsPtBRDB[k] = v
        end
    end
    DTP.DB = DynamicTooltipsPtBRDB
end

local function ApplyRuntime()
    local mode = DTP.GetMode()
    DTP.activeMode = mode

    if mode == "missing_dt" then
        DTP.Print("|cffff4444DynamicTooltipsForever não está carregado.|r")
        return
    end
    if mode == "inactive" then
        DTP.Debug("Inativo (locale=" .. tostring(GetLocale and GetLocale()) .. ", enabled=" .. tostring(DTP.DB.enabled) .. ")")
        return
    end

    if DTP.RuntimeAliases and DTP.RuntimeAliases.Apply then
        DTP.RuntimeAliases:Apply()
    end

    if mode == "hook" then
        if DTP.ParsePtBR and DTP.ParsePtBR.AttachToHook then
            DTP.ParsePtBR:AttachToHook()
        end
        if DTP.OutputPtBR and DTP.OutputPtBR.AttachToHook then
            DTP.OutputPtBR:AttachToHook()
        end
    elseif mode == "bridge" then
        if DTP.Bridge and DTP.Bridge.Activate then
            DTP.Bridge:Activate()
        end
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitDatabase()
        -- IMPORTANTE: no modo Bridge, o pré-hook de TooltipDataProcessor precisa ser
        -- registrado ANTES do PLAYER_LOGIN do DynamicTooltipsForever.
        if DTP.GetMode() == "bridge" and DTP.Bridge and DTP.Bridge.RegisterPreHooks then
            DTP.Bridge:RegisterPreHooks()
        end
    elseif event == "PLAYER_LOGIN" then
        InitDatabase()
        ApplyRuntime()
        if DTP.Options and DTP.Options.Initialize then
            DTP.Options:Initialize()
        end
        if DTP.IsActive() then
            DTP.Print("v" .. DTP.version .. " carregado — modo: " .. DTP.GetModeLabel())
        end
    end
end)

-- ============================================================================
-- SLASH COMMANDS (/dtfptbr)
-- ============================================================================
SLASH_DYNAMICTOOLTIPSPTBR1 = "/dtfptbr"
SlashCmdList["DYNAMICTOOLTIPSPTBR"] = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")

    if msg == "" then
        if DTP.Options and DTP.Options.Open then
            DTP.Options:Open()
        else
            DTP.Print("Modo atual: " .. DTP.GetModeLabel())
        end
        return
    end

    if msg == "status" then
        local dump = DTP.DB and DTP.DB.dump
        local spellCount = 0
        if dump and dump.spells then
            for _ in pairs(dump.spells) do spellCount = spellCount + 1 end
        end
        DTP.Print("Status:")
        print("  Idioma do cliente: |cffffffff" .. tostring(GetLocale and GetLocale() or "?") .. "|r")
        print("  Modo ativo: " .. DTP.GetModeLabel())
        print("  Tradução das linhas do tooltip: " .. (DTP.DB.translateOutput and "|cff00ff00pt-BR|r" or "|cffffcc00en-US|r"))
        print("  Forçar ativação (teste): " .. (DTP.DB.forceEnable and "|cff00ff00Sim|r" or "|cff999999Não|r"))
        print("  Feitiços coletados no dump: |cffffffff" .. spellCount .. "|r")

    elseif msg == "on" or msg == "off" then
        DTP.DB.enabled = (msg == "on")
        DTP.Print("Suporte pt-BR " .. (DTP.DB.enabled and "|cff00ff00ATIVADO|r" or "|cffff4444DESATIVADO|r") .. " (use /reload para aplicar completamente).")

    elseif msg == "output ptbr" or msg == "output pt" then
        DTP.DB.translateOutput = true
        DTP.Print("Linhas adicionadas ao tooltip: |cff00ff00Português (pt-BR)|r.")

    elseif msg == "output enus" or msg == "output en" then
        DTP.DB.translateOutput = false
        DTP.Print("Linhas adicionadas ao tooltip: |cffffcc00Inglês (en-US)|r.")

    elseif msg == "force" then
        DTP.DB.forceEnable = not DTP.DB.forceEnable
        DTP.Print("Modo forçado (testes fora de ptBR): " .. (DTP.DB.forceEnable and "|cff00ff00ATIVADO|r" or "|cffff4444DESATIVADO|r") .. " (use /reload).")

    elseif msg == "debug" then
        DTP.DB.debugMode = not DTP.DB.debugMode
        DTP.Print("Debug: " .. (DTP.DB.debugMode and "|cff00ff00ATIVADO|r" or "|cffff4444DESATIVADO|r"))

    elseif msg == "dump" or msg:match("^dump%s+") then
        local target = msg:match("^dump%s+(%S+)$") or "all"
        if DTP.Collector and DTP.Collector.Run then
            DTP.Collector:Run(target)
        else
            DTP.Print("Módulo Collector não carregado.")
        end

    elseif msg == "clear" then
        if DTP.DB then
            DTP.DB.dump = nil
            DTP.DB.failedParses = nil
        end
        DTP.Print("Dados de coleta e falhas limpos.")

    else
        DTP.Print("Comandos disponíveis:")
        print("  |cffffffff/dtfptbr|r — Abre o painel de opções")
        print("  |cffffffff/dtfptbr status|r — Mostra o modo ativo e estatísticas")
        print("  |cffffffff/dtfptbr on|r / |cffffffffoff|r — Ativa ou desativa o suporte pt-BR")
        print("  |cffffffff/dtfptbr output ptbr|r / |cffffffffenus|r — Idioma das linhas adicionadas ao tooltip")
        print("  |cffffffff/dtfptbr dump [all|spells|talents|globals|weapons|failed]|r — Coleta dados reais do cliente pt-BR")
        print("  |cffffffff/dtfptbr clear|r — Limpa dados coletados")
        print("  |cffffffff/dtfptbr debug|r / |cffffffffforce|r — Opções de diagnóstico")
    end
end

_G.DynamicTooltipsPtBR = DTP
