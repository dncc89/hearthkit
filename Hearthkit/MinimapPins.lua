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
    local first = true
    for i = 1, shown do
        local frame = frames[i]
        local fx, fy = frame:GetCenter()
        if fx and math.abs(fx - ox) <= OVERLAP_PX and math.abs(fy - oy) <= OVERLAP_PX then
            if not first then GameTooltip:AddLine(" ") end
            frame.layer.tooltip(frame.point[7], GameTooltip)
            first = false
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
        frame:SetScript("OnEnter", ShowTooltip)
        frame:SetScript("OnLeave", GameTooltip_Hide)
        frames[index] = frame
    end
    frame:SetSize(pinSize, pinSize)
    return frame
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
    local reach = (radius * 1.5) ^ 2
    for _, layer in pairs(layers) do
        for _, point in ipairs(layer.points) do
            if point[1] == instance then
                local dx, dy = px - point[2], py - point[3]
                if dx * dx + dy * dy <= reach then
                    candidates[#candidates + 1] = { point, layer }
                end
            end
        end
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
            for _, entry in ipairs(candidates) do
                local point, layer = entry[1], entry[2]
                local dx, dy = px - point[2], py - point[3]
                local hide = layer.hideWithin and layer.hideWithin() or 0
                if rotate then
                    dx, dy = dx * cos - dy * sin, dx * sin + dy * cos
                end
                local nx, ny = dx / radius, dy / radius
                if dx * dx + dy * dy >= hide * hide and nx * nx + ny * ny <= EDGE * EDGE then
                    count = count + 1
                    local frame = AcquireFrame(count)
                    frame.layer = layer
                    SetIcon(frame, point)
                    frame:ClearAllPoints()
                    frame:SetPoint("CENTER", Minimap, "CENTER", nx * halfW, -ny * halfH)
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
function Pins.SetLayer(name, points, tooltip, hideWithin)
    layers[name] = { points = points, tooltip = tooltip, hideWithin = hideWithin }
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
