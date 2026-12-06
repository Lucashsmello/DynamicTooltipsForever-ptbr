-- DynamicTooltipsForever_ptBR: aliases dinâmicos em runtime para tabelas e métodos de DT
-- Atua em ambos os modos (Hook Limpo e Bridge Fallback).

local _, DTP = ...

DTP.RuntimeAliases = {}

local function IsSecret(v)
    local DT = DTP.GetDT()
    if DT and DT.Math and DT.Math.IsSecretValue then
        return DT.Math.IsSecretValue(v)
    end
    return false
end

local function SafeSpellName(spellID)
    if not (spellID and C_Spell and C_Spell.GetSpellName) then return nil end
    local name = C_Spell.GetSpellName(spellID)
    if type(name) == "string" and name ~= "" and not IsSecret(name) then
        return name
    end
    return nil
end

-- 1) Popula DT.SpellDataByName e DT.SpellRanksByName com os nomes localizados da classe atual
local function RegisterLocalizedSpellAliases(DT)
    if not DT.SpellData then return end
    DT.SpellDataByName = DT.SpellDataByName or {}
    DT.SpellRanksByName = DT.SpellRanksByName or {}

    local _, playerClass = UnitClass("player")
    local added = 0

    for spellID, data in pairs(DT.SpellData) do
        local ownClass = not playerClass or not data.class or data.class:upper() == playerClass
        if ownClass and data.nameLookup ~= false then
            local locName = SafeSpellName(spellID)
            if locName then
                local lowerLoc = locName:lower()
                if lowerLoc ~= (data.name or ""):lower() then
                    local known = DT.SpellDataByName[lowerLoc]
                    if not known or (data.rank or 0) > (known.rank or 0) then
                        DT.SpellDataByName[lowerLoc] = data
                    end
                    if not DT.SpellRanksByName[lowerLoc] then
                        DT.SpellRanksByName[lowerLoc] = {}
                    end
                    if data.rank then
                        DT.SpellRanksByName[lowerLoc][data.rank] = {
                            spellID = spellID,
                            level = data.level or 1,
                            rank = data.rank,
                        }
                    end
                    added = added + 1
                end
            end
        end
    end
    DTP.Debug("Aliases de feitiços pt-BR registrados:", added)
end

-- 2) Popula DT.Melee.NEXT_SWING_ABILITIES e RANGED_AUTO_ATTACKS com nomes localizados
local function RegisterMeleeAndRangedAliases(DT)
    if not DT.Melee then return end
    local IDs = DTP.LocaleData.SpecialSpellIDs

    local hs = SafeSpellName(IDs.HEROIC_STRIKE)
    local cleave = SafeSpellName(IDs.CLEAVE)
    if DT.Melee.NEXT_SWING_ABILITIES then
        if hs then DT.Melee.NEXT_SWING_ABILITIES[hs] = true end
        if cleave then DT.Melee.NEXT_SWING_ABILITIES[cleave] = true end
    end

    if DT.Melee.RANGED_AUTO_ATTACKS then
        local autoShot = SafeSpellName(IDs.AUTO_SHOT)
        local throw = SafeSpellName(IDs.THROW)
        local shoot = SafeSpellName(IDs.SHOOT)
        if autoShot then DT.Melee.RANGED_AUTO_ATTACKS[autoShot] = DT.Melee.RANGED_AUTO_ATTACKS["Auto Shot"] end
        if throw then DT.Melee.RANGED_AUTO_ATTACKS[throw] = DT.Melee.RANGED_AUTO_ATTACKS["Throw"] end
        if shoot then DT.Melee.RANGED_AUTO_ATTACKS[shoot] = DT.Melee.RANGED_AUTO_ATTACKS["Shoot"] end
    end

    -- Garante que AddNextSwingInfo reconheça "Cutilada" (Cleave) para a linha de 2 alvos
    if cleave and DT.Melee.AddNextSwingInfo and not DT.Melee._ptbrWrappedNextSwing then
        local orig = DT.Melee.AddNextSwingInfo
        DT.Melee.AddNextSwingInfo = function(tooltip, spellName, totalAvg)
            if spellName == cleave then spellName = "Cleave" end
            return orig(tooltip, spellName, totalAvg)
        end
        DT.Melee._ptbrWrappedNextSwing = true
    end
