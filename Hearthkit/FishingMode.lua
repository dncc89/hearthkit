local addonName, ns = ...

-- Fishing mode: while on, Space is a one-button fishing key. Outside a cast it clicks a secure
-- macro button that casts Fishing; with no fishing pole in the main hand the press puts one on
-- instead (the fishingMode.equipmentSet equipment set if it exists, else a pole from the bags)
-- and the next press casts. During the Fishing channel Space is Interact (INTERACTTARGET), which
-- reels in the soft-targeted bobber. One press is one action: nothing casts or reels in by itself.
-- Space is rebound only after it is released, so the key-up of one press can't fire the next action.
-- The gear worn before the pole went on (every slot, so a set's other pieces come off too) is put
-- back on when you move during the channel, when combat starts and when the mode is turned off.
-- Combat hands Space back to Jump (cleared in PLAYER_REGEN_DISABLED, the last unlocked moment);
-- when combat ends and the mode is still on, the fishing binding comes back.
-- While on, the effects volume is raised to fishingMode.sfxVolume (never lowered) through
-- CVarSettings.Override, so the panel, Save and Load keep working with the user's own value;
-- turning the mode off or logging out puts it back. The mode starts off after login or /reload.
-- Toggled by a minimap button and /hk fish.

local KEY = "SPACE"
local SFX = "Sound_SFXVolume"
-- Mainline and Classic Fishing; the localized name is what the macro and the channel check use.
local FISHING_SPELLS = { 131474, 7620 }
local MAIN_HAND = INVSLOT_MAINHAND or 16
local OFF_HAND = INVSLOT_OFFHAND or 17
local FIRST_SLOT = INVSLOT_FIRST_EQUIPPED or 1
local LAST_SLOT = INVSLOT_LAST_EQUIPPED or 19
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
-- A press can fire on key down and key up; the gear from the first one stays the one to restore
-- while the swap is under way.
local SNAPSHOT_HOLD = 3

local GetSpellName = C_Spell and C_Spell.GetSpellName or function(id) return (GetSpellInfo(id)) end
local EquipItemByName = C_Item and C_Item.EquipItemByName or EquipItemByName
local GetContainerItemID = C_Container and C_Container.GetContainerItemID or GetContainerItemID
local GetContainerNumSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots

local owner = CreateFrame("Frame") -- owns the override binding
local waiter = CreateFrame("Frame") -- polls until Space is released
waiter:Hide()
local caster = CreateFrame("Button", "HearthkitFishingCastButton", UIParent, "SecureActionButtonTemplate")
caster:SetAttribute("type", "macro")
caster:RegisterForClicks("AnyUp", "AnyDown") -- fires on the edge ActionButtonUseKeyDown picks

local button
local on, inCombat, channeling = false, false, false
local bound -- what Space does now: "cast", "interact" or nil (the user's own binding)
local snapshot, snapshotAt -- slot -> item link worn before the pole went on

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

local function IsMoving()
    local speed = GetUnitSpeed("player")
    if speed == nil or (issecretvalue and issecretvalue(speed)) then return false end
    return speed > 0
end

local function PoleEquipped()
    return ns.IsFishingPole(GetInventoryItemID("player", MAIN_HAND))
end

local function BagPole()
    for bag = 0, LAST_BAG do
        for slot = 1, GetContainerNumSlots(bag) or 0 do
            local id = GetContainerItemID(bag, slot)
            if ns.IsFishingPole(id) then return id end
        end
    end
end

-- Localized weapon subtype for [equipped:] conditions ("Fishing Pole" in enUS).
local function PoleType()
    local info = C_Item and C_Item.GetItemSubClassInfo or GetItemSubClassInfo
    return info and info(Enum.ItemClass.Weapon, Enum.ItemWeaponSubclass.Fishingpole) or "Fishing Pole"
end

-- The macro line that puts a pole on, or nil when one is on or none is at hand.
local function EquipLine(poleType)
    if PoleEquipped() then return nil end
    local condition = "[noequipped:" .. poleType .. "] "
    local set = ns.config.fishingMode.equipmentSet
    if set and set ~= "" and C_EquipmentSet and C_EquipmentSet.GetEquipmentSetID(set) then
        return "/equipset " .. condition .. set
    end
    local pole = BagPole()
    if pole then return "/equip " .. condition .. "item:" .. pole end
end

local function TakeSnapshot()
    if snapshot and GetTime() - snapshotAt < SNAPSHOT_HOLD then return end
    snapshot, snapshotAt = {}, GetTime()
    for slot = FIRST_SLOT, LAST_SLOT do
        snapshot[slot] = GetInventoryItemLink("player", slot)
    end
end

-- Weapons first, so a one-hander and off hand replace a two-handed pole; slots that were empty
-- before stay as they are.
local function Restore()
    if not snapshot or InCombatLockdown() then return end
    local order = { MAIN_HAND, OFF_HAND }
    for slot = FIRST_SLOT, LAST_SLOT do
        if slot ~= MAIN_HAND and slot ~= OFF_HAND then order[#order + 1] = slot end
    end
    for _, slot in ipairs(order) do
        local link = snapshot[slot]
        if link and GetInventoryItemLink("player", slot) ~= link then EquipItemByName(link, slot) end
    end
    snapshot = nil
end

-- Runs before the secure click (out of combat only: the binding is cleared in combat). Same shape
-- as a hand-written fishing macro: the cast waits for [equipped:<pole>], so a press without a pole
-- only puts one on instead of failing with a "needs a fishing pole" error. With no pole at hand
-- the cast goes unconditioned, so the game's own error says why nothing happens.
caster:SetScript("PreClick", function(self)
    local spell = FishingName() or ""
    local poleType = PoleType()
    local equip = EquipLine(poleType)
    local text
    if equip then
        TakeSnapshot()
        text = equip .. "\n/cast [nochanneling,equipped:" .. poleType .. "] " .. spell
    elseif PoleEquipped() then
        text = "/cast [nochanneling,equipped:" .. poleType .. "] " .. spell
    else
        text = "/cast [nochanneling] " .. spell
    end
    self:SetAttribute("macrotext", text)
end)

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
        SetOverrideBindingClick(owner, true, KEY, caster:GetName(), "LeftButton")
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

local function RaiseVolume()
    local user = tonumber(ns.CVarSettings.UserValue(SFX)) or 0
    ns.CVarSettings.Override(SFX, math.max(user, ns.config.fishingMode.sfxVolume))
end

local function SetMode(value)
    if value == on then return end
    on = value
    if on then
        RaiseVolume()
    else
        ns.CVarSettings.Release(SFX)
        Restore()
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
        hint = "Click (or /hk fish) to make Space cast Fishing and reel in the bobber, one action per press. A fishing pole goes on first when needed and comes off when you move, fight or turn this off. Combat gives Space back to Jump.",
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
    if IsMoving() then Restore() end
    Update()
end)

ns:On("PLAYER_STARTED_MOVING", function()
    if channeling then Restore() end
end)

ns:On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    Restore()
    Update()
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if not on then Restore() end
    channeling = on and IsFishingChannel()
    Update()
end)

-- Panel and Load changes apply to a running mode at once.
ns.OnConfigChanged("fishingMode.sfxVolume", function()
    if on then RaiseVolume() end
end)

ns:On("PLAYER_LOGOUT", function()
    ns.CVarSettings.Release(SFX)
end)
