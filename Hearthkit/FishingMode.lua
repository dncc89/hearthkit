local addonName, ns = ...

-- Fishing mode: while on, Space is a one-button fishing key. Outside a cast it casts Fishing;
-- during the Fishing channel it is Interact (INTERACTTARGET), which reels in the soft-targeted
-- bobber. One press is one action: nothing casts or reels in by itself. Space is rebound only
-- after it is released, so the key-up of one press can't fire the next action.
-- Combat hands Space back to Jump (cleared in PLAYER_REGEN_DISABLED, the last unlocked moment);
-- when combat ends and the mode is still on, the fishing binding comes back.
-- While on, the effects volume is raised to fishingMode.sfxVolume (never lowered) through
-- CVarSettings.Override, so the panel, Save and Load keep working with the user's own value;
-- turning the mode off or logging out puts it back. The mode starts off after login or /reload.
-- Toggled by a minimap button and /hk fish.

local KEY = "SPACE"
local SFX = "Sound_SFXVolume"
-- Mainline and Classic Fishing; the localized name is what the binding and the channel check use.
local FISHING_SPELLS = { 131474, 7620 }

local GetSpellName = C_Spell and C_Spell.GetSpellName or function(id) return (GetSpellInfo(id)) end

local owner = CreateFrame("Frame") -- owns the override binding
local waiter = CreateFrame("Frame") -- polls until Space is released
waiter:Hide()

local button
local on, inCombat, channeling = false, false, false
local bound -- what Space does now: "cast", "interact" or nil (the user's own binding)

local function FishingName()
    for _, id in ipairs(FISHING_SPELLS) do
        local name = GetSpellName(id)
        if name then return name end
    end
end

local function IsFishingChannel()
    local name = UnitChannelInfo("player")
    if name == nil or (issecretvalue and issecretvalue(name)) then return false end
    return name == FishingName()
end

local function KeyHeld()
    return IsKeyDown and IsKeyDown(KEY)
end

local function Wanted()
    if not on or inCombat then return nil end
    return channeling and "interact" or "cast"
end

local function Bind(mode)
    ClearOverrideBindings(owner)
    if mode == "cast" then
        local name = FishingName()
        if name then SetOverrideBindingSpell(owner, true, KEY, name) end
    elseif mode == "interact" then
        SetOverrideBinding(owner, true, KEY, "INTERACTTARGET")
    end
    bound = mode
end

-- Handing Space back (off, combat) happens at once; binding a fishing action waits for the key
-- to come up.
local function Update()
    local mode = Wanted()
    if mode == bound or InCombatLockdown() then
        waiter:Hide()
        return
    end
    if mode and KeyHeld() then
        waiter:Show()
        return
    end
    waiter:Hide()
    Bind(mode)
end

waiter:SetScript("OnUpdate", Update)

local function SetMode(value)
    if value == on then return end
    on = value
    local CVars = ns.CVarSettings
    if on then
        local user = tonumber(CVars.UserValue(SFX)) or 0
        CVars.Override(SFX, math.max(user, ns.config.fishingMode.sfxVolume))
    else
        CVars.Release(SFX)
    end
    channeling = on and IsFishingChannel()
    Update()
    if button then button:SetOn(on) end
    if not on then
        ns.ShowNotice("Fishing mode off")
    elseif inCombat then
        ns.ShowNotice("Fishing mode on after combat")
    else
        ns.ShowNotice("Fishing mode on")
    end
end

function ns.ToggleFishingMode()
    SetMode(not on)
end

table.insert(ns.OnLoad, function()
    button = ns.CreateMinimapButton({
        name = "Fishing",
        icon = "Interface\\Icons\\Trade_Fishing",
        title = "Fishing mode",
        hint = "Click (or /hk fish) to make Space cast Fishing and reel in the bobber, one action per press. Combat gives Space back to Jump.",
        angle = 230, -- left, below the Guide button (205)
        onClick = ns.ToggleFishingMode,
    })
    button:SetOn(on)
end)

ns:On("UNIT_SPELLCAST_CHANNEL_START", function(unit)
    if unit ~= "player" or not on then return end
    channeling = IsFishingChannel()
    Update()
end)

ns:On("UNIT_SPELLCAST_CHANNEL_STOP", function(unit)
    if unit ~= "player" or not channeling then return end
    channeling = false
    Update()
end)

ns:On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    Update()
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    channeling = on and IsFishingChannel()
    Update()
end)

ns:On("PLAYER_LOGOUT", function()
    ns.CVarSettings.Release(SFX)
end)
