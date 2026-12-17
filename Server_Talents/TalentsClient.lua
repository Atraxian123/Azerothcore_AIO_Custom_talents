-- local talentHandler = AIO.AddHandlers("TALENT_CLIENT", {})
local AIO = AIO or require("AIO")
if AIO.AddAddon() then return end

-- Define a handler function for the "TALENT_CLIENT" addon
local talentHandler = AIO.AddHandlers("TALENT_CLIENT", {})

local MySQL = true

--Setups
--local GlyphTalentsOn = 1

local XSize = 1635
local YSize = 873
--local XSize = 1235
--local YSize = 673

local ClassTalentsOn = 1
local SpecTalentsOn = 1
local HeroTalentActive = 0
local scaleMulti = 0.75
local SpecTalentMultiplier = 1
local HeroTalentMultiplier = 1
local isWorldIconOn = false -- if u want to show the world port icon on the screen
local isCOmmandsOn = false   -- if u want to show the commands in chat
--local TierTalentsActire = 0
local tabButtons = {}

local mainframescaling = 1.1

local TotalUIScaling = scaleMulti*mainframescaling
	
--Tipo di talento
--spell
--rank
--passive
--choice

--TT
--class
--spec
--key
--heroic
--BS



--delay function per aspettare che il mysql abbia finito
local function delayFunction(delay, func)
    local frame = CreateFrame("Frame")
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = (self.elapsed or 0) + elapsed
        if self.elapsed >= delay then
            func()
            frame:SetScript("OnUpdate", nil)
            frame:Hide()
        end
    end)
end


--    "/customtalentual", "/cr", "/talentualchange", "/talentualswitch"  commands to open chat
-- Should be self explanatory what tables do   Tabinfo handle the left side of tabs and talentualSpells handle the right side of tabs. U can change maxActiveSpells to change how many spells u can have active at once in each tab.
local _, playerClass = UnitClass("player")
local _, playerClassName = UnitClass("player")
local playerRace = select(2, UnitRace("player"))
local playerLevel = UnitLevel("player")
local player = UnitName("player")
local talentsremaining
local HeroTalentsRemaining
local ClassTalentsRemaining
--local GlyphTalentsRemaining = 0

local Tier1 = 0
local Tier2 = 0
local Tier3 = 0
local Tier4 = 0
local Tier5 = 0
local Tier6 = 0
local Tier1Remaining = 0
local Tier2Remaining = 0
local Tier3Remaining = 0
local Tier4Remaining = 0
local Tier5Remaining = 0
local Tier6Remaining = 0							  

local SelectedSpecTab = 1
local ActiveSpec = 0

local TalentMinLevel = 10

-- Specialization tabs sent by the server (aaa_custom_spell_tab); filled once they arrive.
local specTabs = {}

-- Id of the specialization whose SpecSpell the character knows, or 0.
local function GetActiveSpec()
	for _, tab in ipairs(specTabs) do
		if IsSpellKnown(tab.SpecSpell) then return tab.id end
	end
	return 0
end

--tipidi talento
--passive
--spell
--rank
--choice

-- questo trasforma le spec da nome a numero
if playerClass == "WARRIOR" then
    playerClass = 1
elseif playerClass == "PALADIN" then
    playerClass = 2
elseif playerClass == "HUNTER" then
    playerClass = 3
elseif playerClass == "ROGUE" then
    playerClass = 4
elseif playerClass == "PRIEST" then
    playerClass = 5
elseif playerClass == "DEATHKNIGHT" then
    playerClass = 6
elseif playerClass == "SHAMAN" then
    playerClass = 7
elseif playerClass == "MAGE" then
    playerClass = 8
elseif playerClass == "WARLOCK" then
    playerClass = 9
elseif playerClass == "DRUID" then
    playerClass = 11
end

--local per i nomi delle varie classi
local playerclassnames = {
							[1] = "Warrior",
							[2] = "Paladin",
							[3] = "Hunter",
							[4] = "Rogue",
							[5] = "Priest",
							[6] = "Death Knight",
							[7] = "Shaman",
							[8] = "Mage",
							[9] = "Warlock",
							[11] = "Druid",
						}

local customTalentual = {
    talentualButtons = {},                                    -- storing the buttons
    worldPortIcon = "inv_7xp_inscription_talenttome01", -- icon for the world port the one u see on the screen

    tableCommands = {
        -- add the commands to open window here
        "/customtalentual", "/tc", "/talentualchange", "/talentualswitch"

    },
}

-- Specialization/tab metadata (name, icon, background, description, roles, sample
-- spells, and card background-crop tuning) now comes from the DB via
-- talentHandler.LoadTabs / aaa_custom_spell_tab, the same way talents themselves do -
-- see the talentHandler.InitializeTalentTabs handler below.
customTalentual.tabInfo = {}

function talentHandler.InitializeTalentTabs(player, tabs)
	customTalentual.tabInfo = tabs
	specTabs = tabs
	-- Building the UI (categoryList/spec cards) depends on tabInfo being fully
	-- populated, so it only happens now that the server has actually sent it,
	-- rather than racing an empty table at file-load time.
	initialization2()
end

-- dichiarazione della varibile delle spell per le varie spec, vengono poi caricate da mysql
customTalentual.talentualSpells = {
	[0] = {},
	[1] = {},
	[2] = {},
	[3] = {},
	[4] = {},
	[5] = {},
	[6] = {},
	[7] = {},
	[8] = {},
	[9] = {},
	[10] = {},
}

customTalentual.savedspecs = {
	[0] = {},
	[1] = {},
	[2] = {},
	[3] = {},
	[4] = {},
	[5] = {},
	[6] = {},
	[7] = {},
	[8] = {},
	[9] = {},
	[10] = {},
}

customTalentual.talentualAllSpells = customTalentual.talentualAllSpells or {}

-------------------------------
-- [Staged changes]
-------------------------------
-- While changes are pending, "IsSpellKnown" answers from the planned build for talent spells,
-- so the whole window (ranks, gates, points, affinity) previews it without other changes.
-- Layer of the whole talent window (every frame inside it inherits it). If other parts of
-- your UI still cover the window, raise it: MEDIUM < HIGH < DIALOG < FULLSCREEN < FULLSCREEN_DIALOG.
local WINDOW_STRATA = "DIALOG"
local STRATA_ABOVE = { MEDIUM = "HIGH", HIGH = "DIALOG", DIALOG = "FULLSCREEN", FULLSCREEN = "FULLSCREEN_DIALOG", FULLSCREEN_DIALOG = "TOOLTIP" }
local OVERLAY_STRATA = STRATA_ABOVE[WINDOW_STRATA] -- popups and pickers that must sit over the window
-- confirmation dialogs belong to the game, so they have to be lifted above the window as well
for i = 1, 4 do
	local dialog = _G["StaticPopup"..i]
	if dialog then dialog:SetFrameStrata("FULLSCREEN_DIALOG") end
end

local RealIsSpellKnown = IsSpellKnown
local staged, managed, history, pendingBars, lastStage, needsPrune = nil, {}, {}, nil, nil, false
local glyphs, glyphSockets = {}, {} -- class glyphs, and spell -> socket as learned

local function IsSpellKnown(id)
	if staged and (staged[id] or managed[id]) then return staged[id] ~= nil and staged[id] ~= false end
	return RealIsSpellKnown(id)
end

local function CheckIfTalentIsKnown(TalentId)
	local SpellId1 = customTalentual.talentualAllSpells[TalentId].SpellRank1
	local SpellId2 = customTalentual.talentualAllSpells[TalentId].SpellRank2
	local SpellId3 = customTalentual.talentualAllSpells[TalentId].SpellRank3
	local SpellId4 = customTalentual.talentualAllSpells[TalentId].SpellRank4
	local SpellId5 = customTalentual.talentualAllSpells[TalentId].SpellRank5
--	local TalentType = customTalentual.talentualAllSpells[TalentId].TalentType
	local IsKnown = false
--	print(SpellId1)
	if IsSpellKnown(SpellId1) then
		IsKnown = true
	elseif SpellId2 > 0 and IsSpellKnown(SpellId2) then
		IsKnown = true
	elseif SpellId3 > 0 and IsSpellKnown(SpellId3) then
		IsKnown = true
	elseif SpellId4 > 0 and IsSpellKnown(SpellId4) then
		IsKnown = true
	elseif SpellId5 > 0 and IsSpellKnown(SpellId5) then
		IsKnown = true
	end	

	return IsKnown
end

local TalentualActivated = 1


local function SpellsOf(slot)
	return { slot.id, slot.id2, slot.id3, slot.id4, slot.id5 }
end

local function CurrentSpec()
	for _, tab in ipairs(customTalentual.tabInfo or {}) do
		if RealIsSpellKnown(tab.SpecSpell) then return tab.id end
	end
	return 0
end

local function RebuildManaged()
	managed = {}
	local function add(slots)
		for _, slot in ipairs(slots or {}) do
			if slot.TT ~= "BS" then
				for _, id in ipairs(SpellsOf(slot)) do
					if id and id > 0 then managed[id] = true end
				end
			end
		end
	end
	local spec = CurrentSpec()
	add(customTalentual.talentualSpells[spec])
	for key, slots in pairs(customTalentual.affinityTrees or {}) do
		if key:match(":"..spec.."$") then add(slots) end
	end
	for _, affinity in ipairs(customTalentual.affinities or {}) do managed[affinity.spell] = true end
	for _, glyph in ipairs(glyphs) do managed[glyph.spell] = true end
end

local function CurrentBuild()
	RebuildManaged()
	local build = {}
	for id in pairs(managed) do
		if IsSpellKnown(id) then build[id] = glyphSockets[id] or true end
	end
	for id, value in pairs(staged or {}) do build[id] = value end
	return build
end

local function Copy(set)
	local result = {}
	for key, value in pairs(set) do result[key] = value end
	return result
end

-- Starts (or continues) a pending build; changes made in the same frame undo together.
local function BeginChange()
	RebuildManaged()
	if lastStage ~= GetTime() then
		lastStage = GetTime()
		table.insert(history, staged and Copy(staged) or false)
	end
	staged = staged or CurrentBuild()
	needsPrune = true
end

local function ClearSlot(slot)
	for _, id in ipairs(SpellsOf(slot)) do
		if id then staged[id] = nil end
	end
end

local function Stage(action, a, b)
	BeginChange()
	if action == "learn" then
		staged[a] = true
	elseif action == "unlearn" then
		staged[a] = nil
	elseif action == "choice" then
		for _, id in ipairs(a) do staged[id] = nil end
		staged[b] = true
	elseif action == "swap" then
		staged[a], staged[b] = true, nil
	elseif action == "affinityLearn" then
		local spells = SpellsOf(a)
		if a.TalentType == "rank" then
			local rank = 0
			for i, id in ipairs(spells) do
				if staged[id] then rank = i end
			end
			if spells[rank + 1] and spells[rank + 1] > 0 then
				ClearSlot(a)
				staged[spells[rank + 1]] = true
			end
		elseif a.TalentType == "choice" then
			ClearSlot(a)
			staged[b] = true
		else
			for _, id in ipairs(spells) do
				if id > 0 then staged[id] = true end
			end
		end
	elseif action == "affinityRemove" then
		local spells, rank = SpellsOf(a), 0
		for i, id in ipairs(spells) do
			if staged[id] then rank = i end
		end
		ClearSlot(a)
		if a.TalentType == "rank" and rank > 1 then staged[spells[rank - 1]] = true end
	elseif action == "glyph" then
		for _, glyph in ipairs(glyphs) do
			if staged[glyph.spell] == a then staged[glyph.spell] = nil end
		end
		if b then staged[b] = a end
	elseif action == "affinity" then
		for _, slots in pairs(customTalentual.affinityTrees) do
			for _, slot in ipairs(slots) do ClearSlot(slot) end
		end
		for _, affinity in ipairs(customTalentual.affinities) do staged[affinity.spell] = nil end
		if a then staged[a] = true end
	end
end

local function Cost(slot)
	local cost = 0
	for i, id in ipairs(SpellsOf(slot)) do
		if id and id > 0 and IsSpellKnown(id) then
			if slot.TalentType ~= "rank" then return 1 end
			cost = i
		end
	end
	return cost
end

-- Drops pending talents whose row gate or prerequisites are no longer met.
local function Prune()
	local spec, affinityTree = CurrentSpec(), {}
	for _, affinity in ipairs(customTalentual.affinities) do
		if IsSpellKnown(affinity.spell) then
			affinityTree = customTalentual.affinityTrees[affinity.id..":"..spec]
			if not affinityTree then return end -- try again once the tree has arrived
		end
	end
	needsPrune = false
	local function prune(list, treeType, bonus)
		local changed = false
		for _, slot in ipairs(list) do
			if slot.TT == treeType and Cost(slot) > 0 then
				local points = bonus
				for _, other in ipairs(list) do
					if other.TT == treeType and other.MinReqTal < slot.MinReqTal then points = points + Cost(other) end
				end
				local required, known = 0, 0
				for i = 1, 9 do
					local talentId = slot["RSp"..i] or 0
					if talentId > 0 then
						required = required + 1
						if customTalentual.talentualAllSpells[talentId] and CheckIfTalentIsKnown(talentId) then known = known + 1 end
					end
				end
				if (slot.TT ~= "free" and points < slot.MinReqTal) or (required > 0 and known < slot.MinReqSpe) then
					ClearSlot(slot)
					changed = true
				end
			end
		end
		return changed
	end
	local tree = customTalentual.talentualSpells[spec] or {}
	repeat
		local points = 0
		for _, slot in ipairs(affinityTree) do points = points + Cost(slot) end
		local a, b, c = prune(affinityTree, "affinity", 0), prune(tree, "class", 0), prune(tree, "spec", points)
		c = prune(tree, "free", 0) or c
	until not (a or b or c)
end

local function Discard()
	staged, history, pendingBars, needsPrune = nil, {}, nil, false
end

-------------------------------
-- [Action bars]
-------------------------------
local BAR_SLOTS = 120

