local addonName, ns = ...

-- Draws addon pins on the Blizzard minimap at any distance inside its view.
-- Pins are plain child frames of Minimap; no Blizzard frame or function is replaced or hooked.
--
-- A layer is a list of points: { instance, x, y, icon, isAtlas, alpha, data }.
-- x/y are world coordinates in HereBeDragons order (see ns.QuestData.WorldPos).

local Pins = {}
ns.MinimapPins = Pins

local CANDIDATE_INTERVAL = 0.5 -- seconds between re-collecting nearby points
local EDGE = 0.9               -- keep pins inside 90% of the minimap radius
local OVERLAP_PX = 8           -- pins this close share one tooltip

local layers = {}   -- name -> { points, tooltip }
local changedListeners = {}
local candidates = {} -- { point, layer } near the player
local keepClear = {}  -- name -> world points where no pin draws, leaving Blizzard's own blips visible
local nearClear = {}  -- keep-clear points near the player
local clearX, clearY = {}, {} -- this frame's minimap offsets of nearClear
local clearCovered = {}       -- this frame's { point, layer } entries hidden under each keep-clear spot
local frames = {}
local shown = 0
local sinceCollect = CANDIDATE_INTERVAL
local pinSize = 12

local driver = CreateFrame("Frame")

local function PlayerPosition()
    local posY, posX, _, instance = UnitPosition("player")
    if not posX then return end
    return instance, posX, posY
end

local function ShowTooltip(owner)
    local ox, oy = owner:GetCenter()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local seen, added = {}, 0
    local function Add(point, layer)
        if seen[point[7]] then return end
        seen[point[7]] = true
        if added > 0 then GameTooltip:AddLine(" ") end
        added = added + 1
        layer.tooltip(point[7], GameTooltip)
    end
    for i = 1, shown do
        local frame = frames[i]
        local fx, fy = frame:GetCenter()
        if fx and math.abs(fx - ox) <= OVERLAP_PX and math.abs(fy - oy) <= OVERLAP_PX then
            if frame.layer then Add(frame.point, frame.layer) end
            for _, entry in ipairs(frame.covered) do Add(entry[1], entry[2]) end
        end
    end
    GameTooltip:Show()
end

local function AcquireFrame(index)
    local frame = frames[index]
    if not frame then
        frame = CreateFrame("Frame", nil, Minimap)
        frame:SetFrameLevel(Minimap:GetFrameLevel() + 5)
        frame.icon = frame:CreateTexture(nil, "OVERLAY")
        frame.icon:SetAllPoints()
        frame.covered = {} -- { point, layer } hidden under this pin; its tooltip lists them too
        frame:SetScript("OnEnter", ShowTooltip)
        frame:SetScript("OnLeave", GameTooltip_Hide)
        frames[index] = frame
    end
    frame:SetSize(pinSize, pinSize)
    return frame
end

-- The shown pin among the first `count` that a pin at (x, y) would mostly cover.
local function CoveringFrame(count, x, y)
    local reach = pinSize * 0.75
    for i = 1, count do
        local frame = frames[i]
        if math.abs(frame.x - x) < reach and math.abs(frame.y - y) < reach then return frame end
    end
end

local function SetIcon(frame, point)
    if frame.point == point then return end
    frame.point = point
    if point[5] then
        frame.icon:SetAtlas(point[4])
    else
        frame.icon:SetTexture(point[4])
    end
    frame:SetAlpha(point[6] or 1)
end

