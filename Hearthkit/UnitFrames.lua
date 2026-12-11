local addonName, ns = ...

-- Places the player, target and focus frames around the screen center (player left, target
-- right, focus above target) while you have a target, a focus or a fight. Idle (none of those for
-- fadeDelay seconds), they either go back to their Edit Mode spot fully shown (idleClassic, so your
-- own health stays readable for healing) or fade out where they are.
-- Edit Mode still owns these frames: whenever it re-anchors one, the post-hook below moves it
-- back, except while Edit Mode is open. Disabling restores Blizzard's anchors.
-- Moving protected frames is blocked in combat, so placement waits for combat to end; entering
-- combat moves them to the center inside PLAYER_REGEN_DISABLED, which still runs unlocked. Alpha
-- isn't protected, so fading works any time. The gamepad UI keeps Blizzard's placement but fades.

local cfg
local inCombat = false
local placePending = false
local placing = false
local alpha, alphaTarget = 1, 1
local idle = false -- idle with idleClassic: frames sit at their Edit Mode spot

local function IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

local function EditModeOpen()
    return EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive()
end

local function Active()
    return cfg and cfg.enabled and not IsGamepadUI()
end

local function Exists(unit)
    local exists = UnitExists(unit)
    if issecretvalue and issecretvalue(exists) then return true end
    return exists
end

---------------------------------------------------------------------------
-- Placement
---------------------------------------------------------------------------

local function Anchor(frame, ...)
    frame:ClearAllPoints()
    frame:SetPoint(...)
end

local function Place()
    if InCombatLockdown() then
        placePending = true
        return
    end
    placing = true
    if Active() and not idle then
        Anchor(PlayerFrame, "TOPRIGHT", UIParent, "CENTER", cfg.x - cfg.gap / 2, cfg.y)
        Anchor(TargetFrame, "TOPLEFT", UIParent, "CENTER", cfg.x + cfg.gap / 2, cfg.y)
        if FocusFrame then Anchor(FocusFrame, "BOTTOMLEFT", TargetFrame, "TOPLEFT", 0, cfg.focusGap) end
    else
        for _, frame in ipairs({ PlayerFrame, TargetFrame, FocusFrame }) do
            if frame and frame.ApplySystemAnchor then frame:ApplySystemAnchor() end
        end
    end
    placing = false
end

for _, frame in ipairs({ PlayerFrame, TargetFrame, FocusFrame }) do
    if frame and frame.ApplySystemAnchor then
        hooksecurefunc(frame, "ApplySystemAnchor", function()
            if not placing and Active() and not EditModeOpen() then Place() end
        end)
    end
end

---------------------------------------------------------------------------
-- Fading
---------------------------------------------------------------------------

local fader = CreateFrame("Frame")
fader:Hide()

local function SetAlpha(value)
    alpha = value
    for _, frame in ipairs({ PlayerFrame, TargetFrame, FocusFrame }) do
        if frame then frame:SetAlpha(value) end
    end
end

local onFaded -- runs once when the current fade reaches its target

fader:SetScript("OnUpdate", function(self, elapsed)
    local step = elapsed / math.max(cfg.fadeTime, 0.01)
    if alpha < alphaTarget then
        SetAlpha(math.min(alphaTarget, alpha + step))
    else
        SetAlpha(math.max(alphaTarget, alpha - step))
    end
    if alpha == alphaTarget then
        self:Hide()
        local done = onFaded
        onFaded = nil
        if done then done() end
    end
end)

-- Faded frames would still catch clicks meant for the world around your character, so their mouse
-- is off while faded. EnableMouse is protected in combat, but faded frames only occur out of it,
-- and PLAYER_REGEN_DISABLED (still unlocked) turns it back on.
local function SetClickable(clickable)
    if InCombatLockdown() then return end
    for _, frame in ipairs({ PlayerFrame, TargetFrame, FocusFrame }) do
        if frame and frame:IsMouseEnabled() ~= clickable then frame:EnableMouse(clickable) end
    end
end

local function Busy()
    return inCombat or Exists("target") or Exists("focus")
end

-- A new fade replaces the previous one and its callback.
local function FadeTo(value, done)
    alphaTarget = value
    onFaded = done
    if alpha ~= alphaTarget then
        fader:Show()
    elseif done then
        onFaded = nil
        done()
    end
end

-- Moves the frames only when the idle state changes, and never while Edit Mode is open (it owns
-- them then; leaving it calls Place).
local function SetIdle(value)
    if idle == value then return end
    idle = value
    if not EditModeOpen() then Place() end
end

-- Showing is immediate (combat can only move the frames at its very start); going idle waits
-- cfg.fadeDelay so a quick retarget doesn't flicker, then fades out at the center, moves the frames
-- to their Edit Mode spot and fades them in there. Blizzard hides the target frame itself the
-- moment the target is gone; only the rest waits.
local fadeToken = 0

local function UpdateFade()
    fadeToken = fadeToken + 1
    if Busy() or EditModeOpen() then
        SetIdle(false)
        FadeTo(1)
        SetClickable(true)
        return
    end
    local token = fadeToken
    C_Timer.After(cfg.fadeDelay, function()
        if token ~= fadeToken or Busy() or EditModeOpen() then return end
        if cfg.enabled and cfg.idleClassic then
            SetClickable(true)
            -- Already there (or the gamepad UI, where nothing moves): just make sure they're shown.
            if idle or not Active() then
                SetIdle(true)
                FadeTo(1)
                return
            end
            FadeTo(0, function()
                if token ~= fadeToken or Busy() then return end
                SetIdle(true)
                FadeTo(1)
            end)
        elseif cfg.fade then
            SetIdle(false)
            FadeTo(cfg.fadedAlpha)
            SetClickable(cfg.fadedAlpha >= 0.5)
        else
            SetIdle(false)
            FadeTo(1)
            SetClickable(true)
        end
    end)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

table.insert(ns.OnLoad, function()
    cfg = ns.config.unitFrames
end)

ns.OnConfigReady(function()
    Place()
    UpdateFade()
end)

ns.OnConfigChanged("unitFrames", function()
    Place()
    UpdateFade()
end)

-- InCombatLockdown() is still false inside PLAYER_REGEN_DISABLED, so track combat from the events.
ns:On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    UpdateFade()
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if placePending then
        placePending = false
        Place()
    end
    UpdateFade()
end)

ns:On("PLAYER_TARGET_CHANGED", UpdateFade)
ns:On("PLAYER_FOCUS_CHANGED", UpdateFade)
ns:On("PLAYER_ENTERING_WORLD", UpdateFade)
ns:On("EDIT_MODE_LAYOUTS_UPDATED", UpdateFade)

if EditModeManagerFrame then
    EditModeManagerFrame:HookScript("OnShow", UpdateFade)
    EditModeManagerFrame:HookScript("OnHide", function()
        Place()
        UpdateFade()
    end)
end