end

-- 3) Substitui DT.Math:GetBaseWeaponSpeed para reconhecer "Velocidade 2,60" / "Velocidade 2.60"
local function PatchBaseWeaponSpeed(DT)
    if not DT.Math or DT.Math._ptbrWrappedBaseSpeed then return end
    local baseSpeedCache = {}
    local speedLabel = (type(_G.SPEED) == "string" and _G.SPEED ~= "") and _G.SPEED or "Velocidade"
    -- Escapa caracteres mágicos de pattern Lua
    local escapedLabel = speedLabel:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")

    local function ExtractSpeed(text)
        if type(text) ~= "string" then return nil end
        local raw = text:match(escapedLabel .. "%s+(%d+[%.%,]?%d*)")
            or text:match("[Vv]elocidade%s+(%d+[%.%,]?%d*)")
            or text:match("Speed%s+(%d+[%.%,]?%d*)")
        if not raw then return nil end
        raw = raw:gsub(",", ".")
        local num = tonumber(raw)
        return (num and num > 0) and num or nil
    end

    DT.Math.GetBaseWeaponSpeed = function(self, hand)
        local slot = (hand == "off") and 17 or (hand == "ranged") and 18 or 16
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        if IsSecret(link) or not link then return nil end
        local cached = baseSpeedCache[slot]
        if cached and cached.link == link then return cached.speed or nil end

        local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and C_TooltipInfo.GetInventoryItem("player", slot)
        local lines = type(data) == "table" and data.lines or {}
        local anySecret = false
        for _, line in ipairs(lines) do
            local right = line.rightText
            if IsSecret(right) or IsSecret(line.leftText) then
                anySecret = true
            elseif right then
                local speed = ExtractSpeed(right)
                if speed then
                    baseSpeedCache[slot] = { link = link, speed = speed }
                    return speed
                end
            end
        end
        if #lines > 0 and not anySecret then
            baseSpeedCache[slot] = { link = link, speed = false }
        end
        return nil
    end
    DT.Math._ptbrWrappedBaseSpeed = true
end