local function CaptureBars()
	local lines = {}
	for slot = 1, BAR_SLOTS do
		local kind, id, subType, spellId = GetActionInfo(slot)
		local value
		if kind == "spell" then value = id and (GetSpellName(id, BOOKTYPE_SPELL)) -- id is the spellbook index
		elseif kind == "item" then value = id
		elseif kind == "macro" then value = GetMacroInfo(id)
		elseif kind == "equipmentset" then value = id
		elseif kind == "companion" then
			local _, _, companionSpell = GetCompanionInfo(subType, id)
			value = companionSpell and (subType..":"..companionSpell)
		end
		if value then lines[#lines + 1] = slot.."\t"..kind.."\t"..value end
	end
	return table.concat(lines, "\n")
end

local function RestoreBars(data)
	if InCombatLockdown() then return end
	local book = {}
	for tab = 1, MAX_SKILLLINE_TABS do
		local _, _, offset, count = GetSpellTabInfo(tab)
		for index = (offset or 0) + 1, (offset or 0) + (count or 0) do
			book[GetSpellName(index, BOOKTYPE_SPELL)] = index -- the highest rank comes last
		end
	end
	local wanted = {}
	for slot, kind, value in data:gmatch("(%d+)\t(%a+)\t([^\n]+)") do
		wanted[tonumber(slot)] = { kind, value }
	end
	ClearCursor()
	for slot = 1, BAR_SLOTS do
		if HasAction(slot) then PickupAction(slot) ClearCursor() end
		local entry = wanted[slot]
		if entry then
			local kind, value = entry[1], entry[2]
			if kind == "spell" and book[value] then PickupSpell(book[value], BOOKTYPE_SPELL)
			elseif kind == "item" then PickupItem(tonumber(value))
			elseif kind == "macro" and GetMacroIndexByName(value) > 0 then PickupMacro(value)
			elseif kind == "equipmentset" then PickupEquipmentSetByName(value)
			elseif kind == "companion" then
				local subType, spellId = value:match("(%a+):(%d+)")
				for i = 1, GetNumCompanions(subType) do
					local _, _, companionSpell = GetCompanionInfo(subType, i)
					if companionSpell == tonumber(spellId) then PickupCompanion(subType, i) end
				end
			end
			if GetCursorInfo() then PlaceAction(slot) end
			ClearCursor()
		end
	end
end

-- Bars are restored only once the spells they need have arrived (or after 5 seconds).
local waiter = CreateFrame("Frame")
waiter:Hide()
waiter:SetScript("OnUpdate", function(self, elapsed)
	self.time = self.time + elapsed
	local ready = self.time >= 0.5
	for _, id in ipairs(self.spells) do ready = ready and RealIsSpellKnown(id) end
	if ready or self.time > 5 then
		self:Hide()
		RestoreBars(self.bars)
	end
end)

local function RestoreWhenReady(bars, spells)
	waiter.bars, waiter.spells, waiter.time = bars, spells, 0
	waiter:Show()
end

function talentHandler.RestoreBars(player, bars, spells)
	RestoreWhenReady(bars, spells or {})
end

local applying
function talentHandler.BuildResult(player, ok)
	if ok and applying then
		glyphSockets = applying.sockets
		if applying.bars then RestoreWhenReady(applying.bars, applying.spells) end
		Discard()
	end
	applying = nil
end

local function Apply()
	if not staged then return end
	if UnitAffectingCombat("player") then
		print("|cff00ff00[World]|r |cffff0000You can't change talents while in combat!")
		return
	end
	local spells, sockets = {}, {}
	for id, value in pairs(staged) do
		spells[#spells + 1] = id
		if type(value) == "number" then sockets[id] = value end
	end
	applying = { spells = spells, bars = pendingBars, sockets = sockets }
	AIO.Handle("TALENT_SERVER", "ApplyBuild", spells, sockets)
end

-------------------------------
-- [Loadouts and the Apply bar]
-------------------------------
local loadouts, loadoutSpec, RefreshList = {}, 0, nil

function talentHandler.InitializeLoadouts(player, spec, list)
	loadouts, loadoutSpec = list or {}, spec
	if RefreshList then RefreshList() end
end

local function LoadBuild(loadout)
	BeginChange()
	staged = {}
	for id, socket in loadout.talents:gmatch("(%d+):?(%d*)") do
		staged[tonumber(id)] = tonumber(socket) or true
	end
	needsPrune = false
	pendingBars = loadout.bars
	for _, affinity in ipairs(customTalentual.affinities) do
		if staged[affinity.spell] and not customTalentual.affinityTrees[affinity.id..":"..CurrentSpec()] then
			AIO.Handle("TALENT_SERVER", "LoadAffinityTree", affinity.id)
		end
	end
end

local function SaveBuild(slot, name)
	local ids = {}
	for id, value in pairs(CurrentBuild()) do
		ids[#ids + 1] = type(value) == "number" and (id..":"..value) or id
	end
	AIO.Handle("TALENT_SERVER", "SaveLoadout", slot, name, table.concat(ids, ","), pendingBars or CaptureBars())
end

StaticPopupDialogs["TALENTUAL_LOADOUT_NAME"] = {
	text = "Name this loadout",
	button1 = "Save",
	button2 = "Cancel",
	hasEditBox = true,
	maxLetters = 32,
	OnShow = function(self, data)
		self.editBox:SetText(data and data.name or "")
	end,
	OnAccept = function(self, data)
		local name = self.editBox:GetText()
		if name ~= "" then SaveBuild(data.slot, name) end
	end,
	EditBoxOnEnterPressed = function(self)
		local popup = self:GetParent()
		StaticPopupDialogs["TALENTUAL_LOADOUT_NAME"].OnAccept(popup, popup.data)
		popup:Hide()
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

local function CreateBuildUI(mainFrame, categoryList)
	local scale = TotalUIScaling
	local function button(parent, text, width)
		local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
		b:SetSize(width*scale, 32*scale)
		b:SetText(text)
		return b
	end

	local bar = CreateFrame("Frame", nil, mainFrame)
	bar:SetSize(700*scale, 32*scale)
	bar:SetPoint("BOTTOM", mainFrame, "BOTTOM", 0, 20*scale)
	bar:SetFrameStrata(WINDOW_STRATA)
	bar:SetFrameLevel(mainFrame:GetFrameLevel() + 60)
	local apply, undo, discard = button(bar, "Apply", 140), button(bar, "Undo", 100), button(bar, "Discard", 100)
	local save, load = button(bar, "Save loadout", 160), button(bar, "Loadouts", 140)
	local x = 0
	for _, b in ipairs({ apply, undo, discard, save, load }) do
		b:SetPoint("LEFT", bar, "LEFT", x, 0)
		x = x + b:GetWidth() + 10*scale
	end

	local window = CreateFrame("Frame", "TalentualLoadoutWindow", mainFrame)
	window:SetSize(420*scale, 460*scale)
	window:SetPoint("BOTTOM", bar, "TOP", 0, 10*scale)
	window:SetFrameStrata(OVERLAY_STRATA)
	window:EnableMouse(true)
	window:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	window:SetBackdropColor(0, 0, 0, 0.95)
	window:Hide()
	local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT")
	local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOP", window, "TOP", 0, -10)

	local scroll = CreateFrame("ScrollFrame", "TalentualLoadoutScroll", window, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 10, -34)
	scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -30, 10)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(370*scale, 10)
	scroll:SetScrollChild(content)

	local rows, mode = {}, "load"
	local function Row(index)
		if not rows[index] then
			local row = CreateFrame("Frame", nil, content)
			row:SetSize(370*scale, 36*scale)
			row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1)*38*scale)
			row.pick = button(row, "", 270)
			row.pick:SetPoint("LEFT", row, "LEFT")
			row.delete = button(row, "Delete", 90)
			row.delete:SetPoint("LEFT", row.pick, "RIGHT", 6*scale, 0)
			rows[index] = row
		end
		rows[index]:Show()
		return rows[index]
	end

	RefreshList = function()
		title:SetText(mode == "save" and "Save into which slot?" or "Load a loadout")
		for _, row in ipairs(rows) do row:Hide() end
		local count = 0
		for _, loadout in ipairs(loadouts) do
			count = count + 1
			local row = Row(count)
			row.pick:SetText(loadout.slot..". "..loadout.name)
			row.pick:SetScript("OnClick", function()
				window:Hide()
				if mode == "save" then
					StaticPopup_Show("TALENTUAL_LOADOUT_NAME", nil, nil, { slot = loadout.slot, name = loadout.name })
				else
					LoadBuild(loadout)
				end
			end)
			row.delete:SetScript("OnClick", function() AIO.Handle("TALENT_SERVER", "DeleteLoadout", loadout.slot) end)
			row.delete:Show()
		end
		if mode == "save" then
			local row = Row(count + 1)
			count = count + 1
			row.pick:SetText("+ New slot")
			row.pick:SetScript("OnClick", function()
				window:Hide()
				StaticPopup_Show("TALENTUAL_LOADOUT_NAME", nil, nil, { slot = 0 })
			end)
			row.delete:Hide()
		end
		content:SetHeight(math.max(count*38*scale, 10))
	end

	local function Open(newMode)
		mode = newMode
		RefreshList()
		window:Show()
		AIO.Handle("TALENT_SERVER", "LoadLoadouts")
	end
	apply:SetScript("OnClick", Apply)
	undo:SetScript("OnClick", function()
		if #history == 0 then return end
		staged = table.remove(history) or nil
		lastStage = nil
		if not staged then Discard() end
	end)
	discard:SetScript("OnClick", Discard)
	save:SetScript("OnClick", function() Open("save") end)
	load:SetScript("OnClick", function() Open("load") end)

	local spec
	local driver = CreateFrame("Frame", nil, mainFrame)
	driver:SetScript("OnUpdate", function()
		local current = CurrentSpec()
		if current ~= spec then
			spec = current
			Discard()
			window:Hide()
		end
		if staged then
			RebuildManaged()
			if needsPrune then Prune() end
		end
		if categoryList:IsShown() or current == 0 then
			bar:Hide()
			window:Hide()
			return
		end
		bar:Show()
		for _, b in ipairs({ apply, discard }) do
			if staged then b:Enable() else b:Disable() end
		end
		if #history > 0 then undo:Enable() else undo:Disable() end
		apply:SetText(staged and "Apply changes" or "Apply")
	end)
end

-------------------------------
-- [Affinity button and selection window]
-------------------------------
customTalentual.affinities = {}

function talentHandler.InitializeAffinities(player, affinities)
	customTalentual.affinities = affinities or {}
end

local function GetActiveAffinity()
	for _, affinity in ipairs(customTalentual.affinities) do
		if IsSpellKnown(affinity.spell) then return affinity end
	end
	return nil
end

local function HasActiveSpec()
	for _, tab in ipairs(customTalentual.tabInfo) do
		if IsSpellKnown(tab.SpecSpell) then return true end
	end
	return false
end

-------------------------------
-- [Affinity tree]
-------------------------------
customTalentual.affinityTrees = {}    -- "affinity:spec" -> slots sent by the server
customTalentual.affinityPoints = 0

local function GetActiveSpecId()
	for _, tab in ipairs(customTalentual.tabInfo) do
		if IsSpellKnown(tab.SpecSpell) then return tab.id end
	end
	return nil
end

function talentHandler.InitializeAffinityTree(player, affinityId, spec, slots)
	customTalentual.affinityTrees[affinityId..":"..spec] = slots or {}
end

local function SlotCost(slot)
	local cost = 0
	for i, spellId in ipairs({ slot.id, slot.id2, slot.id3, slot.id4, slot.id5 }) do
		if spellId > 0 and IsSpellKnown(spellId) then
			if slot.TalentType ~= "rank" then return 1 end
			cost = i
		end
	end
	return cost
end

-- Names of the spec talents that would fall below their row gate without affinity points.
local function TalentsLostWithoutAffinity(spec)
	local slots = {}
	for _, slot in ipairs(customTalentual.talentualSpells[spec] or {}) do
		if slot.TT == "spec" and SlotCost(slot) > 0 then table.insert(slots, slot) end
	end
	table.sort(slots, function(a, b) return a.MinReqTal < b.MinReqTal end)
	local lost, kept = {}, {}
	for _, slot in ipairs(slots) do
		local points = 0
		for _, other in ipairs(kept) do
			if other.MinReqTal < slot.MinReqTal then points = points + SlotCost(other) end
		end
		if points >= slot.MinReqTal then
			table.insert(kept, slot)
		else
			table.insert(lost, (GetSpellInfo(slot.id)) or tostring(slot.id))
		end
	end
	return lost
end

-- Offered to the current spec, or already chosen (so it can still be forgotten).
local function IsOffered(affinity)
	if IsSpellKnown(affinity.spell) or not affinity.specs then return true end
	local spec = GetActiveSpecId()
	for _, allowed in ipairs(affinity.specs) do
		if allowed == spec then return true end
	end
	return false
end

local function CreateAffinityUI(mainFrame, categoryList, itemList)
	local scale = TotalUIScaling
	local font = "Fonts\\FRIZQT__.TTF"
	local tomeIcon = "Interface/Icons/inv_7xp_inscription_talenttome01"

	StaticPopupDialogs["TALENTUAL_CONFIRM_AFFINITY"] = {
		text = "%s",
		button1 = "Confirm",
		button2 = "Cancel",
		OnAccept = function(self, data)
			if data and data.onConfirm then data.onConfirm() end
		end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}

	-- Selection window: covers the talent frame; a click outside the cards closes it.
	local panel = CreateFrame("Frame", nil, mainFrame)
	panel:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 10*scale, -30*scale)
	panel:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -10*scale, 70*scale)
	panel:SetFrameStrata(WINDOW_STRATA)
	panel:SetFrameLevel(mainFrame:GetFrameLevel() + 100) -- over every talent button
	panel:EnableMouse(true)
	panel:Hide()
	local shade = panel:CreateTexture(nil, "BACKGROUND")
	shade:SetAllPoints(panel)
	shade:SetTexture(0, 0, 0, 0.9)
	panel:SetScript("OnMouseUp", function(self) self:Hide() end)
	panel:SetScript("OnHide", function(self)
		self:Hide() -- stay closed when the whole talent window is reopened
		StaticPopup_Hide("TALENTUAL_CONFIRM_AFFINITY")
	end)

	local function Apply(message, ...)
		if UnitAffectingCombat("player") then
			print("|cff00ff00[World]|r |cffff0000You can't change affinity while in combat!")
			return
		end
		local chosen
		for _, affinity in ipairs(customTalentual.affinities) do
			if message == "ChooseAffinity" and affinity.id == ... then chosen = affinity.spell end
		end
		Stage("affinity", chosen)
		panel:Hide()
	end

	local function Confirm(text, message, ...)
		local args = { ... }
		if customTalentual.affinityPoints > 0 then
			text = text.."\n\n"..customTalentual.affinityPoints.." talent points will be refunded."
			local lost = TalentsLostWithoutAffinity(GetActiveSpecId())
			if #lost > 0 then
				text = text.."\nThese specialization talents will be unlearned:\n"..table.concat(lost, ", ")
			end
		end
		StaticPopup_Show("TALENTUAL_CONFIRM_AFFINITY", text, nil, {
			onConfirm = function() Apply(message, unpack(args)) end,
		})
	end

	-- Cards live in a horizontally scrolling strip; the bar only shows when they don't all fit.
	local viewWidth = (XSize - 20)*scale
	local scroll = CreateFrame("ScrollFrame", nil, panel)
	scroll:SetAllPoints(panel)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(viewWidth, (YSize - 100)*scale)
	scroll:SetScrollChild(content)

	local bar = CreateFrame("Slider", nil, panel)
	bar:SetOrientation("HORIZONTAL")
	bar:SetSize(viewWidth - 80*scale, 17)
	bar:SetPoint("BOTTOM", panel, "BOTTOM", 0, 20*scale)
	bar:SetBackdrop({
		bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
		edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
		tile = true, tileSize = 8, edgeSize = 8,
		insets = { left = 3, right = 3, top = 6, bottom = 6 },
	})
	bar:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	bar:SetMinMaxValues(0, 0)
	bar:SetValue(0)
	bar:SetScript("OnValueChanged", function(self, value) scroll:SetHorizontalScroll(value) end)

	local maxScroll = 0
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		bar:SetValue(math.min(math.max(bar:GetValue() - delta*100*scale, 0), maxScroll))
	end)

	local cards
	local function LayoutCards()
		local width, spacing = 380*scale, 30*scale
		local offered = {}
		for i, affinity in ipairs(customTalentual.affinities) do
			if IsOffered(affinity) then table.insert(offered, cards[i]) else cards[i]:Hide() end
		end
		local total = #offered*width + math.max(#offered - 1, 0)*spacing
		local start = math.max((viewWidth - total)/2, 0) -- centred when they fit
		for i, card in ipairs(offered) do
			card:ClearAllPoints()
			card:SetPoint("LEFT", content, "LEFT", start + (i - 1)*(width + spacing), 0)
			card:Show()
		end
		content:SetWidth(math.max(total, viewWidth))
		maxScroll = math.max(total - viewWidth, 0)
		bar:SetMinMaxValues(0, maxScroll)
		bar:SetValue(0)
		scroll:SetHorizontalScroll(0)
		if maxScroll > 0 then bar:Show() else bar:Hide() end
	end

	local function CreateCards()
		cards = {}
		local width, height = 380*scale, 480*scale
		for i, affinity in ipairs(customTalentual.affinities) do
			local card = CreateFrame("Button", nil, content)
			card:SetSize(width, height)

			local background = card:CreateTexture(nil, "BACKGROUND")
			background:SetAllPoints(card)
			if affinity.background and affinity.background ~= "" then
				background:SetTexture(affinity.background)
				-- same cropping rules as the specialization cards
				local right = affinity.backgroundContentRight or 0.79
				local left = math.max(0, right - (affinity.backgroundVisibleWidth or 0.25))
				background:SetTexCoord(left, right, 0, affinity.backgroundContentBottom or 0.76)
			else
				background:SetTexture(0.12, 0.12, 0.16, 1)
			end

			local icon = CreateFrame("Button", nil, card)
			icon:SetSize(96*scale, 96*scale)
			icon:SetPoint("TOP", card, "TOP", 0, -30*scale)
			local iconTexture = icon:CreateTexture(nil, "ARTWORK")
			iconTexture:SetAllPoints(icon)
			SetPortraitToTexture(iconTexture, "Interface/Icons/"..affinity.icon)
			local ring = icon:CreateTexture(nil, "OVERLAY")
			ring:SetSize(113*scale, 113*scale)
			ring:SetPoint("CENTER", icon, "CENTER", 0, 0)
			icon:SetScript("OnEnter", function(self)
				if not GetSpellInfo(affinity.spell) then return end
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetHyperlink("spell:"..affinity.spell)
				GameTooltip:Show()
			end)
			icon:SetScript("OnLeave", function() GameTooltip:Hide() end)

			local name = card:CreateFontString(nil, "OVERLAY")
			name:SetFont(font, 26*scale, "OUTLINE")
			name:SetPoint("TOP", icon, "BOTTOM", 0, -20*scale)
			name:SetText(affinity.name)

			local description = card:CreateFontString(nil, "OVERLAY")
			description:SetFont(font, 17*scale)
			description:SetPoint("TOP", name, "BOTTOM", 0, -25*scale)
			description:SetWidth(width - 30*scale)
			description:SetText(affinity.description or "")

			-- up to three sample spells above the button, greyed out until learned
			local samples = {}
			for _, spellId in ipairs(affinity.spells or {}) do
				if spellId > 0 then table.insert(samples, spellId) end
			end
			for index, spellId in ipairs(samples) do
				local sample = CreateFrame("Button", nil, card)
				sample:SetSize(64*scale, 64*scale)
				sample:SetPoint("BOTTOM", card, "BOTTOM", (index - 1 - (#samples - 1) / 2) * 72*scale, 85*scale)
				local sampleIcon = sample:CreateTexture(nil, "ARTWORK")
				sampleIcon:SetAllPoints(sample)
				local _, _, texture = GetSpellInfo(spellId)
				sampleIcon:SetTexture(texture)
				sample:SetScript("OnEnter", function(self)
					if not GetSpellInfo(spellId) then return end
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetHyperlink("spell:"..spellId)
					GameTooltip:Show()
				end)
				sample:SetScript("OnLeave", function() GameTooltip:Hide() end)
				sample:SetScript("OnUpdate", function() sampleIcon:SetDesaturated(not IsSpellKnown(spellId)) end)
			end

			local action = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
			action:SetSize(230*scale, 42*scale)
			action:SetPoint("BOTTOM", card, "BOTTOM", 0, 20*scale)
			action:SetText("Choose")
			action:SetScript("OnClick", function()
				local active = GetActiveAffinity()
				if active and active.id == affinity.id then
					Confirm("Forget "..affinity.name.."?\nIts affinity talents will be forgotten too.", "ForgetAffinity")
				elseif active then
					Confirm("Replace "..active.name.." with "..affinity.name.."?\nThe "..active.name.." talents will be forgotten.", "ChooseAffinity", affinity.id)
				else
					Apply("ChooseAffinity", affinity.id)
				end
			end)

			card:SetScript("OnUpdate", function()
				local active = GetActiveAffinity()
				local isActive = active and active.id == affinity.id
				background:SetDesaturated(not isActive and not card:IsMouseOver())
				-- green: chosen, gold: can be chosen, red: level too low
				local locked = not isActive and UnitLevel("player") < affinity.minLevel
				ring:SetTexture("Interface/talentual_UI/PassiveFrame_"..(isActive and "Green" or (locked and "Red" or "Gold")))
				ring:SetDesaturated(locked)
				iconTexture:SetDesaturated(locked)
				if UnitAffectingCombat("player") then
					action:SetText("In Combat")
					action:Disable()
				elseif isActive then
					action:SetText("Forget")
					action:Enable()
				elseif UnitLevel("player") < affinity.minLevel then
					action:SetText("Requires level "..affinity.minLevel)
					action:Disable()
				else
					action:SetText("Choose")
					action:Enable()
				end
			end)
			cards[i] = card
		end
	end

	-- Header button at the top centre, above the space reserved for the affinity tree.
	local button = CreateFrame("Button", nil, mainFrame)
	button:SetSize(55*scale, 55*scale)
	button:SetPoint("TOP", mainFrame, "TOP", 0, -55*scale)
	button:Hide()
	local buttonIcon = button:CreateTexture(nil, "ARTWORK")
	buttonIcon:SetAllPoints(button)
	-- circular frame, same art and proportions as the passive talents
	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetSize(65*scale, 65*scale)
	ring:SetPoint("CENTER", button, "CENTER", 0, 0)
	local label = button:CreateFontString(nil, "OVERLAY")
	label:SetFont(font, 18*scale, "OUTLINE")
	label:SetPoint("BOTTOM", button, "TOP", 0, 12*scale)

	local function RequiredLevel()
		local lowest
		for _, affinity in ipairs(customTalentual.affinities) do
			if IsOffered(affinity) and (not lowest or affinity.minLevel < lowest) then lowest = affinity.minLevel end
		end
		return lowest or 0
	end

	button:SetScript("OnClick", function()
		if UnitLevel("player") < RequiredLevel() then return end
		if panel:IsShown() then
			panel:Hide()
		else
			if not cards then CreateCards() end
			LayoutCards()
			panel:Show()
		end
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Affinity")
		if UnitLevel("player") < RequiredLevel() then
			GameTooltip:AddLine("Requires level "..RequiredLevel(), 1, 0, 0)
		else
			GameTooltip:AddLine("Click to choose an affinity", 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	-- A separate frame drives visibility, because a hidden button gets no OnUpdate.
	-- One container per affinity and specialization, built on first use. WoW frames can't
	-- be destroyed, and hidden ones don't run OnUpdate.
	local treeFrames, requested = {}, {}
	local function ShowTree(key)
		for otherKey, frame in pairs(treeFrames) do
			if otherKey ~= key then frame:Hide() end
		end
		if not key then return end
		local slots = customTalentual.affinityTrees[key]
		if not slots then return end
		if not treeFrames[key] then
			local frame = CreateFrame("Frame", nil, itemList)
			frame:SetSize(mainFrame:GetSize())
			-- three rows lower than the other trees, to leave room for the header button
			frame:SetPoint("CENTER", itemList, "CENTER", 0, -3*65*scale)
			customTalentual.BuildAffinityButtons(frame, slots)
			treeFrames[key] = frame
		end
		treeFrames[key]:Show()
	end

	local shownIcon, shownSpec
	local driver = CreateFrame("Frame", nil, mainFrame)
	driver:SetScript("OnUpdate", function()
		-- only on the talent tree view, once a specialization is active
		if categoryList:IsShown() or #customTalentual.affinities == 0 or not HasActiveSpec() then
			button:Hide()
			panel:Hide()
			ShowTree(nil)
			return
		end
		local spec = GetActiveSpecId()
		if spec ~= shownSpec then
			shownSpec = spec
			panel:Hide() -- the offered list depends on the spec
		end
		local offered = false
		for _, affinity in ipairs(customTalentual.affinities) do
			offered = offered or IsOffered(affinity)
		end
		if offered then button:Show() else button:Hide() panel:Hide() end
		local active = GetActiveAffinity()
		local key = active and (active.id..":"..GetActiveSpecId())
		if key and not customTalentual.affinityTrees[key] and not requested[key] then
			requested[key] = true
			AIO.Handle("TALENT_SERVER", "LoadAffinityTree", active.id)
		end
		ShowTree(key)
		local icon = active and ("Interface/Icons/"..active.icon) or tomeIcon
		if icon ~= shownIcon then
			shownIcon = icon
			SetPortraitToTexture(buttonIcon, icon)
		end
		label:SetText(active and active.name or "Choose Affinity")
		-- green: affinity chosen, gold: ready to choose, red: level too low
		local locked = not active and UnitLevel("player") < RequiredLevel()
		local colour = active and "Green" or (locked and "Red" or "Gold")
		ring:SetTexture("Interface/talentual_UI/PassiveFrame_"..colour)
		ring:SetDesaturated(locked)
		buttonIcon:SetDesaturated(locked)
	end)
end

-------------------------------
-- [Choice popup and unlearn confirmation]
-------------------------------
local choicePopup

local function CreateChoicePopup()
	local popup = CreateFrame("Frame", "TalentualChoicePopup", customTalentualFrame)
	popup:SetFrameStrata(OVERLAY_STRATA)
	popup:SetClampedToScreen(true)
	popup:EnableMouse(true)
	popup:SetBackdrop({
		bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 },
	})
	popup:SetBackdropColor(0, 0, 0, 0.95)
	tinsert(UISpecialFrames, "TalentualChoicePopup") -- Escape closes it

	local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
	close:SetSize(24*TotalUIScaling, 24*TotalUIScaling)
	close:SetPoint("TOPRIGHT", popup, "TOPRIGHT", 0, 0)

	popup.options = {}
	-- close when the talent it belongs to is no longer on screen (spec or view change)
	popup:SetScript("OnUpdate", function(self)
		if not self.anchor:IsVisible() then self:Hide() end
	end)
	popup:SetScript("OnHide", function(self)
		self:Hide() -- stay closed when the talent window is reopened
		self.onPick = nil
	end)
	return popup
end

local function CreateChoiceOption(popup)
	local option = CreateFrame("Button", nil, popup)
	option:SetSize(48*TotalUIScaling, 48*TotalUIScaling)
	option.icon = option:CreateTexture(nil, "ARTWORK")
	option.icon:SetAllPoints(option)
	option:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
	option:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetHyperlink("spell:"..self.spellId)
		if IsSpellKnown(self.spellId) then GameTooltip:AddLine("Currently chosen", 0, 1, 0) end
		GameTooltip:Show()
	end)
	option:SetScript("OnLeave", function() GameTooltip:Hide() end)
	option:SetScript("OnClick", function(self)
		local onPick, spellId = popup.onPick, self.spellId
		popup:Hide()
		GameTooltip:Hide()
		if onPick then onPick(spellId) end
	end)
	return option
end

-- One frame, reused by every choice talent.
local function ShowChoicePopup(anchor, spells, onPick)
	choicePopup = choicePopup or CreateChoicePopup()
	choicePopup.anchor, choicePopup.onPick = anchor, onPick
	local count, step = #spells, 64*TotalUIScaling
	choicePopup:SetSize(count*step + 30*TotalUIScaling, 95*TotalUIScaling)
	local anyKnown = false
	for _, spellId in ipairs(spells) do anyKnown = anyKnown or IsSpellKnown(spellId) end
	for i, option in ipairs(choicePopup.options) do
		if i > count then option:Hide() end
	end
	for i, spellId in ipairs(spells) do
		local option = choicePopup.options[i] or CreateChoiceOption(choicePopup)
		choicePopup.options[i] = option
		local _, _, icon = GetSpellInfo(spellId)
		option.spellId = spellId
		option.icon:SetTexture(icon)
		-- once one option is learned, the others are greyed out
		option.icon:SetDesaturated(anyKnown and not IsSpellKnown(spellId))
		option:ClearAllPoints()
		option:SetPoint("BOTTOM", choicePopup, "BOTTOM", (i - (count + 1) / 2) * step, 14*TotalUIScaling)
		option:Show()
	end
	choicePopup:ClearAllPoints()
	choicePopup:SetPoint("BOTTOM", anchor, "TOP", 0, 5*TotalUIScaling)
	choicePopup:Show()
end

-- Name, type and description of a spell, read from a hidden tooltip.
local scanner
local function SpellText(spellId)
	scanner = scanner or CreateFrame("GameTooltip", "TalentualScanTooltip", nil, "GameTooltipTemplate")
	scanner:SetOwner(UIParent, "ANCHOR_NONE")
	scanner:SetHyperlink("spell:"..spellId)
	local name, kind, description = GetSpellInfo(spellId) or "Spell "..spellId, "Ability", ""
	for line = 2, scanner:NumLines() do
		for _, side in ipairs({ "Left", "Right" }) do
			local text = _G["TalentualScanTooltipText"..side..line] and _G["TalentualScanTooltipText"..side..line]:GetText()
			if text == SPELL_PASSIVE then kind = "Passive" end
			if side == "Left" and text and #text > #description then description = text end
		end
	end
	if description == SPELL_PASSIVE or description == kind then description = "" end
	return name, kind, description
end

StaticPopupDialogs["TALENTUAL_CONFIRM_UNLEARN"] = {
	text = "%s",
	button1 = "Unlearn",
	button2 = "Cancel",
	OnAccept = function(self, data)
		if data and data.onConfirm then data.onConfirm() end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

function talentHandler.InitializeTalentPoints(player, rows)
	customTalentual.points = rows
end

-------------------------------
-- [Glyph sockets]
-------------------------------
local GLYPH_TYPES = { "Prime", "Major", "Minor" }

function talentHandler.InitializeGlyphs(player, list, sockets)
	glyphs, glyphSockets = list or {}, sockets or {}
end

local function SocketedGlyph(socket)
	for _, glyph in ipairs(glyphs) do
		if IsSpellKnown(glyph.spell) then
			local where = staged and staged[glyph.spell] or glyphSockets[glyph.spell]
			if where == socket then return glyph end
		end
	end
end

local function GlyphAllowed(glyph)
	if UnitLevel("player") < glyph.minLevel then return false end
	if not glyph.specs then return true end
	local spec = CurrentSpec()
	for _, allowed in ipairs(glyph.specs) do
		if allowed == spec then return true end
	end
	return false
end

-- Level at which the n-th socket of a type opens, or nil if it never does.
local function SocketLevel(kind, n)
	for _, row in ipairs(customTalentual.points or {}) do
		if (row[3 + kind] or 0) >= n then return row[1] end
	end
end

local function CreateGlyphUI(mainFrame, categoryList)
	local scale = TotalUIScaling
	local font = "Fonts\\FRIZQT__.TTF"

	-- one picker, reused by every socket; it opens upwards
	local picker = CreateFrame("Frame", "TalentualGlyphPicker", mainFrame)
	picker:SetSize(300*scale, 340*scale)
	picker:SetFrameStrata(OVERLAY_STRATA)
	picker:SetClampedToScreen(true)
	picker:EnableMouse(true)
	picker:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 } })
	picker:SetBackdropColor(0, 0, 0, 0.95)
	picker:Hide()
	local close = CreateFrame("Button", nil, picker, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", picker, "TOPRIGHT")
	local search = CreateFrame("EditBox", "TalentualGlyphSearch", picker, "InputBoxTemplate")
	search:SetSize(220*scale, 20)
	search:SetPoint("TOPLEFT", picker, "TOPLEFT", 16, -10)
	search:SetAutoFocus(false)
	local scroll = CreateFrame("ScrollFrame", "TalentualGlyphScroll", picker, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", picker, "TOPLEFT", 10, -36)
	scroll:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -30, 10)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(260*scale, 10)
	scroll:SetScrollChild(content)

	local rows, current = {}, nil
	local function Fill()
		for _, row in ipairs(rows) do row:Hide() end
		local filter, count = (search:GetText() or ""):lower(), 0
		for _, glyph in ipairs(glyphs) do
			local name, _, icon = GetSpellInfo(glyph.spell)
			if glyph.type == math.floor(current/10) and name and GlyphAllowed(glyph) and name:lower():find(filter, 1, true) then
				count = count + 1
				local row = rows[count]
				if not row then
					row = CreateFrame("Button", nil, content)
					row:SetSize(260*scale, 34*scale)
					row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(count - 1)*36*scale)
					row.icon = row:CreateTexture(nil, "ARTWORK")
					row.icon:SetSize(32*scale, 32*scale)
					row.icon:SetPoint("LEFT", row, "LEFT")
					row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
					row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
					row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
					row:SetScript("OnEnter", function(self)
						GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
						GameTooltip:SetHyperlink("spell:"..self.spell)
						GameTooltip:Show()
					end)
					row:SetScript("OnLeave", function() GameTooltip:Hide() end)
					rows[count] = row
				end
				local used = IsSpellKnown(glyph.spell)
				row.spell = glyph.spell
				row.icon:SetTexture(icon)
				row.icon:SetDesaturated(used)
				row.name:SetText(used and ("|cff808080"..name.." (in use)|r") or name)
				row:SetScript("OnClick", function()
					if used or UnitAffectingCombat("player") then return end
					Stage("glyph", current, glyph.spell)
					picker:Hide()
				end)
				row:Show()
			end
		end
		content:SetHeight(math.max(count*36*scale, 10))
	end
	search:SetScript("OnTextChanged", function() if current then Fill() end end)
	search:SetScript("OnEscapePressed", function() picker:Hide() end)

	local holder = CreateFrame("Frame", nil, mainFrame)
	holder:SetAllPoints(mainFrame)
	local sockets = {}
	for kind, centre in ipairs({ 0, -490, 490 }) do -- prime in the middle, major left, minor right
		local label = holder:CreateFontString(nil, "OVERLAY")
		label:SetFont(font, 18*scale, "OUTLINE")
		label:SetPoint("RIGHT", mainFrame, "BOTTOM", (centre - 115)*scale, 94*scale)
		label:SetText(GLYPH_TYPES[kind])
		for n = 1, 3 do
			local socket = CreateFrame("Button", nil, holder)
			socket.code = kind*10 + n
			socket:SetSize(52*scale, 52*scale)
			socket:SetPoint("BOTTOM", mainFrame, "BOTTOM", (centre + (n - 2)*74)*scale, 68*scale)
			socket:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			socket.icon = socket:CreateTexture(nil, "ARTWORK")
			socket.icon:SetSize(40*scale, 40*scale)
			socket.icon:SetPoint("CENTER", socket, "CENTER")
			socket.ring = socket:CreateTexture(nil, "OVERLAY") -- choice talent frame
			socket.ring:SetSize(70*scale, 70*scale)
			socket.ring:SetPoint("CENTER", socket, "CENTER")
			socket.level = socket:CreateFontString(nil, "OVERLAY")
			socket.level:SetFont(font, 16*scale, "OUTLINE")
			socket.level:SetPoint("CENTER", socket, "CENTER")

			socket:SetScript("OnClick", function(self, mouse)
				if self.locked or UnitAffectingCombat("player") then return end
				if mouse == "RightButton" then
					if SocketedGlyph(self.code) then Stage("glyph", self.code, nil) end
					picker:Hide()
					return
				end
				current = self.code
				search:SetText("")
				picker:ClearAllPoints()
				picker:SetPoint("BOTTOM", self, "TOP", 0, 12*scale)
				picker:Show()
				Fill()
			end)
			socket:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				local glyph = SocketedGlyph(self.code)
				if glyph then
					GameTooltip:SetHyperlink("spell:"..glyph.spell)
					GameTooltip:AddLine("Right click to remove", 1, 1, 1)
				elseif self.locked then
					local level = SocketLevel(kind, n)
					GameTooltip:SetText(GLYPH_TYPES[kind].." glyph socket")
					GameTooltip:AddLine(level and ("Unlocks at level "..level) or "Not available", 1, 0.1, 0.1)
				else
					GameTooltip:SetText(GLYPH_TYPES[kind].." glyph socket")
					GameTooltip:AddLine("Click to choose a glyph", 1, 1, 1)
				end
				GameTooltip:Show()
			end)
			socket:SetScript("OnLeave", function() GameTooltip:Hide() end)
			sockets[#sockets + 1] = { frame = socket, kind = kind, n = n }
		end
	end

	local spec
	local driver = CreateFrame("Frame", nil, mainFrame)
	driver:SetScript("OnUpdate", function()
		local now = CurrentSpec()
		if now ~= spec then
			spec = now
			picker:Hide()
			AIO.Handle("TALENT_SERVER", "LoadGlyphs")
		end
		if categoryList:IsShown() or now == 0 then
			holder:Hide()
			picker:Hide()
			return
		end
		holder:Show()
		for _, entry in ipairs(sockets) do
			local socket = entry.frame
			local glyph = SocketedGlyph(socket.code)
			local open = SocketLevel(entry.kind, entry.n)
			socket.locked = not glyph and (not open or UnitLevel("player") < open)
			local icon = glyph and select(3, GetSpellInfo(glyph.spell))
			SetPortraitToTexture(socket.icon, icon or "Interface\\Icons\\INV_Inscription_Tradeskill01")
			socket.icon:SetDesaturated(not glyph)
			socket.icon:SetAlpha(glyph and 1 or 0.4)
			socket.level:SetText(socket.locked and open or "")
			-- green: filled, gold: free to fill, red: locked
			socket.ring:SetTexture("Interface/talentual_UI/ChoiceFrame_"..(glyph and "green" or (socket.locked and "Red" or "Gold")))
			socket.ring:SetDesaturated(socket.locked and true or false)
		end
	end)
end

function initialization2()
	-- Suppresses the "auto-forget" cascade in the talent button OnUpdate handler
	-- (below) for a short window after activating a specialization. Right after
	-- ChangeSpecialization re-learns a whole spec's worth of talents server-side,
	-- the LearnSpell packets for each of them arrive over several client frames
	-- rather than all at once. A talent whose prerequisite hasn't been processed
	-- yet will transiently compute as "not learnable" even though it (and its
	-- prerequisite) were both just relearned - and without this guard, the
	-- auto-forget logic would react to that single bad frame by immediately
	-- telling the server to unlearn it again, undoing the respec.
	local suppressAutoForget = false
	local function SuppressAutoForgetBriefly()
		suppressAutoForget = true
		delayFunction(2, function()
			suppressAutoForget = false
		end)
	end

	local HeroTalentPoints = 0
	local ClassTalentsPoints = 0
	local function updatetalentpoints()
		local level = UnitLevel("player")
		playerLevel = level -- level requirements follow level-ups without a reload
		local classPoints, specPoints = 0, 0
		for _, row in ipairs(customTalentual.points or {}) do -- sorted by level
			if row[1] > level then break end
			classPoints, specPoints = row[2], row[3]
		end
		ClassTalentsPoints = classPoints
		local talentpoints = 0
		if SpecTalentsOn == 1 then talentpoints = specPoints end
		return talentpoints
	end


	local function LearnRank(id, id2, TT)
		local check = false
		local talentsleft
		
		if TT == "class" then
			talentsleft = ClassTalentsRemaining
		else
			talentsleft = talentsremaining
		end
			if IsSpellKnown(id) and talentsleft > 0 then
				check = true
			end
		return check
	end


	--local scaleMulti = 1
	-- Helpers --

	-- This function converts pixel coordinates to texture coordinates
	-- size: the size of the texture
	-- xTop, yTop: the top-left pixel coordinates of the region to be converted
	-- xBottom, yBottom: the bottom-right pixel coordinates of the region to be converted
	local function CoordsToTexCoords(size, xTop, yTop, xBottom, yBottom)
		-- Calculate the magic number
		local magic = (1 / size) / 2
		-- Calculate the top and left texture coordinates
		local Top = (yTop / size) + magic
		local Left = (xTop / size) + magic
		-- Calculate the bottom and right texture coordinates
		local Bottom = (yBottom / size) - magic
		local Right = (xBottom / size) - magic

		-- Return the texture coordinates
		return Left, Right, Top, Bottom
	end

	local function Clamp(value, min, max) -- clamp a value between a min and max might use later
		if value < min then
			return min
		elseif value > max then
			return max
		else
			return value
		end
	end

	--local classicons = {
	--					["WARRIOR"] = 		{X1 = 0, X2 = 0.25, Y1 = 0, Y2 = 0.25},
	--					["PALADIN"] = 		{X1 = 0.5, X2 = 0.75, Y1 = 0, Y2 = 0.25},
	--					["HUNTER"] = 		{X1 = 0.25, X2 = 0.5, Y1 = 0, Y2 = 0.25},
	--					["ROGUE"] = 		{X1 = 0.5, X2 = 0.75, Y1 = 0, Y2 = 0.25},
	--					["PRIEST"] = 		{X1 = 0.5, X2 = 0.75, Y1 = 0.25, Y2 = 0.5},
	--					["DEATHKNIGHT"] = 	{X1 = 0.25, X2 = 0.5, Y1 = 0.5, Y2 = 0.75},
	--					["SHAMAN"] = 		{X1 = 0.25, X2 = 0.5, Y1 = 0.25, Y2 = 0.5},
	--					["MAGE"] = 			{X1 = 0.25, X2 = 0.5, Y1 = 0, Y2 = 0.25},
	--					["WARLOCK"] = 		{X1 = 0.75, X2 = 1, Y1 = 0.25, Y2 = 0.5},
	--					["DRUID"] = 		{X1 = 0.75, X2 = 1, Y1 = 0, Y2 = 0.25}
	--					}
	local classicons = {
						["WARRIOR"] 		=	"Interface/Talentual_UI/Warrior_Crest" 		,
						["PALADIN"] 		= 	"Interface/Talentual_UI/Paladin_Crest"	,
						["HUNTER"] 			= 	"Interface/Talentual_UI/Hunter_Crest"	,
						["ROGUE"] 			= 	"Interface/Talentual_UI/Rogue_Crest"	,
						["PRIEST"] 			= 	"Interface/Talentual_UI/Priest_Crest"	,
						["DEATHKNIGHT"] 	= 	"Interface/Talentual_UI/Deathknight_Crest"	,
						["SHAMAN"] 			= 	"Interface/Talentual_UI/Shaman_Crest"	,
						["MAGE"] 			=	"Interface/Talentual_UI/Mage_Crest"	,
						["WARLOCK"] 		= 	"Interface/Talentual_UI/Warlock_Crest"	,
						["DRUID"] 			= 	"Interface/Talentual_UI/Druid_Crest"	,
						}

	-------------------------------
	-- [xXx]
	-------------------------------

	local itemTooltip = CreateFrame("GameTooltip", "CustomTalentualTooltip", UIParent, "GameTooltipTemplate")
	itemTooltip:SetScale(1)
	itemTooltip:SetClampedToScreen(true)
	itemTooltip:SetFrameStrata("TOOLTIP")
	itemTooltip:SetOwner(UIParent, "ANCHOR_NONE")
	itemTooltip:Hide()
	local itemTooltip2 = CreateFrame("GameTooltip", "CustomTalentualTooltip2", UIParent, "GameTooltipTemplate")
	itemTooltip2:SetScale(1)
	itemTooltip2:SetClampedToScreen(true)
	itemTooltip2:SetFrameStrata("TOOLTIP")
	itemTooltip2:SetOwner(UIParent, "ANCHOR_NONE")
	itemTooltip2:SetPoint("LEFT", itemTooltip, "RIGHT", 10*TotalUIScaling, -10*TotalUIScaling)
	itemTooltip2:Hide()

	--setto il main frame della finestra

	local mainFrame = CreateFrame("Frame", "customTalentualFrame", UIParent)
	mainFrame:SetFrameStrata(WINDOW_STRATA) -- above the action bars; its children inherit this
	--local mainFrame = _G["customTalentualFrame"]
	table.insert(UISpecialFrames, "customTalentualFrame")
	mainFrame:SetSize(XSize*TotalUIScaling, YSize*TotalUIScaling)
	mainFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 50*TotalUIScaling, -50*TotalUIScaling)
	mainFrame:SetBackdropColor(0, 0, 0, 1)								   

	--movable frame
	mainFrame:SetMovable(true)
	mainFrame:EnableMouse(true)
	mainFrame:RegisterForDrag("LeftButton")
	mainFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	mainFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	mainFrame:Hide()


	-- Background texture
	mainFrame.Background = mainFrame:CreateTexture(nil, "BACKGROUND")															  
	mainFrame.Background:SetSize(mainFrame:GetSize())
	mainFrame.Background:SetPoint("CENTER", mainFrame, "CENTER")
	mainFrame.Background:SetTexture("Interface/talentual_UI/Talentframe_background")
	mainFrame.Background:SetTexCoord(CoordsToTexCoords(2048, 0, 0, 1635, 1743))
	mainFrame.Background2 = mainFrame:CreateTexture(nil, "LOW")
	mainFrame.Background2:SetSize(XSize*0.9865*TotalUIScaling,YSize*0.889*TotalUIScaling)
	mainFrame.Background2:SetTexture("Interface/talentual_UI/Talentframe_background2")
	mainFrame.Background2:SetTexCoord(CoordsToTexCoords(2048, 0, 0, 1613, 776*2))
	mainFrame.Background2:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 10*TotalUIScaling, -30*TotalUIScaling)

	--icona classe personaggio
	mainFrame.ClassIcon = mainFrame:CreateTexture(nil, "OVERLAY")
