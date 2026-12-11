local addonName, ns = ...

-- Keeps this character's leveling state in HearthkitDB.characters["Name-Realm"] so tools outside
-- the game (Pi with QuestieDB) can answer "where next", "what did I miss" and "what gear next":
-- level, XP and rested XP, location, quest log, completed quest IDs, profession skills, gold,
-- equipped items and bag contents. The client writes SavedVariables to disk only on
-- logout or /reload; updates in between keep the record current in case the game crashes.

local UPDATE_DELAY = 2 -- seconds to coalesce bursts of quest events
local turnedIn = {}    -- turn-ins can lag behind GetAllCompletedQuestIDs; kept for this session

-- Midnight may return secret values; store nil instead of a value that can't be compared or saved.
local function Plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

-- "Name-Realm", the key of this character's record (and of the guide Pi writes for it).
function ns.CharacterKey()
    local name, realm = UnitFullName("player")
    realm = realm or GetNormalizedRealmName()
    if not name then return nil end
    return name .. "-" .. (realm or "?")
end

local function QuestLog()
    local log = {}
    for i = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(i)
        if info and not info.isHeader and not info.isHidden and info.questID and info.questID > 0 then
            log[#log + 1] = {
                id = info.questID,
                title = info.title,
                level = info.level,
                complete = C_QuestLog.IsComplete(info.questID) or nil,
            }
        end
    end
    return log
end

-- Completed quests never become uncompleted, so the previous record's list is kept as well: the
-- API can come back empty while quest data is still loading.
local function Completed(previous)
    local ids, seen = {}, {}
    local function Add(id)
        if not seen[id] then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    for _, id in ipairs(C_QuestLog.GetAllCompletedQuestIDs() or {}) do Add(id) end
    for id in pairs(turnedIn) do Add(id) end
    for _, id in ipairs(previous and previous.completed or {}) do Add(id) end
    table.sort(ids)
    return ids
end

-- { { name, rank, max } } from Mainline's GetProfessions, or the Classic skill lines.
local function Professions()
    local list = {}
    if GetProfessions and GetProfessionInfo then
        for _, index in pairs({ GetProfessions() }) do
            local name, _, rank, max = GetProfessionInfo(index)
            if name then list[#list + 1] = { name = name, rank = Plain(rank), max = Plain(max) } end
        end
    elseif GetNumSkillLines and GetSkillLineInfo then
        local section
        for i = 1, GetNumSkillLines() do
            local name, isHeader, _, rank, _, _, max = GetSkillLineInfo(i)
            if isHeader then
                section = name
            elseif section == TRADE_SKILLS or section == SECONDARY_SKILLS then
                list[#list + 1] = { name = name, rank = Plain(rank), max = Plain(max) }
            end
        end
    end
    return list
end

local SLOTS = {
    "head", "neck", "shoulder", "shirt", "chest", "waist", "legs", "feet", "wrist", "hands",
    "finger1", "finger2", "trinket1", "trinket2", "back", "mainhand", "offhand", "ranged", "tabard",
}

-- { slot, id, link } per filled slot; the link keeps random suffixes ("of the Bear").
local function Equipped()
    local list = {}
    for slotId, slot in ipairs(SLOTS) do
        local id = GetInventoryItemID("player", slotId)
        if id then
            list[#list + 1] = { slot = slot, id = id, link = GetInventoryItemLink("player", slotId) }
        end
    end
    return list
end

-- { id, count, link } per distinct item link in the backpack and bags, counts summed across stacks.
local function Bags()
    local list, byLink = {}, {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then
                local key = info.hyperlink or info.itemID
                local entry = byLink[key]
                if entry then
                    entry.count = entry.count + (info.stackCount or 1)
                else
                    entry = { id = info.itemID, count = info.stackCount or 1, link = info.hyperlink }
                    byLink[key] = entry
                    list[#list + 1] = entry
                end
            end
        end
    end
    return list
end

-- uiMapId plus 0-100 coordinates on that map, as the world map shows them.
local function Location()
    local uiMapId = Plain(C_Map.GetBestMapForUnit("player"))
    local position = uiMapId and C_Map.GetPlayerMapPosition(uiMapId, "player")
    local x, y
    if position then
        x, y = position:GetXY()
        x, y = Plain(x), Plain(y)
    end
    local function Round(v) return v and math.floor(v * 1000 + 0.5) / 10 end
    return uiMapId, Round(x), Round(y)
end

local function Update()
    local key = ns.CharacterKey()
    if not key or not ns.db then return end
    -- Player data can read as zeros while loading or logging out; keep the last good record then.
    local xpMax = Plain(UnitXPMax("player"))
    if not xpMax or xpMax == 0 then return end
    local uiMapId, x, y = Location()
    local _, race = UnitRace("player")
    local _, class = UnitClass("player")
    ns.db.characters = ns.db.characters or {}
    local previous = ns.db.characters[key]
    ns.db.characters[key] = {
        updated = time(),
        race = race,
        class = class,
        faction = UnitFactionGroup("player"),
        level = Plain(UnitLevel("player")),
        xp = Plain(UnitXP("player")),
        xpMax = xpMax,
        rested = Plain(GetXPExhaustion()),
        zone = GetRealZoneText(),
        subzone = GetSubZoneText(),
        uiMapId = uiMapId,
        x = x,
        y = y,
        log = QuestLog(),
        completed = Completed(previous),
        professions = Professions(),
        money = Plain(GetMoney()), -- copper
        equipped = Equipped(),
        bags = Bags(),
    }
end

local UpdateSoon = ns.Debounce(UPDATE_DELAY, Update)

ns:On("PLAYER_ENTERING_WORLD", UpdateSoon)
ns:On("QUEST_ACCEPTED", UpdateSoon)
ns:On("QUEST_REMOVED", UpdateSoon)
ns:On("PLAYER_LEVEL_UP", UpdateSoon)
ns:On("SKILL_LINES_CHANGED", UpdateSoon)
ns:On("ZONE_CHANGED_NEW_AREA", UpdateSoon)
ns:On("PLAYER_MONEY", UpdateSoon)
ns:On("PLAYER_EQUIPMENT_CHANGED", UpdateSoon)
ns:On("BAG_UPDATE_DELAYED", UpdateSoon)
ns:On("QUEST_TURNED_IN", function(questId)
    turnedIn[questId] = true
    UpdateSoon()
end)
ns:On("PLAYER_LOGOUT", Update)
