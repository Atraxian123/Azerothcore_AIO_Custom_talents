local AIO = AIO or require("AIO")

local talentHandler = AIO.AddHandlers("TALENT_SERVER", {})

-- Never trust what the client sends: anyone can call these handlers from chat with any
-- arguments. Name and class always come from the Player object, and numbers are checked
-- before they reach SQL or LearnSpell/RemoveSpell.
local CLASS_NAMES = {
    [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE", [5] = "PRIEST",
    [6] = "DEATHKNIGHT", [7] = "SHAMAN", [8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID",
}

local function isId(value)
    return type(value) == "number" and value > 0 and value < 2147483647 and value % 1 == 0
end

-- True if one aa_talents row of this class contains every spell passed in.
local function isClassTalent(class, ...)
    local conditions = {}
    for i = 1, select("#", ...) do
        local spellId = select(i, ...)
        if not isId(spellId) then return false end
        conditions[i] = string.format("%d IN (SpellRank1, SpellRank2, SpellRank3, SpellRank4, SpellRank5)", spellId)
    end
    return CharDBQuery("SELECT 1 FROM aa_talents WHERE Class = '"..class.."' AND "..table.concat(conditions, " AND ").." LIMIT 1") ~= nil
end

-- Specialization id -> SpecSpell for a class.
local function getSpecSpells(class)
    local specs = {}
    local query = CharDBQuery("SELECT Id, SpecSpell FROM aaa_custom_spell_tab WHERE Class = '"..class.."'")
    if query then
        repeat
            specs[query:GetInt32(0)] = query:GetInt32(1)
        until not query:NextRow()
    end
    return specs
end

local function isSpec(class, spec)
    return isId(spec) and getSpecSpells(class)[spec] ~= nil
end

local function getActiveSpec(player, class)
    for spec, spellId in pairs(getSpecSpells(class)) do
        if player:HasSpell(spellId) then return spec end
    end
    return nil
end

-- Talent trees and point rules (server side) --------------------------------------------
-- Same rules as the client. Affinity talents share the specialization points. Affinity
-- gates count affinity points only; specialization gates count spec AND affinity points.

local function readSlots(sql)
    local slots = {}
    local q = CharDBQuery(sql)
    if not q then return slots end
    repeat
        local s = {
            class = q:GetString(0), spec = q:GetInt32(1), TalentType = q:GetString(7), TT = q:GetString(8),
            row = q:GetInt32(9), column = q:GetInt32(10),
            MinReqTal = q:GetInt32(29), MinReqLvl = q:GetInt32(30), MinReqSpe = q:GetInt32(31),
        }
        for i = 1, 5 do s[i == 1 and "id" or ("id"..i)] = q:GetInt32(1 + i) end
        for i = 1, 9 do
            s["RSp"..i] = q:GetInt32(10 + i)
            s["Arrow"..i] = q:GetString(19 + i)
        end
        if s.TT == "affinity" then s.slotId = q:GetInt32(32) end
        table.insert(slots, s)
    until not q:NextRow()
    return slots
end

-- The core (class) talents are stored once, as specialization 0, and shared by every spec.
local function specTree(class, spec)
    local slots = readSlots(string.format("SELECT * FROM aa_vista_talent_slots WHERE Class = '%s' AND Specialization IN (0, %d)", class, spec))
    for _, s in ipairs(slots) do s.spec = spec end
    return slots
end

local function affinityTree(class, spec, affinityId)
    if not affinityId then return {} end
    return readSlots(string.format("SELECT * FROM aa_vista_affinity_slots_by_spec WHERE Class = '%s' AND SpecID = %d AND AffinityID = %d", class, spec, affinityId))
end

local function activeAffinity(player, class)
    local query = CharDBQuery("SELECT ID, AffinitySpell FROM aa_affinity WHERE Class = '"..class.."'")
    if query then
        repeat
            if player:HasSpell(query:GetInt32(1)) then return query:GetInt32(0) end
        until not query:NextRow()
    end
    return nil
end

local function slotSpells(s)
    return { s.id, s.id2, s.id3, s.id4, s.id5 }
end

-- Points a slot holds. "extra" is a spell to count as if it were already known.
local function slotCost(player, s, extra)
    local cost = 0
    for i, spellId in ipairs(slotSpells(s)) do
        if spellId > 0 and (spellId == extra or player:HasSpell(spellId)) then
            if s.TalentType ~= "rank" then return 1 end
            cost = i
        end
    end
    return cost
end

local function spentPoints(player, tree, treeType, belowGate)
    local total = 0
    for _, s in ipairs(tree) do
        if s.TT == treeType and (not belowGate or s.MinReqTal < belowGate) then
            total = total + slotCost(player, s)
        end
    end
    return total
end

-- Points come from aa_talent_points: the highest row at or below the character's level.
local function pointPool(class, level, treeType)
    local q = CharDBQuery(string.format("SELECT ClassPoints, SpecPoints FROM aa_talent_points WHERE Class = '%s' AND Level <= %d ORDER BY Level DESC LIMIT 1", class, level))
    if not q then return 0 end
    return q:GetInt32(treeType == "class" and 0 or 1)
end

function talentHandler.LoadTalentPoints(player)
    local rows = {}
    local q = CharDBQuery("SELECT Level, ClassPoints, SpecPoints, Extra1, Extra2, Extra3 FROM aa_talent_points WHERE Class = '"..CLASS_NAMES[player:GetClass()].."' ORDER BY Level")
    if q then
        repeat
            rows[#rows + 1] = { q:GetInt32(0), q:GetInt32(1), q:GetInt32(2), q:GetInt32(3), q:GetInt32(4), q:GetInt32(5) }
        until not q:NextRow()
    end
    AIO.Handle(player, "TALENT_CLIENT", "InitializeTalentPoints", rows)
end

local function talentSpells()
    local talents = {}
    local q = CharDBQuery("SELECT ID, SpellRank1, SpellRank2, SpellRank3, SpellRank4, SpellRank5 FROM aa_talents")
    if q then
        repeat
            talents[q:GetInt32(0)] = { q:GetInt32(1), q:GetInt32(2), q:GetInt32(3), q:GetInt32(4), q:GetInt32(5) }
        until not q:NextRow()
    end
    return talents
end

-- Level, row gate and prerequisites. "bonus" is added to the points that count for the gate.
local function requirementsMet(player, s, tree, bonus, talents)
    if player:GetLevel() < s.MinReqLvl then return false end
    if spentPoints(player, tree, s.TT, s.MinReqTal) + bonus < s.MinReqTal then return false end
    local required, known = 0, 0
    for i = 1, 9 do
        local talentId = s["RSp"..i]
        if talentId > 0 then
            required = required + 1
            for _, spellId in ipairs(talents[talentId] or {}) do
                if spellId > 0 and player:HasSpell(spellId) then
                    known = known + 1
                    break
                end
            end
        end
    end
    return required == 0 or known >= s.MinReqSpe
end

-- May the character learn this class/specialization tree spell right now?
local function canLearnTreeSpell(player, class, spec, spellId)
    if not isId(spellId) then return false end
    local tree = specTree(class, spec)
    local affinity = affinityTree(class, spec, activeAffinity(player, class))
    local affinityPoints = spentPoints(player, affinity, "affinity")
    local talents = talentSpells()
    for _, s in ipairs(tree) do
        local inSlot = false
        for _, id in ipairs(slotSpells(s)) do
            if id == spellId then inSlot = true end
        end
        if inSlot then
            local before, after = slotCost(player, s), slotCost(player, s, spellId)
            if s.TalentType == "choice" and before > 0 then
                -- the other option is only reachable through talentualSwapChoice
            elseif before > 0 and after <= before then
                return true -- going down a rank, or a further spell of the same talent
            elseif requirementsMet(player, s, tree, s.TT == "spec" and affinityPoints or 0, talents) then
                if s.TT == "BS" then return true end
                local spent = spentPoints(player, tree, s.TT)
                if s.TT == "spec" then spent = spent + affinityPoints end
                if spent + after - before <= pointPool(class, player:GetLevel(), s.TT) then return true end
            end
        end
    end
    return false
end

local function saveSpell(player, class, spec, spellId, affinityId)
    CharDBQuery(string.format("REPLACE INTO aa_character_talents (guid, Specialization, SpellKnown, AffinityID) VALUES (%d, %d, %d, %d)", player:GetGUIDLow(), spec, spellId, affinityId))
end

local function removeSpell(player, class, spec, spellId)
    player:RemoveSpell(spellId)
    CharDBQuery(string.format("DELETE FROM aa_character_talents WHERE guid = %d AND Specialization = %d AND SpellKnown = %d", player:GetGUIDLow(), spec, spellId))
end

-- Unlearns affinity and specialization talents that no longer meet their requirements.
local function pruneTrees(player, class, spec)
    local affinity = affinityTree(class, spec, activeAffinity(player, class))
    local tree = specTree(class, spec)
    local talents = talentSpells()
    local byGate = function(a, b) return a.MinReqTal < b.MinReqTal end
    affinity = { unpack(affinity) }
    tree = { unpack(tree) }
    table.sort(affinity, byGate)
    table.sort(tree, byGate)

    local changed = true
    local function prune(list, treeType, bonus)
        for _, s in ipairs(list) do
            if s.TT == treeType and slotCost(player, s) > 0 and not requirementsMet(player, s, list, bonus, talents) then
                for _, spellId in ipairs(slotSpells(s)) do
                    if spellId > 0 and player:HasSpell(spellId) then removeSpell(player, class, spec, spellId) end
                end
                changed = true
            end
        end
    end
    while changed do
        changed = false
        prune(affinity, "affinity", 0)
        prune(tree, "spec", spentPoints(player, affinity, "affinity"))
        prune(tree, "free", math.huge) -- only level and prerequisites apply
    end
end

-- Baseline ("BS") talents are granted and revoked here, so the talent window isn't needed.
local function grantBaseline(player)
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    if not spec then return end
    local tree, talents, specSpell = specTree(class, spec), talentSpells(), getSpecSpells(class)[spec]

    for _ = 1, 10 do -- repeat so that chains of baseline prerequisites resolve
        local wanted = {}
        for _, s in ipairs(tree) do
            if s.TT == "BS" and s.id > 0 and s.id ~= specSpell then
                -- row gates don't apply to baseline talents, only level and prerequisites
                wanted[s.id] = wanted[s.id] or requirementsMet(player, s, tree, s.MinReqTal, talents)
            end
        end
        local changed = false
        for spellId, qualifies in pairs(wanted) do
            if qualifies and not player:HasSpell(spellId) then
                player:LearnSpell(spellId)
                if player:HasSpell(spellId) then
                    saveSpell(player, class, spec, spellId, 0)
                    changed = true
                end
            elseif not qualifies and player:HasSpell(spellId)
                -- only take back what this system granted, never a trained spell
                and CharDBQuery(string.format("SELECT 1 FROM aa_character_talents WHERE guid = %d AND Specialization = %d AND SpellKnown = %d", player:GetGUIDLow(), spec, spellId)) then
                removeSpell(player, class, spec, spellId)
                changed = true
            end
        end
        if not changed then break end
    end
end

function talentHandler.talentualActivate(player, spellId, _, spec)--, itemType)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    if not isSpec(class, spec) or not canLearnTreeSpell(player, class, spec, spellId) then
        return false
    end
    if player:HasSpell(spellId) then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You already have this talentual!")
        return false
    end
    player:LearnSpell(spellId)
	saveSpell(player, class, spec, spellId, 0)
    grantBaseline(player)
    player:SaveToDB()
end

function talentHandler.talentualDeactivate(player, spellId, _, spec)--, itemType)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    if not isSpec(class, spec) or not isClassTalent(class, spellId) then
        return false
    end
    player:RemoveSpell(spellId)
	removeSpell(player, class, spec, spellId)
	pruneTrees(player, class, spec)
	grantBaseline(player)
	player:SaveToDB()
end

-- Dedicated swap for "choice" (and "rank") talents, where switching from one option
-- to another is really a single atomic operation: replace the backup row for oldSpellId
-- with one for newSpellId. Unlike talentualActivate, this does NOT skip the backup write
-- just because newSpellId happens to already be known (e.g. a baseline class ability
-- reused as one of the choice options) - that guard was silently dropping the backup
-- row for choice talents, so they never got re-taught after switching specs and back.
function talentHandler.talentualSwapChoice(player, newSpellId, oldSpellId, _, spec)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    -- Both options must belong to the same talent, and the old one must really be known.
    if not isSpec(class, spec) or not isClassTalent(class, newSpellId, oldSpellId) or not player:HasSpell(oldSpellId) then
        return false
    end
    if not player:HasSpell(newSpellId) then
        player:LearnSpell(newSpellId)
    end
    player:RemoveSpell(oldSpellId)
    removeSpell(player, class, spec, oldSpellId)
    saveSpell(player, class, spec, newSpellId, 0)
    grantBaseline(player)
    player:SaveToDB()
end

function talentHandler.unLearnAllTalentuals(player, spellId, _, spec)--, itemType)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    if not isSpec(class, spec) or not isClassTalent(class, spellId) then
        return false
    end
    player:RemoveSpell(spellId)
    -- Previously this only removed the spell for the current session and left the
    -- saved row in place, so a "reset all talents" followed by
    -- switching specs away and back would silently re-teach the talents the reset
    -- was supposed to have cleared.
    removeSpell(player, class, spec, spellId)
    pruneTrees(player, class, spec)
    grantBaseline(player)
    player:SaveToDB()