--	mainFrame.ClassIcon:SetTexture("Interface/talentual_UI/ui-classes-circles")
	mainFrame.ClassIcon:SetTexture(classicons[playerClassName])	
	mainFrame.ClassIcon:SetSize(2.5*64*TotalUIScaling,2.5*64*TotalUIScaling)
--	mainFrame.ClassIcon:SetTexCoord(classicons[playerClassName].X1,classicons[playerClassName].X2,classicons[playerClassName].Y1,classicons[playerClassName].Y2)
	mainFrame.ClassIcon:SetPoint("CENTER", mainFrame, "TOPLEFT", 25*TotalUIScaling, -25*TotalUIScaling)
--	mainFrame.ClassIconCircle = mainFrame:CreateTexture(nil, "OVERLAY")	
--	mainFrame.ClassIconCircle:SetSize(64*TotalUIScaling,64*TotalUIScaling)
--	mainFrame.ClassIconCircle:SetTexture("Interface/talentual_UI/ClassRing")	
--	mainFrame.ClassIconCircle:SetAllPoints(mainFrame.ClassIcon)
--	mainFrame.ClassIconCircle:Hide()

	-- Title--
	mainFrame.Title = mainFrame:CreateFontString()											   
	mainFrame.Title:SetFont("Fonts\\FRIZQT__.TTF", 14*TotalUIScaling)
	mainFrame.Title:SetShadowOffset(1, -1)
	mainFrame.Title:SetPoint("TOP", mainFrame, "TOP", 0*TotalUIScaling, -3*TotalUIScaling)
	mainFrame.Title:SetText("|cff00ccffTalents|r")

	tinsert(UISpecialFrames, mainFrame:GetName()) -- allows frame to be closed with escape key
	
	--Close Button on Top Right
	mainFrame.CloseButton = CreateFrame("Button", nil, mainFrame)	
	mainFrame.CloseButton:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -5*TotalUIScaling, 0*TotalUIScaling)	
	mainFrame.CloseButton:SetScript("OnClick", function() mainFrame:Hide() end)
	mainFrame.CloseButton.texture = mainFrame.CloseButton:CreateTexture(nil, "BACKGROUND")	
	mainFrame.CloseButton.texture:SetTexture("Interface/Talentual_UI/Transmogrify")
	mainFrame.CloseButton.texture:SetTexCoord(CoordsToTexCoords(512, 485, 85, 511, 115))																				 
	mainFrame.CloseButton.texture:SetAllPoints(mainFrame.CloseButton)
	mainFrame.CloseButton:SetSize(20*TotalUIScaling, 20*TotalUIScaling)
	-- set alpha to 0.5 when mouse is over button
	mainFrame.CloseButton:SetScript("OnEnter",
		function(self) self.texture:SetAlpha(0.5) end)
	-- set alpha to 1 when mouse leaves button
	mainFrame.CloseButton:SetScript("OnLeave",
		function(self) self.texture:SetAlpha(1) end)

	-------------------------------
	-- [tab window for categories]
	-------------------------------
