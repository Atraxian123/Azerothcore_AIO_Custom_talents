local AIO = AIO or require("AIO")
if AIO.AddAddon() then return end

-- true  = anche il libro degli incantesimi mostra icona e tooltip dello spell sostitutivo
-- false = il libro resta intatto (il cast viene comunque rediretto dal server)
-- Dopo averlo cambiato serve /reload.
local AuraRedirectSpellbook = true

-- ═════════════════════════════════════════════════════════════
-- Specchio lato client della tabella redirect (stesso pattern di
-- CaricheInfoBase in ChargesSystemClient/Server: la tabella è
-- duplicata, non trasmessa a runtime). Lo stato "è attiva l'aura
-- adesso?" NON arriva più dal server via AIO: lo calcola il client
-- da solo leggendo UnitAura("player", ...) ad ogni tick.
--
-- Questo elimina completamente la classe di bug "funziona al login
-- ma non dopo /reload": non c'è più nessun messaggio che deve
-- sopravvivere al reload, perché non c'è più nessun messaggio.
-- L'unica cosa che il server continua a gestire (necessariamente,
-- essendo l'unica fonte di verità del gameplay) è il redirect vero
-- e proprio del cast, in AuraRedirectServer.lua.
-- ═════════════════════════════════════════════════════════════
local AuraRedirectTable = {
    { SpellOriginale = 90074, SpellNuova = 90073, AuraID = 90076 },

    -- altre entry, stesso schema:
    -- { SpellOriginale = 12345, SpellNuova = 54321, AuraID = 99999 },
}

-- RedirectMap[SpellOriginale] = { SpellNuova = id, AuraID = id }
local RedirectMap = {}
-- Cache nome-spell (minuscolo) -> id, usata solo per risolvere gli slot
-- macro (vedi GetSpellIdInSlot)
local NameToSpellId = {}
for _, entry in ipairs(AuraRedirectTable) do
    RedirectMap[entry.SpellOriginale] = entry
    local nome = GetSpellInfo(entry.SpellOriginale)
    if nome then
        NameToSpellId[nome:lower()] = entry.SpellOriginale
    end
end

local ActionButtonFrameNames = {
    "ActionButton1","ActionButton2","ActionButton3","ActionButton4",
    "ActionButton5","ActionButton6","ActionButton7","ActionButton8",
    "ActionButton9","ActionButton10","ActionButton11","ActionButton12",
    "MultiBarBottomLeftButton1","MultiBarBottomLeftButton2","MultiBarBottomLeftButton3",
    "MultiBarBottomLeftButton4","MultiBarBottomLeftButton5","MultiBarBottomLeftButton6",
    "MultiBarBottomLeftButton7","MultiBarBottomLeftButton8","MultiBarBottomLeftButton9",
    "MultiBarBottomLeftButton10","MultiBarBottomLeftButton11","MultiBarBottomLeftButton12",
    "MultiBarBottomRightButton1","MultiBarBottomRightButton2","MultiBarBottomRightButton3",
    "MultiBarBottomRightButton4","MultiBarBottomRightButton5","MultiBarBottomRightButton6",
    "MultiBarBottomRightButton7","MultiBarBottomRightButton8","MultiBarBottomRightButton9",
    "MultiBarBottomRightButton10","MultiBarBottomRightButton11","MultiBarBottomRightButton12",
    "MultiBarRightButton1","MultiBarRightButton2","MultiBarRightButton3","MultiBarRightButton4",
    "MultiBarRightButton5","MultiBarRightButton6","MultiBarRightButton7","MultiBarRightButton8",
    "MultiBarRightButton9","MultiBarRightButton10","MultiBarRightButton11","MultiBarRightButton12",
    "MultiBarLeftButton1","MultiBarLeftButton2","MultiBarLeftButton3","MultiBarLeftButton4",
    "MultiBarLeftButton5","MultiBarLeftButton6","MultiBarLeftButton7","MultiBarLeftButton8",
    "MultiBarLeftButton9","MultiBarLeftButton10","MultiBarLeftButton11","MultiBarLeftButton12",
    "BonusActionButton1","BonusActionButton2","BonusActionButton3","BonusActionButton4",
    "BonusActionButton5","BonusActionButton6","BonusActionButton7","BonusActionButton8",
    "BonusActionButton9","BonusActionButton10","BonusActionButton11","BonusActionButton12",
}
for i = 1, 120 do
    table.insert(ActionButtonFrameNames, "BT4Button" .. i)
