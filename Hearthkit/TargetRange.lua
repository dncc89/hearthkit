local addonName, ns = ...

-- Aggro warning: a pulsing glow around a hostile (red) target's nameplate while it isn't fighting
-- yet: yellow when you're within APPROACH_YARDS of its guessed aggro radius, red once you may be
-- inside it. Nothing otherwise.
-- Addons can't read an NPC's position, only whether it's within an item's use range, so distance
-- comes from the item range checks LibRangeCheck-3.0 uses on Forever (brackets of 5-10 yd), and only
-- for the target. The aggro radius is Classic's rule of thumb: 20 yd at equal level, 1 yd more per
-- level the mob is above you (1 less below), within 5-45 yd. Forever has retuned aggro, so it's only
-- a guess. Without a nameplate (enemy nameplates off, instances) the glow wraps the target frame.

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

local APPROACH_YARDS = 5 -- yellow while the bracket starts less than this beyond the radius (one step)
local GLOW_TEXTURES = {
    yellow = "Interface\\AddOns\\Hearthkit\\Media\\GlowYellow.tga",
    red = "Interface\\AddOns\\Hearthkit\\Media\\GlowRed.tga",
}
local GLOW_TEXELS = 64 -- texture size; keep in step with tools/gen-glow.lua
local GLOW_CORNER = 24 -- corner slice, texels and px
local GLOW_OUTSET = 16 -- px from the texture border to its bright line (gen-glow's EDGE)
local APPEAR_SECONDS = 0.2
local BREATHE_SECONDS = 0.7 -- one fade down (or back up)
local BREATHE_LOW = 0.4 -- alpha at the bottom of a breath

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

-- Warning color for a bracket against the radius: "red" when you may be inside it, "yellow" when
-- the bracket starts less than APPROACH_YARDS beyond it, nil when farther.
function TargetRange.Warning(low, high, aggro)
    if TargetRange.Classify(low, high, aggro) ~= "clear" then return "red" end
    if low < aggro + APPROACH_YARDS then return "yellow" end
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

-- The glow: Media/GlowYellow.tga or GlowRed.tga (tools/gen-glow.lua in the vault) nine-sliced around
-- the anchored frame, its bright rounded line on the frame's edge. It fades in, then breathes.
local frame = CreateFrame("Frame", nil, UIParent)
frame:Hide()

local CUT = GLOW_CORNER / GLOW_TEXELS
-- point, then texcoords left, right, top, bottom; corners keep their size, edges stretch between.
local PIECES = {
    TOPLEFT = { 0, CUT, 0, CUT },
    TOPRIGHT = { 1 - CUT, 1, 0, CUT },
    BOTTOMLEFT = { 0, CUT, 1 - CUT, 1 },
    BOTTOMRIGHT = { 1 - CUT, 1, 1 - CUT, 1 },
    TOP = { CUT, 1 - CUT, 0, CUT },
    BOTTOM = { CUT, 1 - CUT, 1 - CUT, 1 },
    LEFT = { 0, CUT, CUT, 1 - CUT },
    RIGHT = { 1 - CUT, 1, CUT, 1 - CUT },
}
local piece = {}
for point, coords in pairs(PIECES) do
    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetTexCoord(unpack(coords))
    piece[point] = texture
end

local shownColor
local function SetColor(color)
    if color == shownColor then return end
    shownColor = color
    for _, texture in pairs(piece) do texture:SetTexture(GLOW_TEXTURES[color]) end
end
for _, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
    piece[point]:SetSize(GLOW_CORNER, GLOW_CORNER)
    piece[point]:SetPoint(point)
end
piece.TOP:SetPoint("TOPLEFT", piece.TOPLEFT, "TOPRIGHT")
piece.TOP:SetPoint("BOTTOMRIGHT", piece.TOPRIGHT, "BOTTOMLEFT")
piece.BOTTOM:SetPoint("TOPLEFT", piece.BOTTOMLEFT, "TOPRIGHT")
piece.BOTTOM:SetPoint("BOTTOMRIGHT", piece.BOTTOMRIGHT, "BOTTOMLEFT")
piece.LEFT:SetPoint("TOPLEFT", piece.TOPLEFT, "BOTTOMLEFT")
piece.LEFT:SetPoint("BOTTOMRIGHT", piece.BOTTOMLEFT, "TOPRIGHT")
piece.RIGHT:SetPoint("TOPLEFT", piece.TOPRIGHT, "BOTTOMLEFT")
piece.RIGHT:SetPoint("BOTTOMRIGHT", piece.BOTTOMRIGHT, "TOPRIGHT")

local function AlphaGroup(from, to, seconds, looping)
    local group = frame:CreateAnimationGroup()
    if looping then group:SetLooping(looping) end
    local alpha = group:CreateAnimation("Alpha")
    alpha:SetFromAlpha(from)
    alpha:SetToAlpha(to)
    alpha:SetDuration(seconds)
    alpha:SetSmoothing("IN_OUT")
    return group
end
local appear = AlphaGroup(0, 1, APPEAR_SECONDS)
local breathe = AlphaGroup(1, BREATHE_LOW, BREATHE_SECONDS, "BOUNCE")
appear:SetScript("OnFinished", function() breathe:Play() end)
frame:SetScript("OnShow", function() appear:Play() end)
frame:SetScript("OnHide", function()
    appear:Stop()
    breathe:Stop()
end)

local anchoredTo
local function Anchor()
    local plate = C_NamePlate.GetNamePlateForUnit("target", issecure())
    local target = plate and (plate.UnitFrame or plate) or TargetFrame
    if target == anchoredTo then return end
    anchoredTo = target
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", target, "TOPLEFT", -GLOW_OUTSET, GLOW_OUTSET)
    frame:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", GLOW_OUTSET, -GLOW_OUTSET)
end

-- Warning color for the target ("yellow"/"red"), or nil: only hostile mobs not fighting yet.
local function TargetWarning()
    if not UnitExists("target") or not Plain(UnitCanAttack("player", "target"))
        or Plain(UnitIsDead("target")) ~= false then
        return
    end
    local reaction = Plain(UnitReaction("target", "player"))
    if not reaction or reaction > 3 or Plain(UnitAffectingCombat("target")) ~= false then return end
    local mobLevel, playerLevel = Plain(UnitLevel("target")), Plain(UnitLevel("player"))
    if not (mobLevel and playerLevel) then return end
    local low, high = TargetRange.Bracket(InRange)
    if not low then return end
    return TargetRange.Warning(low, high, TargetRange.AggroRadius(mobLevel, playerLevel))
end

local function Update()
    local color = cfg and cfg.enabled and TargetWarning()
    if not color then
        frame:Hide()
        return
    end
    SetColor(color)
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