-- Tabs per talenti a scelta multipla con level tiers	
		local LevelTabs = CreateFrame("Frame", nil, mainFrame)
--	local LevelTabs = mainFrame.LevelTabsFrame
	LevelTabs:SetSize(mainFrame:GetSize())
	LevelTabs:SetPoint("CENTER", mainFrame, "CENTER")

-- Tab con lista delle specializzazioni (retail style: active spec pinned left,
-- remaining specs scroll horizontally to the right - supports any number of specs)
	local YCategoryList = 800

	-- Sizing shared by every spec card (pinned or scrollable). Frame width is derived
	-- directly from these so exactly VisibleSpecCards cards are visible at once with no
	-- scrolling needed; scrolling only kicks in once there are more specs than that.
	local SpecCardTopMargin = 10*TotalUIScaling
	local SpecCardBottomMargin = 10*TotalUIScaling
	local SpecCardWidth = 380*TotalUIScaling
	local SpecCardSpacing = 15*TotalUIScaling
	local VisibleSpecCards = 4
	local CategoryListWidth = VisibleSpecCards*SpecCardWidth + (VisibleSpecCards - 1)*SpecCardSpacing

	local categoryList = CreateFrame("Frame", nil, mainFrame)
--	local categoryList = mainFrame.CategoryListFrame
	categoryList:SetSize(CategoryListWidth, YCategoryList/YSize*YCategoryList*TotalUIScaling)
	categoryList:SetPoint("LEFT", mainFrame, "LEFT", 50*TotalUIScaling, 0*TotalUIScaling)
	categoryList:SetBackdropColor(0, 0, 0, 0)

	-- Card fills categoryList's vertical space (minus small top/bottom margins) instead of
	-- being a fixed short height, so it matches the size of the background frame it sits in.
	local SpecCardHeight = categoryList:GetHeight() - SpecCardTopMargin - SpecCardBottomMargin

	local tabButtonsScrollFrame = CreateFrame("ScrollFrame", "CustomShop_TabButtonsScrollFrame", categoryList)
	tabButtonsScrollFrame:SetSize(CategoryListWidth, SpecCardHeight)
	tabButtonsScrollFrame:SetPoint("TOPLEFT", categoryList, "TOPLEFT", 0, -SpecCardTopMargin)

	local tabButtonsContentFrame = CreateFrame("Frame", nil, tabButtonsScrollFrame)
	tabButtonsScrollFrame:SetScrollChild(tabButtonsContentFrame)

	local tabInfo = customTalentual.tabInfo
	-- Width grows with however many "other" specs exist (i.e. any spec count is supported)
	tabButtonsContentFrame:SetSize(math.max(#tabInfo, 1) * (SpecCardWidth + SpecCardSpacing), SpecCardHeight)

	local tabButtonsScrollBar = CreateFrame("Slider", nil, tabButtonsScrollFrame,
		"UIPanelScrollBarTemplate")
	tabButtonsScrollBar:SetOrientation("HORIZONTAL")
	tabButtonsScrollBar:SetPoint("BOTTOMLEFT", tabButtonsScrollFrame, "BOTTOMLEFT", 0, -20*TotalUIScaling)
	tabButtonsScrollBar:SetPoint("BOTTOMRIGHT", tabButtonsScrollFrame, "BOTTOMRIGHT", 0, -20*TotalUIScaling)
	tabButtonsScrollBar:SetMinMaxValues(0, 0) --recalculated in UpdateTabButtonsScrollBarVisibility below
	tabButtonsScrollBar:SetValueStep(1)
	tabButtonsScrollBar:SetValue(0)
	tabButtonsScrollBar:SetHeight(16*TotalUIScaling)
	tabButtonsScrollFrame:EnableMouseWheel(true)

	local function onScroll(self, delta)
		-- mouse wheel scrolls the horizontal strip left/right
		local currentValue = tabButtonsScrollBar:GetValue()
		local newValue = currentValue - (delta * 60*TotalUIScaling) -- Change to adjust scroll speed
		local maxScroll = math.max(0, tabButtonsContentFrame:GetWidth() - tabButtonsScrollFrame:GetWidth())
		tabButtonsScrollBar:SetValue(math.min(math.max(newValue, 0), maxScroll))
	end

	tabButtonsScrollBar:SetScript("OnValueChanged", function(self, value)
		tabButtonsScrollFrame:SetHorizontalScroll(value)
	end)

	local function UpdateTabButtonsScrollBarVisibility()
		-- only shown when there are enough "other" specs to overflow the visible strip width
		local maxScroll = math.max(0, tabButtonsContentFrame:GetWidth() - tabButtonsScrollFrame:GetWidth())
		tabButtonsScrollBar:SetMinMaxValues(0, maxScroll)
		if maxScroll > 0 then
			tabButtonsScrollBar:Show()
			tabButtonsScrollFrame:SetScript("OnMouseWheel", onScroll)
		else
			tabButtonsScrollBar:Hide()
			tabButtonsScrollFrame:SetHorizontalScroll(0)
		end
	end

	UpdateTabButtonsScrollBarVisibility()


	local itemList = CreateFrame("Frame", nil, mainFrame)
	--local itemList = mainFrame.ItemListFrame
	itemList:SetSize(mainFrame:GetSize())
	itemList:SetPoint("CENTER",mainFrame,"CENTER",50*TotalUIScaling,-50*TotalUIScaling)

	itemList:SetBackdropColor(0, 0, 0, 0)

	local contentFrame0 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame1 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame2 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame3 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame4 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame5 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame6 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame7 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame8 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame9 	= CreateFrame("Frame", "contentFrame", itemList)
	local contentFrame10 	= CreateFrame("Frame", "contentFrame", itemList)
	contentFrame0:SetSize(mainFrame:GetSize())
	contentFrame0:SetPoint("CENTER",mainFrame,"CENTER", 0, 0)
	contentFrame1:SetSize(mainFrame:GetSize())
	contentFrame1:SetPoint("CENTER")
	contentFrame2:SetSize(mainFrame:GetSize())
	contentFrame2:SetPoint("CENTER")
	contentFrame3:SetSize(mainFrame:GetSize())
	contentFrame3:SetPoint("CENTER")
	contentFrame4:SetSize(mainFrame:GetSize())
	contentFrame4:SetPoint("CENTER")
	contentFrame5:SetSize(mainFrame:GetSize())
	contentFrame5:SetPoint("CENTER")
	contentFrame6:SetSize(mainFrame:GetSize())
	contentFrame6:SetPoint("CENTER")
	contentFrame7:SetSize(mainFrame:GetSize())
	contentFrame7:SetPoint("CENTER")
	contentFrame8:SetSize(mainFrame:GetSize())
	contentFrame8:SetPoint("CENTER")
	contentFrame9:SetSize(mainFrame:GetSize())
	contentFrame9:SetPoint("CENTER")
	contentFrame10:SetSize(mainFrame:GetSize())
	contentFrame10:SetPoint("CENTER")

	local contentframenames = {
								[0]  = contentFrame0,
								[1]  = contentFrame1,
								[2]  = contentFrame2,
								[3]  = contentFrame3,
								[4]  = contentFrame4,
								[5]  = contentFrame5,
								[6]  = contentFrame6,
								[7]  = contentFrame7,
								[8]  = contentFrame8,
								[9]  = contentFrame9,
								[10] = contentFrame10,
								}


	-- Retail-style spec card: background art, icon, name, description, roles,
	-- up to 3 sample abilities, and its own Activate/Active button.
	-- Used both for the pinned "active spec" slot and the scrollable strip.
	local specCards = {}

	-- While the activation confirmation popup is open, hovering other cards
	-- (the mouse has to cross them to reach the popup buttons, or the popup can
	-- sit on top of them) shouldn't steal the selection highlight away from the
	-- card the player actually clicked. This freezes SelectedSpecTab updates
	-- from hover until the popup is resolved one way or another.
	local specPickerFrozen = false

	-- Confirmation popup shown before actually switching specialization.
	-- data.onConfirm is set per-click in the Activate button below.
	StaticPopupDialogs["TALENTUAL_CONFIRM_SPEC_ACTIVATE"] = {
		text = "Activate the %s specialization?\nThis will replace your current specialization.",
		button1 = "Activate",
		button2 = "Cancel",
		OnAccept = function(self, data)
			specPickerFrozen = false
			if data and data.onConfirm then
				data.onConfirm()
			end
		end,
		OnCancel = function(self, data)
			specPickerFrozen = false
		end,
		OnHide = function(self, data)
			specPickerFrozen = false
		end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		preferredIndex = 3,
	}

	-- Crops a background texture down to just the non-transparent art, then shows only the
	-- right-hand slice of that art (roughly 25% of the full texture's width by default),
	-- instead of stretching the whole (mostly transparent) canvas to fit the card.
	--
	-- Measured from the talentsclassbackgroundMageFrost.png example: canvas is 2048x1024,
	-- but the actual artwork only occupies x:[0,1614] y:[0,776] - everything past that is
	-- transparent padding. That gives contentRight ~= 1614/2048 = 0.79 and
	-- contentBottom ~= 776/1024 = 0.76, used below as defaults.
	--
	-- If other spec textures use different padding, override per spec in tabInfo with
	-- tab.backgroundContentRight / tab.backgroundContentBottom (0-1 fractions of the full
	-- texture marking where the real, non-transparent art ends), and/or
	-- tab.backgroundVisibleWidth to change how much of that art's width is shown (0-1).
	local function ApplyCroppedBackground(texture, tab)
		local contentRight = tab.backgroundContentRight or 0.79
		local contentBottom = tab.backgroundContentBottom or 0.76
		local visibleWidth = tab.backgroundVisibleWidth or 0.25

		local right = contentRight
		local left = math.max(0, contentRight - visibleWidth)
		local top, bottom = 0, contentBottom

		texture:SetTexCoord(left, right, top, bottom)
	end

	local function createSpecCard(tab)
		local card = CreateFrame("Button", nil, categoryList)
		card:SetID(tab.id)
		card:SetSize(SpecCardWidth, SpecCardHeight)

		-- Background art fills the card; cropped to skip the texture's transparent
		-- padding and show only the right-hand slice of the real artwork
		card.Background = card:CreateTexture(nil, "BACKGROUND")
		card.Background:SetAllPoints(card)
		card.Background:SetTexture(tab.background)
		ApplyCroppedBackground(card.Background, tab)
		card.Background:SetDesaturated(true) -- all cards start desaturated; saturates on hover/select/active

		-- Subtle dark shade so text stays legible over any background art;
		-- gets lighter when the card is highlighted so the art can read through
		-- (no shade overlay - brightness/desaturation on the art itself carries the highlight state)

		card.Icon = card:CreateTexture(nil, "ARTWORK")
		card.Icon:SetSize(84*TotalUIScaling, 84*TotalUIScaling)
		card.Icon:SetPoint("TOP", card, "TOP", 0, -20*TotalUIScaling)
		SetPortraitToTexture(card.Icon, ("interface/Icons/"..tab.icon))
		-- round frame like the passive talents (colour is set in OnUpdate)
		card.Ring = card:CreateTexture(nil, "OVERLAY")
		card.Ring:SetSize(99*TotalUIScaling, 99*TotalUIScaling)
		card.Ring:SetPoint("CENTER", card.Icon, "CENTER", 0, 0)

		card.Name = card:CreateFontString()
		card.Name:SetFont("Fonts\\FRIZQT__.TTF", 28*TotalUIScaling, "OUTLINE")
		card.Name:SetShadowOffset(1, -1)
		card.Name:SetPoint("TOP", card.Icon, "BOTTOM", 0, -18*TotalUIScaling)
		card.Name:SetText(tab.name)

		-- Role icons
		card.Role1 = card:CreateTexture(nil, "OVERLAY")
		card.Role1:SetSize(40*TotalUIScaling, 40*TotalUIScaling)
		card.Role1:SetPoint("TOP", card.Name, "BOTTOM", -22*TotalUIScaling, -20*TotalUIScaling)
		if tab.Role1 == 1 then card.Role1:SetTexture("Interface/talentual_UI/DPS")
		elseif tab.Role1 == 2 then card.Role1:SetTexture("Interface/talentual_UI/Tank")
		elseif tab.Role1 == 3 then card.Role1:SetTexture("Interface/talentual_UI/Healer")
		else card.Role1:Hide() end

		card.Role2 = card:CreateTexture(nil, "OVERLAY")
		card.Role2:SetSize(40*TotalUIScaling, 40*TotalUIScaling)
		card.Role2:SetPoint("LEFT", card.Role1, "RIGHT", 10*TotalUIScaling, 0)
		if tab.Role2 == 1 then card.Role2:SetTexture("Interface/talentual_UI/DPS")
		elseif tab.Role2 == 2 then card.Role2:SetTexture("Interface/talentual_UI/Tank")
		elseif tab.Role2 == 3 then card.Role2:SetTexture("Interface/talentual_UI/Healer")
		else card.Role2:Hide() end

		card.Stat = card:CreateFontString()
		card.Stat:SetFont("Fonts\\FRIZQT__.TTF", 18*TotalUIScaling)
		card.Stat:SetShadowOffset(1, -1)
		card.Stat:SetPoint("TOP", card.Role1, "BOTTOM", 22*TotalUIScaling, -16*TotalUIScaling)
		card.Stat:SetText(tab.Stat and tab.Stat ~= "" and ("Stat: "..tab.Stat) or "")

		card.Description = card:CreateFontString()
		card.Description:SetFont("Fonts\\FRIZQT__.TTF", 17*TotalUIScaling)
		card.Description:SetShadowOffset(1, -1)
		card.Description:SetPoint("TOP", card.Stat, "BOTTOM", 0, -20*TotalUIScaling)
		card.Description:SetWidth(SpecCardWidth - 30*TotalUIScaling)
		card.Description:SetJustifyH("CENTER")
		card.Description:SetText(tab.Description or "")

		-- Sample abilities (reduced from the original 4 down to Spell1-3, per request)
		card.SampleSpells = {}
		local sampleSpellIds = { tab.Spell1, tab.Spell2, tab.Spell3 }
		local sampleIconSize = 64*TotalUIScaling
		local numSamples = 0
		for _, spellId in ipairs(sampleSpellIds) do
			if spellId and spellId ~= 0 then numSamples = numSamples + 1 end
		end
		local placed = 0
		for _, spellId in ipairs(sampleSpellIds) do
			if spellId and spellId ~= 0 then
				local spellButton = CreateFrame("Button", nil, card)
				spellButton:SetSize(sampleIconSize, sampleIconSize)
				local xOffset = (placed - (numSamples - 1) / 2) * (sampleIconSize + 8*TotalUIScaling)
				spellButton:SetPoint("BOTTOM", card, "BOTTOM", xOffset, 95*TotalUIScaling)

				spellButton.Icon = spellButton:CreateTexture(nil, "ARTWORK")
				spellButton.Icon:SetAllPoints(spellButton)
				local _, _, spellIcon = GetSpellInfo(spellId)
				spellButton.Icon:SetTexture(spellIcon)
				spellButton.spellId = spellId

				spellButton:SetScript("OnEnter", function(self)
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetHyperlink("spell:"..self.spellId)
					GameTooltip:Show()
				end)
				spellButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
				spellButton:SetScript("OnUpdate", function(self)
					self.Icon:SetDesaturated(not IsSpellKnown(self.spellId))
				end)

				table.insert(card.SampleSpells, spellButton)
				placed = placed + 1
			end
		end

		-- Activate / Active button, baked into the card itself
		card.ActivateButton = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
		card.ActivateButton:SetSize(190*TotalUIScaling, 42*TotalUIScaling)
		card.ActivateButton:SetPoint("BOTTOM", card, "BOTTOM", 0, 15*TotalUIScaling)
		card.ActivateButton:SetText("Activate")
		card.ActivateButton:GetFontString():SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling, "OUTLINE")
		card.ActivateButton:SetScript("OnClick", function()
			if UnitAffectingCombat("player") then
				print("|cff00ff00[World]|r |cffff0000You can't change specialization while in combat!")
				return
			end
			local currentActive = GetActiveSpec()
			if currentActive == tab.id then
				print("Already active specialization")
				return
			end

			SelectedSpecTab = tab.id
			specPickerFrozen = true
			StaticPopup_Show("TALENTUAL_CONFIRM_SPEC_ACTIVATE", tab.name, nil, {
				onConfirm = function()
					local activeNow = GetActiveSpec()
					if activeNow == tab.id then return end -- nothing changed while the popup was open

					SuppressAutoForgetBriefly()
					for k in pairs(customTalentual.savedspecs) do
						customTalentual.savedspecs[k] = {}
					end
					delayFunction(0.05, function()
						AIO.Handle("TALENT_SERVER", "SpecializationQuery", playerClassName, player)
					end)
					local oldActive = activeNow
					if oldActive == 0 then oldActive = 1 end
					AIO.Handle("TALENT_SERVER", "ChangeSpecialization", playerClassName, oldActive, tab.id,
						customTalentual.tabInfo[oldActive].SpecSpell, tab.SpecSpell, player, CaptureBars())
					delayFunction(0.05, function()
						ActiveSpec = GetActiveSpec()
						RefreshSpecLayout()
					end)
					-- Jump straight into the talent tree for the newly activated spec,
					-- instead of leaving the player on the specialization picker.
					GoToTalentsTree(tab.id)
				end,
			})
		end)

		-- Clicking anywhere on the card selects it (drives the highlight ring)
		card:SetScript("OnClick", function(self)
			if not specPickerFrozen then
				SelectedSpecTab = tab.id
			end
		end)
		card:SetScript("OnEnter", function(self)
			if not specPickerFrozen then
				SelectedSpecTab = tab.id
			end
		end)

		card:SetScript("OnUpdate", function(self)
			local isActive = GetActiveSpec() == tab.id
			local isSelected = SelectedSpecTab == tab.id
			card.Ring:SetTexture("Interface/talentual_UI/PassiveFrame_"..(isActive and "Green" or "Gold"))
			card.Ring:SetDesaturated(not isActive and not isSelected) -- dimmed with the rest of the card

			-- Three tiers, carried entirely by the art itself now (no shade overlay):
			-- plain (desaturated/dimmed) < hovered/selected (full color) < active (full color + brighter)
			if isActive then
				card.Background:SetDesaturated(false)
				card.Icon:SetDesaturated(false)
				card.Background:SetVertexColor(1.3, 1.3, 1.3)
				card.Icon:SetVertexColor(1.3, 1.3, 1.3)
			elseif isSelected then
				card.Background:SetDesaturated(false)
				card.Icon:SetDesaturated(false)
				card.Background:SetVertexColor(1, 1, 1)
				card.Icon:SetVertexColor(1, 1, 1)
			else
				card.Background:SetDesaturated(true)
				card.Icon:SetDesaturated(true)
				card.Background:SetVertexColor(0.55, 0.55, 0.55)
				card.Icon:SetVertexColor(0.55, 0.55, 0.55)
			end

			if isActive then
				card.ActivateButton:SetText("Active")
				card.ActivateButton:Disable()
			elseif UnitAffectingCombat("player") then
				card.ActivateButton:SetText("In Combat")
				card.ActivateButton:Disable()
			else
				card.ActivateButton:SetText("Activate")
				card.ActivateButton:Enable()
			end
		end)

		specCards[tab.id] = card
		return card
	end

	-- Lays every spec card out left-to-right in the horizontal scroll strip, in fixed
	-- original tabInfo order - order never changes, including when the active spec changes.
	-- Works for any number of specs, not just 3-4.
	function RefreshSpecLayout()
		local index = 0
		for _, tab in ipairs(customTalentual.tabInfo) do
			local card = specCards[tab.id]
			if card then
				card:SetParent(tabButtonsContentFrame)
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", tabButtonsContentFrame, "TOPLEFT", index * (SpecCardWidth + SpecCardSpacing), 0)
				card:Show()
				index = index + 1
			end
		end

		tabButtonsContentFrame:SetSize(math.max(index, 1) * (SpecCardWidth + SpecCardSpacing), SpecCardHeight)
		UpdateTabButtonsScrollBarVisibility()
	end

	-- Create a text and numers to display active talentual spells
	local activeTalentualText = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	--activeTalentualText:SetPoint("TOPLEFT", 280, -30)
	activeTalentualText:SetPoint("TOP", XSize/4*TotalUIScaling, 0*TotalUIScaling)
	activeTalentualText:SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling)
	--activeTalentualText:SetText("Unspent Specialization Talent Points: ")
	activeTalentualText:SetText("Specialization Talens: ")

	local activeTalentualNumber = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	activeTalentualNumber:SetPoint("TOP", activeTalentualText, "BOTTOM", 0, 0)
	activeTalentualNumber:SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling)

	local activeTalentualClassText = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	--activeTalentualClassText:SetPoint("TOPLEFT", 20, -30)
	activeTalentualClassText:SetPoint("TOP", -XSize/4*TotalUIScaling, 0*TotalUIScaling)
	activeTalentualClassText:SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling)
	--activeTalentualClassText:SetText("Unspent Class Talent Points: ")

	activeTalentualClassText:SetText(playerclassnames[playerClass].." Talents: ")
	--activeTalentualClassText:SetText("Class Talents: ")

	local activeTalentualClassNumber = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	activeTalentualClassNumber:SetPoint("TOP", activeTalentualClassText, "BOTTOM", 0, 0)
	activeTalentualClassNumber:SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling)

	local activeTalentualHeroText = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	activeTalentualHeroText:SetPoint("TOP", 0, -30*TotalUIScaling)
	activeTalentualHeroText:SetText("Unspent Heroic Talent Points: ")

	local activeTalentualHeroNumber = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	activeTalentualHeroNumber:SetPoint("TOPLEFT", activeTalentualHeroText, "TOPRIGHT", 0, 0) 

