local AIO = AIO or require("AIO")
if AIO.AddAddon() then return end

-- ═════════════════════════════════════════════════════════════
-- Scrivendo [Tooltip:1234] nella descrizione di uno spell, il tooltip
-- mostra al suo posto la descrizione (gia' calcolata dal client, con
-- i numeri veri) dello spell con ID 1234. Funziona anche a catena:
-- la descrizione richiamata puo' contenere a sua volta altri [Tooltip:N].
--
-- Il testo [Tooltip:N] va scritto nella descrizione dello spell nel
-- DBC; questo modulo lavora solo sul client e non tocca il server.
-- ═════════════════════════════════════════════════════════════

local Enabled = true   -- false = nessun effetto (serve /reload)
local MaxDepth = 4     -- profondita' massima dei rimandi (protezione dai cicli)

local PATTERN = "%[Tooltip:(%d+)%]"

-- Tooltip nascosto, usato solo per leggere il testo degli spell richiamati.
local scanner = CreateFrame("GameTooltip", "TooltipEmbedScanner", UIParent, "GameTooltipTemplate")
scanner:SetOwner(UIParent, "ANCHOR_NONE")

-- Le righe di descrizione dello spell sono in colore "oro" (1, 0.82, 0);
-- nome, tipo, costo e tempo di lancio hanno altri colori.
local function IsDescriptionColor(r, g, b)
    return r and r > 0.9 and g > 0.7 and g < 0.95 and b < 0.3
end

local Expand
local reading = {}   -- spell in corso di lettura: un rimando a se' stesso (ciclo) viene ignorato

local function Description(spellId, depth)
    if depth > MaxDepth or reading[spellId] then return "" end
    reading[spellId] = true
    scanner:ClearLines()
    scanner:SetOwner(UIParent, "ANCHOR_NONE")
    scanner:SetHyperlink("spell:" .. spellId)

    local found, longest = {}, ""
    for i = 2, scanner:NumLines() do
        local line = _G["TooltipEmbedScannerTextLeft" .. i]
        local text = line and line:GetText()
        if text and text ~= "" then
            if IsDescriptionColor(line:GetTextColor()) then found[#found + 1] = text end
            if #text > #longest then longest = text end
        end
    end
    local text = #found > 0 and table.concat(found, "\n") or longest
    local result = Expand(text, depth + 1)
    reading[spellId] = nil
    return result
end

Expand = function(text, depth)
    return (text:gsub(PATTERN, function(id) return Description(tonumber(id), depth) end))
end

local function Process(tooltip)
    if not Enabled or tooltip == scanner then return end
    local name = tooltip.GetName and tooltip:GetName()
    if not name then return end   -- senza nome non si possono leggere le righe

    local changed = false
    for i = 1, tooltip:NumLines() do
        local line = _G[name .. "TextLeft" .. i]
        local text = line and line:GetText()
        if text and text:find(PATTERN) then
            line:SetText(Expand(text, 1))
            changed = true
        end
    end
    -- Show() ricalcola larghezza e altezza con il nuovo testo
    if changed then tooltip:Show() end
end

local hooked = {}
local function Hook(tooltip)
    if hooked[tooltip] or tooltip == scanner then return end
    hooked[tooltip] = true
    tooltip:HookScript("OnTooltipSetSpell", Process)
    tooltip:HookScript("OnShow", Process)
end

if Enabled then
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
        local tooltip = _G[name]
        if tooltip then Hook(tooltip) end
    end

    -- Tooltip creati da altre UI (per esempio quelli della finestra talenti): quelli
    -- gia' esistenti li trovo con EnumerateFrames, quelli creati dopo intercettando CreateFrame.
    local frame = EnumerateFrames()
    while frame do
        if frame.GetObjectType and frame:GetObjectType() == "GameTooltip" then Hook(frame) end
        frame = EnumerateFrames(frame)
    end

    local createFrame = CreateFrame
    CreateFrame = function(...)
        local frame = createFrame(...)
        if frame and frame.GetObjectType and frame:GetObjectType() == "GameTooltip" then Hook(frame) end
        return frame
    end
end

-- /tooltipembed 1234  mostra nella chat il testo che verrebbe inserito
SLASH_TOOLTIPEMBED1 = "/tooltipembed"
SlashCmdList["TOOLTIPEMBED"] = function(arg)
    local id = tonumber(arg)
    if not id then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[TooltipEmbed]|r uso: /tooltipembed <spellId>")
        return
    end
    DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[TooltipEmbed]|r " .. id .. ": " .. Description(id, 1))
end