local function CollectCandidates(instance, px, py, radius)
    wipe(candidates)
    wipe(nearClear)
    local reach = (radius * 1.5) ^ 2
    local function Near(point)
        if point[1] ~= instance then return false end
        local dx, dy = px - point[2], py - point[3]
        return dx * dx + dy * dy <= reach
    end
    for _, layer in pairs(layers) do
        for _, point in ipairs(layer.points) do
            if Near(point) then candidates[#candidates + 1] = { point, layer } end
        end
    end
    for _, points in pairs(keepClear) do
        for _, point in ipairs(points) do
            if Near(point) then nearClear[#nearClear + 1] = point end
        end
    end
    -- Higher-priority layers claim their spot first; pins they cover are not drawn.
    table.sort(candidates, function(a, b) return a[2].priority > b[2].priority end)
end

-- Minimap offset of a world point and its squared distance from the player, or nil past the edge.
-- sin/cos rotate the offset for a rotating minimap (0/1 when it doesn't).
local function Project(point, px, py, radius, sin, cos, halfW, halfH)
    local dx, dy = px - point[2], py - point[3]
    local distSq = dx * dx + dy * dy
    dx, dy = dx * cos - dy * sin, dx * sin + dy * cos
    local nx, ny = dx / radius, dy / radius
    if nx * nx + ny * ny > EDGE * EDGE then return end
    return nx * halfW, -ny * halfH, distSq
end

-- Index of the keep-clear spot (among the first `count`) that a pin at (x, y) would cover.
local function ClearSpotAt(count, x, y)
    local reach = pinSize * 0.75
    for i = 1, count do
        if math.abs(clearX[i] - x) < reach and math.abs(clearY[i] - y) < reach then return i end
    end
end

local function Draw(elapsed)
    local instance, px, py = PlayerPosition()
    local radius = C_Minimap.GetViewRadius()
    local count = 0

    if instance and radius and radius > 0 then
        sinceCollect = sinceCollect + elapsed
        if sinceCollect >= CANDIDATE_INTERVAL then
            sinceCollect = 0
            CollectCandidates(instance, px, py, radius)
        end

        local rotate = GetCVar("rotateMinimap") == "1"
        local facing = rotate and GetPlayerFacing()
        local sin, cos = 0, 1
        if facing then sin, cos = math.sin(facing), math.cos(facing) end
        local halfW, halfH = Minimap:GetWidth() / 2, Minimap:GetHeight() / 2

        if not rotate or facing then
            local clears = 0
            for _, point in ipairs(nearClear) do
                local x, y = Project(point, px, py, radius, sin, cos, halfW, halfH)
                if x then
                    clears = clears + 1
                    clearX[clears], clearY[clears] = x, y
                    clearCovered[clears] = clearCovered[clears] or {}
                    wipe(clearCovered[clears])
                end
            end

            for _, entry in ipairs(candidates) do
                local point, layer = entry[1], entry[2]
                local hide = layer.hideWithin and layer.hideWithin() or 0
                local x, y, distSq = Project(point, px, py, radius, sin, cos, halfW, halfH)
                local spot = x and ClearSpotAt(clears, x, y)
                if spot then
                    table.insert(clearCovered[spot], entry)
                elseif x and distSq >= hide * hide then
                    local owner = CoveringFrame(count, x, y)
                    if owner then
                        owner.covered[#owner.covered + 1] = entry
                    else
                        count = count + 1
                        local frame = AcquireFrame(count)
                        frame.layer = layer
                        frame.x, frame.y = x, y
                        wipe(frame.covered)
                        SetIcon(frame, point)
                        frame.icon:Show()
                        frame:ClearAllPoints()
                        frame:SetPoint("CENTER", Minimap, "CENTER", x, y)
                        frame:Show()
                    end
                end
            end

            -- A keep-clear spot hiding pins gets an invisible hover target that lists them,
            -- since Blizzard's blip tooltip there shows no quest levels.
            for i = 1, clears do
                if #clearCovered[i] > 0 then
                    count = count + 1
                    local frame = AcquireFrame(count)
                    frame.layer, frame.point = nil, nil
                    frame.x, frame.y = clearX[i], clearY[i]
                    wipe(frame.covered)
                    for _, entry in ipairs(clearCovered[i]) do frame.covered[#frame.covered + 1] = entry end
                    frame.icon:Hide()
                    frame:ClearAllPoints()
                    frame:SetPoint("CENTER", Minimap, "CENTER", clearX[i], clearY[i])
                    frame:Show()
                end
            end
        end
    end

    for i = count + 1, shown do
        frames[i]:Hide()
        frames[i].point = nil
    end
    shown = count
end

driver:SetScript("OnUpdate", function(_, elapsed)
    if Minimap:IsVisible() then Draw(elapsed) end
end)

local function NotifyChanged()
    sinceCollect = CANDIDATE_INTERVAL
    for _, fn in ipairs(changedListeners) do fn() end
end

-- Replace a layer's points; tooltip(data, GameTooltip) adds lines for one pin.
-- hideWithin(), if given, returns yards around the player where the layer's pins stay hidden.
-- Where pins overlap, only the highest `priority` (default 0) is drawn.
function Pins.SetLayer(name, points, tooltip, hideWithin, priority)
    layers[name] = { points = points, tooltip = tooltip, hideWithin = hideWithin, priority = priority or 0 }
    NotifyChanged()
end

-- Set (or clear with nil) a named list of world points { instance, x, y } that pins never cover.
function Pins.SetKeepClear(name, points)
    keepClear[name] = points
    NotifyChanged()
end

function Pins.ClearLayer(name)
    layers[name] = nil
    NotifyChanged()
end

function Pins.SetPinSize(size)
    pinSize = size
    NotifyChanged()
end

function Pins.PinSize()
    return pinSize
end

-- The layers by name, read-only; WorldMapPins.lua draws the same points on the world map.
function Pins.Layers()
    return layers
end

-- fn runs whenever a layer or the pin size changes.
function Pins.OnChanged(fn)
    table.insert(changedListeners, fn)
end
