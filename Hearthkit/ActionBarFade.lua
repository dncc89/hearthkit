local addonName, ns = ...

-- Fades the bottom UI (action bars, XP/reputation bars, micro menu, bags bar, and in the gamepad UI
-- its action bar and backpack HUD) out unless you have a target, are in combat, have a bag or the
-- spellbook open, hold something on the cursor to place, hover one of them, or (in the gamepad UI)
-- press a controller button. Conditions are polled, so load-on-demand frames (the spellbook) need
-- no hooks.
-- Only alpha and, while faded below 0.5, the frames' mouse change: faded frames would otherwise
-- catch clicks meant for the world. Hovering is checked by geometry, so it still works then, and
-- showing makes them clickable again. EnableMouse is protected in combat, but frames are only faded
-- out of it, and PLAYER_REGEN_DISABLED (still unlocked) turns it back on. Edit Mode and the gamepad
-- action bar editor keep everything visible.
-- The hide options take the bags bar and micro menu out the same way, for good: alpha 0 and mouse
-- off whatever the fade does, never Hide(), which would run Blizzard's OnHide scripts tainted.
-- Vehicles and pet battles move the micro menu onto their own bar, out of the hidden container, so
-- it shows and works there. The end caps (gryphons) only get alpha 0; Blizzard only shows/hides them.

local POLL = 0.1 -- seconds between condition checks
local BAR_NAMES = {
    "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar",
    "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
    "MicroMenuContainer", "BagsBar",
    "GamepadMainActionBarFrame", "GamepadInfoHUD", -- shown only in the gamepad UI
}
local HIDE_OPTIONS = { BagsBar = "hideBags", MicroMenuContainer = "hideMicroMenu" }

local cfg
local inCombat = false
local alpha, target, leftAt = 1, 1, nil
local clickable = true
local unclickable = {} -- frames whose mouse Hearthkit switched off
local hiddenMouse = {} -- frames whose mouse the hide options switched off
local hidePending = false

local function IsHidden(name)
    local key = HIDE_OPTIONS[name]
    return key ~= nil and cfg[key] == true
end

local function IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

local function EditModeOpen()
    return (EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive())
        or (GamepadActionBarEditFrame and GamepadActionBarEditFrame:IsShown())
end

-- Any controller button (triggers and shoulders included, sticks not) counts as a reason to show.
-- Sampled every frame so a quick tap between polls isn't missed.
local padPressed = false
local function PadButtonDown()
    local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
    if not state then return false end
    for _, down in ipairs(state.buttons) do
        if down then return true end
    end
    return false
end

local function Exists(unit)
    local exists = UnitExists(unit)
    if issecretvalue and issecretvalue(exists) then return true end
    return exists
end

local function SpellBookOpen()
    local frame = PlayerSpellsFrame
    return frame and frame.SpellBookFrame and frame.SpellBookFrame:IsVisible()
end

-- Checked by geometry (IsMouseOver), so faded frames with their mouse off are still found.
local function ForEachBar(fn)
    for _, name in ipairs(BAR_NAMES) do
        local bar = _G[name]
        if bar then fn(bar, name) end
    end
end

local function Hovered()
    for _, name in ipairs(BAR_NAMES) do
        local bar = _G[name]
        if bar and bar:IsShown() and not IsHidden(name) and bar:IsMouseOver() then return true end
    end
    return false
end

local function Visible()
    local pressed = padPressed
    padPressed = false
    return not cfg.fade or EditModeOpen() or inCombat or Exists("target")
        or (IsAnyBagOpen and IsAnyBagOpen()) or SpellBookOpen() or GetCursorInfo() ~= nil
        or pressed or Hovered()
end

local function BarAlpha(name)
    return IsHidden(name) and 0 or alpha
end

local function SetAlpha(value)
    alpha = value
    ForEachBar(function(bar, name) bar:SetAlpha(BarAlpha(name)) end)
end

-- True when frame sits inside a bar that fades (shown, not hidden by an option).
local function UnderFadingBar(frame)
    local bars = {}
    ForEachBar(function(bar, name) if not IsHidden(name) then bars[bar] = true end end)
    while frame do
        if bars[frame] then return true end
        frame = frame:GetParent()
    end
    return false
end

