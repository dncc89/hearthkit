local addonName, ns = ...

-- Adds a quest giver's available quests ("[level] name") to its world tooltip.
-- Units match by the NPC ID in their GUID; objects only expose a name, so they match by name
-- among quest-giving objects near the player. Follows the rules Questie found for Forever:
-- GameTooltip only, nothing inside instances (tooltip data is restricted there), skip secret
-- data, and never call Show() (Blizzard shows the tooltip after post-calls).

local OBJECT_RANGE = 100 -- yards

local augmented = false

local function IsPublic(value)
    if issecretvalue and issecretvalue(value) then return false end
    if issecrettable and type(value) == "table" and issecrettable(value) then return false end
    return true
end

local function PublicTable(value)
    return IsPublic(value) and type(value) == "table"
end

local function Enabled(tooltip)
    local cfg = ns.config.quests
    return tooltip == GameTooltip and not augmented and cfg.enabled and cfg.tooltips
        and not tooltip:IsForbidden() and not IsInInstance()
end

local function NearPlayer(starter)
    local posY, posX, _, instance = UnitPosition("player")
    if not posX then return false end
    for _, p in ipairs(starter.points or {}) do
        if p[1] == instance then
            local dx, dy = posX - p[2], posY - p[3]
            if dx * dx + dy * dy <= OBJECT_RANGE * OBJECT_RANGE then return true end
        end
    end
    return false
end

-- A rebuild can fire post-calls again without new content; clearing marks a fresh tooltip.
GameTooltip:HookScript("OnTooltipCleared", function()
    augmented = false
end)

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip, data)
    if not Enabled(tooltip) or not PublicTable(data) then return end
    local guid = data.guid
    if not IsPublic(guid) or type(guid) ~= "string" then return end
    local unitType, _, _, _, _, npcId = strsplit("-", guid)
    if unitType ~= "Creature" and unitType ~= "Vehicle" then return end
    local starter = ns.QuestPins.ForNpc(tonumber(npcId))
    if starter then
        augmented = true
        ns.QuestPins.AddQuestLines(tooltip, starter)
    end
end)

if Enum.TooltipDataType.Object then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, function(tooltip, data)
        if not Enabled(tooltip) or not PublicTable(data) then return end
        local primary = tooltip:GetPrimaryTooltipData()
        if not PublicTable(primary) or primary ~= data then return end
        if not PublicTable(data.lines) or not PublicTable(data.lines[1]) then return end
        local name = data.lines[1].leftText
        if not IsPublic(name) or type(name) ~= "string" then return end
        for _, starter in ipairs(ns.QuestPins.ForObjectName(name) or {}) do
            if NearPlayer(starter) then
                augmented = true
                ns.QuestPins.AddQuestLines(tooltip, starter)
            end
        end
    end)
end
