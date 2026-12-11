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

local POLL = 0.1 -- seconds between condition checks
local BAR_NAMES = {
    "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar",
    "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
    "MicroMenuContainer", "BagsBar",
    "GamepadMainActionBarFrame", "GamepadInfoHUD", -- shown only in the gamepad UI
}

local cfg
local inCombat = false
local alpha, target, leftAt = 1, 1, nil
local clickable = true
local unclickable = {} -- frames whose mouse Hearthkit switched off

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
local function Hovered()
    for _, name in ipairs(BAR_NAMES) do
        local bar = _G[name]
        if bar and bar:IsShown() and bar:IsMouseOver() then return true end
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

local function ForEachBar(fn)
    for _, name in ipairs(BAR_NAMES) do
        local bar = _G[name]
        if bar then fn(bar) end
    end
end

local function SetAlpha(value)
    alpha = value
    ForEachBar(function(bar) bar:SetAlpha(value) end)
end

local function SetClickable(value)
    if value == clickable or InCombatLockdown() then return end
    clickable = value
    if value then
        for frame in pairs(unclickable) do frame:EnableMouse(true) end
        wipe(unclickable)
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
    ForEachBar(Disable)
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
    -- Blizzard may reset a bar's alpha (layout updates, bars shown later); keep ours while fading.
    if cfg.fade and alpha == target then
        ForEachBar(function(bar)
            if math.abs(bar:GetAlpha() - alpha) > 0.01 then bar:SetAlpha(alpha) end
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
end)

-- InCombatLockdown() is still false inside PLAYER_REGEN_DISABLED, so buttons get their mouse back
-- here before the lockdown starts.
ns:On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    if cfg then Poll() end
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    PollNow()
end)

ns:On("PLAYER_TARGET_CHANGED", PollNow)
