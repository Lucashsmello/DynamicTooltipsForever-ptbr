-- DynamicTooltipsForever_ptBR: painel de opções em Esc > Opções > AddOns
-- Usa controles nativos da Blizzard (acessíveis via mouse, teclado e gamepad).

local _, DTP = ...

DTP.Options = {}
local categoryID = nil

local function CreateCheckbox(parent, label, tooltipText, yOffset, getVal, setVal)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset)
    if cb.Text then
        cb.Text:SetText(label)
        cb.Text:SetPoint("LEFT", cb, "RIGHT", 6, 0)
    end
    cb:SetScript("OnClick", function(self)
        setVal(self:GetChecked() and true or false)
    end)
    if tooltipText then
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, 1, 1, 1)
            GameTooltip:AddLine(tooltipText, nil, nil, nil, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    cb.Refresh = function(self)
        self:SetChecked(getVal() and true or false)
    end
    return cb
end

function DTP.Options:Initialize()
    if categoryID or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end

    local panel = CreateFrame("Frame")
    panel.name = "DynamicTooltips Forever (pt-BR)"

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(DTP.PREFIX .. "  |cff888888v" .. DTP.version .. "|r")

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    subtitle:SetWidth(560)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetText("Suporte ao cliente Português do Brasil (pt-BR) para o DynamicTooltips Forever em arquitetura híbrida (Hook Limpo com PR upstream ou Bridge Fallback automático).")

    local modeText = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    modeText:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -16)
    modeText:SetJustifyH("LEFT")

    local controls = {}

    controls[#controls + 1] = CreateCheckbox(
        panel,
        "Ativar suporte pt-BR",
        "Habilita a leitura de tooltips, talentos, sangramentos e macros em português (requer /reload para alternar completamente).",
        -105,
        function() return DTP.DB and DTP.DB.enabled end,
        function(v) DTP.DB.enabled = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        panel,
        "Traduzir linhas adicionadas ao tooltip para pt-BR",
        "Traduz os rótulos adicionados pelo DynamicTooltips Forever (Dano Base, Dano Total, Chance de Crítico, Eficiência de Mana, etc.) para português.",
        -140,
        function() return DTP.DB and DTP.DB.translateOutput end,
        function(v) DTP.DB.translateOutput = v end
    )

    controls[#controls + 1] = CreateCheckbox(
        panel,
        "Registrar falhas de leitura (diagnóstico)",
        "Salva feitiços cuja leitura falhar em SavedVariables para aprimoramento dos padrões pt-BR.",
        -175,
        function() return DTP.DB and DTP.DB.collectFailed end,
        function(v) DTP.DB.collectFailed = v end
    )

    local dumpBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    dumpBtn:SetSize(250, 26)
    dumpBtn:SetPoint("TOPLEFT", 16, -225)
    dumpBtn:SetText("Coletar dados do cliente (/dtfptbr dump)")
    dumpBtn:SetScript("OnClick", function()
        if DTP.Collector then DTP.Collector:Run("all") end
    end)

    local dumpInfo = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    dumpInfo:SetPoint("TOPLEFT", dumpBtn, "BOTTOMLEFT", 0, -8)
    dumpInfo:SetWidth(560)
    dumpInfo:SetJustifyH("LEFT")
    dumpInfo:SetText("Coleta tooltips reais dos feitiços, GlobalStrings, talentos e armas do cliente pt-BR em SavedVariables. Após concluir, execute /reload.")

    panel:SetScript("OnShow", function()
        modeText:SetText("Modo ativo: " .. DTP.GetModeLabel() .. "   |cff888888(Idioma: " .. tostring(GetLocale and GetLocale() or "?") .. ")|r")
        for _, ctrl in ipairs(controls) do
            if ctrl.Refresh then ctrl:Refresh() end
        end
    end)

    local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
    categoryID = category:GetID()
end

function DTP.Options:Open()
    if InCombatLockdown and InCombatLockdown() then
        DTP.Print("As opções podem ser abertas fora de combate.")
        return
    end
    if Settings and Settings.OpenToCategory and categoryID then
        Settings.OpenToCategory(categoryID)
    else
        DTP.Print("Modo atual: " .. DTP.GetModeLabel())
    end
end