end

local function GetSpellIdInSlot(slot)
    local actionType, id = GetActionInfo(slot)

    if actionType == "spell" then
        local spellLink = GetSpellLink(id, BOOKTYPE_SPELL)
        return spellLink and tonumber(spellLink:match("spell:(%d+)"))
    end

    if actionType == "macro" then
        local macroSpellName = GetMacroSpell(id)
        if macroSpellName then
            return NameToSpellId[macroSpellName:lower()]
        end
    end

    return nil
end

-- ─────────────────────────────────────────────────────────────
-- L'aura è attiva? Query diretta al client, sempre fresca, mai
-- fuori sincrono con lo stato reale del giocatore.
-- ─────────────────────────────────────────────────────────────
local function AuraAttiva(auraId)
    for i = 1, 40 do
        local _, _, _, _, _, _, _, _, _, _, spellId = UnitAura("player", i)
        if not spellId then break end
        if spellId == auraId then return true end
    end
    return false
end

-- ─────────────────────────────────────────────────────────────
-- Trova la texture REALE che mostra l'icona sul pulsante, cercando
-- tra le region dirette del frame quella la cui texture attuale
-- corrisponde all'icona dello spell originale. Più robusto di un
-- nome fisso (parent.icon / _G[name.."Icon"]), perché funziona
-- anche se un addon di skin come DragonUI rinomina o restruttura
-- i sotto-elementi del pulsante.
-- ─────────────────────────────────────────────────────────────
local function NormalizzaPercorso(p)
    if not p then return nil end
    return tostring(p):lower():gsub("/", "\\")
end

local function TrovaTextureIcona(parent, percorsoOriginale)
    local percorsoNorm = NormalizzaPercorso(percorsoOriginale)
    if not percorsoNorm then return nil end
    for _, region in ipairs({ parent:GetRegions() }) do
        if region.GetObjectType and region:GetObjectType() == "Texture" then
            if NormalizzaPercorso(region:GetTexture()) == percorsoNorm then
                return region
            end
        end
    end
    return nil
end

-- ─────────────────────────────────────────────────────────────
-- Tooltip: hook GLOBALE su GameTooltip:SetAction. Ricostruisce il
-- tooltip con i dati REALI dello spell sostitutivo (mana, cast
-- time, descrizione...) invece di quelli dello spell originale,
-- aggiungendo una riga che indica cosa viene sostituito.
-- ─────────────────────────────────────────────────────────────
hooksecurefunc(GameTooltip, "SetAction", function(self, slot)
    local spellId = GetSpellIdInSlot(slot)
    local entry = spellId and RedirectMap[spellId]
    if entry and AuraAttiva(entry.AuraID) then
        self:ClearLines()
        self:SetSpellByID(entry.SpellNuova)
        local nomeOriginale = GetSpellInfo(spellId)
        self:AddLine(" ")
        self:AddLine("(sostituisce " .. (nomeOriginale or spellId) .. ")", 0.7, 0.7, 0.7)
        self:Show()
    end
end)

-- ─────────────────────────────────────────────────────────────
-- Libro degli incantesimi (SpellButton1..12 del SpellBookFrame
-- personalizzato): ogni pulsante tiene l'ID dello spell in .data,
-- quindi qui non serve cercare lo slot come per le barre.
-- Il cast e il cooldown sono gia' gestiti dal server.
-- ─────────────────────────────────────────────────────────────
local SPELLBOOK_BUTTONS = 12