end

Talents = {}
function Talents.LoadCache()
   --local i = 1;
    local Query;
    
        Query = CharDBQuery("SELECT * FROM aa_vista_talent_slots;")
  
    if(Query) then
        repeat
        until not Query:NextRow()
        print("[Eluna Talents]: Cache initialized. Loaded "..Query:GetRowCount().." overall talents.")
    else
        print("[Eluna Talents]: Cache initialized. No results found.")
    end
end

Tabs = {}
function Tabs.LoadCache()
	local querytabs
		querytabs = CharDBQuery("SELECT * FROM aaa_custom_spell_tab;")
    if(querytabs) then
        repeat
		local singletab = {}
		singletab = { 
		class = querytabs:GetString(0), 
		id = querytabs:GetInt32(1), 
		name = querytabs:GetString(2), 
		TP = querytabs:GetInt32(3), 
		maxActiveSpells = querytabs:GetInt32(4), 
		icon = querytabs:GetString(5), 
		background = querytabs:GetString(6), 
		SpecSpell = querytabs:GetInt32(7), 
		Description = querytabs:GetString(8), 
		Spell1 = querytabs:GetInt32(9), 
		Spell2 = querytabs:GetInt32(10), 
		Spell3 = querytabs:GetInt32(11), 
		Spell4 = querytabs:GetInt32(12), 
		Spell5 = querytabs:GetInt32(13), 
		Spell6 = querytabs:GetInt32(14), 
		Role1 = querytabs:GetInt32(15), 
		Role2 = querytabs:GetInt32(16), 
		Stat = querytabs:GetString(17) 
		}
		table.insert(Tabs, singletab)
		--print(tostring(singletab))
		--print(tostring(Tabs))
		until not querytabs:NextRow()
		print("[Eluna Talents]: Cache initialized. Loaded "..querytabs:GetRowCount().." overall talent tabs.")
	else
		print("[Eluna Talents]: no tab found")
	end
