-- DynamicTooltipsForever_ptBR: coletor de dados reais do cliente WoW Forever pt-BR
-- Execução in-game: /dtfptbr dump [all|spells|talents|globals|weapons|failed]
-- Após concluir, execute /reload para gravar em WTF/Account/.../SavedVariables/DynamicTooltipsForever_ptBR.lua

local _, DTP = ...

DTP.Collector = {}

local GLOBAL_STRING_KEYS = {
    "LARGE_NUMBER_SEPERATOR",
    "DECIMAL_SEPERATOR",
    "MANA",
    "MANA_COST",
    "MANA_COST_PER_TIME",
    "RAGE",
    "RAGE_COST",
    "ENERGY",
    "ENERGY_COST",
    "FOCUS",
    "FOCUS_COST",
    "HEALTH",
    "HEALTH_COST",
    "HEALTH_COST_PER_TIME",
    "COMBO_POINTS",
    "COMBO_POINTS_COST",
    "SPELL_RANGE",
    "SPELL_RANGE_DUAL",
    "MELEE_RANGE",
    "SPELL_RANGE_UNLIMITED",
    "SPELL_CAST_TIME_INSTANT",
    "SPELL_CAST_TIME_INSTANT_NO_MANA",
    "SPELL_CAST_TIME_SEC",
    "SPELL_CAST_CHANNELED",
    "SPELL_ON_NEXT_SWING",
    "SPELL_RECAST_TIME_SEC",
    "SPELL_RECAST_TIME_MIN",
    "SPELL_RECAST_TIME_HOURS",
    "ITEM_COOLDOWN_TIME_SEC",
    "SPEED",
    "RANK",
    "SPELL_RANK_FORMAT",
}

local function EnsureDumpTable()
    DTP.DB.dump = DTP.DB.dump or {}
    DTP.DB.dump.meta = {
        locale = GetLocale and GetLocale() or "unknown",
        build = GetBuildInfo and table.concat({ GetBuildInfo() }, " | ") or "unknown",
        addonVersion = DTP.version,
        dtVersion = DTP.GetDT() and DTP.GetDT().version or "unknown",
        timestamp = date and date("%Y-%m-%d %H:%M:%S") or "",
    }
    return DTP.DB.dump
end

local function IsSecret(v)
    local DT = DTP.GetDT()
    if DT and DT.Math and DT.Math.IsSecretValue then
        return DT.Math.IsSecretValue(v)
    end
    return false
end

local function ExtractTooltipLines(data)
    if type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    local out = {}
    for i, line in ipairs(data.lines) do
        local left = (not IsSecret(line.leftText)) and line.leftText or "<SECRET>"
        local right = (not IsSecret(line.rightText)) and line.rightText or "<SECRET>"
        if (left and left ~= "") or (right and right ~= "") then
            out[#out + 1] = {
                i = i,
                type = (not IsSecret(line.type)) and line.type or nil,
                left = left ~= "" and left or nil,
                right = right ~= "" and right or nil,
            }
        end
    end
    return out
end

function DTP.Collector:DumpGlobals()
    local dump = EnsureDumpTable()
    local globals = {}
    for _, key in ipairs(GLOBAL_STRING_KEYS) do
        local val = _G[key]
        if val ~= nil then
            globals[key] = val
        end
    end
    dump.globals = globals
    DTP.Print("GlobalStrings coletadas (" .. #GLOBAL_STRING_KEYS .. " chaves verificadas).")
end

function DTP.Collector:DumpWeapons()
    local dump = EnsureDumpTable()
    dump.weapons = {}
    if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then
        DTP.Print("C_TooltipInfo.GetInventoryItem indisponível.")
        return
    end
    local count = 0
    for _, slot in ipairs({ 16, 17, 18 }) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        if link and not IsSecret(link) then
            local data = C_TooltipInfo.GetInventoryItem("player", slot)
            dump.weapons[slot] = {
                link = link,
                lines = ExtractTooltipLines(data),
            }
            count = count + 1
        end
    end
    DTP.Print("Tooltips de armas coletados (" .. count .. " slots equipados).")
end

function DTP.Collector:DumpTalents()
    local dump = EnsureDumpTable()
    dump.talents = dump.talents or {}
    local _, classFile = UnitClass("player")
    classFile = classFile or "UNKNOWN"

    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits) then
        DTP.Print("API C_ClassTalents/C_Traits indisponível.")
        return
    end

    local configID = C_ClassTalents.GetActiveConfigID()
    local configInfo = configID and C_Traits.GetConfigInfo(configID)
    if not configInfo or not configInfo.treeIDs then
        DTP.Print("Nenhuma árvore de talentos ativa encontrada.")
        return
    end

    local entries = {}
    local count = 0
    for _, treeID in ipairs(configInfo.treeIDs) do
        for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
            local node = C_Traits.GetNodeInfo(configID, nodeID)
            if node and node.entryIDs then
                for _, entryID in ipairs(node.entryIDs) do
                    local entry = C_Traits.GetEntryInfo(configID, entryID)
                    local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                    local spellID = def and def.spellID
                    if spellID and not IsSecret(spellID) then
                        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
                        if name and not IsSecret(name) then
                            entries[spellID] = {
                                name = name,
                                nodeID = nodeID,
                                entryID = entryID,
                                maxRanks = node.maxRanks,
                            }
                            count = count + 1
                        end
                    end
                end
            end
        end
    end

    dump.talents[classFile] = entries
    DTP.Print("Talentos coletados para " .. classFile .. ": " .. count .. " entradas.")
