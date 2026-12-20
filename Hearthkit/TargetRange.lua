local addonName, ns = ...

-- One line above an attackable target's nameplate: its distance bracket and, for hostile (red) mobs
-- that aren't fighting yet, a guessed aggro radius, colored by whether you're inside it.
-- Addons can't read an NPC's position, only whether it's within an item's use range, so distance
-- comes from the item range checks LibRangeCheck-3.0 uses on Forever (brackets of 5-10 yd).
-- The aggro radius is Classic's rule of thumb: 20 yd at equal level, 1 yd more per level the mob is
-- above you (1 less below), within 5-45 yd. Forever has retuned aggro, so it's only a guess.
-- Without a nameplate (enemy nameplates off, instances) the line sits above the target frame.

local TargetRange = {}
ns.TargetRange = TargetRange

local UPDATE_INTERVAL = 0.1 -- seconds
local BASE_AGGRO, MIN_AGGRO, MAX_AGGRO = 20, 5, 45
local SKULL_LEVELS = 10 -- a "??" mob counts as this many levels above you

-- Upper bound of each bracket in yards, with items whose use range it is (LibRangeCheck-3.0's
-- Era/Forever harm items; whichever the client knows is used).
local BRACKETS = {
    { 5, { 8149, 15826, 16308, 17117, 22259, 22432, 206466, 208760, 208855, 209027, 209057, 213036, 221199, 225943 } },
    { 10, { 9606, 9618, 9619, 9620, 9621, 10699, 17626, 17689, 226472 } },
    { 15, { 4559 } },
    { 20, { 1191, 4388, 10645, 13892, 17757, 18209, 22048, 202251, 227936, 232344 } },
    { 25, { 13289 } },
    { 30, { 835, 1404, 1434, 2091, 3434, 4479, 4480, 4481, 4941, 5079, 5457, 6436, 7344, 7734, 9328, 9394,
        10588, 10716, 10720, 11522, 11565, 12288, 12646, 12647, 13213, 13509, 13514, 17202, 17310, 20084,
        20908, 21038, 21713, 22200, 22206, 22218, 220649, 228576, 233226 } },
    { 35, { 1399, 1402, 18904, 220568, 233216 } },
    { 40, { 4945, 8348, 191414, 208773, 208843, 209047 } },
    { 45, { 221316 } },
}

local COLOR = {
    inside = { 1, 0.25, 0.25 },
    edge = { 1, 0.82, 0 },
    clear = { 0.9, 0.9, 0.9 },
}

-- Guessed aggro radius in yards; mobLevel -1 is a "??" mob.
function TargetRange.AggroRadius(mobLevel, playerLevel)
    local diff = mobLevel < 0 and SKULL_LEVELS or mobLevel - playerLevel
    return math.max(MIN_AGGRO, math.min(MAX_AGGRO, BASE_AGGRO + diff))
end

-- Distance bounds from range checks: inRange(items) returns true/false, or nil when none of the
-- bracket's items can be checked. Returns low, high (high nil past the last bracket), or nothing
-- when no bracket could be checked.
function TargetRange.Bracket(inRange)
    local low, known = 0, false
    for _, bracket in ipairs(BRACKETS) do
        local result = inRange(bracket[2])
        if result == true then return low, bracket[1] end
        if result == false then
            low, known = bracket[1], true
        end
    end
    if known then return low, nil end
end

-- "inside" when the whole bracket is within the radius, "clear" when it's all outside, else "edge".
function TargetRange.Classify(low, high, aggro)
    if high and high <= aggro then return "inside" end
    if low >= aggro then return "clear" end
    return "edge"
end

local function Plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local function InRange(items)
    for _, id in ipairs(items) do
        local result = Plain(C_Item.IsItemInRange(id, "target"))
        if result ~= nil then return result end
    end
end

local cfg
local frame = CreateFrame("Frame", nil, UIParent)
frame:SetSize(1, 1)
frame:Hide()
local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
text:SetPoint("BOTTOM")

local anchoredTo
local function Anchor()
    local plate = C_NamePlate.GetNamePlateForUnit("target", issecure())
    local target = plate or TargetFrame
    if target == anchoredTo then return end
    anchoredTo = target
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOM", target, "TOP", 0, plate and 2 or 4)
end

local function Update()
    if not (cfg and cfg.enabled) or not UnitExists("target") or not Plain(UnitCanAttack("player", "target"))
        or Plain(UnitIsDead("target")) ~= false then
        frame:Hide()
        return
    end
    local low, high = TargetRange.Bracket(InRange)
    if not low then
        frame:Hide()
        return
    end

    local distance = high and ("%d–%d yd"):format(low, high) or (">%d yd"):format(low)
    local aggro
    local reaction = Plain(UnitReaction("target", "player"))
    if reaction and reaction <= 3 and Plain(UnitAffectingCombat("target")) == false then
        local mobLevel, playerLevel = Plain(UnitLevel("target")), Plain(UnitLevel("player"))
        if mobLevel and playerLevel then aggro = TargetRange.AggroRadius(mobLevel, playerLevel) end
    end

    if aggro then
        text:SetText(("%s · aggro ~%d"):format(distance, aggro))
        text:SetTextColor(unpack(COLOR[TargetRange.Classify(low, high, aggro)]))
    else
        text:SetText(distance)
        text:SetTextColor(unpack(COLOR.clear))
    end
    Anchor()
    frame:Show()
end

local driver = CreateFrame("Frame")
local elapsedSince = 0
driver:SetScript("OnUpdate", function(_, elapsed)
    elapsedSince = elapsedSince + elapsed
    if elapsedSince < UPDATE_INTERVAL then return end
    elapsedSince = 0
    Update()
end)

local function Retarget()
    anchoredTo = nil
    Update()
end

table.insert(ns.OnLoad, function()
    cfg = ns.config.targetRange
    -- Range checks need the items' data on the client; ask for all of it up front.
    for _, bracket in ipairs(BRACKETS) do
        for _, id in ipairs(bracket[2]) do
            if C_Item.DoesItemExistByID(id) then C_Item.RequestLoadItemDataByID(id) end
        end
    end
end)

ns:On("PLAYER_TARGET_CHANGED", Retarget)
ns:On("NAME_PLATE_UNIT_ADDED", Retarget)
ns:On("NAME_PLATE_UNIT_REMOVED", Retarget)