end

--funzione utilizzata per querare italenti di una classe e poi trasferirli alla parte client
function talentHandler.LoadTalents(player)
	local characterClass = CLASS_NAMES[player:GetClass()]
	local	queryspells = CharDBQuery("SELECT * FROM aa_vista_talent_slots WHERE Class = '"..characterClass.."';" )
	if queryspells then
		--ripeto la funzione fino a che non ho finito le righe
		repeat
			--local row = {}
			local position = queryspells:GetInt32(1)
				Talents = {
				spec = queryspells:GetInt32(1),
				id = queryspells:GetInt32(2),
				id2 = queryspells:GetInt32(3),
				id3 = queryspells:GetInt32(4),
				id4 = queryspells:GetInt32(5),
				id5 = queryspells:GetInt32(6), 
				TalentType = queryspells:GetString(7), 
				row = queryspells:GetInt32(9), 
				column = queryspells:GetInt32(10), 
				TT = queryspells:GetString(8), 
				RSp1 = queryspells:GetInt32(11), 
				RSp2 = queryspells:GetInt32(12),
				RSp3 = queryspells:GetInt32(13),
				RSp4 = queryspells:GetInt32(14),
				RSp5 = queryspells:GetInt32(15),
				RSp6 = queryspells:GetInt32(16),
				RSp7 = queryspells:GetInt32(17),
				RSp8 = queryspells:GetInt32(18),
				RSp9 = queryspells:GetInt32(19), 
				NSx = 0, 
				NHx = 0, 
				Arrow1 = queryspells:GetString(20), 
				Arrow2 = queryspells:GetString(21), 
				Arrow3 = queryspells:GetString(22), 
				Arrow4 = queryspells:GetString(23), 
				Arrow5 = queryspells:GetString(24), 
				Arrow6 = queryspells:GetString(25), 
				Arrow7 = queryspells:GetString(26), 
				Arrow8 = queryspells:GetString(27), 
				Arrow9 = queryspells:GetString(28),
				MinReqTal = queryspells:GetInt32(29), 
				MinReqLvl = queryspells:GetInt32(30), 
				MinReqSpe = queryspells:GetInt32(31), 
				class = queryspells:GetString(0)
				}
