local addonName, ns = ...

-- Logs fishing node spots (schools, wreckage) and catch counts, and pins the spots on the minimap
-- and world map, so rotating spawn points show where to look next.
-- A catch is from a node when the cast saw a node name (the cast's target, the soft-interact
-- target, or the tooltip under the cursor while casting, as GatherMate2 does) or when the loot
-- source is a game object other than the bobber. Spots sit 15 yd ahead of the player, where the
-- bobber lands, and merge by distance whatever the node type, since one spot rotates between
-- schools and wreckage. Everything goes to HearthkitDB.fishing; the vault's
-- tools/export-fishing-nodes.lua turns it into lab/wow-forever/FISHING_NODES.md.

local Nodes = {}
ns.FishingNodes = Nodes

local BOBBER = 35591       -- Fishing Bobber game object
local MERGE_YARDS = 20     -- casts at one node land around it, so its catches merge within this
local CAST_YARDS = 15      -- how far ahead of the player the bobber lands
local RECENT_SPAWNS = 6    -- node GUIDs kept per spot to count each spawn once
local SPAWN_GAP = 300      -- without a node GUID: the same node name after this many seconds is a new spawn
local FOLLOW_SECONDS = 90  -- a nameless catch this soon after a node catch at the same spot continues that node
local FOLLOW_CATCHES = 6   -- at most this many nameless catches in a row; a node is fished out by then
local BREAK_SECONDS = 300  -- a longer gap between catches is a break, not fishing or walking to a node
local ICON = "Interface\\Icons\\Trade_Fishing"
local NODE_WORDS = { "School", "Swarm", "Wreckage", "Debris", "Elemental Water", "Oil Spill" }

-- Entry ID of a game object GUID, or nil for anything else.
function Nodes.ParseGuid(guid)
    if type(guid) ~= "string" then return end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-%x+$")
    if kind ~= "GameObject" then return end
    return tonumber(id)
end

-- The text if it names a fishing node ("Oily Blackmouth School", "Floating Wreckage"), else nil.
function Nodes.NodeName(text)
    if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return end
    for _, word in ipairs(NODE_WORDS) do
        if text:find(word, 1, true) then return text end
    end
end

local function AddItems(target, items)
    for _, item in ipairs(items) do
        target[item.id] = (target[item.id] or 0) + item.count
    end
end

local function RemoveItems(target, items)
    for _, item in ipairs(items) do
        local left = (target[item.id] or 0) - item.count
        target[item.id] = left > 0 and left or nil
    end
end

-- Recent open-water catches per log, kept for this session only: a node found a cast or two late
-- claims the catches already made into it.
local pendingOpen = setmetatable({}, { __mode = "k" })

local function Near(a, b)
    if a.instance ~= b.instance then return false end
    local dx, dy = a.x - b.x, a.y - b.y
    return dx * dx + dy * dy <= MERGE_YARDS * MERGE_YARDS
end

local function CatchTrunks(db, items)
    local total = 0
    for _, item in ipairs(items) do
        if (item.name or db.items[item.id] or ""):find("Trunk$") then total = total + item.count end
    end
    return total
end

-- Fishing time per mode: each catch adds the time since the previous catch (casting, and for
-- nodes the walk to the node). zone.timed[mode] = { seconds, catches, trunks }; sign -1 takes back.
local function AddTime(db, zone, mode, catch, sign)
    if not catch.timed then return end
    zone.timed = zone.timed or {}
    local t = zone.timed[mode] or { seconds = 0, catches = 0, trunks = 0 }
    zone.timed[mode] = t
    t.seconds = t.seconds + sign * catch.gap
    t.catches = t.catches + sign
    t.trunks = t.trunks + sign * CatchTrunks(db, catch.items)
end

local function Contains(list, value)
    for _, v in ipairs(list) do
        if v == value then return true end
    end
    return false
end

local function NearestSpot(db, instance, x, y)
    local best, bestSq
    for _, spot in ipairs(db.spots) do
        if spot.instance == instance then
            local dx, dy = spot.x - x, spot.y - y
            local sq = dx * dx + dy * dy
            if sq <= MERGE_YARDS * MERGE_YARDS and (not bestSq or sq < bestSq) then best, bestSq = spot, sq end
        end
    end
    return best
end

function Nodes.InitDB(db)
    db.items = db.items or {}
    db.zones = db.zones or {}
    db.spots = db.spots or {}
    return db
end

