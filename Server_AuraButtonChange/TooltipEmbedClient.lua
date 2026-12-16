local AIO = AIO or require("AIO")
if AIO.AddAddon() then return end

-- ═════════════════════════════════════════════════════════════
-- Writing [Tooltip:1234] in a spell description makes the tooltip show,
-- at that point, the FULL tooltip of spell 1234 (name, cost, range, cast
-- time, cooldown, description with real numbers), in a smaller font.
-- Works recursively: an embedded tooltip may contain other [Tooltip:N].
--
-- Client-side only, the server is not touched.
-- ═════════════════════════════════════════════════════════════

local Enabled    = true   -- false = no effect (needs /reload)
local MaxDepth   = 4      -- max nesting depth (protection against cycles)
local SmallScale = 0.85   -- embedded font size relative to the normal one

local PATTERN = "%[Tooltip:(%d+)%]"

-- Hidden tooltip, used only to read the text of the embedded spells.
local scanner = CreateFrame("GameTooltip", "TooltipEmbedScanner", UIParent, "GameTooltipTemplate")
scanner:SetOwner(UIParent, "ANCHOR_NONE")

-- Description lines are gold (1, 0.82, 0); these are the ones that need wrapping.
local function IsDescriptionColor(r, g, b)
    return r and r > 0.9 and g > 0.7 and g < 0.95 and b < 0.3
end

local Collect
local reading = {}   -- spells being read right now: self-reference (cycle) is ignored

local function Piece(e, text, right)
    local c = {}
    for k, v in pairs(e) do c[k] = v end
    c.l, c.r = text, right
    return c
end

-- Turns one line into a list of lines (replaces each placeholder with the embedded tooltip).
local function ExpandEntry(e, depth)
    if not e.l:find(PATTERN) then return { e } end
    local out, pos, text = {}, 1, e.l
    while true do
        local s, f, id = text:find(PATTERN, pos)
        if not s then break end
        local before = text:sub(pos, s - 1)
        if before:find("%S") then out[#out + 1] = Piece(e, before, nil) end
        for _, x in ipairs(Collect(tonumber(id), depth)) do out[#out + 1] = x end
        pos = f + 1
    end
    local rest = text:sub(pos)
    if rest:find("%S") or e.r then out[#out + 1] = Piece(e, rest, e.r) end
    return out
end

-- Reads the whole tooltip of a spell and returns its lines (already expanded, marked small).
Collect = function(spellId, depth)
    if depth > MaxDepth or reading[spellId] then return {} end
    reading[spellId] = true
    scanner:ClearLines()
    scanner:SetOwner(UIParent, "ANCHOR_NONE")
    scanner:SetHyperlink("spell:" .. spellId)

    -- read everything first: recursion below reuses the scanner
    local raw = {}
    for i = 1, scanner:NumLines() do
        local L = _G["TooltipEmbedScannerTextLeft" .. i]
        local R = _G["TooltipEmbedScannerTextRight" .. i]
        local lt = L and L:GetText()
        if lt and lt ~= "" then
            local rt = R and R:GetText()
            if rt == "" then rt = nil end
            local lr, lg, lb = L:GetTextColor()
            local rr, rg, rb
            if rt then rr, rg, rb = R:GetTextColor() end
            raw[#raw + 1] = {
                l = lt, r = rt, lr = lr, lg = lg, lb = lb, rr = rr, rg = rg, rb = rb,
                wrap = IsDescriptionColor(lr, lg, lb) and true or false,
            }
        end
    end

    local out = {}
    for _, e in ipairs(raw) do
        for _, x in ipairs(ExpandEntry(e, depth + 1)) do
            x.small = true
            out[#out + 1] = x
        end
    end
    reading[spellId] = nil
    return out
end

-- Font handling: lines are reused by the game, so original fonts must be restored.
local function RestoreFonts(tooltip)
    local list = tooltip.__teRestore
    if not list then return end
    for _, f in ipairs(list) do f.fs:SetFont(f.font, f.size, f.flags) end
    tooltip.__teRestore = nil
end

local function MakeSmall(tooltip, fs)
    if not fs then return end
    local font, size, flags = fs:GetFont()
    if not font then return end
    tooltip.__teRestore = tooltip.__teRestore or {}
    table.insert(tooltip.__teRestore, { fs = fs, font = font, size = size, flags = flags })
    fs:SetFont(font, size * SmallScale, flags)
end

local function Process(tooltip)
    if not Enabled or tooltip == scanner then return end
    local name = tooltip.GetName and tooltip:GetName()
    if not name then return end

    -- read the current lines and check for placeholders
    local entries, found = {}, false
    for i = 1, tooltip:NumLines() do
        local L = _G[name .. "TextLeft" .. i]
        local R = _G[name .. "TextRight" .. i]
        local lt = L and L:GetText()
        if lt then
            local rt = R and R:GetText()
            if rt == "" then rt = nil end
            local lr, lg, lb = L:GetTextColor()
            local rr, rg, rb
            if rt then rr, rg, rb = R:GetTextColor() end
            if lt:find(PATTERN) then found = true end
            entries[#entries + 1] = {
                l = lt, r = rt, lr = lr, lg = lg, lb = lb, rr = rr, rg = rg, rb = rb,
                wrap = (IsDescriptionColor(lr, lg, lb) or lt:find("\n")) and true or false,
            }
        end
    end
    if not found then return end

    local final = {}
    for _, e in ipairs(entries) do
        for _, x in ipairs(ExpandEntry(e, 1)) do final[#final + 1] = x end
    end

    RestoreFonts(tooltip)
    tooltip:ClearLines()
    for _, e in ipairs(final) do
        if e.r then
            tooltip:AddDoubleLine(e.l, e.r, e.lr, e.lg, e.lb, e.rr, e.rg, e.rb)
        else
            tooltip:AddLine(e.l, e.lr, e.lg, e.lb, e.wrap)
        end
    end
    -- Show() recalculates width and height with the new lines
    tooltip:Show()

    for i, e in ipairs(final) do
        if e.small then
            MakeSmall(tooltip, _G[name .. "TextLeft" .. i])
            if e.r then MakeSmall(tooltip, _G[name .. "TextRight" .. i]) end
        end
    end
    tooltip:Show()
end

local hooked = {}
local function Hook(tooltip)
    if hooked[tooltip] or tooltip == scanner then return end
    hooked[tooltip] = true
    tooltip:HookScript("OnTooltipSetSpell", Process)
    tooltip:HookScript("OnShow", Process)
    tooltip:HookScript("OnTooltipCleared", RestoreFonts)
end

if Enabled then
    for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
        local tooltip = _G[name]
        if tooltip then Hook(tooltip) end
    end

    -- Tooltips made by other UIs (e.g. talent frame): existing ones via EnumerateFrames,
    -- later ones by intercepting CreateFrame.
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

-- /tooltipembed 1234  prints in chat the lines that would be inserted
SLASH_TOOLTIPEMBED1 = "/tooltipembed"
SlashCmdList["TOOLTIPEMBED"] = function(arg)
    local id = tonumber(arg)
    if not id then
        DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[TooltipEmbed]|r usage: /tooltipembed <spellId>")
        return
    end
    for _, e in ipairs(Collect(id, 1)) do
        DEFAULT_CHAT_FRAME:AddMessage("|cffffff00[TooltipEmbed]|r " .. e.l .. (e.r and ("   " .. e.r) or ""))
    end
end