-- the core tree (specialization 0) is sent once for every specialization of the class
			local positions = { position }
			if position == 0 then
				positions = {}
				for spec in pairs(getSpecSpells(characterClass)) do positions[#positions + 1] = spec end
				table.sort(positions)
			end
			for _, spec in ipairs(positions) do
				Talents.spec = spec
				AIO.Handle(player, "TALENT_CLIENT", "InitializeTalents", Talents, spec)
			end
		until not queryspells:NextRow() 
--		AIO.Handle(player, "TALENT_CLIENT", "InitializeTalents",Talents,position)		
		print("[Eluna Talents]: Talents sent to client")
	end
end


function talentHandler.LoadTabs(player)
	local characterClass = CLASS_NAMES[player:GetClass()]
	local querytabs = CharDBQuery("SELECT * FROM aaa_custom_spell_tab WHERE Class = '"..characterClass.."' ORDER BY Id;" )
	if querytabs then
		local tabs = {}
		repeat
			local tab = {
			class = querytabs:GetString(0),
			id = querytabs:GetInt32(1),
			name = querytabs:GetString(2),
			TP = querytabs:GetInt32(3),
			maxActiveSpells = querytabs:GetInt32(4),
			icon = querytabs:GetString(5),
			background = querytabs:GetString(6),
			SpecSpell = querytabs:GetInt32(7),
			Description = querytabs:GetString(8),
			Spell1 = querytabs:GetInt32(9),
			Spell2 = querytabs:GetInt32(10),
			Spell3 = querytabs:GetInt32(11),
			Spell4 = querytabs:GetInt32(12),
			Spell5 = querytabs:GetInt32(13),
			Spell6 = querytabs:GetInt32(14),
			Role1 = querytabs:GetInt32(15),
			Role2 = querytabs:GetInt32(16),
			Stat = querytabs:GetString(17),
			-- Card background-art crop tuning (see TalentsClient.lua ApplyCroppedBackground)
			backgroundContentRight = querytabs:GetFloat(18),
			backgroundContentBottom = querytabs:GetFloat(19),
			backgroundVisibleWidth = querytabs:GetFloat(20),
			}
			table.insert(tabs, tab)
		until not querytabs:NextRow()
		-- Sent as a single message containing the whole array (same pattern as
		-- LoadAllTalents below), so the client can build its UI once everything
		-- has arrived instead of racing multiple partial messages.
		AIO.Handle(player, "TALENT_CLIENT", "InitializeTalentTabs", tabs)
		print("[Eluna Talents]: Sent "..#tabs.." talent tabs to client for class "..tostring(characterClass))
	else
		print("[Eluna Talents]: No talent tabs found for class "..tostring(characterClass))
	end
end

--function talentHandler.LoadAllTalents(player)
--	local querytabs = CharDBQuery("SELECT * FROM aa_Talents;" )
--	if querytabs then
--		repeat
--			local AllTalents = {}
--			AllTalents = { 
--			id = querytabs:GetInt32(0), 
--			SpellRank1 = querytabs:GetInt32(1),
--			SpellRank2 = querytabs:GetInt32(2),
--			SpellRank3 = querytabs:GetInt32(3),
--			SpellRank4 = querytabs:GetInt32(4),
--			SpellRank5 = querytabs:GetInt32(5),
--			TalentType = querytabs:GetString(6)
--			}
--			
--		until not querytabs:NextRow()
--		AIO.Handle(player, "TALENT_CLIENT", "InitializeAllTalents",AllTalents)
--		print("[Eluna Talents]: Cache initialized. Loaded "..querytabs:GetRowCount().."  Total Talents.")
--	end
--end

function talentHandler.LoadAllTalents(player)
	local querytabs = CharDBQuery("SELECT * FROM aa_Talents;" )
	if querytabs then
	local AllTalents = {}	
		repeat
			local id = querytabs:GetInt32(0)
			AllTalents[id] = { 
			id = id, 
			SpellRank1 = querytabs:GetInt32(1),
			SpellRank2 = querytabs:GetInt32(2),
			SpellRank3 = querytabs:GetInt32(3),
			SpellRank4 = querytabs:GetInt32(4),
			SpellRank5 = querytabs:GetInt32(5),
			TalentType = querytabs:GetString(6)
			}
--		print(AllTalents[id])	
		until not querytabs:NextRow()
		AIO.Handle(player, "TALENT_CLIENT", "InitializeAllTalents",AllTalents)
		print("[Eluna Talents]: Cache initialized. Loaded "..querytabs:GetRowCount().."  Total Talents.")
	end
end

-- Staged builds, loadouts and action bars --------------------------------------------------
local function say(player, text)
    player:SendBroadcastMessage("|cff00ff00[World]|r "..text)
end

-- Client strings are stored as hex literals, so they can't break out of the SQL.
local function quoted(text)
    return "X'"..text:gsub(".", function(c) return string.format("%02X", c:byte()) end).."'"
end

local function isText(value, maxLength)
    return type(value) == "string" and #value <= maxLength
end

local function storeBars(player, spec, bars)
    if not isText(bars, 16000) then return end
    CharDBQuery(string.format("REPLACE INTO aa_character_actionbars (guid, Specialization, ActionBars) VALUES (%d, %d, ", player:GetGUIDLow(), spec)..quoted(bars)..")")
end

local function savedSpells(player, spec)
    local rows = {}
    local q = CharDBQuery(string.format("SELECT SpellKnown, AffinityID FROM aa_character_talents WHERE guid = %d AND Specialization = %d", player:GetGUIDLow(), spec))
    if q then
        repeat
            rows[#rows + 1] = { id = q:GetInt32(0), affinity = q:GetInt32(1) }
        until not q:NextRow()
    end
    return rows
end

local function sendBars(player, spec)
    local q = CharDBQuery(string.format("SELECT ActionBars FROM aa_character_actionbars WHERE guid = %d AND Specialization = %d", player:GetGUIDLow(), spec))
    if not q then return end
    local wait = {}
    for _, row in ipairs(savedSpells(player, spec)) do wait[#wait + 1] = row.id end
    AIO.Handle(player, "TALENT_CLIENT", "RestoreBars", q:GetString(0), wait)
end

function talentHandler.ChangeSpecialization(player, _, _, SpectToactivate, _, _, _, bars)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't change specialization while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    local specSpells = getSpecSpells(class)
    if not isId(SpectToactivate) or not specSpells[SpectToactivate] then
        return false
    end

    -- The current specialization is whichever spec spell the character really has.
    local oldSpecs = {}
    for spec, spellId in pairs(specSpells) do
        if player:HasSpell(spellId) then oldSpecs[spec] = true end
    end
    -- With no active specialization the client has always treated it as the first one.
    for spec in pairs(oldSpecs) do storeBars(player, spec, bars) end -- before any spell is removed
    if next(oldSpecs) == nil then oldSpecs[1] = true end

    local saved = {}
    local query = CharDBQuery(string.format("SELECT Specialization, SpellKnown FROM aa_character_talents WHERE guid = %d", player:GetGUIDLow()))
    if query then
        repeat
            table.insert(saved, { spec = query:GetInt32(0), id = query:GetInt32(1) })
        until not query:NextRow()
    end

    for _, spell in ipairs(saved) do
        if oldSpecs[spell.spec] then player:RemoveSpell(spell.id) end
    end
    for spec in pairs(oldSpecs) do
        if specSpells[spec] then player:RemoveSpell(specSpells[spec]) end
    end
    for _, spell in ipairs(saved) do
        if spell.spec == SpectToactivate then player:LearnSpell(spell.id) end
    end
    player:LearnSpell(specSpells[SpectToactivate])

--Aggiunta la richiesta di reimparare le spell di specializzazione	
--	SKILL.AutoLearn(player, (player:GetLevel()-1))

    grantBaseline(player)
    player:SaveToDB()
    player:SendBroadcastMessage("|cff00ff00[World]|r |cffffffffSpecialization changed.")
    sendBars(player, SpectToactivate)
end

-- Affinities ---------------------------------------------------------------------------
-- An affinity is a marker spell, saved per specialization in aa_character_talents with
-- AffinityID > 0, so ChangeSpecialization removes and restores it like any other talent.

local function getAffinities(class)
    local list = {}
    local query = CharDBQuery("SELECT ID, Name, AffinitySpell, Icon, Background, Description, MinimumLevel, Spell1, Spell2, Spell3, BackgroundContentRight, BackgroundContentBottom, BackgroundVisibleWidth FROM aa_affinity WHERE Class = '"..class.."' ORDER BY SortOrder, ID")
    if query then
        repeat
            table.insert(list, {
                id = query:GetUInt32(0),
                name = query:GetString(1),
                spell = query:GetUInt32(2),
                icon = query:GetString(3),
                background = query:GetString(4),
                description = query:GetString(5),
                minLevel = query:GetUInt32(6),
                spells = { query:GetUInt32(7), query:GetUInt32(8), query:GetUInt32(9) },
                backgroundContentRight = query:GetFloat(10),
                backgroundContentBottom = query:GetFloat(11),
                backgroundVisibleWidth = query:GetFloat(12),
            })
        until not query:NextRow()
    end
    -- specialization restrictions; no rows for an affinity means every spec may use it
    local specs = CharDBQuery("SELECT s.IDAffinity, s.Specialization FROM aa_affinity_spec s JOIN aa_affinity a ON a.ID = s.IDAffinity WHERE a.Class = '"..class.."'")
    if specs then
        repeat
            for _, affinity in ipairs(list) do
                if affinity.id == specs:GetUInt32(0) then
                    affinity.specs = affinity.specs or {}
                    table.insert(affinity.specs, specs:GetUInt32(1))
                end
            end
        until not specs:NextRow()
    end
    return list
end

local function allowedForSpec(affinity, spec)
    if not affinity.specs then return true end
    for _, allowed in ipairs(affinity.specs) do
        if allowed == spec then return true end
    end
    return false
end

-- Removes the affinity marker and every affinity talent saved for this specialization.
local function forgetAffinity(player, class, spec)
    local refunded = spentPoints(player, affinityTree(class, spec, activeAffinity(player, class)), "affinity")
    local where = string.format(" WHERE guid = %d AND Specialization = %d AND AffinityID > 0", player:GetGUIDLow(), spec)
    local query = CharDBQuery("SELECT SpellKnown FROM aa_character_talents"..where)
    if query then
        repeat
            player:RemoveSpell(query:GetUInt32(0))
        until not query:NextRow()
        CharDBQuery("DELETE FROM aa_character_talents"..where)
    end
    -- Also catch a marker learned outside this system (for example with a GM command).
    for _, affinity in ipairs(getAffinities(class)) do
        if player:HasSpell(affinity.spell) then player:RemoveSpell(affinity.spell) end
    end
    -- Refunded points can leave specialization talents below their row gate.
    if refunded > 0 then pruneTrees(player, class, spec) end
end

function talentHandler.LoadAffinities(player)
    AIO.Handle(player, "TALENT_CLIENT", "InitializeAffinities", getAffinities(CLASS_NAMES[player:GetClass()]))
end

function talentHandler.ChooseAffinity(player, affinityId)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't change affinity while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    if not spec or not isId(affinityId) then return false end

    local chosen
    for _, affinity in ipairs(getAffinities(class)) do
        if affinity.id == affinityId then chosen = affinity end
    end
    if not chosen or not allowedForSpec(chosen, spec) or player:GetLevel() < chosen.minLevel or player:HasSpell(chosen.spell) then
        return false
    end

    forgetAffinity(player, class, spec)
    player:LearnSpell(chosen.spell)
    if player:HasSpell(chosen.spell) then
        saveSpell(player, class, spec, chosen.spell, chosen.id)
    else
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000That affinity spell is missing on the server.")
    end
    grantBaseline(player)
    player:SaveToDB()
end

function talentHandler.ForgetAffinity(player)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't change affinity while in combat !")
        return false
    end
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    if not spec then return false end
    forgetAffinity(player, class, spec)
    grantBaseline(player)
    player:SaveToDB()
end

function talentHandler.LoadAffinityTree(player, affinityId)
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    if not spec or not isId(affinityId) then return false end
    AIO.Handle(player, "TALENT_CLIENT", "InitializeAffinityTree", affinityId, spec, affinityTree(class, spec, affinityId))
end

-- Common checks for spending in the active affinity tree.
local function affinityRequest(player, slotId)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't change talents while in combat !")
        return nil
    end
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    local affinityId = spec and activeAffinity(player, class)
    if not affinityId or not isId(slotId) then return nil end
    local tree = affinityTree(class, spec, affinityId)
    for _, s in ipairs(tree) do
        if s.slotId == slotId then return class, spec, affinityId, tree, s end
    end
    return nil
end

-- choiceSpell is only used by "choice" talents: the option the player wants.
function talentHandler.LearnAffinityTalent(player, slotId, choiceSpell)
    local class, spec, affinityId, tree, s = affinityRequest(player, slotId)
    if not class then return false end
    -- an affinity restricted after it was chosen can only be unlearned or forgotten
    for _, affinity in ipairs(getAffinities(class)) do
        if affinity.id == affinityId and not allowedForSpec(affinity, spec) then return false end
    end
    local before = slotCost(player, s)
    local learn, remove, costs = {}, {}, before == 0

    if s.TalentType == "rank" then
        costs = true
        local nextSpell = slotSpells(s)[before + 1]
        if not nextSpell or nextSpell == 0 then return false end
        learn = { nextSpell }
        if before > 0 then remove = { slotSpells(s)[before] } end
    elseif s.TalentType == "choice" then
        if (choiceSpell ~= s.id and choiceSpell ~= s.id2) or player:HasSpell(choiceSpell) then return false end
        learn = { choiceSpell }
        local other = choiceSpell == s.id and s.id2 or s.id
        if player:HasSpell(other) then remove = { other } end
    else
        if before > 0 then return false end
        for _, spellId in ipairs(slotSpells(s)) do
            if spellId > 0 then table.insert(learn, spellId) end
        end
    end

    if costs then
        local spent = spentPoints(player, tree, "affinity") + spentPoints(player, specTree(class, spec), "spec")
        if spent + 1 > pointPool(class, player:GetLevel(), "affinity") or not requirementsMet(player, s, tree, 0, talentSpells()) then
            return false
        end
    end

    for _, spellId in ipairs(learn) do
        player:LearnSpell(spellId)
        if not player:HasSpell(spellId) then
            player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000That talent spell is missing on the server.")
            return false
        end
        saveSpell(player, class, spec, spellId, affinityId)
    end
    for _, spellId in ipairs(remove) do removeSpell(player, class, spec, spellId) end
    grantBaseline(player)
    player:SaveToDB()
end

function talentHandler.UnlearnAffinityTalent(player, slotId)
    local class, spec, affinityId, _, s = affinityRequest(player, slotId)
    if not class then return false end
    local rank = slotCost(player, s)
    if rank == 0 then return false end

    if s.TalentType == "rank" and rank > 1 then
        local previous = slotSpells(s)[rank - 1]
        player:LearnSpell(previous)
        saveSpell(player, class, spec, previous, affinityId)
        removeSpell(player, class, spec, slotSpells(s)[rank])
    else
        for _, spellId in ipairs(slotSpells(s)) do
            if spellId > 0 and player:HasSpell(spellId) then removeSpell(player, class, spec, spellId) end
        end
    end
    pruneTrees(player, class, spec)
    grantBaseline(player)
    player:SaveToDB()
end

-- Glyphs ----------------------------------------------------------------------------------
-- A glyph is a passive spell placed in a socket (type*10 + position). Socket counts come from
-- aa_talent_points.Extra1-3. Chosen glyphs are saved like talents, so spec switching carries them.
local function getGlyphs(class)
    local list, bySpell = {}, {}
    local q = CharDBQuery("SELECT ID, Type, SpellID, MinimumLevel FROM aa_glyph WHERE Class = '"..class.."' ORDER BY Type, ID")
    if q then
        repeat
            local glyph = { id = q:GetInt32(0), type = q:GetInt32(1), spell = q:GetInt32(2), minLevel = q:GetInt32(3) }
            list[#list + 1] = glyph
            bySpell[glyph.spell] = glyph
        until not q:NextRow()
    end
    local specs = CharDBQuery("SELECT s.IDGlyph, s.Specialization FROM aa_glyph_spec s JOIN aa_glyph g ON g.ID = s.IDGlyph WHERE g.Class = '"..class.."'")
    if specs then
        repeat
            for _, glyph in ipairs(list) do
                if glyph.id == specs:GetInt32(0) then
                    glyph.specs = glyph.specs or {}
                    table.insert(glyph.specs, specs:GetInt32(1))
                end
            end
        until not specs:NextRow()
    end
    return list, bySpell
end

local function socketCounts(class, level)
    local q = CharDBQuery(string.format("SELECT Extra1, Extra2, Extra3 FROM aa_talent_points WHERE Class = '%s' AND Level <= %d ORDER BY Level DESC LIMIT 1", class, level))
    if not q then return { 0, 0, 0 } end
    return { q:GetInt32(0), q:GetInt32(1), q:GetInt32(2) }
end

function talentHandler.LoadGlyphs(player)
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    local sockets = {}
    local q = spec and CharDBQuery(string.format("SELECT SpellKnown, Socket FROM aa_character_talents WHERE guid = %d AND Specialization = %d AND Socket > 0", player:GetGUIDLow(), spec))
    if q then
        repeat
            sockets[q:GetInt32(0)] = q:GetInt32(1)
        until not q:NextRow()
    end
    AIO.Handle(player, "TALENT_CLIENT", "InitializeGlyphs", (getGlyphs(class)), sockets)
end

-- Validates the whole build first and changes nothing unless all of it is allowed.
local function checkAndApply(player, spells, sockets)
    local class = CLASS_NAMES[player:GetClass()]
    local spec = getActiveSpec(player, class)
    if not spec or type(spells) ~= "table" then return "No active specialization." end

    local build, count = {}, 0
    for _, id in pairs(spells) do
        count = count + 1
        if count > 200 or not isId(id) then return "Invalid build." end
        build[id] = true
    end

    local markers, chosen = {}, nil
    for _, affinity in ipairs(getAffinities(class)) do
        markers[affinity.spell] = affinity
        if build[affinity.spell] then
            if chosen then return "Only one affinity can be active." end
            chosen = affinity
        end
    end
    if chosen and not player:HasSpell(chosen.spell)
        and (not allowedForSpec(chosen, spec) or player:GetLevel() < chosen.minLevel) then
        return "That affinity isn't available."
    end

    local tree = specTree(class, spec)
    local affinity = affinityTree(class, spec, chosen and chosen.id)
    local managed, owner = {}, {}
    for id in pairs(markers) do managed[id] = true end
    for _, list in ipairs({ tree, affinity }) do
        for _, s in ipairs(list) do
            for _, id in ipairs(slotSpells(s)) do
                if id > 0 and s.TT ~= "BS" then
                    managed[id] = true
                    owner[id] = list == affinity and chosen.id or 0
                end
            end
        end
    end
    if chosen then owner[chosen.spell] = chosen.id end
    -- glyphs: allowed for this spec and level, in an open socket of their type, one per socket
    local _, glyphs = getGlyphs(class)
    local open, filled, socketOf = socketCounts(class, player:GetLevel()), {}, {}
    for id, glyph in pairs(glyphs) do
        if owner[id] then return "A glyph uses the same spell as a talent." end
        managed[id] = true
        if build[id] then
            local socket = type(sockets) == "table" and sockets[id]
            if not isId(socket) or filled[socket] or math.floor(socket / 10) ~= glyph.type
                or socket % 10 < 1 or socket % 10 > math.min(open[glyph.type] or 0, 3) then
                return "A glyph is in a socket that isn't open."
            end
            if not allowedForSpec(glyph, spec) or player:GetLevel() < glyph.minLevel then
                return "A glyph isn't available to this specialization."
            end
            filled[socket], socketOf[id], owner[id] = true, socket, 0
        end
    end
    for id in pairs(build) do
        if not owner[id] then return "The build contains an unknown talent." end
    end

    -- the character as it would be after applying
    local planned = {}
    function planned:GetLevel() return player:GetLevel() end
    function planned:HasSpell(id)
        if managed[id] then return build[id] == true end
        return player:HasSpell(id)
    end

    local talents = talentSpells()
    local affinityPoints = spentPoints(planned, affinity, "affinity")
    for _, list in ipairs({ tree, affinity }) do
        for _, s in ipairs(list) do
            if s.TT ~= "BS" and slotCost(planned, s) > 0 then
                local picked = 0
                for _, id in ipairs(slotSpells(s)) do
                    if build[id] then picked = picked + 1 end
                end
                if (s.TalentType == "rank" or s.TalentType == "choice") and picked > 1 then
                    return "Two options of one talent are selected."
                end
                if not requirementsMet(planned, s, list, (s.TT == "spec" and affinityPoints) or (s.TT == "free" and s.MinReqTal) or 0, talents) then
                    return "A talent doesn't meet its requirements."
                end
            end
        end
    end
    local level = player:GetLevel()
    if spentPoints(planned, tree, "class") > pointPool(class, level, "class")
        or spentPoints(planned, tree, "spec") + affinityPoints > pointPool(class, level, "spec") then
        return "Not enough talent points."
    end

    -- remove only what this system taught, then learn what's missing
    local previous = {}
    for _, row in ipairs(savedSpells(player, spec)) do
        previous[row.id] = true
        if (managed[row.id] or row.affinity > 0) and not build[row.id] then
            removeSpell(player, class, spec, row.id)
        end
    end
    for id in pairs(build) do
        if not player:HasSpell(id) then player:LearnSpell(id) end
        if player:HasSpell(id) then saveSpell(player, class, spec, id, owner[id]) end
    end
    for id, socket in pairs(socketOf) do
        CharDBQuery(string.format("UPDATE aa_character_talents SET Socket = %d WHERE guid = %d AND Specialization = %d AND SpellKnown = %d", socket, player:GetGUIDLow(), spec, id))
    end
    grantBaseline(player)
    player:SaveToDB()
end

function talentHandler.ApplyBuild(player, spells, sockets)
    local problem = "You can't change talents while in combat."
    if not player:IsInCombat() then problem = checkAndApply(player, spells, sockets) end
    if problem then say(player, "|cffff0000"..problem) end
    AIO.Handle(player, "TALENT_CLIENT", "BuildResult", problem == nil)
end

local function sendLoadouts(player)
    local spec = getActiveSpec(player, CLASS_NAMES[player:GetClass()])
    local list = {}
    local q = spec and CharDBQuery(string.format("SELECT Slot, Name, Talents, ActionBars FROM aa_character_loadouts WHERE guid = %d AND Specialization = %d ORDER BY Slot", player:GetGUIDLow(), spec))
    if q then
        repeat
            list[#list + 1] = { slot = q:GetInt32(0), name = q:GetString(1), talents = q:GetString(2), bars = q:GetString(3) }
        until not q:NextRow()
    end
    AIO.Handle(player, "TALENT_CLIENT", "InitializeLoadouts", spec or 0, list)
end
talentHandler.LoadLoadouts = sendLoadouts

-- slot 0 creates a new loadout; any other slot is overwritten
function talentHandler.SaveLoadout(player, slot, name, talents, bars)
    local spec = getActiveSpec(player, CLASS_NAMES[player:GetClass()])
    if not spec or not (slot == 0 or isId(slot)) or not isText(name, 64) or name == ""
        or not isText(talents, 4000) or talents:find("[^%d,:]") or not isText(bars, 16000) then
        return false
    end
    if slot == 0 then
        local q = CharDBQuery(string.format("SELECT Slot FROM aa_character_loadouts WHERE guid = %d AND Specialization = %d ORDER BY Slot DESC LIMIT 1", player:GetGUIDLow(), spec))
        slot = q and q:GetInt32(0) + 1 or 1
    end
    CharDBQuery(string.format("REPLACE INTO aa_character_loadouts (guid, Specialization, Slot, Name, Talents, ActionBars) VALUES (%d, %d, %d, ", player:GetGUIDLow(), spec, slot)
        ..quoted(name)..", "..quoted(talents)..", "..quoted(bars)..")")
    sendLoadouts(player)
end

function talentHandler.DeleteLoadout(player, slot)
    local spec = getActiveSpec(player, CLASS_NAMES[player:GetClass()])
    if not spec or not isId(slot) then return false end
    CharDBQuery(string.format("DELETE FROM aa_character_loadouts WHERE guid = %d AND Specialization = %d AND Slot = %d", player:GetGUIDLow(), spec, slot))
    sendLoadouts(player)
end

-- Cache and content checker -----------------------------------------------------------------
-- Talent data is read from the database once and then kept in memory. After editing the tables,
-- run ".talentscache reload" (or ".reload ale") so the server picks the changes up.
local cache = {}

local function cached(key, build)
    local value = cache[key]
    if value == nil then
        value = build()
        cache[key] = value
    end
    return value
end

do
    local read = { getSpecSpells = getSpecSpells, specTree = specTree, affinityTree = affinityTree,
        pointPool = pointPool, talentSpells = talentSpells, getAffinities = getAffinities,
        getGlyphs = getGlyphs, socketCounts = socketCounts }
    getSpecSpells = function(class) return cached("tabs:"..class, function() return read.getSpecSpells(class) end) end
    specTree = function(class, spec) return cached("tree:"..class..":"..spec, function() return read.specTree(class, spec) end) end
    affinityTree = function(class, spec, id)
        if not id then return {} end
        return cached("aff:"..class..":"..spec..":"..id, function() return read.affinityTree(class, spec, id) end)
    end
    pointPool = function(class, level, kind) return cached("pool:"..class..":"..level..":"..kind, function() return read.pointPool(class, level, kind) end) end
    talentSpells = function() return cached("talents", read.talentSpells) end
    getAffinities = function(class) return cached("affinities:"..class, function() return read.getAffinities(class) end) end
    socketCounts = function(class, level) return cached("sockets:"..class..":"..level, function() return read.socketCounts(class, level) end) end
    getGlyphs = function(class)
        local both = cached("glyphs:"..class, function()
            local list, bySpell = read.getGlyphs(class)
            return { list, bySpell }
        end)
        return both[1], both[2]
    end
    -- the marker spells come from the cached affinity list instead of a query per call
    activeAffinity = function(player, class)
        for _, affinity in ipairs(getAffinities(class)) do
            if player:HasSpell(affinity.spell) then return affinity.id end
        end
        return nil
    end
end

local VALID_ARROWS = "'0','N','NN','NE','NNEE','NNE','NEE','E','EE','SE','SSEE','SSE','SEE','S','SS','SW','SSWW','SSW','SWW','W','WW','NW','NNWW','NNW','NWW'"

-- Returns a list of { severity, text }. Reads the database directly, never the cache.
local function checkContent()
    local found = {}
    local function report(severity, text) found[#found + 1] = { severity, text } end
    local function each(sql, handler)
        local q = CharDBQuery(sql)
        if q then
            repeat handler(q) until not q:NextRow()
        end
    end

    each("SELECT ID FROM aa_talents WHERE Class IS NULL OR Class = ''", function(q)
        report("ERROR", "talent "..q:GetInt32(0).." has no Class, so the server refuses its spells")
    end)
    each("SELECT ID, Talent_Type FROM aa_talents WHERE Talent_Type IN ('choice','rank') AND (SpellRank1 > 0) + (SpellRank2 > 0) + (SpellRank3 > 0) + (SpellRank4 > 0) + (SpellRank5 > 0) < 2", function(q)
        report("ERROR", "talent "..q:GetInt32(0).." is a "..q:GetString(1).." talent with fewer than two spells")
    end)

    for _, t in ipairs({ { "aa_talent_slot", "IDSpec" }, { "aa_affinity_talent_slot", "IDAffinity" } }) do
        local slots, owner = t[1], t[2]
        each(string.format("SELECT s.ID FROM %s s LEFT JOIN aa_talents t ON t.ID = s.IDTalent WHERE t.ID IS NULL", slots), function(q)
            report("ERROR", slots.." slot "..q:GetInt32(0).." points at a talent that doesn't exist")
        end)
        each(string.format("SELECT %s, `row`, `column`, COUNT(*) FROM %s GROUP BY %s, `row`, `column` HAVING COUNT(*) > 1", owner, slots, owner), function(q)
            report("ERROR", slots..": "..q:GetInt32(3).." talents share row "..q:GetInt32(1)..", column "..q:GetInt32(2).." ("..owner.." "..q:GetInt32(0)..")")
        end)
        for i = 1, 9 do
            each(string.format("SELECT ID, Arrow%d FROM %s WHERE Arrow%d NOT IN (%s)", i, slots, i, VALID_ARROWS), function(q)
                report("ERROR", slots.." slot "..q:GetInt32(0)..": Arrow"..i.." '"..q:GetString(1).."' is not a valid arrow")
            end)
            each(string.format("SELECT s.ID FROM %s s LEFT JOIN aa_talents t ON t.ID = s.Requiredspell%d WHERE s.Requiredspell%d > 0 AND t.ID IS NULL", slots, i, i), function(q)
                report("ERROR", slots.." slot "..q:GetInt32(0)..": Requiredspell"..i.." isn't a talent ID that exists")
            end)
            each(string.format("SELECT s.ID FROM %s s WHERE s.Requiredspell%d > 0 AND NOT EXISTS (SELECT 1 FROM %s p WHERE p.%s = s.%s AND p.IDTalent = s.Requiredspell%d)", slots, i, slots, owner, owner, i), function(q)
                report("WARN", slots.." slot "..q:GetInt32(0)..": prerequisite "..i.." isn't placed in the same tree")
            end)
        end
        each(string.format("SELECT ID FROM %s WHERE (Requiredspell1 > 0 OR Requiredspell2 > 0 OR Requiredspell3 > 0 OR Requiredspell4 > 0 OR Requiredspell5 > 0 OR Requiredspell6 > 0 OR Requiredspell7 > 0 OR Requiredspell8 > 0 OR Requiredspell9 > 0) AND MinimumSpecificRequired = 0", slots), function(q)
            report("ERROR", slots.." slot "..q:GetInt32(0)..": has prerequisites but MinimumSpecificRequired is 0, so they are ignored")
        end)
    end
    each("SELECT ID, Specialization_Type FROM aa_talent_slot WHERE Specialization_Type NOT IN ('class','spec','BS','free')", function(q)
        report("ERROR", "aa_talent_slot slot "..q:GetInt32(0).." has an unknown Specialization_Type '"..q:GetString(1).."' (use class, spec, BS or free)")
    end)
    each("SELECT ID, `row`, `column` FROM aa_affinity_talent_slot WHERE `column` < 10 OR `column` > 14 OR `row` > 6", function(q)
        report("WARN", "affinity slot "..q:GetInt32(0).." (row "..q:GetInt32(1)..", column "..q:GetInt32(2)..") is outside columns 10-14, rows 0-6")
    end)
    each("SELECT ID, `row` FROM aa_talent_slot WHERE `row` > 9", function(q)
        report("WARN", "talent slot "..q:GetInt32(0).." is on row "..q:GetInt32(1)..", below the glyph sockets' space (rows 0-9)")
    end)

    -- core tree (specialization 0)
    each("SELECT DISTINCT sp.Class FROM aa_talent_slot s JOIN aa_specialization sp ON sp.ID = s.IDSpec WHERE sp.Specialization > 0 AND s.Specialization_Type = 'class'", function(q)
        report("WARN", q:GetString(0).." still has class talents stored per specialization; move them to the core tree (core_tree.sql)")
    end)
    each("SELECT a.`row`, a.`column`, sa.Class FROM aa_talent_slot a JOIN aa_specialization sa ON sa.ID = a.IDSpec AND sa.Specialization = 0 JOIN aa_specialization sb ON sb.Class = sa.Class AND sb.Specialization > 0 JOIN aa_talent_slot b ON b.IDSpec = sb.ID AND b.`row` = a.`row` AND b.`column` = a.`column`", function(q)
        report("ERROR", q:GetString(2).." core tree and a specialization both use row "..q:GetInt32(0)..", column "..q:GetInt32(1))
    end)

    -- specializations
    each("SELECT t.Class, t.Id FROM aaa_custom_spell_tab t LEFT JOIN aa_specialization s ON s.Class = t.Class AND s.Specialization = t.Id WHERE s.ID IS NULL", function(q)
        report("ERROR", q:GetString(0).." specialization "..q:GetInt32(1).." has no aa_specialization row, so its trees stay empty")
    end)
    each("SELECT Class, Id FROM aaa_custom_spell_tab WHERE SpecSpell = 0", function(q)
        report("ERROR", q:GetString(0).." specialization "..q:GetInt32(1).." has no SpecSpell, so it can never be active")
    end)
    each("SELECT Class FROM aaa_custom_spell_tab GROUP BY Class HAVING MIN(Id) <> 1 OR MAX(Id) <> COUNT(*) OR COUNT(*) > 10", function(q)
        report("ERROR", q:GetString(0).." specialization ids must run 1, 2, 3... with no gaps and at most 10")
    end)
    each("SELECT DISTINCT t.Class FROM aaa_custom_spell_tab t LEFT JOIN aa_talent_points p ON p.Class = t.Class WHERE p.Class IS NULL", function(q)
        report("ERROR", q:GetString(0).." has no rows in aa_talent_points: its players get no talent points")
    end)
    each("SELECT x.IDAffinity, x.Specialization FROM aa_affinity_spec x JOIN aa_affinity a ON a.ID = x.IDAffinity LEFT JOIN aaa_custom_spell_tab t ON t.Class = a.Class AND t.Id = x.Specialization WHERE t.Id IS NULL", function(q)
        report("WARN", "aa_affinity_spec: affinity "..q:GetInt32(0).." lists specialization "..q:GetInt32(1).." which doesn't exist")
    end)
    each("SELECT ID FROM aa_glyph WHERE Type NOT IN (1, 2, 3)", function(q)
        report("ERROR", "glyph "..q:GetInt32(0).." has an invalid Type (1 prime, 2 major, 3 minor)")
    end)
    each("SELECT x.IDGlyph, x.Specialization FROM aa_glyph_spec x JOIN aa_glyph g ON g.ID = x.IDGlyph LEFT JOIN aaa_custom_spell_tab t ON t.Class = g.Class AND t.Id = x.Specialization WHERE t.Id IS NULL", function(q)
        report("WARN", "aa_glyph_spec: glyph "..q:GetInt32(0).." lists specialization "..q:GetInt32(1).." which doesn't exist")
    end)

    -- one spell, one role: spells shared between trees, glyphs and markers
    local used = {}
    local function claim(class, spec, spell, label)
        if spell <= 0 then return end
        local key = class:upper()..":"..spec..":"..spell
        if used[key] and used[key] ~= label then
            report("ERROR", class.." specialization "..spec..": spell "..spell.." is used by both "..used[key].." and "..label)
        end
        used[key] = used[key] or label
    end
    local specSpells, specsOf = {}, {}
    each("SELECT Class, Id, SpecSpell FROM aaa_custom_spell_tab", function(q)
        local class = q:GetString(0):upper()
        specSpells[class..":"..q:GetInt32(1)] = q:GetInt32(2)
        specsOf[class] = specsOf[class] or {}
        table.insert(specsOf[class], q:GetInt32(1))
    end)
    each("SELECT * FROM aa_vista_talent_slots", function(q)
        local class, spec = q:GetString(0), q:GetInt32(1)
        local specs = spec == 0 and (specsOf[class:upper()] or {}) or { spec } -- core tree: every spec
        for _, owner in ipairs(specs) do
            for i = 1, 5 do
                local spell = q:GetInt32(1 + i)
                if not (q:GetString(8) == "BS" and spell == specSpells[class:upper()..":"..owner]) then
                    claim(class, owner, spell, "a "..q:GetString(8).." talent (row "..q:GetInt32(9)..", column "..q:GetInt32(10)..")")
                end
            end
        end
    end)
    each("SELECT * FROM aa_vista_affinity_slots_by_spec", function(q)
        local class, spec, id = q:GetString(0), q:GetInt32(33), q:GetInt32(1)
        for i = 1, 5 do
            local spell = q:GetInt32(1 + i)
            local key = class:upper()..":"..spec..":"..spell
            if spell > 0 and used[key] then
                report("ERROR", class.." specialization "..spec..": spell "..spell.." is in affinity "..id.." and also used by "..used[key])
            end
        end
    end)
    each("SELECT Class, SpellID FROM aa_glyph", function(q)
        local class, spell = q:GetString(0), q:GetInt32(1)
        for key, label in pairs(used) do
            if key:match("^"..class:upper()..":%d+:"..spell.."$") then
                report("ERROR", class.." glyph spell "..spell.." is also used by "..label)
                break
            end
        end
    end)
    each("SELECT a.Class, a.Name, a.AffinitySpell FROM aa_affinity a", function(q)
        local class, spell = q:GetString(0), q:GetInt32(2)
        for key, label in pairs(used) do
            if key:match("^"..class:upper()..":%d+:"..spell.."$") then
                report("ERROR", "affinity '"..q:GetString(1).."': its marker spell "..spell.." is also used by "..label)
                break
            end
        end
    end)

    -- spells that don't exist
    local seen = {}
    local function exists(spell, where)
        if spell <= 0 or seen[spell] then return end
        seen[spell] = true
        local ok, info = pcall(GetSpellInfo, spell)
        if ok and not info then report("ERROR", "spell "..spell.." ("..where..") doesn't exist on the server") end
    end
    each("SELECT ID, SpellRank1, SpellRank2, SpellRank3, SpellRank4, SpellRank5 FROM aa_talents", function(q)
        for i = 1, 5 do exists(q:GetInt32(i), "talent "..q:GetInt32(0)) end
    end)
    each("SELECT Class, Id, SpecSpell FROM aaa_custom_spell_tab", function(q) exists(q:GetInt32(2), q:GetString(0).." specialization "..q:GetInt32(1)) end)
    each("SELECT Name, AffinitySpell, Spell1, Spell2, Spell3 FROM aa_affinity", function(q)
        for i = 1, 4 do exists(q:GetInt32(i), "affinity "..q:GetString(0)) end
    end)
    each("SELECT ID, SpellID FROM aa_glyph", function(q) exists(q:GetInt32(1), "glyph "..q:GetInt32(0)) end)
    return found
end

local function printReport(player)
    local found = checkContent()
    local errors = 0
    for _, entry in ipairs(found) do
        if entry[1] == "ERROR" then errors = errors + 1 end
        print("[Eluna Talents] "..entry[1]..": "..entry[2])
    end
    local summary = string.format("Talent content check: %d problem(s), %d of them errors.", #found, errors)
    print("[Eluna Talents] "..summary)
    if player then
        for i = 1, math.min(#found, 20) do
            player:SendBroadcastMessage("|cff00ff00[Talents]|r "..found[i][1]..": "..found[i][2])
        end
        if #found > 20 then player:SendBroadcastMessage("|cff00ff00[Talents]|r ... and "..(#found - 20).." more in the server log.") end
        player:SendBroadcastMessage("|cff00ff00[Talents]|r "..summary)
    end
end

-- ".talentscheck" lists problems in the data; ".talentscache reload" re-reads the tables.
RegisterPlayerEvent(42, function(_, player, command)
    if player and player:GetGMRank() < 2 then return end
    local text = command:lower():gsub("^%.", "")
    if text == "talentscheck" then
        printReport(player)
        return false
    elseif text == "talentscache reload" then
        cache = {}
        local message = "Talent data cache cleared; it reloads on next use."
        print("[Eluna Talents] "..message)
        if player then player:SendBroadcastMessage("|cff00ff00[Talents]|r "..message) end
        return false
    end
end)

RegisterServerEvent(33, function() printReport(nil) end) -- once at startup

local function showWindowPls(event, player, command)
    if (command == "rc") then
        AIO.Handle(player, "TALENT_CLIENT", "talentualOpenUI")
        return false
    end
end

function talentHandler.SpecializationQuery(player)
--player:SendBroadcastMessage("sono qui dentro")
	local queryspells = CharDBQuery(string.format("SELECT 0, 0, Specialization, SpellKnown FROM aa_character_talents WHERE guid = %d", player:GetGUIDLow()))
	if queryspells then
	--player:SendBroadcastMessage("|cff00ff00[ci son ospells]|r |cffffffff")
		--ripeto la funzione fino a che non ho finito le righe
		repeat
			--local row = {}
			local position = queryspells:GetInt32(2)
				Talents = {queryspells:GetInt32(3)}
				AIO.Handle(player, "TALENT_CLIENT", "RecoverSpecs",Talents,position)
		until not queryspells:NextRow() 
	end
	AIO.Handle(player, "TALENT_CLIENT", "TalentsReady")
	player:SendBroadcastMessage("|cff00ff00[World]|r |cffffffffSpecialization loaded.")
end


Talents.LoadCache()
Tabs.LoadCache()

RegisterPlayerEvent(42, showWindowPls)

local function onLoginOrLevel(_, player)
    grantBaseline(player)
end

local function onCharacterDelete(_, guid)
    CharDBQuery(string.format("DELETE FROM aa_character_talents WHERE guid = %d", guid))
    CharDBQuery(string.format("DELETE FROM aa_character_loadouts WHERE guid = %d", guid))
    CharDBQuery(string.format("DELETE FROM aa_character_actionbars WHERE guid = %d", guid))
end

RegisterPlayerEvent(2, onCharacterDelete)  -- so a reused GUID can't inherit talents
RegisterPlayerEvent(3, onLoginOrLevel)     -- login
RegisterPlayerEvent(13, onLoginOrLevel)    -- level change
