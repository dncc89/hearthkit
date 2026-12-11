local addonName, ns = ...

-- Draws the minimap pin layers (MinimapPins.lua) on the world map too, but only while it shows a
-- zone-level map (zone, dungeon, micro); continent and world views stay clean.
-- Hooked in as a map canvas data provider, the world map's own extension point; pins are plain
-- frames on the map canvas, counter-scaled so they keep their size while zooming. They take mouse
-- motion only, so clicks still reach the map.

local Pins = ns.MinimapPins

local provider
local container
local frames = {}
local shown = 0

local function Map()
    return provider and provider:GetMap()
end

local function ShowTooltip(owner)
    local ox, oy = owner:GetCenter()
    local reach = owner:GetWidth() / 2
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local first = true
    for i = 1, shown do
        local frame = frames[i]
        local fx, fy = frame:GetCenter()
        if fx and math.abs(fx - ox) <= reach and math.abs(fy - oy) <= reach then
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
        frame = CreateFrame("Frame", nil, container)
        frame.icon = frame:CreateTexture(nil, "OVERLAY")
        frame.icon:SetAllPoints()
        frame:SetMouseMotionEnabled(true)
        frame:SetMouseClickEnabled(false)
        frame:SetScript("OnEnter", ShowTooltip)
        frame:SetScript("OnLeave", GameTooltip_Hide)
        frames[index] = frame
    end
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

-- Positions every shown pin for the canvas's current size and zoom.
local function Place()
    local map = Map()
    if not map then return end
    local canvas = map:GetCanvas()
    local scale = (map.GetGlobalPinScale and map:GetGlobalPinScale() or 1) / map:GetCanvasScale()
    local width, height = canvas:GetWidth(), canvas:GetHeight()
    local size = Pins.PinSize()
    for i = 1, shown do
        local frame = frames[i]
        frame:SetScale(scale)
        frame:SetSize(size, size)
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", canvas, "TOPLEFT", width * frame.u / scale, -height * frame.v / scale)
    end
end

local function HideFrom(index)
    for i = index, shown do
        frames[i]:Hide()
        frames[i].point = nil
    end
end

local function ZoneLevel(mapId)
    local info = mapId and C_Map.GetMapInfo(mapId)
    return info and info.mapType >= Enum.UIMapType.Zone
end

local function Draw()
    local map = Map()
    local mapId = map and map:GetMapID()
    local count = 0
    if ns.QuestData.Lib() and ZoneLevel(mapId) then
        for _, layer in pairs(Pins.Layers()) do
            for _, point in ipairs(layer.points) do
                local u, v = ns.QuestData.MapPos(mapId, point[1], point[2], point[3])
                if u then
                    count = count + 1
                    local frame = AcquireFrame(count)
                    frame.layer = layer
                    frame.u, frame.v = u, v
                    SetIcon(frame, point)
                    frame:Show()
                end
            end
        end
    end
    HideFrom(count + 1)
    shown = count
    Place()
end

local function Attach()
    if provider or not WorldMapFrame then return end
    provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RefreshAllData() Draw() end
    function provider:RemoveAllData()
        HideFrom(1)
        shown = 0
    end
    function provider:OnCanvasScaleChanged() Place() end
    function provider:OnCanvasSizeChanged() Place() end

    -- Map pin frame levels are absolute (Blizzard's start at 2000); ours sit just under the player
    -- and group member arrows (falls back to the default pin level if that level type is gone).
    local level = WorldMapFrame:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_GROUP_MEMBER")
    container = CreateFrame("Frame", nil, WorldMapFrame:GetCanvas())
    container:SetAllPoints()
    container:SetFrameLevel(level - 2)

    WorldMapFrame:AddDataProvider(provider)
end

Pins.OnChanged(function()
    if provider and WorldMapFrame:IsShown() then Draw() end
end)

table.insert(ns.OnLoad, function()
    if EventUtil and EventUtil.ContinueOnAddOnLoaded then
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", Attach)
    else
        Attach()
    end
end)