-- Records one fishing loot window. catch = { source (loot source GUID), node (node name seen at
-- cast), instance, x, y, mapID, mapName, mapX, mapY, time, items = { { id, name, count } } }.
-- Returns "open", or "node", spot, isNewSpot, isNewSpawn.
function Nodes.Record(db, catch)
    for _, item in ipairs(catch.items) do
        if item.name then db.items[item.id] = item.name end
    end
    local zone = db.zones[catch.mapID]
    if not zone then
        zone = { name = catch.mapName, open = { catches = 0, items = {} } }
        db.zones[catch.mapID] = zone
    end
    local gap = db.lastCatch and catch.time - db.lastCatch
    db.lastCatch = catch.time
    catch.timed = gap ~= nil and gap >= 0 and gap <= BREAK_SECONDS
    catch.gap = catch.timed and gap or 0

    local entry = Nodes.ParseGuid(catch.source)
    local nodeGuid = entry and entry ~= BOBBER and catch.source
    local spot = NearestSpot(db, catch.instance, catch.x, catch.y)
    local node = catch.node
    local followed = false
    if not nodeGuid and not node and spot and spot.lastName
        and catch.time - (spot.lastSeen or 0) <= FOLLOW_SECONDS and (spot.followed or 0) < FOLLOW_CATCHES then
        -- The name shows only on the cast that found the node; later casts into it carry on.
        node, followed = spot.lastName, true
    end
    if not nodeGuid and not node then
        zone.open.catches = zone.open.catches + 1
        AddItems(zone.open.items, catch.items)
        AddTime(db, zone, "open", catch, 1)
        local pending = pendingOpen[db] or {}
        pendingOpen[db] = pending
        table.insert(pending, catch)
        if #pending > FOLLOW_CATCHES then table.remove(pending, 1) end
        return "open"
    end
    local isNewSpot = not spot
    if isNewSpot then
        spot = {
            instance = catch.instance, x = catch.x, y = catch.y,
            mapID = catch.mapID, mapX = catch.mapX, mapY = catch.mapY,
            spawns = 0, catches = 0, items = {}, names = {}, recent = {},
        }
        table.insert(db.spots, spot)
    else
        -- Drift toward the average cast position, the best guess at the spawn point's center.
        local n = spot.catches
        spot.x = (spot.x * n + catch.x) / (n + 1)
        spot.y = (spot.y * n + catch.y) / (n + 1)
        if catch.mapX then
            spot.mapX = ((spot.mapX or catch.mapX) * n + catch.mapX) / (n + 1)
            spot.mapY = ((spot.mapY or catch.mapY) * n + catch.mapY) / (n + 1)
        end
    end

    local name = node or ("node " .. entry)
    local isNewSpawn
    if nodeGuid then
        isNewSpawn = not Contains(spot.recent, nodeGuid)
        if isNewSpawn then
            table.insert(spot.recent, nodeGuid)
            if #spot.recent > RECENT_SPAWNS then table.remove(spot.recent, 1) end
        end
    else
        isNewSpawn = isNewSpot or name ~= spot.lastName or catch.time - (spot.lastSeen or 0) > SPAWN_GAP
    end
    if isNewSpawn then spot.spawns = spot.spawns + 1 end
    spot.followed = followed and (spot.followed or 0) + 1 or 0
    spot.catches = spot.catches + 1
    spot.names[name] = (spot.names[name] or 0) + 1
    spot.lastName = name
    spot.lastSeen = catch.time
    AddItems(spot.items, catch.items)
    AddTime(db, zone, "node", catch, 1)

    -- The name can show a cast or two late; open-water catches just made into this node move to it.
    local pending = not followed and pendingOpen[db]
    if pending then
        for i = #pending, 1, -1 do
            local earlier = pending[i]
            local age = catch.time - earlier.time
            if age >= 0 and age <= FOLLOW_SECONDS and earlier.mapID == catch.mapID and Near(earlier, catch) then
                table.remove(pending, i)
                zone.open.catches = zone.open.catches - 1
                RemoveItems(zone.open.items, earlier.items)
                AddTime(db, zone, "open", earlier, -1)
                AddTime(db, zone, "node", earlier, 1)
                spot.catches = spot.catches + 1
                spot.names[name] = spot.names[name] + 1
                AddItems(spot.items, earlier.items)
            end
        end
    end
    return "node", spot, isNewSpot, isNewSpawn
end