local function TooltipLibro(self)
    local entry = self.data and RedirectMap[self.data]
    if entry and AuraAttiva(entry.AuraID) then
        GameTooltip:ClearLines()
        GameTooltip:SetSpellByID(entry.SpellNuova)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("(sostituisce " .. (GetSpellInfo(self.data) or self.data) .. ")", 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end
end

-- Il libro richiama periodicamente UpdateTooltip (impostato dal suo OnEnter): lo
-- sostituisco con una versione che ripassa dal nostro tooltip, altrimenti
-- tornerebbe subito quello dello spell originale.
local function AggiornaTooltipLibro(self)
    if SpellButton_OnEnter then SpellButton_OnEnter(self) end
    TooltipLibro(self)
    self.UpdateTooltip = AggiornaTooltipLibro
end

local function AggiornaLibro()
    if not (SpellBookFrame and SpellBookFrame:IsShown()) then return end
    for i = 1, SPELLBOOK_BUTTONS do
        local button = _G["SpellButton" .. i]
        local icon = _G["SpellButton" .. i .. "IconTexture"]
        if button and icon then
            local spellId = button.data
            local entry = spellId and RedirectMap[spellId]
            if entry and AuraAttiva(entry.AuraID) then
                local _, _, iconNuova = GetSpellInfo(entry.SpellNuova)
                if iconNuova then icon:SetTexture(iconNuova) end
                button.auraRedirectBookEntry = entry
            elseif button.auraRedirectBookEntry then
                local precedente = button.auraRedirectBookEntry
                button.auraRedirectBookEntry = nil
                -- se il pulsante mostra ormai un altro spell (cambio pagina) il libro
                -- ha gia' disegnato l'icona giusta
                if spellId == precedente.SpellOriginale then
                    local _, _, iconOriginale = GetSpellInfo(spellId)
                    if iconOriginale then icon:SetTexture(iconOriginale) end
                end
            end
        end
    end
end

if AuraRedirectSpellbook then
    for i = 1, SPELLBOOK_BUTTONS do
        local button = _G["SpellButton" .. i]
        if button then
            button:HookScript("OnEnter", function(self)
                TooltipLibro(self)
                if self.UpdateTooltip then self.UpdateTooltip = AggiornaTooltipLibro end
            end)
        end
    end
end

-- ─────────────────────────────────────────────────────────────
-- Un SOLO frame, di nostra proprietà, guida l'aggiornamento di
-- tutti i pulsanti (non l'OnUpdate dei singoli pulsanti reali:
-- un addon di skin come DragonUI potrebbe sovrascriverlo con una
-- SetScript successiva, cancellando silenziosamente un nostro
-- HookScript).
-- ─────────────────────────────────────────────────────────────
local driver = CreateFrame("Frame")
driver:SetScript("OnUpdate", function()
    if AuraRedirectSpellbook then AggiornaLibro() end
    for _, frameName in ipairs(ActionButtonFrameNames) do
        local self = _G[frameName]
        if self then
            local slot = self.action
            local spellId = slot and GetSpellIdInSlot(slot)
            local entry = spellId and RedirectMap[spellId]
            local attiva = entry and AuraAttiva(entry.AuraID)

            if attiva then
                self.auraRedirectActiveEntry = entry

                if not self.auraRedirectIconRegion then
                    local _, _, iconOriginale = GetSpellInfo(spellId)
                    self.auraRedirectIconRegion = TrovaTextureIcona(self, iconOriginale)
                    self.auraRedirectOriginalIcon = iconOriginale
                end

                local _, _, iconNuova = GetSpellInfo(entry.SpellNuova)
                if self.auraRedirectIconRegion and iconNuova then
                    self.auraRedirectIconRegion:SetTexture(iconNuova)
                end
            else
                -- Ripristino l'icona solo se lo slot contiene ancora lo spell che avevo
                -- sostituito: se il contenuto e' cambiato (drag, swap, restore della barra)
                -- Blizzard ha gia' disegnato l'icona giusta e quella vecchia sarebbe sbagliata.
                local precedente = self.auraRedirectActiveEntry
                if precedente and spellId == precedente.SpellOriginale then
                    if self.auraRedirectIconRegion and self.auraRedirectOriginalIcon then
                        self.auraRedirectIconRegion:SetTexture(self.auraRedirectOriginalIcon)
                    end
                end
                self.auraRedirectActiveEntry = nil
                self.auraRedirectIconRegion = nil
                self.auraRedirectOriginalIcon = nil
            end
        end
    end
end)

-- ─────────────────────────────────────────────────────────────
-- Debug: /auratest crea (una sola volta) un riquadro trascinabile
-- al centro dello schermo, per isolare problemi di rendering puro
-- da problemi di logica.
-- ─────────────────────────────────────────────────────────────
local testFrame
SLASH_AURATEST1 = "/auratest"
SlashCmdList["AURATEST"] = function()
    if not testFrame then
        testFrame = CreateFrame("Frame", "AuraRedirectTestFrame", UIParent)
        testFrame:SetSize(200, 200)
        testFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        testFrame:SetFrameStrata("TOOLTIP")

        testFrame:SetMovable(true)
        testFrame:EnableMouse(true)
        testFrame:RegisterForDrag("LeftButton")
        testFrame:SetScript("OnDragStart", testFrame.StartMoving)
        testFrame:SetScript("OnDragStop", testFrame.StopMovingOrSizing)

        local bg = testFrame:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(testFrame)
        bg:SetTexture(0, 0, 0, 0.6)

        local icon = testFrame:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", testFrame, "TOPLEFT", 10, -10)
        icon:SetPoint("BOTTOMRIGHT", testFrame, "BOTTOMRIGHT", -10, 40)
        icon:SetTexture("Interface\\Icons\\Spell_Fire_FlameBolt")

        local label = testFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        label:SetPoint("BOTTOM", testFrame, "BOTTOM", 0, 10)
        label:SetText("AuraRedirect TEST (trascinami)")
    end

    if testFrame:IsShown() then
        testFrame:Hide()
    else
        testFrame:Show()
    end
end

-- ─────────────────────────────────────────────────────────────
-- Debug: /aurawhat stampa il nome del frame sotto il cursore.
-- ─────────────────────────────────────────────────────────────
SLASH_AURAWHAT1 = "/aurawhat"
SlashCmdList["AURAWHAT"] = function()
    local f = GetMouseFocus()
    if not f or f == WorldFrame then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[AuraRedirect]|r Nessun frame sotto il cursore.")
        return
    end
    local nome = f.GetName and f:GetName()
    DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[AuraRedirect]|r Frame sotto il cursore: " .. tostring(nome))
    if f.action then
        DEFAULT_CHAT_FRAME:AddMessage("  -> ha un campo .action = " .. tostring(f.action))
    end
end

-- ─────────────────────────────────────────────────────────────
-- Debug: /auradebug stampa lo stato (calcolato live) di ogni entry
-- ─────────────────────────────────────────────────────────────
SLASH_AURADEBUG1 = "/auradebug"
SlashCmdList["AURADEBUG"] = function()
    DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[AuraRedirect] Stato attuale:|r")
    for spellOriginale, entry in pairs(RedirectMap) do
        local nomeOriginale = GetSpellInfo(spellOriginale) or "?"
        local nomeNuova = GetSpellInfo(entry.SpellNuova) or "?"
        local attiva = AuraAttiva(entry.AuraID)
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "  %d (%s) -> %d (%s) | Aura %d | Attiva=%s",
            spellOriginale, nomeOriginale, entry.SpellNuova, nomeNuova,
            entry.AuraID, tostring(attiva)))

        local slotTrovato = nil
        for slot = 1, 132 do
            if GetSpellIdInSlot(slot) == spellOriginale then
                slotTrovato = slot
                break
            end
        end
        if not slotTrovato then
            DEFAULT_CHAT_FRAME:AddMessage("    -> Nessuno slot azione (1-132) contiene questo spell.")
        else
            DEFAULT_CHAT_FRAME:AddMessage("    -> Trovato nello slot azione #" .. slotTrovato)
            local frameTrovato = nil
            for _, frameName in ipairs(ActionButtonFrameNames) do
                local f = _G[frameName]
                if f and f.action == slotTrovato then
                    frameTrovato = frameName
                    break
                end
            end
            DEFAULT_CHAT_FRAME:AddMessage("    -> Pulsante reale: " .. tostring(frameTrovato))
        end
    end
end
