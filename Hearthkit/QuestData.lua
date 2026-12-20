local addonName, ns = ...

-- Thin adapter over the QuestieDB addon (LibQuestieDB): zone mapping, world positions,
-- and the subset of Questie's availability rules we need for minimap markers.

local Q = {}
ns.QuestData = Q

local REQUIRED_CONTRACT = 4 -- raceMaskById, classKeys, npcFlags

local lib
local areaToUiMap = {}
local mapRects = {}

local function Decode(value)
    if type(value) == "table" then return value end
    if type(value) ~= "string" then return nil end
    local chunk = loadstring(value)
    if not chunk then return nil end
    local ok, result = pcall(chunk)
    return ok and type(result) == "table" and result or nil
end

function Q.Init()
    if lib then return true end
    if not LibQuestieDB then return false end
    local ok, message = LibQuestieDB.RequireContract(REQUIRED_CONTRACT)
    if not ok then
        print("|cffd4a85aHearthkit|r: " .. tostring(message))
        return false
    end
    local zone = LibQuestieDB.Support.Get("ZoneDB")
    local private = zone and zone.private
    if not private then return false end
    areaToUiMap = Decode(private.areaIdToUiMapId) or {}
    for areaId, uiMapId in pairs(Decode(private.areaIdToUiMapIdOverride) or {}) do
        areaToUiMap[areaId] = uiMapId
    end
    lib = LibQuestieDB
    return true
end

function Q.Lib()
    return lib
end

---------------------------------------------------------------------------
-- Positions
---------------------------------------------------------------------------

local vec00, vec05 = CreateVector2D(0, 0), CreateVector2D(0.5, 0.5)

-- { instance, left, width, top, height } in the same world frame as UnitPosition.
local function MapRect(uiMapId)
    local rect = mapRects[uiMapId]
    if rect == nil then
        rect = false
        local instance, topLeft = C_Map.GetWorldPosFromMapPos(uiMapId, vec00)
        local _, center = C_Map.GetWorldPosFromMapPos(uiMapId, vec05)
        if instance and topLeft and center then
            local top, left = topLeft:GetXY()
            local midTop, midLeft = center:GetXY()
            rect = { instance, left, (midLeft - left) * 2, top, (midTop - top) * 2 }
        end
        mapRects[uiMapId] = rect
    end
    return rect
end

-- QuestieDB coordinates are 0-100 percentages per AreaID.
-- Returns instance, x, y where x pairs with UnitPosition's 2nd return and y with its 1st.
function Q.WorldPos(areaId, x, y)
    local uiMapId = areaToUiMap[areaId]
    local rect = uiMapId and MapRect(uiMapId)
    if not rect then return end
    return rect[1], rect[2] + rect[3] * x / 100, rect[4] + rect[5] * y / 100
end

-- Inverse of WorldPos for one UiMap: 0-1 map coordinates of a world point, or nil when the point
-- lies on another instance or outside the map's rectangle.
function Q.MapPos(uiMapId, instance, x, y)
    local rect = MapRect(uiMapId)
    if not rect or rect[1] ~= instance or rect[3] == 0 or rect[5] == 0 then return end
    local u, v = (x - rect[2]) / rect[3], (y - rect[4]) / rect[5]
    if u < 0 or u > 1 or v < 0 or v > 1 then return end
    return u, v
end

-- Appends up to `cap` spawn points of an NPC or object to `out` as { instance, x, y }.
function Q.SpawnPoints(kind, id, cap, out)
    local spawns = kind == "npc" and lib.Npc.spawns(id) or lib.Object.spawns(id)
    if not spawns then return out end
    local added = 0
    for areaId, coords in pairs(spawns) do
        for _, c in ipairs(coords) do
            if added >= cap then return out end
            if c[1] and c[1] >= 0 then
                local instance, wx, wy = Q.WorldPos(areaId, c[1], c[2])
                if instance then
                    out[#out + 1] = { instance, wx, wy }
                    added = added + 1
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Availability
---------------------------------------------------------------------------

-- Masks can exceed 32 bits (Skyborne), so test bits arithmetically.
local function HasBit(mask, bitValue)
    return math.floor(mask / bitValue) % 2 == 1
end

local extraCompleted = {}

-- Turn-ins can lag behind GetAllCompletedQuestIDs; remember them for this session.
function Q.MarkCompleted(questId)
    extraCompleted[questId] = true
end

-- Quests in the log: questId -> "complete" or "active" (both truthy, so it also works as a set).
-- Entries can still be loading right after login.
function Q.LogQuestIds()
    local ids = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and info.questID and info.questID > 0 then
            ids[info.questID] = C_QuestLog.IsComplete(info.questID) and "complete" or "active"
        end
    end
    return ids
end

function Q.PlayerState(levelOverride)
    local state = {
        level = levelOverride or UnitLevel("player"),
        trivialRange = UnitQuestTrivialLevelRange("player"),
        completed = {},
    }
    local _, classFile = UnitClass("player")
    local _, _, raceId = UnitRace("player")
    state.classMask = lib.Enum.classKeys[classFile]
    state.raceMask = lib.Enum.raceMaskById[raceId]

    for _, questId in ipairs(C_QuestLog.GetAllCompletedQuestIDs() or {}) do
        state.completed[questId] = true
    end
    for questId in pairs(extraCompleted) do
        state.completed[questId] = true
    end
    state.active = Q.LogQuestIds()
    return state
end

local function AnyIn(list, set)
    if not list then return false end
    for _, id in ipairs(list) do
        if set[id] then return true end
    end
    return false
end

local function Standing(factionId)
    local data = C_Reputation.GetFactionDataByID(factionId)
    return data and data.currentStanding
end

local function KnowsSpell(spellId)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellId)
    end
    return IsPlayerSpell(spellId)
