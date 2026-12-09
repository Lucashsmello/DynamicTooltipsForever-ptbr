-- DynamicTooltipsForever_ptBR: tabelas de mapeamento pt-BR <-> en-US
-- Talentos podem ser resolvidos por def.spellID (imune a mudanças de tradução)
-- ou por nome pt-BR (preenchido com traduções oficiais Blizzard pt-BR Classic/Forever
-- e refinável após o dump in-game via /dtfptbr dump talents).

local _, DTP = ...

DTP.LocaleData = {}

-- Spell IDs canônicos para resolução automática via C_Spell.GetSpellName(id)
DTP.LocaleData.SpecialSpellIDs = {
    AUTO_ATTACK   = 6603,   -- Attack / Atacar
    HEROIC_STRIKE = 78,     -- Heroic Strike / Golpe Heroico
    CLEAVE        = 845,    -- Cleave / Cutilada
    AUTO_SHOT     = 75,     -- Auto Shot / Tiro Automático
    THROW         = 2764,   -- Throw / Arremessar
    SHOOT         = 5019,   -- Shoot / Atirar (Varinha)
    DEEP_WOUNDS   = 12834,  -- Deep Wounds / Feridas Profundas
}

-- Spell IDs canônicos de sangramentos usados por Rend and Tear (Math.lua: BLEED_EFFECTS)
DTP.LocaleData.BleedSpellIDs = {
    1822,  -- Rake / Estraçalhar
    1079,  -- Rip / Rasgar
    33745, -- Lacerate / Lacerar
    9007,  -- Pounce Bleed / Sangramento de Bote
}

-- Mapeamento de nome pt-BR (minúsculo) -> nome canônico en-US em Math.lua e GcdData.lua.
-- Chaves normalizadas em lowercase para tolerar variação de capitalização.
DTP.LocaleData.TalentPtToEn = {
    -- Warlock
    ["rescaldo"] = "Aftermath",
    ["chamas agonizantes"] = "Agonizing Flames",
    ["desejo ardente"] = "Burning Wish",
    ["escuridão"] = "Darkness",
    ["fogo e enxofre"] = "Fire and Brimstone",
    ["maldição da agonia aprimorada"] = "Improved Bane of Agony",
    ["agonia aprimorada"] = "Improved Bane of Agony",
    ["corrupção aprimorada"] = "Improved Corruption",
    ["drenos aprimorados"] = "Improved Drains",
    ["diabrete aprimorado"] = "Improved Imp",
    ["incineração"] = "Incineration",
    ["malevolência"] = "Malevolence",
    ["pandemia"] = "Pandemic",
    ["ruína"] = "Ruin",
    ["maestria em sombras"] = "Shadow Mastery",
    ["toque das sombras"] = "Touch of Shadow",
    -- Priest
    ["poder sagrado"] = "Holy Power",
    ["especialização sagrada"] = "Holy Specialization",
    ["especialização em sagrado"] = "Holy Specialization",
    ["açoite mental aprimorado"] = "Improved Mind Flay",
    ["palavra de poder aprimorada: escudo"] = "Improved Power Word: Shield",
    ["palavra de poder: escudo aprimorada"] = "Improved Power Word: Shield",
    ["renovar aprimorado"] = "Improved Renew",
    ["infusão de poder"] = "Power Infusion",
    ["luz calcinante"] = "Searing Light",
    ["forma de sombra"] = "Shadowform",
    ["cura espiritual"] = "Spiritual Healing",
    ["trevas"] = "Darkness",
    ["disciplinas gêmeas"] = "Twin Disciplines",
    -- Mage
    ["impacto arcano"] = "Arcane Impact",
    ["instabilidade arcana"] = "Arcane Instability",
    ["mente arcana"] = "Arcane Mind",
    ["poder arcano"] = "Arcane Power",
    ["massa crítica"] = "Critical Mass",
    ["poder de fogo"] = "Fire Power",
    ["poder ígneo"] = "Fire Power",
    ["estilhaços de gelo"] = "Ice Shards",
    ["cone de frio aprimorado"] = "Improved Cone of Cold",
    ["golpe flamejante aprimorado"] = "Improved Flamestrike",
    ["gelo perfurante"] = "Piercing Ice",
    ["prova de fogo"] = "Trial by Fire",
    -- Druid
    ["eclipse"] = "Eclipse",
    ["instinto feral"] = "Feral Instinct",
    ["gênese"] = "Genesis",
    ["dádiva da natureza"] = "Gift of Nature",
    ["raízes enredantes aprimoradas"] = "Improved Entangling Roots",
    ["recrescimento aprimorado"] = "Improved Regrowth",
    ["rejuvenescer aprimorado"] = "Improved Rejuvenation",
    ["lua e estrelas"] = "Moon and Stars",
    ["forma de luniscante"] = "Moonkin Form",
    ["instinto natural"] = "Natural Instinct",
    ["naturalista"] = "Naturalist",
    ["graça da natureza"] = "Nature's Grace",
    ["gume do predador"] = "Predator's Edge",
    ["dilacerar e rasgar"] = "Rend and Tear",
    ["fúria selvagem"] = "Savage Fury",
    ["vingança"] = "Vengeance",
    -- Paladin
    ["ira vingativa"] = "Avenging Wrath",
    ["reduto"] = "Bastion",
    ["bastião"] = "Bastion",
    ["luz curativa"] = "Healing Light",
    ["selos aprimorados"] = "Improved Seals",
    ["especialização em arma de uma mão"] = "One-Handed Weapon Specialization",
    ["especialização em armas de uma mão"] = "One-Handed Weapon Specialization",
    ["arbítrio sagrado"] = "Sacred Arbiter",
    ["árbitro sagrado"] = "Sacred Arbiter",
    ["especialização em arma de duas mãos"] = "Two-Handed Weapon Specialization",
    ["especialização em armas de duas mãos"] = "Two-Handed Weapon Specialization",
    -- Shaman
    ["chamado das chamas"] = "Call of Flame",
    ["chamado do trovão"] = "Call of Thunder",
    ["concussão"] = "Concussion",
    ["fúria elemental"] = "Elemental Fury",
    ["armas elementais"] = "Elemental Weapons",
    ["caminho da cura"] = "Healing Way",
    ["escudo de raios aprimorado"] = "Improved Lightning Shield",
    ["purificação"] = "Purification",
    ["totens restauradores"] = "Restorative Totems",
    ["maestria das marés"] = "Tidal Mastery",
    -- Hunter
    ["barragem"] = "Barrage",
    ["armadilhas inteligentes"] = "Clever Traps",
    ["fogo concentrado"] = "Focused Fire",
    ["picadas aprimoradas"] = "Improved Stings",
    ["lobo solitário"] = "Lone Wolf",
    ["tiros mortais"] = "Mortal Shots",
    ["especialização em armas de longo alcance"] = "Ranged Weapon Specialization",
    ["golpes selvagens"] = "Savage Strikes",
    ["fúria desencadeada"] = "Unleashed Fury",
    -- Rogue
    ["agressão"] = "Aggression",
    ["golpe de misericórdia"] = "Coup de Grace",
    ["emboscar aprimorado"] = "Improved Ambush",
    ["letalidade"] = "Lethality",
    ["oportunidade"] = "Opportunity",
    ["feridas perfurantes"] = "Puncturing Wounds",
    ["lâminas serrilhadas"] = "Serrated Blades",
    -- Warrior
    ["desejo de morte"] = "Death Wish",
    ["empalar"] = "Impale",
    ["subjugar aprimorado"] = "Improved Overpower",
    ["lacerar aprimorado"] = "Improved Rend",
    ["dilacerar aprimorado"] = "Improved Rend",
    ["revanche aprimorada"] = "Improved Revenge",
    ["batida aprimorada"] = "Improved Slam",
    -- GcdData extras
    ["forma de felino (passivo)"] = "Cat Form (Passive)",
    ["emergência"] = "Emergency",
    ["infusão de almas"] = "Infusion of Souls",
    ["chamas calcinantes"] = "Searing Flames",
}