-- Counts sorted most first: { { key, count } }.
local function Ranked(counts)
    local list = {}
    for key, count in pairs(counts) do list[#list + 1] = { key = key, count = count } end
    table.sort(list, function(a, b) return a.count > b.count end)
    return list
end

local function ItemName(id)
    local db = ns.db and ns.db.fishing
    return db and db.items[id] or ("item " .. id)
end

local function Trunks(items)
    local total = 0
    for id, count in pairs(items) do
        if ItemName(id):find("Trunk$") then total = total + count end
    end
    return total
end

local function Tooltip(spot, tooltip)
    tooltip:AddLine("Fishing spot")
    tooltip:AddLine(("Spawned here %d times, %d catches"):format(spot.spawns, spot.catches), 1, 1, 1)
    tooltip:AddLine(("Trunks: %d"):format(Trunks(spot.items)), 1, 1, 1)
    for _, node in ipairs(Ranked(spot.names)) do
        tooltip:AddLine(("%s x%d"):format(node.key, node.count), 0.6, 0.8, 1)
    end
    for i, item in ipairs(Ranked(spot.items)) do
        if i > 3 then break end
        tooltip:AddLine(("%s x%d"):format(ItemName(item.key), item.count), 0.8, 0.8, 0.8)
    end
end

local function Refresh()
    local points = {}
    for _, spot in ipairs(ns.db.fishing.spots) do
        points[#points + 1] = { spot.instance, spot.x, spot.y, ICON, false, 1, spot }
    end
    ns.MinimapPins.SetLayer("fishingNodes", points, Tooltip)
end

-- What the current cast saw; cleared once its loot is read.
local FISHING = C_Spell.GetSpellName(7620)
local cast

local function Safe(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local function TooltipText()
    if not GameTooltip:IsShown() then return end
    return Safe(GameTooltipTextLeft1:GetText())
end

local function SoftTargetName()
    if not UnitExists("softinteract") then return end
    return Safe(UnitName("softinteract"))
end

local function SeeNode(text)
    if cast and not cast.node then cast.node = Nodes.NodeName(text) end
end

ns:On("UNIT_SPELLCAST_SENT", function(unit, target, _, spellID)
    if unit ~= "player" or not Safe(spellID) or C_Spell.GetSpellName(spellID) ~= FISHING then return end
    cast = {}
    SeeNode(Safe(target))
    SeeNode(SoftTargetName())
    SeeNode(TooltipText())
end)

-- While the line is out, the cursor passing over the node shows its name in the tooltip.
ns:On("CURSOR_CHANGED", function()
    if cast then SeeNode(TooltipText()) end
end)

-- With the interact key, the soft-interact target can land on the node while the line is out.
if C_EventUtils and C_EventUtils.IsEventValid and C_EventUtils.IsEventValid("PLAYER_SOFT_INTERACT_CHANGED") then
    ns:On("PLAYER_SOFT_INTERACT_CHANGED", function()
        if cast then SeeNode(SoftTargetName()) end
    end)
end

-- World point CAST_YARDS ahead of the player (x grows west, y north; facing 0 is north).
local function CastPoint(posX, posY)
    local facing = GetPlayerFacing()
    if not facing then return posX, posY end
    return posX + CAST_YARDS * math.sin(facing), posY + CAST_YARDS * math.cos(facing)
end

local function ReadCatch()
    local items, source = {}, nil
    for slot = 1, GetNumLootItems() do
        local link = GetLootSlotLink(slot)
        local id = link and tonumber(link:match("item:(%d+)"))
        if id then
            local _, name, count = GetLootSlotInfo(slot)
            items[#items + 1] = { id = id, name = name, count = count or 1 }
        end
        source = source or GetLootSourceInfo(slot)
    end
    source = Safe(source)

    local posY, posX, _, instance = UnitPosition("player")
    if not posX then return end
    local x, y = CastPoint(posX, posY)
    local mapID = C_Map.GetBestMapForUnit("player")
    local info = mapID and C_Map.GetMapInfo(mapID)
    local mapX, mapY
    if mapID then mapX, mapY = ns.QuestData.MapPos(mapID, instance, x, y) end
    if not mapX then
        local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
        if position then mapX, mapY = position:GetXY() end
    end
    return {
        source = source, node = cast and cast.node, instance = instance, x = x, y = y,
        mapID = mapID or 0, mapName = info and info.name or "?", mapX = mapX, mapY = mapY,
        time = time(), items = items,
    }
end

ns:On("LOOT_OPENED", function()
    if not (IsFishingLoot and IsFishingLoot()) then return end
    local catch = ReadCatch()
    cast = nil
    if not catch then return end
    local kind, spot, isNewSpot, isNewSpawn = Nodes.Record(ns.db.fishing, catch)
    if kind ~= "node" then return end
    if isNewSpot then
        ns.ShowNotice("New fishing spot logged")
    elseif isNewSpawn then
        ns.ShowNotice(("Fishing spot: spawn %d seen here"):format(spot.spawns))
    end
    Refresh()
end)

table.insert(ns.OnLoad, function()
    ns.db.fishing = Nodes.InitDB(ns.db.fishing or {})
    if #ns.db.fishing.spots > 0 then Refresh() end
end)