--	local activeTalentualTierText = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
--	activeTalentualTierText:SetPoint("TOP", 0*TotalUIScaling, 0*TotalUIScaling)
--	activeTalentualTierText:SetText("Unspent Tier points: ")
--	local activeTalentualTierNumber = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
--	activeTalentualTierNumber:SetPoint("TOPLEFT", activeTalentualHeroText, "TOPRIGHT", 0, 0)


	if ClassTalentsOn == 0 then
		activeTalentualClassText:Hide()
		activeTalentualClassNumber:Hide()
	end
	if SpecTalentsOn == 0 then
		activeTalentualText:Hide()
		activeTalentualNumber:Hide()
	end
	if HeroTalentActive == 0 then
		activeTalentualHeroText:Hide()
		activeTalentualHeroNumber:Hide()
	end

--	if TierTalentsActire == 0 then
--		activeTalentualTierText:Hide()
--		activeTalentualTierNumber:Hide()
--	end

	--  show the text on how many is active.
	local function activeTalentualSpells()
		ActiveSpec = GetActiveSpec()
		talentsremaining = updatetalentpoints()
		HeroTalentsRemaining = HeroTalentPoints
		ClassTalentsRemaining = ClassTalentsPoints
		
--		Tier1Remaining = Tier1 
--		Tier2Remaining = Tier2
--		Tier3Remaining = Tier3
--		Tier4Remaining = Tier4
--		Tier5Remaining = Tier5
--		Tier6Remaining = Tier6		
		
		local count = 0
		local countHeroic = 0
		local countClass = 0
		
--		local CountT1	 = 0
--		local CountT2	 = 0
--		local CountT3	 = 0
--		local CountT4	 = 0
--		local CountT5	 = 0
--		local CountT6	 = 0	
		
		for k, v in pairs(customTalentual.talentualSpells) do
			for numSpells, spell in pairs(v) do
				if spell.TT ~= "BS" and spell.TT ~= "free" then
					if spell.spec == ActiveSpec then
						if IsSpellKnown(spell.id) then
							if spell.TT == "spec" then
								count = count + 1
							elseif spell.TT == "class" then
								countClass = countClass + 1
							elseif spell.TT == "hero" then
								countHeroic = countHeroic + 1
--							elseif spell.TT == "T1" then
--								CountT1 = CountT1 + 1
--							elseif spel1.TT == "T2" then
--								CountT2 = CountT2 + 1
--							elseif spell.TT == "T3" then
--								CountT3 = CountT3 + 1
--							elseif spell.TT == "T4" then
--								CountT4 = CountT4 + 1
--							elseif spell.TT == "T5" then
--								CountT5 = CountT5 + 1
--							elseif spell.TT == "T6" then
--								CountT6 = CountT6 + 1							   
							end
						elseif spell.TalentType == "rank" and IsSpellKnown(spell.id2) then
							if spell.TT == "spec" then
								count = count + 2
							elseif spell.TT == "class" then
								countClass = countClass + 2
--							elseif spell.TT == "T1" then
--								CountT1 = CountT1 + 2
--							elseif spell.TT == "T2" then
--								CountT2 = CountT2 + 2
--							elseif spell.TT == "T3" then
--								CountT3 = CountT3 + 2
--							elseif spell.TT == "T4" then
--								CountT4 = CountT4 + 2
--							elseif spell.TT == "T5" then
--								CountT5 = CountT5 + 2
--							elseif spell.TT == "T6" then
--								CountT6 = CountT6 + 2						
							end
						elseif spell.TalentType == "rank" and spell.id3 > 0 and IsSpellKnown(spell.id3) then
							if spell.TT == "spec" then
								count = count + 3
							elseif spell.TT == "class" then
								countClass = countClass + 3
--							elseif spell.TT == "T1" then
--								CountT1 = CountT1 + 3
--							elseif spell.TT == "T2" then
--								CountT2 = CountT2 + 3
--							elseif spell.TT == "T3" then
--								CountT3 = CountT3 + 3
--							elseif spell.TT == "T4" then
--								CountT4 = CountT4 + 3
--							elseif spell.TT == "T5" then
--								CountT5 = CountT5 + 3
--							elseif spell.TT == "T6" then
--								CountT6 = CountT6 + 3							
							end				
						elseif spell.TalentType == "rank" and spell.id4 > 0 and IsSpellKnown(spell.id4) then
							if spell.TT == "spec" then
								count = count + 4
							elseif spell.TT == "class" then
								countClass = countClass + 4
--							elseif spell.TT == "T1" then
--								CountT1 = CountT1 + 4
--							elseif spell.TT == "T2" then
--								CountT2 = CountT2 + 4
--							elseif spell.TT == "T3" then
--								CountT3 = CountT3 + 4
--							elseif spell.TT == "T4" then
--								CountT4 = CountT4 + 4
--							elseif spell.TT == "T5" then
--								CountT5 = CountT5 + 4
--							elseif spell.TT == "T6" then
--								CountT6 = CountT6 + 4							
							end				
						elseif spell.TalentType == "rank" and spell.id5 > 0 and IsSpellKnown(spell.id5) then
							if spell.TT == "spec" then
								count = count + 5
							elseif spell.TT == "class" then
								countClass = countClass + 5
--							elseif spell.TT == "T1" then
--								CountT1 = CountT1 + 5
--							elseif spell.TT == "T2" then
--								CountT2 = CountT2 + 5
--							elseif spell.TT == "T3" then
--								CountT3 = CountT3 + 5
--							elseif spell.TT == "T4" then
--								CountT4 = CountT4 + 5
--							elseif spell.TT == "T5" then
--								CountT5 = CountT5 + 5
--							elseif spell.TT == "T6" then
--								CountT6 = CountT6 + 5							
							end				
						elseif spell.TalentType == "choice" and SlotCost(spell) > 0 then
							if spell.TT == "spec" then
								count = count + 1
							elseif spell.TT == "class" then
								countClass = countClass + 1
							elseif spell.TT == "hero" then
								countHeroic = countHeroic + 1
--							elseif spell.TT == "T1" then
--								CountT1 = CountT1 + 1
--							elseif spel1.TT == "T2" then
--								CountT2 = CountT2 + 1
--							elseif spell.TT == "T3" then
--								CountT3 = CountT3 + 1
--							elseif spell.TT == "T4" then
--								CountT4 = CountT4 + 1
--							elseif spell.TT == "T5" then
--								CountT5 = CountT5 + 1
--							elseif spell.TT == "T6" then
--								CountT6 = CountT6 + 1					
							end
						end
					end
				end
			end
		end
		ClassTalentsRemaining = ClassTalentsRemaining -countClass
		local affinity, spec = GetActiveAffinity(), GetActiveSpecId()
		local slots = affinity and spec and customTalentual.affinityTrees[affinity.id..":"..spec]
		customTalentual.affinityPoints = 0
		for _, slot in ipairs(slots or {}) do
			customTalentual.affinityPoints = customTalentual.affinityPoints + SlotCost(slot)
		end
		talentsremaining = talentsremaining - count - customTalentual.affinityPoints
		HeroTalentsRemaining = HeroTalentsRemaining - countHeroic

--		Tier1Remaining = Tier1Remaining - CountT1
--		Tier2Remaining = Tier2Remaining - CountT2
--		Tier3Remaining = Tier3Remaining - CountT3
--		Tier4Remaining = Tier4Remaining - CountT4
--		Tier5Remaining = Tier5Remaining - CountT5
--		Tier6Remaining = Tier6Remaining - CountT6	

	--    activeTalentualNumber:SetText(talentsremaining)
		activeTalentualNumber:SetText((updatetalentpoints() - talentsremaining).." / ".. updatetalentpoints())
		--if HeroTalentActive == 1 then	
			activeTalentualHeroNumber:SetText(HeroTalentsRemaining)
		--end
		activeTalentualClassNumber:SetText((ClassTalentsPoints - ClassTalentsRemaining).." / ".. ClassTalentsPoints)
		
		--if TierTalentsActire == 1 then