-- Mapeamento por def.spellID -> nome canônico en-US (coletado via /dtfptbr dump talents)
DTP.LocaleData.TalentSpellIDToEn = {
    -- Paladin (coletado em WoW Forever 1.60.1.71309 ptBR)
    [5923]    = "Holy Power",
    [20049]   = "Vengeance",
    [20111]   = "Two-Handed Weapon Specialization",
    [20127]   = "Bastion",
    [20224]   = "Improved Seals",
    [20237]   = "Healing Light",
    [1311087] = "Sacred Arbiter",
    -- Priest (coletado em WoW Forever 1.60.1.71309 ptBR)
    [10060]   = "Power Infusion",
    [14748]   = "Improved Power Word: Shield",
    [14889]   = "Holy Specialization",
    [14898]   = "Spiritual Healing",
    [14908]   = "Improved Renew",
    [14909]   = "Searing Light",
    [15259]   = "Darkness",
    [15473]   = "Shadowform",
    [1225132] = "Twin Disciplines",
    [1225139] = "Improved Mind Flay",
    -- Mage (coletado em WoW Forever 1.60.1.71309 ptBR)
    [11108]   = "Improved Flamestrike",
    [11115]   = "Critical Mass",
    [11124]   = "Fire Power",
    [11190]   = "Improved Cone of Cold",
    [11207]   = "Ice Shards",
    [11232]   = "Arcane Mind",
    [11242]   = "Arcane Impact",
    [12042]   = "Arcane Power",
    [15058]   = "Arcane Instability",
    [18459]   = "Incineration",
    [400574]  = "Arcane Blast", -- desambigua de [11242] "Impacto Arcano"
}
