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

function talentHandler.talentualActivate(player, spellId, _, spec)--, itemType)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local name, class = player:GetName(), CLASS_NAMES[player:GetClass()]
    if not isSpec(class, spec) or not isClassTalent(class, spellId) then
        return false
    end
    if player:HasSpell(spellId) then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You already have this talentual!")
        return false
    end
    player:LearnSpell(spellId)
	local	queryspells = CharDBQuery("INSERT INTO aaa_custom_specs_backup (Player, Class, Specialization, SpellKnown) VALUES ('"..name.. "','"..class.. "',"..tostring(spec)..","..tostring(spellId)..")")
    player:SaveToDB()
end

function talentHandler.talentualDeactivate(player, spellId, _, spec)--, itemType)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local name, class = player:GetName(), CLASS_NAMES[player:GetClass()]
    if not isSpec(class, spec) or not isClassTalent(class, spellId) then
        return false
    end
    player:RemoveSpell(spellId)
	local	queryspells = CharDBQuery("DELETE FROM aaa_custom_specs_backup WHERE Player = '"..name.. "' AND Class = '"..class.. "' AND SpellKnown = "..tostring(spellId).." AND Specialization = "..tostring(spec))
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
    local name, class = player:GetName(), CLASS_NAMES[player:GetClass()]
    -- Both options must belong to the same talent, and the old one must really be known.
    if not isSpec(class, spec) or not isClassTalent(class, newSpellId, oldSpellId) or not player:HasSpell(oldSpellId) then
        return false
    end
    if not player:HasSpell(newSpellId) then
        player:LearnSpell(newSpellId)
    end
    player:RemoveSpell(oldSpellId)
    CharDBQuery("DELETE FROM aaa_custom_specs_backup WHERE Player = '"..name.."' AND Class = '"..class.."' AND SpellKnown = "..tostring(oldSpellId).." AND Specialization = "..tostring(spec))
    CharDBQuery("INSERT INTO aaa_custom_specs_backup (Player, Class, Specialization, SpellKnown) VALUES ('"..name.."','"..class.."',"..tostring(spec)..","..tostring(newSpellId)..")")
    player:SaveToDB()
end

function talentHandler.unLearnAllTalentuals(player, spellId, _, spec)--, itemType)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't use talentual while in combat !")
        return false
    end
    local name, class = player:GetName(), CLASS_NAMES[player:GetClass()]
    if not isSpec(class, spec) or not isClassTalent(class, spellId) then
        return false
    end
    player:RemoveSpell(spellId)
    -- Previously this only removed the spell for the current session and left the
    -- aaa_custom_specs_backup row in place, so a "reset all talents" followed by
    -- switching specs away and back would silently re-teach the talents the reset
    -- was supposed to have cleared.
    CharDBQuery("DELETE FROM aaa_custom_specs_backup WHERE Player = '"..name.."' AND Class = '"..class.."' AND SpellKnown = "..tostring(spellId).." AND Specialization = "..tostring(spec))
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
AIO.Handle(player, "TALENT_CLIENT", "InitializeTalents",Talents,position)
		until not queryspells:NextRow() 
--		AIO.Handle(player, "TALENT_CLIENT", "InitializeTalents",Talents,position)		
		print("[Eluna Talents]: Talents sent to client")
	end
end


function talentHandler.LoadTabs(player)
	local characterClass = CLASS_NAMES[player:GetClass()]
	local querytabs = CharDBQuery("SELECT * FROM aaa_custom_spell_tab WHERE Class = '"..characterClass.."';" )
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

function talentHandler.ChangeSpecialization(player, _, _, SpectToactivate)
    if player:IsInCombat() then
        player:SendBroadcastMessage("|cff00ff00[World]|r |cffff0000You can't change specialization while in combat !")
        return false
    end
    local name, class = player:GetName(), CLASS_NAMES[player:GetClass()]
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
    if next(oldSpecs) == nil then oldSpecs[1] = true end

    local saved = {}
    local query = CharDBQuery("SELECT Specialization, SpellKnown FROM aaa_custom_specs_backup WHERE Player = '"..name.."' AND Class = '"..class.."'")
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

    player:SaveToDB()
    player:SendBroadcastMessage("|cff00ff00[World]|r |cffffffffSpecialization changed.")
end

local function showWindowPls(event, player, command)
    if (command == "rc") then
        AIO.Handle(player, "TALENT_CLIENT", "talentualOpenUI")
        return false
    end
end

function talentHandler.SpecializationQuery(player)
	local name = player:GetName()
--player:SendBroadcastMessage("sono qui dentro")
	local	queryspells = CharDBQuery("SELECT Player, Class, Specialization, SpellKnown FROM aaa_custom_specs_backup WHERE Player = '" ..name.."';" )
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