--			activeTalentualTierNumber:SetText((Tier1 - Tier1Remaining).." / ".. Tier1 .. " " .. (Tier2 - Tier2Remaining).." / ".. Tier2 .. " " ..(Tier3 - Tier3Remaining).." / ".. Tier3 .. " " ..(Tier4 - Tier4Remaining).." / ".. Tier4 .. " " ..(Tier5 - Tier5Remaining).." / ".. Tier5 .. " " ..(Tier6 - Tier6Remaining).." / ".. Tier6 .. " ")
		--end
	end
	-- QUI CI ANDAVA LA FUNZIONE DI UPDATE DELLA MAIN FRAME

	-- -- Button for the spells it create

	-- Single-texture talent arrow system.
	-- Instead of 8 (or 16, counting the "long" diagonal variants) separate art assets,
	-- one arrow texture (pointing "up" by default) is reused for every direction by
	-- rotating it and resizing it lengthwise depending on the connection length.
	
	local ARROW_INFO = {
						["0"] = {texture = "Interface/Talentual_UI/ArrowVert1x1",
								OffsetX = 0,
								OffsetY = 0,
								},	
						["N"] = {texture = "Interface/Talentual_UI/ArrowVert1x1",
								OffsetX = 0,
								OffsetY = 0.5,
								},
						["NN"] = {texture = "Interface/Talentual_UI/ArrowVert1x2",
								OffsetX = 0,
								OffsetY = 0.5,
								},
						["NE"] = {texture = "Interface/Talentual_UI/ArrowDiagS1x1",
								OffsetX = 0.5,
								OffsetY = 0.5,
								},
							["NNEE"] = {texture = "Interface/Talentual_UI/ArrowDiagS2x2",
								OffsetX = 0.5,
								OffsetY = 0.5,
								},
						["NNE"] = {texture = "Interface/Talentual_UI/ArrowDiagS1x2",
								OffsetX = 0.5,
								OffsetY = 0.5,
								},
						["NEE"] = {texture = "Interface/Talentual_UI/ArrowDiagS2x1",
								OffsetX = 0.5,
								OffsetY = 0.5,

								},
						["E"] = {texture = "Interface/Talentual_UI/ArrowHor1x1",
								OffsetX = 0.5,
								OffsetY = 0,
								},
						["EE"] = {texture = "Interface/Talentual_UI/ArrowHor2x1",
								OffsetX = 0.5,
								OffsetY = 0,
								},
						["SE"] = {texture = "Interface/Talentual_UI/ArrowDiagD1x1",
								OffsetX = 0.5,
								OffsetY = -0.5,
								},
						["SSEE"] = {texture = "Interface/Talentual_UI/ArrowDiagD2x2",
								OffsetX = 0.5,
								OffsetY = -0.5,
								},
						["SSE"] = {texture = "Interface/Talentual_UI/ArrowDiagD1x2",
								OffsetX = 0.5,
								OffsetY = -0.5,
								},
						["SEE"] = {texture = "Interface/Talentual_UI/ArrowDiagD2x1",
								OffsetX = 0.5,
								OffsetY = -0.5,

								},
						["S"] = {texture = "Interface/Talentual_UI/ArrowVert1x1",
								OffsetX = 0,
								OffsetY = -0.5,
								},
						["SS"] = {texture = "Interface/Talentual_UI/ArrowVert1x2",
								OffsetX = 0,
								OffsetY = -0.5,
								},
						["SW"] = {texture = "Interface/Talentual_UI/ArrowDiagS1x1",
								OffsetX = -0.5,
								OffsetY = -0.5,
								},
						["SSWW"] = {texture = "Interface/Talentual_UI/ArrowDiagS2x2",
								OffsetX = -0.5,
								OffsetY = -0.5,
								},
						["SSW"] = {texture = "Interface/Talentual_UI/ArrowDiagS1x2",
								OffsetX = -0.5,
								OffsetY = -0.5,
								},
						["SWW"] = {texture = "Interface/Talentual_UI/ArrowDiagS2x1",
								OffsetX = -0.5,
								OffsetY = -0.5,

								},
						["W"] = {texture = "Interface/Talentual_UI/ArrowHor1x1",
								OffsetX = -0.5,
								OffsetY = 0,
								},
						["WW"] = {texture = "Interface/Talentual_UI/ArrowHor2x1",
								OffsetX = -0.5,
								OffsetY = 0,
								},
						["NW"] = {texture = "Interface/Talentual_UI/ArrowDiagD1x1",
								OffsetX = -0.5,
								OffsetY = 0.5,
								},
						["NNWW"] = {texture = "Interface/Talentual_UI/ArrowDiagD2x2",
								OffsetX = -0.5,
								OffsetY = 0.5,
								},
						["NNW"] = {texture = "Interface/Talentual_UI/ArrowDiagD1x2",
								OffsetX = -0.5,
								OffsetY = 0.5,
								},
						["NWW"] = {texture = "Interface/Talentual_UI/ArrowDiagD2x1",
								OffsetX = -0.5,
								OffsetY = 0.5,

								
								}
						}
	

																			
	local ARROW_SIZE_MULTIPLIER = {	["Interface/Talentual_UI/ArrowVert1x1"] = 	{	["Hor"] = 1,
																					["Vert"] = 1,
																				},
									["Interface/Talentual_UI/ArrowVert1x2"] = 	{	["Hor"] = 1,
																					["Vert"] = 2,
																				},
									["Interface/Talentual_UI/ArrowHor1x1"] = 	{	["Hor"] = 1,
																					["Vert"] = 1,
																				},
									["Interface/Talentual_UI/ArrowHor2x1"] = 	{	["Hor"] = 2,
																					["Vert"] = 1,
																				},		
									["Interface/Talentual_UI/ArrowDiagD1x1"] = {	["Hor"] = 1,
																					["Vert"] = 1,
																				},
									["Interface/Talentual_UI/ArrowDiagD2x2"] = {	["Hor"] = 2,
																					["Vert"] = 2,
																				},
									["Interface/Talentual_UI/ArrowDiagS1x1"] = {	["Hor"] = 1,
																					["Vert"] = 1,
																				},
									["Interface/Talentual_UI/ArrowDiagS2x2"] = {	["Hor"] = 2,
																					["Vert"] = 2,
																				},
									["Interface/Talentual_UI/ArrowDiagD1x2"] = {	["Hor"] = 1,
																					["Vert"] = 2,
																				},
									["Interface/Talentual_UI/ArrowDiagD2x1"] = {	["Hor"] = 2,
																					["Vert"] = 1,
																				},
									["Interface/Talentual_UI/ArrowDiagS1x2"] = {	["Hor"] = 1,
																					["Vert"] = 2,
																				},
									["Interface/Talentual_UI/ArrowDiagS2x1"] = {	["Hor"] = 2,
																					["Vert"] = 1,
																				},																				
								}

	local function CreateTalentArrow(self, iconTexture, dirKey, sizemultiplier, TotalUIScaling)

		local texture = "Interface/Talentual_UI/ArrowVert1x1"
		local arrow = self:CreateTexture(nil, "BACKGROUND")
		local ArrowX = 64 * sizemultiplier * TotalUIScaling
		local ArrowY = 64 * sizemultiplier * TotalUIScaling

		texture = ARROW_INFO[dirKey].texture
		arrow:SetTexture(texture)		
		
		ArrowX = ArrowX * ARROW_SIZE_MULTIPLIER[texture]["Hor"]
		ArrowY = ArrowY * ARROW_SIZE_MULTIPLIER[texture]["Vert"]
		DirectionX = ARROW_INFO[dirKey].OffsetX
		DirectionY = ARROW_INFO[dirKey].OffsetY

		arrow:SetWidth(ArrowX)
		arrow:SetHeight(ArrowY)

		arrow:ClearAllPoints()
		arrow:SetPoint("CENTER", iconTexture, "CENTER", ArrowX*DirectionX, ArrowY*DirectionY)
		if dirKey == "0" then
			arrow:SetAlpha(0)
		end

		return arrow
	end

	local function createItemButtonTalent(parent, index, id, text, icon, onClick, row, column, requiredT1, requiredT2, requiredT3, requiredT4, requiredT5, requiredT6, requiredT7, requiredT8, requiredT9, catId, TT, Arrow1, Arrow2, Arrow3, Arrow4, Arrow5, Arrow6, Arrow7, Arrow8, Arrow9, buttontype, id2, MinReqTal, MinReqLvl, MinReqSpe, id3, id4, id5, affinitySlot, affinitySlots)

		local sizemultiplier = 1
		local learnable = false
		local button = CreateFrame("Button", nil, parent)
		local isActive
		local numColumns = 32
		local xIndex = (column ) % numColumns
		local yIndex = row - 1
		local xOffset = xIndex * 65*sizemultiplier*TotalUIScaling -20*TotalUIScaling
		local yOffset = - yIndex * 65*sizemultiplier*TotalUIScaling - 100*TotalUIScaling
		local iconTexture = button:CreateTexture(nil, "ARTWORK")
		local iconTextureChoice2 = button:CreateTexture(nil, "ARTWORK")
		local iconTextureChoice3 = button:CreateTexture(nil, "ARTWORK")
		local _, _, iconTexture2 = GetSpellInfo(id2)
		local TierTalent = false

		
		iconTextureChoice2:Hide()
		iconTextureChoice3:Hide()		
		local maxrank = 0
		if id5 > 0 then
			maxrank = 5
		elseif id4 > 0 then
			maxrank = 4
		elseif id3 > 0 then
			maxrank = 3
		else
			maxrank = 2
		end

	--	if TT == "Key" then
		if buttontype == "Key" then
			button:SetSize(70*sizemultiplier*TotalUIScaling, 70*sizemultiplier*TotalUIScaling)
			xOffset = xOffset - 19*TotalUIScaling
			yOffset = yOffset + 17*TotalUIScaling
			iconTexture:SetSize(80*sizemultiplier*TotalUIScaling, 80*sizemultiplier*TotalUIScaling)
			iconTextureChoice2:SetSize(80*sizemultiplier*TotalUIScaling, 80*sizemultiplier*TotalUIScaling)	
			iconTextureChoice3:SetSize(80*sizemultiplier*TotalUIScaling, 80*sizemultiplier*TotalUIScaling)			
		elseif buttontype == "Key2" then
			button:SetSize(70*sizemultiplier*TotalUIScaling, 70*sizemultiplier*TotalUIScaling)
			xOffset = xOffset - 19
			yOffset = yOffset + 17
			iconTexture:SetSize(70*sizemultiplier*1.5*TotalUIScaling, 70*sizemultiplier*1.5*TotalUIScaling)	
			iconTextureChoice2:SetSize(70*sizemultiplier*1.5*TotalUIScaling, 70*sizemultiplier*1.5*TotalUIScaling)				
			iconTextureChoice3:SetSize(70*sizemultiplier*1.5*TotalUIScaling, 70*sizemultiplier*1.5*TotalUIScaling)
		else
			button:SetSize(45*sizemultiplier*TotalUIScaling, 45*sizemultiplier*TotalUIScaling)
			iconTexture:SetSize(40*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)
			iconTextureChoice2:SetSize(40*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)			
			iconTextureChoice3:SetSize(40*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)
		end
		button:EnableMouse(true)

		button:SetPoint("TOPLEFT", xOffset + 10*TotalUIScaling, yOffset)
		iconTexture:SetTexture(icon)
		iconTexture:SetPoint("CENTER", 0, 0)
		iconTextureChoice2:SetTexture("Interface/icons/inv_7xp_inscription_talenttome01")		
		iconTextureChoice2:SetPoint("CENTER",0, 0)	
		iconTextureChoice3:SetTexture("Interface/icons/inv_7xp_inscription_talenttome01")		
		iconTextureChoice3:SetPoint("CENTER",0, 0)	
		iconTextureChoice3:SetTexCoord(0,0.5,0,1)
		iconTextureChoice2:SetTexCoord(0.5,1,0,1)
		if buttontype == "Key2" then
			SetPortraitToTexture(iconTexture,icon)
		end
		
		if TierTalent == true then
			button.Name = button:CreateFontString()
			button.Name:SetPoint("LEFT", button, "RIGHT", 0, 0)
			button.Name:SetFont("Fonts\\FRIZQT__.TTF", 15*TotalUIScaling)
			button.Name:SetShadowOffset(1, -1)
			button.Name:SetText("DUMMY")
		end

		local costLabel = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		costLabel:SetText(cost)

		button:SetScript("OnEnter", function(self)
		local success, result = pcall(function()
			itemTooltip:SetOwner(self, "ANCHOR_TOP")
			if buttontype == "choice" then
				itemTooltip:SetOwner(self, "ANCHOR_NONE")
				itemTooltip:SetPoint("RIGHT", self, "LEFT", -40, -0)		
			end

			if buttontype == "rank" then
				if IsSpellKnown(id2) then
					itemTooltip:SetHyperlink("spell:" .. id2)
					itemTooltip:AddLine("Rank 2", 1, 1, 0)
					itemTooltip:AddLine("This spell is active", 0, 1, 0)
					if LearnRank(id2, id3, TT) and id3 > 0 then
						itemTooltip:AddLine("Left click to learn Rank 3", 1, 1, 1)
					end
				elseif id3 > 0 and IsSpellKnown(id3)then
					itemTooltip:SetHyperlink("spell:" .. id3)
					itemTooltip:AddLine("Rank 3", 1, 1, 0)
					itemTooltip:AddLine("This spell is active", 0, 1, 0)			
					if LearnRank(id3, id4, TT) and id4 > 0 then
						itemTooltip:AddLine("Left click to learn Rank 4", 1, 1, 1)
					end
				elseif id4 > 0 and IsSpellKnown(id4) then
					itemTooltip:SetHyperlink("spell:" .. id4)
					itemTooltip:AddLine("Rank 4", 1, 1, 0)
					itemTooltip:AddLine("This spell is active", 0, 1, 0)						
					if LearnRank(id4, id5, TT) and id5 > 0 then
						itemTooltip:AddLine("Left click to learn Rank 5", 1, 1, 1)
					end
				elseif id5 > 0 and IsSpellKnown(id5) then			
					itemTooltip:SetHyperlink("spell:" .. id5)
					itemTooltip:AddLine("Rank 5", 1, 1, 0)
					itemTooltip:AddLine("This spell is active", 0, 1, 0)
				else
					itemTooltip:SetHyperlink("spell:" .. id)
					itemTooltip:AddLine("Rank 1", 1, 1, 0)
					if IsSpellKnown(id) then
						itemTooltip:AddLine("This spell is active", 0, 1, 0)
						if LearnRank(id, id2, TT) then
							itemTooltip:AddLine("Left click to learn Rank 2", 1, 1, 1)
						end
					else
						itemTooltip:AddLine("This spell is not active", 1, 0, 0)
						if learnable == true then
							itemTooltip:AddLine("Left click to learn", 1, 1, 1)
						end
					end
				end
			elseif buttontype == "choice" then
				local chosen
				for _, optionId in ipairs({ id, id2, id3, id4, id5 }) do
					if optionId > 0 and IsSpellKnown(optionId) then chosen = optionId end
				end
				if chosen then
					itemTooltip:SetHyperlink("spell:" .. chosen)
					itemTooltip:AddLine("This spell is active", 0, 1, 0)
					itemTooltip:AddLine("Left click to change", 1, 1, 1)
				else
					itemTooltip:AddLine("Choose one:", 0, 1, 0)
					for _, optionId in ipairs({ id, id2, id3, id4, id5 }) do
						if optionId > 0 then
							local name, kind, description = SpellText(optionId)
							itemTooltip:AddLine(" ")
							itemTooltip:AddLine(name, 1, 1, 1)
							itemTooltip:AddLine(kind, 0.5, 0.5, 0.5)
							if description ~= "" then itemTooltip:AddLine(description, 1, 0.82, 0, true) end
						end
					end
					if learnable == true then
						itemTooltip:AddLine(" ")
						itemTooltip:AddLine("Left click to choose", 1, 1, 1)
					end
				end
			else
				itemTooltip:SetHyperlink("spell:" .. id)
				if self.active then
					itemTooltip:AddLine("This spell is active", 0, 1, 0)
				else
					itemTooltip:AddLine("This spell is not active", 1, 0, 0)
					if learnable == true then
						itemTooltip:AddLine("Left click to learn", 1, 1, 1)
					end
				end
	--			
			end
			local needed = self.pointsNeeded or 0
			if needed > 0 and not self.active then
				local tree = (TT == "class" and "class") or (TT == "affinity" and "affinity") or "specialization or affinity"
				itemTooltip:AddLine("Spend "..needed.." more "..(needed == 1 and "point" or "points").." in the "..tree.." tree to unlock", 1, 0.1, 0.1, true)
			end
			itemTooltip:Show()
		end)
		if not success then
			print("Error: " .. result)
		end
		end)

		button:SetScript("OnLeave", function() 
			itemTooltip:Hide() 
			itemTooltip2:Hide()
		end)

		local function OnTalentClick(self, button, confirmed)
			if UnitAffectingCombat("player") then
				print("|cff00ff00[World]|r |cffff0000You can't change talents while in combat!")
				return
			end
			-- unlearning asks first; the confirmation calls back with confirmed = true
			if button == "RightButton" and not confirmed then
				local known
				for _, spellId in ipairs({ id, id2, id3, id4, id5 }) do
					if spellId > 0 and IsSpellKnown(spellId) then known = spellId end
				end
				if known and TT ~= "BS" then
					local question = (buttontype == "rank" and "Remove one rank of " or "Unlearn ")..(GetSpellInfo(known) or "this talent").."?"
					StaticPopup_Show("TALENTUAL_CONFIRM_UNLEARN", question.."\nTalents that depend on it may be unlearned too.", nil, {
						onConfirm = function()
							if self:IsVisible() then OnTalentClick(self, "RightButton", true) end
						end,
					})
				end
				return
			end
			-- choice talents open the popup with both options
			if button == "LeftButton" and buttontype == "choice" then
				if learnable or self.active then
					local options = {}
					for _, optionId in ipairs({ id, id2, id3, id4, id5 }) do
						if optionId > 0 then options[#options + 1] = optionId end
					end
					ShowChoicePopup(self, options, function(chosen)
						if UnitAffectingCombat("player") then
							print("|cff00ff00[World]|r |cffff0000You can't change talents while in combat!")
							return
						end
						if IsSpellKnown(chosen) then return end
						if affinitySlot then
							Stage("affinityLearn", affinitySlot, chosen)
						else
							Stage("choice", options, chosen)
						end
					end)
				end
				return
			end
					-- Determine the category of the spell
			local categoryId = catId
			if affinitySlot then
				if tostring(button) == "LeftButton" and learnable then
					local choice
					if buttontype == "choice" then
						choice = IsSpellKnown(id) and id2 or id
					end
					Stage("affinityLearn", affinitySlot, choice)
				elseif tostring(button) == "RightButton" and SlotCost(affinitySlot) > 0 then
					Stage("affinityRemove", affinitySlot)
				end
				delayFunction(0.05, function()
					if self:IsMouseOver() then self:GetScript("OnEnter")(self) end
				end)
				return
			end
					-- Initialize a variable to keep track of the maximum number of active spells
			local maxActive = 0
			if tostring(button) == "LeftButton" then
				if learnable == true then
							-- Check if the talentual spell is currently active
					if not self.active then
							-- Activate the talentual spell and set the active flag to true
						if buttontype == "rank" then
							if IsSpellKnown(id) then
								Stage("learn", id2)
								Stage("unlearn", id)
							elseif id3 > 0 and IsSpellKnown(id2) then
								Stage("learn", id3)
								Stage("unlearn", id2)							
							elseif id4 > 0 and IsSpellKnown(id3) then
								Stage("learn", id4)
								Stage("unlearn", id3)							
							elseif id5 > 0 and IsSpellKnown(id4) then
								Stage("learn", id5)
								Stage("unlearn", id4)							
							else
								Stage("learn", id)
							end
						elseif TT == "BS" then 
						elseif buttontype == "spell" or buttontype == "passive" then
							Stage("learn", id)
							if id2 > 0 then
								Stage("learn", id2)
								if id3 > 0 then
									Stage("learn", id3)
									if id4 > 0 then
										Stage("learn", id4)
										if id5 > 0 then
											Stage("learn", id5)
										end
									end
								end
							end
						else
							Stage("learn", id)
						end
						self.active = true
					else
						if buttontype == "choice" then
							if IsSpellKnown(id) then
								Stage("swap", id2, id)
							elseif IsSpellKnown(id2) then
								Stage("swap", id, id2)
							end
						end
					end
				end
			elseif tostring(button) == "RightButton" then
				if self.active then
								-- Deactivate the current talentual spell and set the active flag to false
					if buttontype == "rank" then		
						if IsSpellKnown(id2) then
							Stage("learn", id)
							Stage("unlearn", id2)
						end
						if id3 > 0 and IsSpellKnown(id3) then
							Stage("learn", id2)
							Stage("unlearn", id3)					
						end
						if id4 > 0 and  IsSpellKnown(id4) then
							Stage("learn", id3)
							Stage("unlearn", id4)					
						end	
						if id5 > 0 and  IsSpellKnown(id5) then
							Stage("learn", id4)
							Stage("unlearn", id5)					
						end					
					elseif TT == "BS" then
					elseif buttontype == "spell" or buttontype == "passive" then
						if IsSpellKnown(id) then
							Stage("unlearn", id)
						end
						if id2 > 0 and IsSpellKnown(id2) then
							Stage("unlearn", id2)
							if id3 > 0 and IsSpellKnown(id3) then
								Stage("unlearn", id3)
								if id4 > 0 and IsSpellKnown(id4) then
									Stage("unlearn", id4)
									if id5 > 0 and IsSpellKnown(id5) then
										Stage("unlearn", id5)
									end
								end
							end
						end
					else
						if IsSpellKnown(id) then
							Stage("unlearn", id)
						end
						if id2 > 0 then
							if IsSpellKnown(id2) then
								Stage("unlearn", id2)
							end
						end
					end
					self.active = false
				else
					if buttontype == "rank" and IsSpellKnown(id) then
						Stage("unlearn", id)
					end
					if id2 > 0 and IsSpellKnown(id2) then
						Stage("learn", id)
						Stage("unlearn", id2)
					end
					if id3 > 0 and IsSpellKnown(id3) then
						Stage("learn", id2)
						Stage("unlearn", id3)					
					end
					if id4 > 0 and  IsSpellKnown(id4) then
						Stage("learn", id3)
						Stage("unlearn", id4)					
					end				
				end

			end
			delayFunction(0.05, function()
				if self:IsMouseOver() then self:GetScript("OnEnter")(self) end
			end)
		end
		button:SetScript("OnMouseUp", OnTalentClick)

		button:SetScript("OnUpdate", function(self, elapsed, ...)	

			self.active = false
			isActive = IsSpellKnown(id)
			if buttontype == "rank" then
				if maxrank == 5 then
					isActive = IsSpellKnown(id5)
				elseif	maxrank == 4 then
					isActive = IsSpellKnown(id4)
				elseif	maxrank == 3 then
					isActive = IsSpellKnown(id3)
				else
					isActive = IsSpellKnown(id2)
				end
				
			end
			if buttontype == "choice" then
				isActive = SlotCost({ id = id, id2 = id2, id3 = id3, id4 = id4, id5 = id5, TalentType = "choice" }) > 0
			end
			
			local check = false
			local talentpointsused = 0
			local talentsrequired = 0
			local parenttalents = 0
--			local firstrowtocheck = 3
--			local secondrowtocheck = 7
--			local requiredtalentsfirst = MinReqTal
--			local requiredtalentssecond = MinReqTal
			
--			local firstlimittalents = 0
--			local secondlimittalents = 0
			local buttonscale = 1.05
			if TT == "class" or TT == "spec" or TT == "affinity" then	--aggiungo il controllo delle righe del talento questo è per il tipo sdi talento class o spec
				talentsrequired = MinReqTal

--				for j, riga in ipairs(customTalentual.talentualSpells[catId]) do			--vado a mettere unciclo che controlla tutte le righe della tabella dei talenti
----print("riga che viene misurata " ..riga.row)
--					if riga.id > 0 and IsSpellKnown(riga.id) and riga.TT == TT then							--aggiunto controllo per vedere se il tipo di talent tree è lo steso del talento da verificare
--							talentpointsused = talentpointsused + 1
--							if riga.row <= firstrowtocheck then
--								firstlimittalents = firstlimittalents + 1
--							end
--							if riga.row <= secondrowtocheck then
--								secondlimittalents = secondlimittalents + 1
--							end
--					elseif riga.id2 > 0 and IsSpellKnown(riga.id2) and riga.TT == TT then			
--							if riga.TalentType == "choice" then
--								talentpointsused = talentpointsused + 1
--								if riga.row <= firstrowtocheck then
--									firstlimittalents = firstlimittalents + 1
--								end
--								if riga.row <= secondrowtocheck then
--									secondlimittalents = secondlimittalents + 1
--								end
--							else
--								talentpointsused = talentpointsused + 2
--								if riga.row <= firstrowtocheck then
--									firstlimittalents = firstlimittalents + 2
--								end
--								if riga.row <= secondrowtocheck then
--									secondlimittalents = secondlimittalents + 2
--								end
--							end
--	--					end	
--					elseif riga.id3 > 0 and IsSpellKnown(riga.id3) and riga.TT == TT then
--						talentpointsused = talentpointsused + 3
--								if riga.row <= firstrowtocheck then
--									firstlimittalents = firstlimittalents + 3
--								end
--								if riga.row <= secondrowtocheck then
--									secondlimittalents = secondlimittalents + 3
--								end						
--					elseif riga.id4 > 0 and IsSpellKnown(riga.id4) and riga.TT == TT then
--						talentpointsused = talentpointsused + 4
--								if riga.row <= firstrowtocheck then
--									firstlimittalents = firstlimittalents + 4
--								end
--								if riga.row <= secondrowtocheck then
--									secondlimittalents = secondlimittalents + 4
--								end						
--					elseif riga.id5 > 0 and IsSpellKnown(riga.id5) and riga.TT == TT then 
--						talentpointsused = talentpointsused + 5
--								if riga.row <= firstrowtocheck then
--									firstlimittalents = firstlimittalents + 5
--								end
--								if riga.row <= secondrowtocheck then
--									secondlimittalents = secondlimittalents + 5
--								end						
--					end		
--				end
--			end
--
--			if row > secondrowtocheck then
--				talentpointsused = secondlimittalents
--			elseif row > firstrowtocheck then
--				talentpointsused = firstlimittalents
--			end
				for j, riga in ipairs(affinitySlots or customTalentual.talentualSpells[catId]) do
					if riga.TT == TT and riga.MinReqTal < MinReqTal then
						talentpointsused = talentpointsused + SlotCost(riga)
					end
				end
							end


			if TT == "spec" then
				talentpointsused = talentpointsused + customTalentual.affinityPoints
			end
			
			-- points still missing for this talent's own threshold (shown in its tooltip)
			self.pointsNeeded = math.max(0, talentsrequired - talentpointsused)
			
			if talentpointsused >= talentsrequired then	--se i punti talento usati sono minori di quelli richiesti
				check = true
			end
			
			if  requiredT1 > 0 then
				if CheckIfTalentIsKnown(requiredT1) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT2 > 0 then
				if CheckIfTalentIsKnown(requiredT2) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT3 > 0 then
				if CheckIfTalentIsKnown(requiredT3) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT4 > 0 then
				if CheckIfTalentIsKnown(requiredT4) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT5 > 0 then
				if CheckIfTalentIsKnown(requiredT5) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT6 > 0 then
				if CheckIfTalentIsKnown(requiredT6) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT7 > 0 then
				if CheckIfTalentIsKnown(requiredT7) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT8 > 0 then
				if CheckIfTalentIsKnown(requiredT8) then
					parenttalents = parenttalents+ 1
				end
			end
			if  requiredT9 > 0 then
				if CheckIfTalentIsKnown(requiredT9) then
					parenttalents = parenttalents+ 1
				end
			end
			
			-- NOTE: Do NOT add the current talent's own rank cost to talentsrequired here.
			-- The loop above (ipairs over talentualSpells[catId]) already counts every
			-- learned spell — including this talent itself — into talentpointsused /
			-- firstlimittalents / secondlimittalents.  Adding the self-cost here used to
			-- inflate talentsrequired by 1–5 extra points, causing the check
			--   talentpointsused >= talentsrequired
			-- to fail by exactly that margin (e.g. 8 spent but required became 9)
			-- and triggering an immediate auto-forget on learn.
	--		if TT == "Hero" or TT == "Key" then	--talenti principali heroic e chiave per heroic non hanno requisiti
	--			talentsrequired = 0
	--		end
			
			
--if id == 90062 then
--	print("ci sono passato " ..id)
--	print("talentsrequired " ..talentsrequired)
--	print("talentpointsused " ..talentpointsused)
--	print("secondlimittalents " ..secondlimittalents)
--	print("firstlimittalents " ..firstlimittalents)
--end
			if (requiredT1 + requiredT2 + requiredT3 + requiredT4+ requiredT5+ requiredT6 + requiredT7 + requiredT8 + requiredT9) == 0 then	--se non ci sono prerequisiti di talenti
				check = (check and true)
			elseif parenttalents >= MinReqSpe then		--se almeno uno dei talenti parenti è presente
				check = (check and true)
			else
				check = false
			end
			if playerLevel >= MinReqLvl then
				check = (check and true)
			else
				check = false
			end
			
			
			
			learnable = check
			self.active = isActive
			if buttontype == "rank" then
				if not self.Rank then
					self.Rank = self:CreateFontString(nil, "OVERLAY", GameFontNormal)
					self.Rank:SetFont("Fonts\\FRIZQT__.TTF", 13*sizemultiplier*TotalUIScaling)
					self.Rank:SetShadowOffset(1, -1)
					self.Rank:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 1*TotalUIScaling, -1*TotalUIScaling)
					self.Rank:SetText("0")
				else
					if IsSpellKnown(id) then
						self.Rank:SetText("1/"..tostring(maxrank))
					elseif	IsSpellKnown(id2) then
						self.Rank:SetText("2/"..tostring(maxrank))
					elseif	maxrank > 2 and IsSpellKnown(id3) then
						self.Rank:SetText("3/"..tostring(maxrank))
					elseif	maxrank > 3 and IsSpellKnown(id4) then
						self.Rank:SetText("4/"..tostring(maxrank))
					elseif	maxrank > 4 and	IsSpellKnown(id5) then
						self.Rank:SetText("5/"..tostring(maxrank))					
					else
						self.Rank:SetText("0/"..tostring(maxrank))
					end
				end
			end		
			if false and TT ~= "spec" and TT ~= "affinity" and TT ~= "BS" and self.active == true and learnable == false then
				Stage("unlearn", id)
				if buttontype == "rank" or buttontype == "choice" then
					Stage("unlearn", id2)
					if id3 > 0 and IsSpellKnown(id3) then
						Stage("unlearn", id3)
					end
					if id4 > 0 and IsSpellKnown(id4)  then
						Stage("unlearn", id4)
					end
					if id5 > 0  and IsSpellKnown(id5) then
						Stage("unlearn", id5)
					end				
				end
				self.active = false
			elseif self.active == false and learnable == true then
				if TT == "spec" or TT == "affinity" then
					if talentsremaining <= 0 then
						learnable = false
					end
				elseif TT == "class"	then
					if ClassTalentsRemaining <= 0 then
						learnable = false
					end
				elseif TT == "hero" then
					if HeroTalentsRemaining <= 0 then
						learnable = false
					end
--				elseif TT == "T1" then
--					if Tier1Remaining == 0 then
--						learnable = false
--					end				
--				elseif TT == "T2" then
--					if Tier2Remaining == 0 then
--						learnable = false
--					end	
--				elseif TT == "T3" then
--					if Tier3Remaining == 0 then
--						learnable = false
--					end	
--				elseif TT == "T4" then
--					if Tier4Remaining == 0 then
--						learnable = false
--					end	
--				elseif TT == "T5" then
--					if Tier5Remaining == 0 then
--						learnable = false
--					end	
--				elseif TT == "T6" then
--					if Tier6Remaining == 0 then
--						learnable = false
--					end	
				end
			elseif  self.active == false and learnable == false then
				if false and TT ~= "spec" and TT ~= "affinity" and TT ~= "BS" and (buttontype == "rank" or buttontype == "choice") then
					if id2 > 0 and IsSpellKnown(id2) then
						Stage("unlearn", id2)
					end
					if id > 0 and IsSpellKnown(id) then
						Stage("unlearn", id)
					end
					if id3 > 0 and IsSpellKnown(id3) then
						Stage("unlearn", id3)
					end
					if id4 > 0 and IsSpellKnown(id4)  then
						Stage("unlearn", id4)
					end
					if id5 > 0  and IsSpellKnown(id5) then
						Stage("unlearn", id5)
					end				
				end		
			end
			if self.active == true then
				self:SetAlpha(1)
			elseif learnable == true then
				self:SetAlpha(1)
			else
				--self:SetAlpha(0.75)
				self:SetAlpha(0.90)
			end
	--  	  self:SetAlpha(isActive and 1 or 0.5)
			if not self.Arrow1 then
				self.Arrow1 = CreateTalentArrow(self, iconTexture, Arrow1, sizemultiplier, TotalUIScaling)
				self.Arrow2 = CreateTalentArrow(self, iconTexture, Arrow2, sizemultiplier, TotalUIScaling)
				self.Arrow3 = CreateTalentArrow(self, iconTexture, Arrow3, sizemultiplier, TotalUIScaling)
				self.Arrow4 = CreateTalentArrow(self, iconTexture, Arrow4, sizemultiplier, TotalUIScaling)
				self.Arrow5 = CreateTalentArrow(self, iconTexture, Arrow5, sizemultiplier, TotalUIScaling)
				self.Arrow6 = CreateTalentArrow(self, iconTexture, Arrow6, sizemultiplier, TotalUIScaling)
				self.Arrow7 = CreateTalentArrow(self, iconTexture, Arrow7, sizemultiplier, TotalUIScaling)
				self.Arrow8 = CreateTalentArrow(self, iconTexture, Arrow8, sizemultiplier, TotalUIScaling)
				self.Arrow9 = CreateTalentArrow(self, iconTexture, Arrow9, sizemultiplier, TotalUIScaling)
				if 	requiredT1 == 0 then
					self.Arrow1:Hide()
				end
				if 	requiredT2 == 0 then
				self.Arrow2:Hide()
				end
				if 	requiredT3 == 0 then
				self.Arrow3:Hide()
				end
				if 	requiredT4 == 0 then
				self.Arrow4:Hide()
				end
				if 	requiredT5 == 0 then
				self.Arrow5:Hide()
				end
				if 	requiredT6 == 0 then
				self.Arrow6:Hide()
				end
				if 	requiredT7 == 0 then
				self.Arrow7:Hide()
				end
				if 	requiredT8 == 0 then
				self.Arrow8:Hide()
				end
				if 	requiredT9 == 0 then
				self.Arrow9:Hide()
				end
			else
				local Desaturate = 0

				if isActive then
					Desaturate = Desaturate + 1
				end
				if id4 > 0 then
					if IsSpellKnown(id4) then
						Desaturate = Desaturate + 1
					end 
				end
				if id3 > 0 then
					if IsSpellKnown(id3) then
						Desaturate = Desaturate + 1
					end 
				end
				if id2 > 0 then
					if IsSpellKnown(id2) then
						Desaturate = Desaturate + 1
					end 
				end
				if id > 0 then
					if IsSpellKnown(id) then
						Desaturate = Desaturate + 1
					end 
				end			
--				if isActive then
				if Desaturate > 0 then
					if 	requiredT1 > 0 then
						if CheckIfTalentIsKnown(requiredT1) then
							self.Arrow1:SetDesaturated(false)
							self.Arrow1:SetAlpha(1)
						else
							self.Arrow1:SetDesaturated(true)
							self.Arrow1:SetAlpha(0.7)
						end
					end
					if 	requiredT2 > 0 then
						if CheckIfTalentIsKnown(requiredT2) then
							self.Arrow2:SetDesaturated(false)
							self.Arrow2:SetAlpha(1)
						else
							self.Arrow2:SetDesaturated(true)
							self.Arrow2:SetAlpha(0.7)
						end
					end
					if 	requiredT3 > 0 then
						if CheckIfTalentIsKnown(requiredT3) then
							self.Arrow3:SetDesaturated(false)
							self.Arrow3:SetAlpha(1)
						else
							self.Arrow3:SetDesaturated(true)
							self.Arrow3:SetAlpha(0.7)
						end
					end
					if 	requiredT4 > 0 then
						if CheckIfTalentIsKnown(requiredT4) then
							self.Arrow4:SetDesaturated(false)
							self.Arrow4:SetAlpha(1)
						else
							self.Arrow4:SetDesaturated(true)
							self.Arrow4:SetAlpha(0.7)
						end
					end
					if 	requiredT5 > 0 then
						if CheckIfTalentIsKnown(requiredT5) then
							self.Arrow5:SetDesaturated(false)
							self.Arrow5:SetAlpha(1)
						else
							self.Arrow5:SetDesaturated(true)
							self.Arrow5:SetAlpha(0.7)
						end
					end
					if 	requiredT6 > 0 then
						if CheckIfTalentIsKnown(requiredT6) then
							self.Arrow6:SetDesaturated(false)
							self.Arrow6:SetAlpha(1)
						else
							self.Arrow6:SetDesaturated(true)
							self.Arrow6:SetAlpha(0.7)
						end
					end
					if 	requiredT7 > 0 then
						if CheckIfTalentIsKnown(requiredT7) then
							self.Arrow7:SetDesaturated(false)
							self.Arrow7:SetAlpha(1)
						else
							self.Arrow7:SetDesaturated(true)
							self.Arrow7:SetAlpha(0.7)
						end
					end
					if 	requiredT8 > 0 then
						if CheckIfTalentIsKnown(requiredT8) then
							self.Arrow8:SetDesaturated(false)
							self.Arrow8:SetAlpha(1)
						else
							self.Arrow8:SetDesaturated(true)
							self.Arrow8:SetAlpha(0.7)
						end
					end
					if 	requiredT9 > 0 then
						if CheckIfTalentIsKnown(requiredT9) then
							self.Arrow9:SetDesaturated(false)
							self.Arrow9:SetAlpha(1)
						else
							self.Arrow9:SetDesaturated(true)
							self.Arrow9:SetAlpha(0.7)
						end
					end					
				else
					self.Arrow1:SetDesaturated(true)
					self.Arrow2:SetDesaturated(true)
					self.Arrow3:SetDesaturated(true)
					self.Arrow4:SetDesaturated(true)
					self.Arrow5:SetDesaturated(true)
					self.Arrow6:SetDesaturated(true)
					self.Arrow7:SetDesaturated(true)
					self.Arrow8:SetDesaturated(true)
					self.Arrow9:SetDesaturated(true)
					self.Arrow9:SetAlpha(0.5)
					self.Arrow8:SetAlpha(0.5)
					self.Arrow7:SetAlpha(0.5)
					self.Arrow6:SetAlpha(0.5)
					self.Arrow5:SetAlpha(0.5)
					self.Arrow4:SetAlpha(0.5)
					self.Arrow3:SetAlpha(0.5)
					self.Arrow2:SetAlpha(0.5)
					self.Arrow1:SetAlpha(0.5)
				end
			end
	--		if TT == "Key" then
			if buttontype == "Key" then
				if isActive and not self.overlay then
					self:SetAlpha(1)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")
					self.overlay:SetWidth(70*sizemultiplier*TotalUIScaling)
					self.overlay:SetHeight(70*sizemultiplier*TotalUIScaling)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)				
				elseif not isActive and not self.overlay then
	--				self:SetAlpha(0.75)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayRed")
					self.overlay:SetWidth(70*sizemultiplier*TotalUIScaling)
					self.overlay:SetHeight(70*sizemultiplier*TotalUIScaling)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)					
				elseif isActive then	
					self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")	
					self.overlay:SetDesaturated(false)
					self:SetAlpha(1)
				else
					if learnable == true then
						self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGold")
						self.overlay:SetDesaturated(false)
						self:SetAlpha(1)
					else
						self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayRed")
	--					self:SetAlpha(0.75)
						self.overlay:SetDesaturated(true)
					end
				end
			elseif buttontype == "Key2" then
				if isActive and not self.overlay then
					self:SetAlpha(1)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")
					self.overlay:SetWidth(70*sizemultiplier*1.5*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(70*sizemultiplier*1.5*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)				
				elseif not isActive and not self.overlay then
	--				self:SetAlpha(0.75)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayRed")
					self.overlay:SetWidth(70*sizemultiplier*1.5*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(70*sizemultiplier*1.5*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)					
				elseif isActive then	
					self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")	
					self.overlay:SetDesaturated(false)
					self:SetAlpha(1)
				else
					if learnable == true then
						self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGold")
						self.overlay:SetDesaturated(false)
						self:SetAlpha(1)
					else
						self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayRed")
	--					self:SetAlpha(0.75)
						self.overlay:SetDesaturated(true)
					end
				end
			elseif buttontype == "passive" or buttontype == "rank" then
					SetPortraitToTexture(iconTexture,icon)
				if isActive and not self.overlay then
					self:SetAlpha(1)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					--self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")
					if buttontype == "passive" then
						self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Green")
					else
						self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Rank_Green")
					end					
					self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Green")
					self.overlay:SetWidth(45*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(45*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)				
				elseif not isActive and not self.overlay then
	--				self:SetAlpha(0.75)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					if buttontype == "passive" then
						self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Red")
					else
						self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Rank_Red")
					end
					--self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayRed")
					self.overlay:SetWidth(45*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(45*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)					
				elseif isActive then	
					--self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")
					if buttontype == "passive" then
						self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Green")
					else
						self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Rank_Green")
					end					
					self.overlay:SetDesaturated(false)
					self:SetAlpha(1)
				else
					if learnable == true then
						--self.overlay:SetTexture("Interface/Talentual_UI/RoundOverlayGold")
						if buttontype == "passive" then
							self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Gold")
						else
							self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Rank_Gold")
						end	
						self.overlay:SetDesaturated(false)
						self:SetAlpha(1)
					else
						if buttontype == "passive" then
							self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Red")
						else
							self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Rank_Red")
						end
	--					self:SetAlpha(0.75)
						if buttontype == "rank" then
							local Desaturate2 = 0
							if id4 > 0 then
								if IsSpellKnown(id4) then
									Desaturate2 = Desaturate2 + 1
								end 
							end
							if id3 > 0 then
								if IsSpellKnown(id3) then
									Desaturate2 = Desaturate2 + 1
								end 
							end
							if id2 > 0 then
								if IsSpellKnown(id2) then
									Desaturate2 = Desaturate2 + 1
								end 
							end
							if id > 0 then
								if IsSpellKnown(id) then
									Desaturate2 = Desaturate2 + 1
								end 
							end	
							if Desaturate2 > 0 then
								self.overlay:SetTexture("Interface/talentual_UI/PassiveFrame_Rank_blue")
								self.overlay:SetDesaturated(false)
							else
								self.overlay:SetDesaturated(true)
							end
						else
							self.overlay:SetDesaturated(true)
						end
					end
				end	
			elseif buttontype == "choice" then
			
	--			local spellName2, _, spellIcon2 = GetSpellInfo(id2)
--SetPortraitToTexture(iconTexture,icon)
--SetPortraitToTexture(iconTextureChoice2,iconTexture2)

				local chosen
				for _, optionId in ipairs({ id, id2, id3, id4, id5 }) do
					if optionId > 0 and IsSpellKnown(optionId) then chosen = optionId end
				end
				if id3 > 0 then
					iconTextureChoice2:Hide()
					iconTextureChoice3:Hide()
					iconTexture:Show()
					SetPortraitToTexture(iconTexture, chosen and select(3, GetSpellInfo(chosen)) or "Interface/icons/inv_7xp_inscription_talenttome01")
				elseif IsSpellKnown(id) then
					SetPortraitToTexture(iconTexture,icon)
					iconTexture:Show()
					iconTextureChoice2:Hide()
					iconTextureChoice3:Hide()					
--					iconTexture:SetSize(40*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)
				elseif IsSpellKnown(id2) then
					SetPortraitToTexture(iconTexture,iconTexture2)
					iconTexture:Show()
					iconTextureChoice2:Hide()
					iconTextureChoice3:Hide()					
--					iconTexture:SetSize(40*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)					
				else
					SetPortraitToTexture(iconTexture,icon)
					SetPortraitToTexture(iconTextureChoice2,iconTexture2)	
					SetPortraitToTexture(iconTextureChoice3,icon)					
--					SetPortraitToTexture(iconTexture,"Interface/icons/inv_7xp_inscription_talenttome01")
					iconTexture:Hide()
					iconTextureChoice2:Show()
					iconTextureChoice3:Show()
					iconTextureChoice3:SetSize(20*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)
					iconTextureChoice3:SetPoint("CENTER",-10*sizemultiplier*TotalUIScaling, 0)					
					iconTextureChoice2:SetSize(20*sizemultiplier*TotalUIScaling, 40*sizemultiplier*TotalUIScaling)
					iconTextureChoice2:SetPoint("CENTER",10*sizemultiplier*TotalUIScaling, 0)	
					--iconTexture:SetPoint("CENTER", -50*sizemultiplier*TotalUIScaling, 0)					
				end
				
--				if IsSpellKnown(id) then
--					SetPortraitToTexture(iconTexture,icon)
--				elseif IsSpellKnown(id2) then
--					SetPortraitToTexture(iconTexture,iconTexture2)
--				else
--					SetPortraitToTexture(iconTexture,"Interface/icons/inv_7xp_inscription_talenttome01")
--				end
			
				
	--				SetPortraitToTexture(iconTexture,icon)
				if isActive and not self.overlay then
--					self:SetAlpha(1)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/talentual_UI/ChoiceFrame_green")
					self.overlay:SetWidth(67*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(67*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)				
				elseif not isActive and not self.overlay then
	--				self:SetAlpha(0.75)
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/talentual_UI/ChoiceFrame_Red")
					self.overlay:SetWidth(67*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(67*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)					
				elseif isActive then	
					self.overlay:SetTexture("Interface/talentual_UI/ChoiceFrame_green")	
					self.overlay:SetDesaturated(false)
--					self:SetAlpha(1)
				else
					if learnable == true then
						self.overlay:SetTexture("Interface/talentual_UI/ChoiceFrame_Gold")
						self.overlay:SetDesaturated(false)
--						self:SetAlpha(1)
					else
						self.overlay:SetTexture("Interface/talentual_UI/ChoiceFrame_Red")
	--					self:SetAlpha(0.75)
						self.overlay:SetDesaturated(true)
					end
				end					
			else
				if isActive and not self.overlay then
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/Talentual_UI/DressingRoom")
					self.overlay:SetTexCoord(CoordsToTexCoords(512, 358, 42, 399, 84))
					self.overlay:SetWidth(40*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(40*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					self.overlay:SetDesaturated(false)
				elseif not isActive and not self.overlay then
					self.overlay = self:CreateTexture(nil, "OVERLAY")
					self.overlay:SetTexture("Interface/Talentual_UI/DressingRoom")
					self.overlay:SetTexCoord(CoordsToTexCoords(512, 441, 0, 483, 42))
					self.overlay:SetWidth(40*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetHeight(40*sizemultiplier*TotalUIScaling*buttonscale)
					self.overlay:SetPoint("CENTER", iconTexture, "CENTER", 0, 0)
					if TT == "spec" or TT == "affinity" then
						if talentsremaining <= 0 then
							self.overlay:SetDesaturated(true)
						end
					elseif TT == "class" then
						if ClassTalentsRemaining <= 0 then
							self.overlay:SetDesaturated(true)
						end						
					elseif TT ~= "free" then
						if HeroTalentsRemaining <= 0 then
							self.overlay:SetDesaturated(true)
						end
					end
				elseif isActive then
					self.overlay:SetTexture("Interface/Talentual_UI/DressingRoom")
					self.overlay:SetTexCoord(CoordsToTexCoords(512, 358, 42, 399, 84))
					self.overlay:SetDesaturated(false)
				else
					if learnable == true then
						self.overlay:SetTexture("Interface/Talentual_UI/DressingRoom")
						self.overlay:SetTexCoord(CoordsToTexCoords(512, 399, 84, 441, 126))
						self.overlay:SetDesaturated(false)
					else
						self.overlay:SetTexture("Interface/Talentual_UI/DressingRoom")
						self.overlay:SetTexCoord(CoordsToTexCoords(512, 441, 0, 483, 42))
						self.overlay:SetDesaturated(true)
						if TT == "spec" or TT == "affinity" then
							if talentsremaining <= 0 then
								self.overlay:SetDesaturated(true)
							end
						elseif TT == "class" then
							if ClassTalentsRemaining <= 0 then
								self.overlay:SetDesaturated(true)
							end						
						elseif TT ~= "free" then
							if HeroTalentsRemaining <= 0 then
								self.overlay:SetDesaturated(true)
							end
						end
					end
				end
				
			end
		end)	
	--	button:SetAttribute("itemType", itemType)
	--	table.insert(customTalentual.talentualButtons, button)
		button.costLabel = costLabel
		return button, costLabel
	end


	-- adds all the talentual spells to the list
	--NOTA: modifico questa funzione in modo da popolare le tab dei talenti buoni e non
	local function populateList(categoryId)
		for _, child in ipairs({ itemList:GetChildren() }) do
		--for _, child in ipairs({ categoryList.SpecPrincipal:GetChildren()}) do
			child:Hide()
		end	

			if categoryId == 0 then
				categoryList:Show() 
			else
				categoryList:Hide() 
			end

		if categoryId > 0 then
			activeTalentualText:SetText(customTalentual.tabInfo[categoryId].name.." Talents: ")
			activeTalentualText:Show()
			activeTalentualNumber:Show()
			activeTalentualClassNumber:Show()
			activeTalentualClassText:Show()
			if customTalentual.tabInfo[categoryId].background then
				mainFrame.Background2:SetTexture(customTalentual.tabInfo[categoryId].background)
			end
			if not customTalentual.tabInfo[categoryId] then
				return print("No tab info for categoryId: " .. categoryId)
			end
			local fakeName = {} -- This is a workaround for the GetItemInfo() function	

			contentframenames[categoryId]:Show()
		else
			activeTalentualText:Hide()
			activeTalentualNumber:Hide()
			activeTalentualClassNumber:Hide()
			activeTalentualClassText:Hide()
			mainFrame.Background2:SetTexture("Interface/talentual_UI/BackgroundSpec")
		end
	end


	-- Shared with the Activate button on each spec card, so activating a spec can jump
	-- straight into its talent tree the same way clicking the "Talents" tab button does.
	function GoToTalentsTree(specId)
		populateList(specId)
		LevelTabs:Show()
		categoryList:Hide()
	end

	--Carica il frame della pagina principale delle abilità
	local function MainPageTalents(categoryId)
		categoryList:Show()	
	end


	-- Build one retail-style card per specialization (click/activate/highlight
	-- logic all lives inside createSpecCard now), then pin the active one left
	-- and lay the rest into the horizontal scroll strip.
	for i, tab in ipairs(customTalentual.tabInfo) do
		createSpecCard(tab)
	end
	RefreshSpecLayout()




	-- function to open the window
	local function openWindow()
		populateList(GetActiveSpec())
		mainFrame:Show()
		LevelTabs:Hide()
		PlaySound("igSpellBookOpen")
		HideUIPanel(PlayerTalentFrame)
	end
	
	local function closeWindow()
		mainFrame:Hide()
		LevelTabs:Hide()
		PlaySound("igSpellBookClose")
		PlayerTalentFrame:Show()	
	end
	
	function talentHandler.talentualOpenUI() openWindow() end

   -- -------------------------------------------------------
    -- Intercept the default Talent UI (hotkey N + microbutton)
    -- -------------------------------------------------------

    -- Hook ToggleTalentFrame: this covers the N hotkey and any
    -- addon/UI code that calls ToggleTalentFrame() directly.
    -- hooksecurefunc runs AFTER the original, so PlayerTalentFrame
    -- will have just been shown — we immediately hide it and open ours.
    if ToggleTalentFrame then
        hooksecurefunc("ToggleTalentFrame", function()
			openWindow()
        end)
    end

    -- Override the Talents microbutton OnClick entirely.
    -- SetScript replaces the handler so the default frame never opens.
    local micro = TalentMicroButton
    if micro then
        micro:SetScript("OnClick", function(self, mouseButton)
            if PlayerTalentFrame and PlayerTalentFrame:IsShown() then
                --PlayerTalentFrame:Hide()
				HideUIPanel(PlayerTalentFrame)
            end
            openWindow()
        end)
    end


	function talentHandler.talentualCloseUI()
		PlaySound("igSpellBookClose")
		mainFrame:Hide()
	end

	-- handle the /commands
	if isCOmmandsOn then
		-- add slash commands
		for i, command in ipairs(customTalentual.tableCommands) do
			_G["SLASH_CUSTOMTALENTUAL" .. i] = command
		end

		SlashCmdList["CUSTOMTALENTUAL"] = function() openWindow() end
	end

	-- World Port Icon
	if isWorldIconOn then
		-- add icon on worldframe for easy access
		local icon = CreateFrame("Button", nil, WorldFrame)
		icon:SetSize(32, 32)
		icon:SetPoint("BOTTOMLEFT", WorldFrame, "BOTTOMLEFT", 0, 0)

		-- set a talentual icon
		icon:SetNormalTexture("Interface/Icons/" .. customTalentual.worldPortIcon)

		SetPortraitToTexture(icon:GetNormalTexture(),
			"Interface/Icons/" .. customTalentual.worldPortIcon)
		icon:SetAlpha(1)
		local tex = icon:CreateFontString(nil, "OVERLAY")
		tex:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
		tex:SetPoint("CENTER", icon, "BOTTOM", 0, -5*TotalUIScaling)
		tex:SetText("Talents")
		icon:SetFrameStrata("HIGH")
		icon:SetClampedToScreen(true)
		icon:SetScript("OnClick", function(self, button, down) openWindow() end)
		icon:SetScript("OnEnter", function(self)
			icon:SetAlpha(1)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText("Click to open the Talent Tab")
			if UnitLevel("player") < 10 then
				GameTooltip:AddLine("Must be at least Level 10", 1, 0, 0)
			end
			GameTooltip:Show()
		end)
		icon:SetScript("OnLeave", function(self)
			icon:SetAlpha(1)
			GameTooltip:Hide()
		end)
		-- drag able
		icon:SetMovable(true)
		icon:EnableMouse(true)
		icon:RegisterForDrag("LeftButton")
		icon:SetScript("OnDragStart", function(self) self:StartMoving() end)
		icon:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
		if not icon:IsVisible() then
			icon:ClearAllPoints()
			icon:SetPoint("BOTTOMLEFT", WorldFrame, "BOTTOMLEFT", 0, 0)
		end
	end

	-- Function to unlearn spells and clear the active state
	local function resetSpells()
		if UnitAffectingCombat("player") then
			print("|cff00ff00[World]|r |cffff0000You can't change talents while in combat!")
			return
		end
		for tabIndex, spellList in ipairs(customTalentual.talentualSpells) do
			for _, spellInfo in ipairs(spellList) do
				-- Check every rank/choice option, not just the primary id - otherwise
				-- resetting a talent whose currently-learned option is id2-id5 (e.g. the
				-- non-default pick of a choice talent, or anything but rank 1) leaves it
				-- both learned and un-cleared from the backup table.
				local options = { spellInfo.id, spellInfo.id2, spellInfo.id3, spellInfo.id4, spellInfo.id5 }
				for _, optionId in ipairs(options) do
					if optionId and optionId > 0 and IsSpellKnown(optionId) then
						AIO.Handle("TALENT_SERVER", "unLearnAllTalentuals", optionId, UnitName("player"), tabIndex, playerClassName)
					end
				end
				local button = customTalentual.talentualButtons[tabIndex][spellInfo.id]
				if button then
					button.active = false
					button:SetAlpha(0.5)
					if button.overlay then
						button.overlay:Hide()
					end
					-- end
				end
			end
		end
	end
	--
	local specializationsButton = CreateFrame("Button", nil, mainFrame,
	   "UIPanelButtonTemplate")
	specializationsButton:SetSize(175*TotalUIScaling, 40*TotalUIScaling)
	specializationsButton:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 10*TotalUIScaling, 20*TotalUIScaling)

	specializationsButton:SetNormalTexture("Interface/Talentual_UI/StoreFrame_Main")
	specializationsButton:SetHighlightTexture("Interface/Talentual_UI/StoreFrame_Main")
	specializationsButton:SetPushedTexture("Interface/Talentual_UI/StoreFrame_Main")
	specializationsButton:GetNormalTexture():SetTexCoord(
		CoordsToTexCoords(1024, 709, 849, 837, 873))
	specializationsButton:GetHighlightTexture():SetTexCoord(
		CoordsToTexCoords(1024, 709, 849, 837, 873))
	specializationsButton:GetPushedTexture():SetTexCoord(
		CoordsToTexCoords(1024, 709, 873, 837, 897))

	-- Specializations Tab Button
	specializationsButton.ButtonText = specializationsButton:CreateFontString()
	specializationsButton.ButtonText:SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling, "OUTLINE")
	specializationsButton.ButtonText:SetPoint("CENTER", specializationsButton, 0, 0)
	specializationsButton.ButtonText:SetText("Specializations")
	specializationsButton:SetScript("OnClick", function(self) populateList(0) categoryList:Show() LevelTabs:Hide() end)

	--specializationsButton:Hide()

	local treeButton = CreateFrame("Button", nil, mainFrame,
	   "UIPanelButtonTemplate")
	treeButton:SetSize(175*TotalUIScaling, 40*TotalUIScaling)
	treeButton:SetPoint("LEFT", specializationsButton, "RIGHT", 0, 0)

	treeButton:SetNormalTexture("Interface/Talentual_UI/StoreFrame_Main")
	treeButton:SetHighlightTexture("Interface/Talentual_UI/StoreFrame_Main")
	treeButton:SetPushedTexture("Interface/Talentual_UI/StoreFrame_Main")
	treeButton:GetNormalTexture():SetTexCoord(
		CoordsToTexCoords(1024, 709, 849, 837, 873))
	treeButton:GetHighlightTexture():SetTexCoord(
		CoordsToTexCoords(1024, 709, 849, 837, 873))
	treeButton:GetPushedTexture():SetTexCoord(
		CoordsToTexCoords(1024, 709, 873, 837, 897))

	-- Talent Tree Button
	treeButton.ButtonText = treeButton:CreateFontString()
	treeButton.ButtonText:SetFont("Fonts\\FRIZQT__.TTF", 20*TotalUIScaling, "OUTLINE")
	treeButton.ButtonText:SetPoint("CENTER", treeButton, 0, 0)
	treeButton.ButtonText:SetText("Talents")
	treeButton:SetScript("OnClick", function(self)
		--print("activatingspec")
		ActiveSpec = GetActiveSpec()
		 populateList(ActiveSpec) 
		 LevelTabs:Show()
		 categoryList:Hide() 
	 end)

	-- NOTE: the shared "Activate" button, the SpecPrincipal preview panel, and the
	-- standalone Spell1-4 buttons that used to live here have been replaced.
	-- Each spec now gets its own self-contained retail-style card (background art,
	-- icon, name, description, roles, up to 3 sample abilities, and its own
	-- Activate/Active button) built by createSpecCard() and laid out by
	-- RefreshSpecLayout() below.

--	local function CreateLevelTab(parent, i)
--		local LevelFrame = parent:CreateTexture(nil, "ARTWORK")
--		LevelFrame:SetTexture("Interface/Talentual_UI/RoundOverlayGreen")
--		LevelFrame:SetWidth(64)
--		LevelFrame:SetHeight(64)
--		LevelFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 15, -100-75*i)
--		LevelFrame.Text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
--		LevelFrame.Text:SetFont("Fonts\\FRIZQT__.TTF", 25, "OUTLINE")
--		LevelFrame.Text:SetPoint("CENTER", LevelFrame, "CENTER", 0, 0)
--		LevelFrame.Text:SetText(10+10*i)
--	end

	CreateAffinityUI(mainFrame, categoryList, itemList)
	CreateBuildUI(mainFrame, categoryList)
	CreateGlyphUI(mainFrame, categoryList)

	function customTalentual.BuildAffinityButtons(parent, slots)
		for i, item in ipairs(slots) do
			local name, _, icon = GetSpellInfo(item.id)
			createItemButtonTalent(parent, i, item.id, name or "Unknown Spell",
				icon or "Interface/talentual_UI/BackgroundSpec", nil, item.row, item.column,
				item.RSp1, item.RSp2, item.RSp3, item.RSp4, item.RSp5, item.RSp6, item.RSp7, item.RSp8, item.RSp9,
				item.spec, item.TT,
				item.Arrow1, item.Arrow2, item.Arrow3, item.Arrow4, item.Arrow5, item.Arrow6, item.Arrow7, item.Arrow8, item.Arrow9,
				item.TalentType, item.id2, item.MinReqTal, item.MinReqLvl, item.MinReqSpe, item.id3, item.id4, item.id5,
				item, slots)
		end
	end

	local TalentsInitiated = false
	local function CreateTalentButtons()
	--print("sono entrato nella funzione per creare i tralent tab")
			local fakeName = {} -- This is a workaround for the GetItemInfo() function
			-- Reset the scrollbar position
	--		itemList.scrollFrame:SetVerticalScroll(0)
			-- Calculate the required height of the contentFrame based on the number of items
		if TalentsInitiated == false then
			for 	categoryId = 0, 10 do
			--print("categoryId "..tostring(categoryId))
				local items = customTalentual.talentualSpells[categoryId]	
				if items then
				--print("items "..tostring(items))
					for i, item in ipairs(items) do
					--print("sono entrato qui")
						local icon, fakeName
						icon = select(3, GetSpellInfo(item.id)) or "Interface/talentual_UI/BackgroundSpec"
						fakeName = GetSpellInfo(item.id) or "Unknown Spell"
						local button = createItemButtonTalent(
						contentframenames[categoryId], 
						i, 
						item.id, 
						fakeName, 
						icon, 
						ItemButton_OnClick, 
						item.row, 
						item.column, 
						item.RSp1, 
						item.RSp2, 
						item.RSp3,
						item.RSp4,
						item.RSp5,
						item.RSp6,
						item.RSp7,
						item.RSp8,
						item.RSp9, 
						categoryId, 
						item.TT,
						item.Arrow1,
						item.Arrow2,
						item.Arrow3,
						item.Arrow4,
						item.Arrow5,
						item.Arrow6,
						item.Arrow7,
						item.Arrow8,
						item.Arrow9,
						item.TalentType,
						item.id2, 
						item.MinReqTal, 
						item.MinReqLvl, 
						item.MinReqSpe, 
						item.id3, 
						item.id4, 
						item.id5
						)
					end
				end
			end
--			if TierTalentsActire == 1 then
--				for categoryId = 0, 5 do
--					local LevelTab = CreateLevelTab(LevelTabs, categoryId)
--				end
--			end
			TalentsInitiated = true
		end
	end

	mainFrame:SetScript("OnUpdate", function()
		activeTalentualSpells()
		CreateTalentButtons()
	end)
--openWindow()
end

	function talentHandler.InitializeTalents(player,row,position)
		table.insert(customTalentual.talentualSpells[position],  row)
	end

	function talentHandler.InitializeAllTalents(player, AllTalents)
		for id, row in pairs(AllTalents) do
			customTalentual.talentualAllSpells[id] = row
--			print(customTalentual.talentualAllSpells[id])
		end
	end

	function talentHandler.RecoverSpecs(player, row, position)
		table.insert(customTalentual.savedspecs[position], row)
	end

function initialization1()
	--richiedo la lettura dei talenti dal mysql
	AIO.Handle("TALENT_SERVER", "LoadTalents", playerClassName)
	AIO.Handle("TALENT_SERVER", "LoadAllTalents")
	AIO.Handle("TALENT_SERVER", "SpecializationQuery", playerClassName, player)

	-- Specialization/tab metadata (cards) is DB-driven now; initialization2() (which
	-- builds the actual UI) is called from talentHandler.InitializeTalentTabs once the
	-- server responds, since it depends on customTalentual.tabInfo being populated.
	AIO.Handle("TALENT_SERVER", "LoadTalentPoints")
	AIO.Handle("TALENT_SERVER", "LoadAffinities")
	AIO.Handle("TALENT_SERVER", "LoadTabs", playerClassName)

end

--local function OnPlayerLogin()

	if TalentualActivated == 1 then
	initialization1()
	end
--end
--table.insert(UISpecialFrames, "customTalentualFrame")
--local initFrame = CreateFrame("Frame")
--initFrame:RegisterEvent("PLAYER_LOGIN")
--initFrame:SetScript("OnEvent", function(self, event, ...)
--    if event == "PLAYER_LOGIN" then
--        OnPlayerLogin()
--    end
--end)
