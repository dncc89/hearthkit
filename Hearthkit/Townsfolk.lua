local addonName, ns = ...

-- Service NPC markers (flight master, innkeeper, ...) on the minimap at any distance.
-- quests.services picks which types Hearthkit draws (with Blizzard's icons); for those, Blizzard's
-- tracking is switched off so markers don't double up. Unchecked types go back to Blizzard.
-- Profession trainers show only for your professions, or while they offer you a quest.

local Q = ns.QuestData
local SPAWN_CAP = 3
local MAILBOX_NAME = "Mailbox"

local F = Enum.MinimapTrackingFilter
-- Config key -> tracking filter (for Blizzard's icon and toggle) and QuestieDB npcFlags key.
-- Trainers are split by subName below; mailboxes are objects found by name.
local SERVICES = {
    { key = "flightMaster", filter = F.TaxiNode, flag = "FLIGHT_MASTER" },
    { key = "innkeeper", filter = F.Innkeeper, flag = "INNKEEPER" },
    { key = "banker", filter = F.Banker, flag = "BANKER" },
    { key = "auctioneer", filter = F.Auctioneer, flag = "AUCTIONEER" },
    { key = "stablemaster", filter = F.Stablemaster, flag = "STABLEMASTER" },
    { key = "repair", filter = F.Repair, flag = "REPAIR" },
    { key = "battlemaster", filter = F.Battlemaster, flag = "BATTLEMASTER" },
    { key = "transmogrifier", filter = F.Transmogrifier, flag = "TRANSMOGRIFIER" },
    { key = "classTrainer", filter = F.TrainerClass, flag = "TRAINER", trainer = "class" },
    { key = "professionTrainer", filter = F.TrainerProfession, flag = "TRAINER", trainer = "profession" },
    { key = "mailbox", filter = F.Mailbox },
}
ns.Services = SERVICES

local cfg
local index -- service key -> list of { kind, id }
local building, rebuild = false, false
local suppressPending = false

local function TrackingIcons()
    local icons = {}
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local filter = C_Minimap.GetTrackingFilter(i)
        local info = C_Minimap.GetTrackingInfo(i)
        if filter and filter.filterID and info then
            icons[filter.filterID] = info.texture
        end
    end
    return icons
end

-- Turns off Blizzard's tracking for every service type Hearthkit draws, and turns it back on for
-- types Hearthkit no longer draws (service unchecked or townsfolk off). db.suppressed remembers
-- which types Hearthkit switched off, so only those are restored.
local function SyncBlizzardTracking()
    if InCombatLockdown() then
        suppressPending = true
        return
    end
    local suppressed = ns.db.townsfolk.suppressed
    local managed = {}
    if cfg.townsfolk then
        for _, service in ipairs(SERVICES) do
            if cfg.services[service.key] then managed[service.filter] = true end
        end
    end
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local filter = C_Minimap.GetTrackingFilter(i)
        local info = C_Minimap.GetTrackingInfo(i)
        local id = filter and filter.filterID
        if id and info then
            if managed[id] then
                if info.active then
                    C_Minimap.SetTracking(i, false)
                    suppressed[id] = true
                end
            elseif suppressed[id] then
                suppressed[id] = nil
                if not info.active then C_Minimap.SetTracking(i, true) end
            end
        end
    end
end

-- "Warrior Trainer" style subnames mark class trainers; only the player's class counts.
local function TrainerKind(subName)
    if not subName then return "profession" end
    local playerClass = UnitClass("player")
    for _, names in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
        for _, className in pairs(names) do
            if subName:find(className, 1, true) then
                return className == playerClass and "class" or "other-class"
            end
        end
    end
    return "profession"
end

-- Profession trainers, told apart by subName ("Journeyman Tailor", "Cooking Trainer", "Physician";
-- English client names). skillLine matches GetProfessionInfo's 7th return.
local PROFESSIONS = {
    { skillLine = 171, name = "Alchemy", stems = { "Alchemist", "Alchemy" } },
    { skillLine = 164, name = "Blacksmithing", stems = { "Blacksmith", "Armor Crafter", "Weapon Crafter" } },
    { skillLine = 333, name = "Enchanting", stems = { "Enchant" } },
    { skillLine = 202, name = "Engineering", stems = { "Engineer" } },
    { skillLine = 182, name = "Herbalism", stems = { "Herbalis" } },
    { skillLine = 165, name = "Leatherworking", stems = { "Leatherwork" } },
    { skillLine = 186, name = "Mining", stems = { "Mining", "Miner" } },
    { skillLine = 393, name = "Skinning", stems = { "Skinn" } },
    { skillLine = 197, name = "Tailoring", stems = { "Tailor" } },
    { skillLine = 185, name = "Cooking", stems = { "Cook" } },
    { skillLine = 129, name = "First Aid", stems = { "First Aid", "Medic", "Physician", "Surgeon" } },
    { skillLine = 356, name = "Fishing", stems = { "Fish" } },
}

-- Trainers whose subName names no profession (riding, weapon masters, ...) return nil and stay shown.
local function ProfessionOf(subName)
    if not subName then return nil end
    for _, profession in ipairs(PROFESSIONS) do
        for _, stem in ipairs(profession.stems) do
            if subName:find(stem, 1, true) then return profession end
        end
    end
    return nil
end

-- Skill line IDs and names of the player's professions. GetProfessions covers the modern API;
-- the skill list covers clients where it lists First Aid or lacks GetProfessions.
local function KnownProfessions()
    local known = {}
    if GetProfessions and GetProfessionInfo then
        local indices = { GetProfessions() }
        for i = 1, 6 do
            if indices[i] then
                local name, _, _, _, _, _, skillLine = GetProfessionInfo(indices[i])
                if skillLine then known[skillLine] = true end
                if name then known[name] = true end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, isHeader = GetSkillLineInfo(i)
            if name and not isHeader then known[name] = true end
        end
    end
    return known
end

-- A profession trainer shows if you have the profession or it offers you a quest right now.
local function ShowTrainer(entry, known)
    local profession = entry[3]
    if not profession or known[profession.skillLine] or known[profession.name] then return true end
    return entry[1] == "npc" and ns.QuestPins.ForNpc(entry[2]) ~= nil
end

local function BuildIndex()
    local lib = Q.Lib()
    local flags = lib.Enum.npcFlags
    local faction = UnitFactionGroup("player") == "Horde" and "H" or "A"
    local built = {}
    for _, service in ipairs(SERVICES) do built[service.key] = {} end

    for _, npcId in ipairs(lib.Npc.GetAllIds()) do
        local npcFlags = lib.Npc.npcFlags(npcId)
        if npcFlags and npcFlags > 0 then
            local friendly = lib.Npc.friendlyToFaction(npcId)
            if friendly and friendly:find(faction, 1, true) then
                local trainerKind
                for _, service in ipairs(SERVICES) do
                    local bitValue = service.flag and flags[service.flag]
                    if bitValue and bit.band(npcFlags, bitValue) ~= 0 then
                        if service.trainer then
                            trainerKind = trainerKind or TrainerKind(lib.Npc.subName(npcId))
                            if trainerKind == service.trainer then
                                local profession = service.trainer == "profession" and ProfessionOf(lib.Npc.subName(npcId))
                                table.insert(built[service.key], { "npc", npcId, profession or nil })
                            end
                        else
                            table.insert(built[service.key], { "npc", npcId })
                        end
                    end
                end
            end
        end
        ns.Yield()
    end

    lib.Object.BuildNameIndexAsync(250)
    for _, objectId in ipairs(lib.Object.IdsByName(MAILBOX_NAME) or {}) do
        table.insert(built.mailbox, { "object", objectId })
    end
    index = built
end

local function Tooltip(data, tooltip)
    local lib = Q.Lib()
    if data.kind == "npc" then
        tooltip:AddLine(lib.Npc.name(data.id) or "?", 1, 1, 1)
        local subName = lib.Npc.subName(data.id)
        if subName then tooltip:AddLine(subName, 0.8, 0.8, 0.8) end
    else
        tooltip:AddLine(lib.Object.name(data.id) or "?", 1, 1, 1)
    end
end

local function BuildPoints()
    local icons = TrackingIcons()
    local points = {}
    for _, service in ipairs(SERVICES) do
        local icon = icons[service.filter]
        if icon and cfg.services[service.key] then
            local known = service.trainer == "profession" and KnownProfessions()
            for _, entry in ipairs(index[service.key]) do
                if not known or ShowTrainer(entry, known) then
                    local data = { kind = entry[1], id = entry[2] }
                    for _, p in ipairs(Q.SpawnPoints(entry[1], entry[2], SPAWN_CAP, {})) do
                        points[#points + 1] = { p[1], p[2], p[3], icon, false, 1, data }
                    end
                end
                ns.Yield()
            end
        end
    end
    return points
end

local function Refresh()
    SyncBlizzardTracking()
    if not cfg.townsfolk or not Q.Init() then
        ns.MinimapPins.ClearLayer("townsfolk")
        return
    end
    if building then
        rebuild = true
        return
    end
    building = true
    ns.RunAsync(function()
        if not index then BuildIndex() end
        repeat
            rebuild = false
            ns.MinimapPins.SetLayer("townsfolk", BuildPoints(), Tooltip)
        until not rebuild
        building = false
    end)
end

local RefreshSoon = ns.Debounce(1, Refresh)

table.insert(ns.OnLoad, function()
    cfg = ns.config.quests
    -- Versions before db.suppressed switched off Blizzard's tracking for every service type, so a
    -- new record starts with all of them; types Hearthkit doesn't draw get Blizzard's back.
    if not ns.db.townsfolk then
        local suppressed = {}
        for _, service in ipairs(SERVICES) do suppressed[service.filter] = true end
        ns.db.townsfolk = { suppressed = suppressed }
    end
end)

ns.OnConfigChanged("quests.townsfolk", RefreshSoon)
ns.OnConfigChanged("quests.services", RefreshSoon)
ns.OnConfigReady(RefreshSoon)
-- Profession trainers depend on your professions and on which NPCs offer you quests.
ns.QuestPins.OnScanned(RefreshSoon)
ns:On("SKILL_LINES_CHANGED", RefreshSoon)

-- Re-applies the takeover if a managed type is switched back on in Blizzard's tracking menu.
ns:On("MINIMAP_UPDATE_TRACKING", function()
    if cfg and ns.db.townsfolk then SyncBlizzardTracking() end
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    if suppressPending then
        suppressPending = false
        SyncBlizzardTracking()
    end
end)
