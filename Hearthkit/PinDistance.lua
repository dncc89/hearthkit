local addonName, ns = ...

-- Distance to Blizzard's map pin (the user waypoint, also set by clicking a Guide step), as a line
-- under the minimap while a pin is set. Straight-line yards from the pin's map position and yours;
-- hidden when the pin is on another continent or your position is unknown (instances).

local PinDistance = {}
ns.PinDistance = PinDistance

local UPDATE_INTERVAL = 0.2 -- seconds
local OFFSET_Y = -48        -- below the minimap, clear of the coordinates line under it

-- Yards between two world points given as (a1, b1) and (a2, b2) in the same order.
function PinDistance.Yards(a1, b1, a2, b2)
    local da, db = a1 - a2, b1 - b2
    return math.sqrt(da * da + db * db)
end

function PinDistance.Format(yards)
    if yards >= 1000 then return ("Pin %.1fk yd"):format(yards / 1000) end
    return ("Pin %d yd"):format(math.floor(yards + 0.5))
end

local cfg
local frame = CreateFrame("Frame", nil, Minimap)
frame:SetSize(1, 1)
frame:SetPoint("TOP", Minimap, "BOTTOM", 0, OFFSET_Y)
frame:Hide()
local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
text:SetPoint("TOP")
text:SetTextColor(1, 0.82, 0)

local function PinYards()
    local point = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
    if not point then return end
    local pinInstance, world = C_Map.GetWorldPosFromMapPos(point.uiMapID, point.position)
    local posY, posX, _, instance = UnitPosition("player")
    if not world or not posY or pinInstance ~= instance then return end
    local a, b = world:GetXY() -- same order as UnitPosition's first two returns
    return PinDistance.Yards(a, b, posY, posX)
end

local elapsedSince = UPDATE_INTERVAL
local function Update()
    local yards = cfg and cfg.enabled and PinYards()
    if not yards then
        frame:Hide()
        return
    end
    text:SetText(PinDistance.Format(yards))
    frame:Show()
end

local driver = CreateFrame("Frame")
driver:SetScript("OnUpdate", function(_, elapsed)
    elapsedSince = elapsedSince + elapsed
    if elapsedSince < UPDATE_INTERVAL then return end
    elapsedSince = 0
    Update()
end)

table.insert(ns.OnLoad, function()
    cfg = ns.config.pinDistance
end)