end

local function PreGroupFulfilled(group, done)
    local Quest = lib.Quest
    for _, preId in ipairs(group) do
        if preId < 0 then
            if not done[-preId] then return false end
        elseif not done[preId] and not AnyIn(Quest.exclusiveTo(preId), done) then
            return false
        end
    end
    return true
end

-- Mirrors QuestieDB.IsDoable for the rules a minimap marker needs.
-- Quests needing a profession, rank or specialization are skipped (no Forever-safe check yet).
function Q.IsAvailable(questId, s)
    local done, active = s.completed, s.active
    if done[questId] or active[questId] or ns.hiddenQuests[questId] then return false end

    local Quest = lib.Quest
    local requiredLevel = Quest.requiredLevel(questId) or 1
    if requiredLevel > s.level then return false end
    local maxLevel = Quest.requiredMaxLevel(questId)
    if maxLevel and maxLevel > 0 and s.level > maxLevel then return false end

    local races = Quest.requiredRaces(questId)
    if races and races ~= 0 and not (s.raceMask and HasBit(races, s.raceMask)) then return false end
    local classes = Quest.requiredClasses(questId)
    if classes and classes ~= 0 and not (s.classMask and HasBit(classes, s.classMask)) then return false end

    local preSingle = Quest.preQuestSingle(questId)
    if preSingle and #preSingle > 0 then
        if not AnyIn(preSingle, done) then return false end
    else
        local preGroup = Quest.preQuestGroup(questId)
        if preGroup and #preGroup > 0 and not PreGroupFulfilled(preGroup, done) then return false end
    end

    if Quest.requiredSkill(questId) or Quest.requiredRanks(questId) then return false end
    local specialization = Quest.requiredSpecialization(questId)
    if specialization and specialization > 0 then return false end

    local minRep = Quest.requiredMinRep(questId)
    if minRep then
        local standing = Standing(minRep[1])
        if not standing or standing < minRep[2] then return false end
    end
    local maxRep = Quest.requiredMaxRep(questId)
    if maxRep then
        local standing = Standing(maxRep[1])
        if standing and standing >= maxRep[2] then return false end
    end

    local spell = Quest.requiredSpell(questId)
    if spell and spell ~= 0 then
        local known = KnowsSpell(math.abs(spell))
        if (spell > 0) ~= (known and true or false) then return false end
    end

    local parent = Quest.parentQuest(questId)
    if parent and parent ~= 0 and not active[parent] then return false end

    local nextQuest = Quest.nextQuestInChain(questId)
    if nextQuest and nextQuest ~= 0 and (done[nextQuest] or active[nextQuest]) then return false end

    local exclusive = Quest.exclusiveTo(questId)
    if AnyIn(exclusive, done) or AnyIn(exclusive, active) then return false end

    local target = Quest.breadcrumbForQuestId(questId)
    if target and target ~= 0 and (done[target] or active[target]) then return false end
    if AnyIn(Quest.breadcrumbs(questId), active) then return false end

    local disabledBy = Quest.disabledByQuest(questId)
    if disabledBy and disabledBy ~= 0 and active[disabledBy] then return false end

    local untilDone = Quest.availableUntilCompleted(questId)
    if untilDone and untilDone ~= 0 and done[untilDone] then return false end

    local startingWith = Quest.availableStartingWith(questId)
    if startingWith and startingWith ~= 0 and not (done[startingWith] or active[startingWith]) then return false end

    return true
end

-- Quest level for display; scaling quests (-1/0) use the player's level.
function Q.QuestLevel(questId, s)
    local level = lib.Quest.questLevel(questId)
    if not level or level <= 0 then return s.level end
    return level
end

function Q.IsTrivial(level, s)
    return s.level - level > s.trivialRange
end
