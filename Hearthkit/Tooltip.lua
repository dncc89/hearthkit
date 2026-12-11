local addonName, ns = ...

-- Default-anchored tooltips follow the cursor with mouse and keyboard; the gamepad UI keeps
-- Blizzard's placement. The tooltip opens toward the screen's center from the cursor (below it
-- in the top half, to the left of it in the right half), so it never runs off an edge.
-- Post-hook only: Blizzard's function runs unchanged first, then the tooltip is re-anchored.
-- Also sets the tooltips' background opacity and can hide the health bar under unit tooltips;
-- both only change widget colors/alpha, never Blizzard's tables, so nothing gets tainted.

local GAP_X, GAP_ABOVE, GAP_BELOW = 12, 8, 24 -- px; the cursor graphic hangs down-right

local function IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

local function Place(tooltip)
    local x, y = GetCursorPosition()
    local uiScale = UIParent:GetEffectiveScale()
    local below = y / uiScale > UIParent:GetHeight() / 2
    local leftward = x / uiScale > UIParent:GetWidth() / 2

    local point = (below and "TOP" or "BOTTOM") .. (leftward and "RIGHT" or "LEFT")
    local scale = tooltip:GetEffectiveScale()
    local dx = leftward and -GAP_X or GAP_X
    local dy = below and -GAP_BELOW or GAP_ABOVE
    tooltip:ClearAllPoints()
    tooltip:SetPoint(point, UIParent, "BOTTOMLEFT", x / scale + dx, y / scale + dy)
end

-- The tooltip we anchored; another SetOwner call (a new owner or anchor) ends following.
local following

hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip, parent)
    following = nil
    if tooltip ~= GameTooltip or not ns.config.tooltip.followCursor or IsGamepadUI() then return end
    tooltip:SetOwner(parent, "ANCHOR_NONE")
    following = parent
    Place(tooltip)
end)

GameTooltip:HookScript("OnUpdate", function(tooltip)
    if not following then return end
    if tooltip:GetOwner() ~= following or tooltip:GetAnchorType() ~= "ANCHOR_NONE" then
        following = nil
        return
    end
    Place(tooltip)
end)

GameTooltip:HookScript("OnHide", function()
    following = nil
end)

---------------------------------------------------------------------------
-- Look
---------------------------------------------------------------------------

local KNOWN = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }
local ready = false

-- Blizzard sets the background to its color at full alpha on load, on every hide and on every
-- style change; keep its color and swap in ours for the alpha.
local function SetOpacity(tooltip)
    local slice = tooltip and tooltip.NineSlice
    if not slice then return end
    local r, g, b = slice:GetCenterColor()
    slice:SetCenterColor(r, g, b, ns.config.tooltip.opacity)
end

-- Alpha instead of Hide: Blizzard shows the bar for every unit tooltip, and alpha stays put.
local function ApplyLook()
    for _, name in ipairs(KNOWN) do SetOpacity(_G[name]) end
    local bar = GameTooltip.StatusBar
    if bar then bar:SetAlpha(ns.config.tooltip.healthBar and 1 or 0) end
end

hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tooltip)
    if ready then SetOpacity(tooltip) end
end)

ns.OnConfigReady(function()
    ready = true
    ApplyLook()
end)
ns.OnConfigChanged("tooltip.", ApplyLook)