end

function DTP.Collector:DumpSpells(onComplete)
    local DT = DTP.GetDT()
    if not DT or not DT.SpellData then
        DTP.Print("DT.SpellData não encontrado.")
        if onComplete then onComplete() end
        return
    end
    if not (C_TooltipInfo and C_TooltipInfo.GetSpellByID) then
        DTP.Print("C_TooltipInfo.GetSpellByID indisponível.")
        if onComplete then onComplete() end
        return
    end

    local dump = EnsureDumpTable()
    dump.spells = {}

    local ids = {}
    for spellID in pairs(DT.SpellData) do
        if type(spellID) == "number" and spellID > 0 then
            ids[#ids + 1] = spellID
        end
    end
    table.sort(ids)

    local total = #ids
    local index = 1
    local collected = 0
    local batchSize = 50

    DTP.Print("Iniciando coleta de " .. total .. " feitiços em lotes...")

    local function ProcessBatch()
        local stopAt = math.min(index + batchSize - 1, total)
        for i = index, stopAt do
            local spellID = ids[i]
            local enData = DT.SpellData[spellID]
            local ok, tipData = pcall(C_TooltipInfo.GetSpellByID, spellID)
            local locName = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
            if IsSecret(locName) then locName = nil end
            if ok and tipData then
                local lines = ExtractTooltipLines(tipData)
                if lines and #lines > 0 then
                    dump.spells[spellID] = {
                        enName = enData and enData.name or nil,
                        class = enData and enData.class or nil,
                        type = enData and enData.type or nil,
                        locName = locName,
                        lines = lines,
                    }
                    collected = collected + 1
                end
            end
        end

        index = stopAt + 1
        if index <= total then
            if C_Timer and C_Timer.After then
                C_Timer.After(0.02, ProcessBatch)
            else
                ProcessBatch()
            end
        else
            DTP.Print("Coleta concluída: " .. collected .. "/" .. total .. " feitiços gravados. Execute |cffffffff/reload|r para salvar no arquivo SavedVariables.")
            if onComplete then onComplete() end
        end
    end

    ProcessBatch()
end

function DTP.Collector:RecordFailedParse(spellID, locName, lines, reason)
    if not (DTP.DB and DTP.DB.collectFailed) then return end
    DTP.DB.failedParses = DTP.DB.failedParses or {}
    if not DTP.DB.failedParses[spellID] then
        DTP.DB.failedParses[spellID] = {
            name = locName,
            reason = reason,
            lines = lines,
        }
    end
end

function DTP.Collector:Run(target)
    target = (target or "all"):lower()
    if target == "globals" then
        self:DumpGlobals()
    elseif target == "weapons" then
        self:DumpWeapons()
    elseif target == "talents" then
        self:DumpTalents()
    elseif target == "spells" then
        self:DumpSpells()
    elseif target == "failed" then
        local count = 0
        if DTP.DB and DTP.DB.failedParses then
            for _ in pairs(DTP.DB.failedParses) do count = count + 1 end
        end
        DTP.Print("Falhas de leitura registradas: " .. count .. " (use /reload para gravar em SavedVariables).")
    elseif target == "all" then
        self:DumpGlobals()
        self:DumpWeapons()
        self:DumpTalents()
        self:DumpSpells()
    else
        DTP.Print("Alvo inválido. Use: all, spells, talents, globals, weapons ou failed.")
    end
end
