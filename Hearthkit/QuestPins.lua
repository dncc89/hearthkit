local addonName, ns = ...

-- Available-quest "!" markers on the minimap, with quest levels on hover.
-- Gray quests follow Blizzard's minimap tracking toggle "Trivial Quests".
-- Blizzard's own quest-giver blips can't be switched off; ours draw on top at the same size,
-- and quests.hideNearby leaves the area around the player to Blizzard's.
-- ns.QuestPins also serves the scanned quest givers to QuestTooltip.lua and Townsfolk.lua, which
-- registers through QuestPins.OnScanned to redraw once a scan finishes.

local QuestPins = {}
ns.QuestPins = QuestPins

local Q = ns.QuestData
local SPAWN_CAP = 5 -- points per quest giver

local cfg
local levelOverride
local scanning, rescan = false, false
local byNpc, byObjectName = {}, {}
local scannedListeners = {}

local function NotifyScanned()
    for _, fn in ipairs(scannedListeners) do fn() end
end

local function DifficultyColor(level)
    local color = GetQuestDifficultyColor(level)
    return color.r, color.g, color.b
end

-- Adds "[level] name" lines for a quest giver's available quests.
function QuestPins.AddQuestLines(tooltip, starter)
    for _, quest in ipairs(starter.quests) do
        tooltip:AddLine(("[%d] %s"):format(quest.level, quest.name), DifficultyColor(quest.level))
    end
end

function QuestPins.ForNpc(npcId)
    return byNpc[npcId]
end

function QuestPins.ForObjectName(name)
    return byObjectName[name]
end

-- fn runs whenever the quest-giver index changes (a scan finished, or markers switched off).
function QuestPins.OnScanned(fn)
    table.insert(scannedListeners, fn)
end

local function PinTooltip(starter, tooltip)
    tooltip:AddLine(starter.name or "?", 1, 1, 1)
    QuestPins.AddQuestLines(tooltip, starter)
end

local function Scan()
    local lib = Q.Lib()
    local s = Q.PlayerState(levelOverride)
    local showTrivial = not C_Minimap.IsFilteredOut(Enum.MinimapTrackingFilter.TrivialQuests)
    local starters = {}

    for _, questId in ipairs(lib.Quest.GetAllIds()) do
        if Q.IsAvailable(questId, s) then
            local level = Q.QuestLevel(questId, s)
            local trivial = Q.IsTrivial(level, s)
            local inRange = level - s.level <= cfg.maxLevelAbove
            local startedBy = inRange and (showTrivial or not trivial) and lib.Quest.startedBy(questId)
            if startedBy then
                local quest = { name = lib.Quest.name(questId) or ("#" .. questId), level = level, trivial = trivial }
                for kindIndex, kind in ipairs({ "npc", "object" }) do
                    for _, id in ipairs(startedBy[kindIndex] or {}) do
                        local key = kind .. id
                        local starter = starters[key]
                        if not starter then
                            starter = { kind = kind, id = id, quests = {} }
                            starters[key] = starter
                        end
                        table.insert(starter.quests, quest)
                    end
                end
            end
        end
        ns.Yield()
    end

    local points, npcIndex, objectIndex = {}, {}, {}
    for _, starter in pairs(starters) do
        table.sort(starter.quests, function(a, b) return a.level > b.level end)
        local allTrivial = true
        for _, quest in ipairs(starter.quests) do
            if not quest.trivial then allTrivial = false break end
        end
        starter.name = starter.kind == "npc" and lib.Npc.name(starter.id) or lib.Object.name(starter.id)
        starter.points = Q.SpawnPoints(starter.kind, starter.id, SPAWN_CAP, {})
        local atlas = allTrivial and "TrivialQuests" or "QuestNormal"
        for _, p in ipairs(starter.points) do
            points[#points + 1] = { p[1], p[2], p[3], atlas, true, 1, starter }
        end
        if starter.kind == "npc" then
            npcIndex[starter.id] = starter
        elseif starter.name then
            objectIndex[starter.name] = objectIndex[starter.name] or {}
            table.insert(objectIndex[starter.name], starter)
        end
        ns.Yield()
    end
    byNpc, byObjectName = npcIndex, objectIndex
    return points
end

local function HideWithin()
    return cfg.hideNearby
end

local function Refresh()
    if not cfg.enabled or not Q.Init() then
        ns.MinimapPins.ClearLayer("quests")
        byNpc, byObjectName = {}, {}
        NotifyScanned()
        return
    end
    if scanning then
        rescan = true
        return
    end
    scanning = true
    ns.RunAsync(function()
        repeat
            rescan = false
            ns.MinimapPins.SetLayer("quests", Scan(), PinTooltip, HideWithin)
        until not rescan
        scanning = false
        NotifyScanned()
    end)
end

local RefreshSoon = ns.Debounce(1, Refresh)

table.insert(ns.OnLoad, function()
    cfg = ns.config.quests
end)

ns.OnConfigChanged("quests.pinSize", function(_, size) ns.MinimapPins.SetPinSize(size) end)
ns.OnConfigChanged("quests.enabled", RefreshSoon)
ns.OnConfigChanged("quests.maxLevelAbove", RefreshSoon)

ns.OnConfigReady(function()
    ns.MinimapPins.SetPinSize(cfg.pinSize)
    RefreshSoon()
end)

ns:On("QUEST_TURNED_IN", function(questId)
    Q.MarkCompleted(questId)
    RefreshSoon()
end)

ns:On("PLAYER_LEVEL_UP", function(newLevel)
    levelOverride = newLevel
    RefreshSoon()
end)

ns:On("QUEST_ACCEPTED", RefreshSoon)
ns:On("QUEST_REMOVED", RefreshSoon)
ns:On("MINIMAP_UPDATE_TRACKING", RefreshSoon)