-- Applies the hide options: alpha and mouse of the bags bar and micro menu, the end caps' alpha.
-- Released frames get their mouse back, or wait in the fade's list while faded bars ignore clicks.
local function ApplyHidden()
    if not cfg then return end
    local caps = MainActionBar and MainActionBar.EndCaps
    if caps then caps:SetAlpha(cfg.hideEndCaps and 0 or 1) end
    for name in pairs(HIDE_OPTIONS) do
        local bar = _G[name]
        if bar then bar:SetAlpha(BarAlpha(name)) end
    end
    if InCombatLockdown() then
        hidePending = true
        return
    end
    hidePending = false
    local keep = {}
    local function Disable(frame)
        if frame:IsMouseEnabled() then
            frame:EnableMouse(false)
            hiddenMouse[frame] = true
        end
        if hiddenMouse[frame] then keep[frame] = true end
        for _, child in ipairs({ frame:GetChildren() }) do Disable(child) end
    end
    for name in pairs(HIDE_OPTIONS) do
        local bar = _G[name]
        if bar and IsHidden(name) then Disable(bar) end
    end
    for frame in pairs(hiddenMouse) do
        if not keep[frame] then
            hiddenMouse[frame] = nil
            if not clickable and UnderFadingBar(frame) then
                unclickable[frame] = true
            else
                frame:EnableMouse(true)
            end
        end
    end
end

local function SetClickable(value)
    if value == clickable or InCombatLockdown() then return end
    clickable = value
    if value then
        for frame in pairs(unclickable) do frame:EnableMouse(true) end
        wipe(unclickable)
        ApplyHidden() -- frames hidden while faded got their mouse back above
        return
    end
    -- Buttons sit at different depths (micro buttons inside MicroMenu, bag slots inside BagsBar).
    local function Disable(frame)
        if frame:IsMouseEnabled() then
            frame:EnableMouse(false)
            unclickable[frame] = true
        end
        for _, child in ipairs({ frame:GetChildren() }) do Disable(child) end
    end
    ForEachBar(function(bar, name)
        if not IsHidden(name) then Disable(bar) end
    end)
end

local driver = CreateFrame("Frame")
local sincePoll = POLL

local function Poll()
    if Visible() then
        target, leftAt = 1, nil
    else
        leftAt = leftAt or GetTime()
        if GetTime() - leftAt >= cfg.fadeDelay then target = cfg.fadedAlpha end
    end
    SetClickable(target >= 0.5)
    -- Blizzard may reset a bar's alpha (layout updates, bars shown later); keep ours while fading,
    -- and hidden bars at 0 always.
    if alpha == target then
        local fading = cfg.fade
        ForEachBar(function(bar, name)
            if fading or IsHidden(name) then
                local value = BarAlpha(name)
                if math.abs(bar:GetAlpha() - value) > 0.01 then bar:SetAlpha(value) end
            end
        end)
    end
end

driver:SetScript("OnUpdate", function(_, elapsed)
    if not cfg then return end
    if not padPressed and IsGamepadUI() and PadButtonDown() then padPressed = true end
    sincePoll = sincePoll + elapsed
    if sincePoll >= POLL then
        sincePoll = 0
        Poll()
    end
    if alpha ~= target then
        local step = elapsed / math.max(cfg.fadeTime, 0.01)
        if alpha < target then
            SetAlpha(math.min(target, alpha + step))
        else
            SetAlpha(math.max(target, alpha - step))
        end
    end
end)

local function PollNow()
    sincePoll = POLL
end

table.insert(ns.OnLoad, function()
    cfg = ns.config.actionBars
    -- Vehicles and pet battles move the micro menu out of (and back into) its hidden container.
    if MicroMenu then hooksecurefunc(MicroMenu, "SetParent", ApplyHidden) end
end)

ns.OnConfigReady(ApplyHidden)
ns.OnConfigChanged("actionBars", ApplyHidden)

-- InCombatLockdown() is still false inside PLAYER_REGEN_DISABLED, so buttons get their mouse back
-- here before the lockdown starts.
ns:On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    if cfg then Poll() end
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if hidePending then ApplyHidden() end
    PollNow()
end)

ns:On("PLAYER_TARGET_CHANGED", PollNow)