-- 4) Resolve talentos em pt-BR (via def.spellID ou mapa TalentPtToEn) e sangramentos no alvo
local function PatchTalentAndBleedLookups(DT)
    if not DT.Modifiers or DT.Modifiers._ptbrWrappedModifiers then return end

    local talentRankCache = nil
    local talentModCache = nil

    local invalidator = CreateFrame("Frame")
    invalidator:RegisterEvent("TRAIT_CONFIG_UPDATED")
    invalidator:RegisterEvent("PLAYER_TALENT_UPDATE")
    invalidator:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
    invalidator:RegisterEvent("SPELLS_CHANGED")
    invalidator:SetScript("OnEvent", function()
        talentRankCache = nil
        talentModCache = nil
    end)

    local function ResolveTalentKey(spellID, locName)
        local byID = spellID and DTP.LocaleData.TalentSpellIDToEn[spellID]
        if byID then return byID end
        if type(locName) == "string" then
            local byPt = DTP.LocaleData.TalentPtToEn[locName:lower()]
            if byPt then return byPt end
        end
        return locName
    end

    local function ReadLearnedTalentsCanonical()
        local learned = {}
        if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits) then
            return learned
        end
        local configID = C_ClassTalents.GetActiveConfigID()
        local configInfo = configID and C_Traits.GetConfigInfo(configID)
        if not configInfo or not configInfo.treeIDs then return learned end
        local getSpellName = C_Spell and C_Spell.GetSpellName
        if not getSpellName then return learned end

        for _, treeID in ipairs(configInfo.treeIDs) do
            for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
                local node = C_Traits.GetNodeInfo(configID, nodeID)
                local rank = node and node.currentRank or 0
                if IsSecret(rank) then rank = 0 end
                if rank > 0 then
                    local entryID = (node.activeEntry and node.activeEntry.entryID)
                        or (node.entryIDs and node.entryIDs[1])
                    local entry = entryID and C_Traits.GetEntryInfo(configID, entryID)
                    local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                    local spellID = def and def.spellID
                    if spellID and not IsSecret(spellID) then
                        local locName = getSpellName(spellID)
                        if locName and not IsSecret(locName) then
                            local canonical = ResolveTalentKey(spellID, locName)
                            if canonical then
                                learned[canonical] = { rank = rank, maxRank = node.maxRanks, locName = locName }
                            end
                            -- Também guarda o nome localizado para compatibilidade com lookups diretos
                            learned[locName] = learned[locName] or { rank = rank, maxRank = node.maxRanks, locName = locName }
                        end
                    end
                end
            end
        end
        return learned
    end

    DT.Modifiers.GetPlayerTalentRanks = function(self)
        if talentRankCache then return talentRankCache end
        local ranks = {}
        for name, info in pairs(ReadLearnedTalentsCanonical()) do
            ranks[name] = info.rank
        end
        talentRankCache = ranks
        return ranks
    end

    DT.Modifiers.GetTalentModifiers = function(self)
        if talentModCache then return talentModCache end
        local modifiers = {}
        local _, playerClass = UnitClass("player")
        local playerTalents = ReadLearnedTalentsCanonical()

        for _, talent in ipairs(self.TalentDB or {}) do
            if talent.class == playerClass and talent.perRank then
                local info = playerTalents[talent.name]
                if info then
                    -- Usa nome localizado no display se tradução de saída estiver ativa
                    local displayName = (DTP.DB and DTP.DB.translateOutput and info.locName) or talent.name
                    table.insert(modifiers, {
                        name = displayName,
                        modifier = talent.noteOnly and 0
                            or (talent.rankValues and talent.rankValues[info.rank]) or info.rank * talent.perRank,
                        modType = talent.modType,
                        rank = info.rank,
                        maxRank = info.maxRank,
                        affectsSpells = talent.affectsSpells,
                        baseDmgOnly = talent.baseDmgOnly,
                        notInText = talent.notInText,
                        condition = talent.condition,
                        healOnly = talent.healOnly,
                        directOnly = talent.directOnly,
                        holyDamage = talent.holyDamage,
                        petToo = talent.petToo,
                        physInPercent = talent.physInPercent,
                        note = talent.noteFn and talent.noteFn(info.rank) or talent.note,
                        noteOnly = talent.noteOnly,
                        source = "talent",
                    })
                end
            end
        end
        talentModCache = modifiers
        return modifiers
    end

    -- TargetIsBleeding: verifica por spellID E por nome localizado (além dos nomes en-US)
    local bleedIDs = {}
    local bleedNames = { ["Rake"] = true, ["Rip"] = true, ["Lacerate"] = true, ["Pounce Bleed"] = true }
    for _, id in ipairs(DTP.LocaleData.BleedSpellIDs) do
        bleedIDs[id] = true
        local loc = SafeSpellName(id)
        if loc then bleedNames[loc] = true end
    end

    DT.Modifiers.TargetIsBleeding = function(self)
        if not (UnitExists and UnitExists("target")) then return false end
        if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false end
        for i = 1, 255 do
            local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, "HARMFUL")
            if not ok or not aura then break end
            local id, name = aura.spellId, aura.name
            if id and not IsSecret(id) and bleedIDs[id] then return true end
            if name and not IsSecret(name) and bleedNames[name] then return true end
        end
        return false
    end

    DT.Modifiers._ptbrWrappedModifiers = true
end

function DTP.RuntimeAliases:Apply()
    local DT = DTP.GetDT()
    if not DT then return end
    RegisterLocalizedSpellAliases(DT)
    RegisterMeleeAndRangedAliases(DT)
    PatchBaseWeaponSpeed(DT)
    PatchTalentAndBleedLookups(DT)
end
