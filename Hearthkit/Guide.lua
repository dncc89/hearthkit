local addonName, ns = ...

-- Leveling guide panel on the left of the screen, toggled from a minimap button and kept open or
-- closed in HearthkitDB.ui.guideOpen. Content comes from Data/Guide.lua (ns.guide), which Pi writes
-- from the character snapshot. Two tabs: Leveling and Professions (HearthkitDB.ui.guideTab).
-- Leveling steps are grouped under a header per area, followed by that area's notes; notes for
-- other quests in your log come last. Steps tied to a quest check themselves off live. Professions
-- list each profession with its live skill, notes, and places to go. Clicking a step (or a quest
-- title) sets Blizzard's map waypoint on its coordinates, or super-tracks the quest when there are
-- none; Shift-click also opens the world map there. Right-clicking a step marks it done or skipped
-- by hand (HearthkitDB.guideMarks["Name-Realm"], keyed by area and text, so a rewrite that keeps a
-- step's text keeps its mark).

local WIDTH, HEIGHT = 384, 512 -- the quest log's size
local LEFT, TOP = 16, -116      -- where Blizzard's left-side panels open
local INSET = 8                 -- text padding inside the inset
local SCROLLBAR_SPACE = 22      -- room right of the text for the scroll bar
local ROW_GAP = 3
local SECTION_GAP = 12
local SUB_INDENT = 16           -- notes under a step or header

local NOTE, COORD, HERE = "|cffc8c8c8", "|cff9d9d9d", "|cff40ff40"
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
local SKIP = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:0|t"
local PLUS = "|TInterface\\Buttons\\UI-PlusButton-Up:0|t"
local MINUS = "|TInterface\\Buttons\\UI-MinusButton-Up:0|t"

local TABS = { "Leveling", "Professions" }

local db
local panel, subtitle, scroll, content
local button
local textWidth
local rows, used = {}, 0
local y = 0
local expanded = {} -- finished sections opened this session

local function Say(message)
    print("|cffd4a85aHearthkit|r: " .. message)
end

local function QuestDone(step)
    if not step.quest then return false end
    if C_QuestLog.IsQuestFlaggedCompleted(step.quest) then return true end
    return step.done == "accepted" and C_QuestLog.GetLogIndexForQuestID(step.quest) ~= nil
end

---------------------------------------------------------------------------
-- Manual marks: "done" or "skipped" per step, per character
---------------------------------------------------------------------------

local function StepKey(step)
    return (step.area or "") .. "\n" .. step.text
end

local function Marks()
    local key = ns.CharacterKey and ns.CharacterKey()
    if not key then return {} end
    ns.db.guideMarks = ns.db.guideMarks or {}
    ns.db.guideMarks[key] = ns.db.guideMarks[key] or {}
    return ns.db.guideMarks[key]
end

-- Drops marks for steps the current guide no longer has, so they don't pile up across rewrites.
-- Only for a guide written for this character; another character's guide leaves the marks alone.
local function PruneMarks(guide)
    local key = ns.CharacterKey and ns.CharacterKey()
    if not key or guide.character ~= key then return end
    local keep = {}
    for _, step in ipairs(guide.next) do keep[StepKey(step)] = true end
    local marks = Marks()
    for stepKey in pairs(marks) do
        if not keep[stepKey] then marks[stepKey] = nil end
    end
end

-- "quest" when the quest log settles it, else the manual mark ("done"/"skipped") or nil.
local function StepState(step)
    if QuestDone(step) then return "quest" end
    return Marks()[StepKey(step)]
end

local function InLog(questId)
    return C_QuestLog.GetLogIndexForQuestID(questId) ~= nil
end

-- A quest note is a string or { note = "", map = uiMapId, x = 0-100, y = 0-100 }.
local function QuestNote(guide, questId)
    local entry = questId and guide.quests[questId]
    if type(entry) == "table" then return entry.note, entry end
    return entry, nil
end

---------------------------------------------------------------------------
-- Targeting
---------------------------------------------------------------------------

local function Target(t)
    if t.map and t.x and t.y and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(t.map) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(t.map, t.x / 100, t.y / 100))
        if C_SuperTrack then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
        Say(("Waypoint: %s (%.1f, %.1f)"):format(t.label, t.x, t.y))
        if IsShiftKeyDown() then OpenWorldMap(t.map) end
    elseif t.quest and InLog(t.quest) and C_SuperTrack then
        C_SuperTrack.SetSuperTrackedQuestID(t.quest)
        Say("Tracking: " .. t.label)
    else
        Say("No map position for: " .. t.label)
    end
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------

local Render

local function SetMark(step, mark)
    Marks()[StepKey(step)] = mark
    Render()
end

-- Right-click menu of a leveling step. Without Blizzard's menu API, right-click flips done/undone.
local function StepMenu(row)
    local step = row.step
    local state = StepState(step)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        SetMark(step, not state and "done" or nil)
        return
    end
    MenuUtil.CreateContextMenu(row, function(_, root)
        root:CreateTitle(step.text)
        if state == "quest" then
            root:CreateTitle("Checked off by the quest log")
            return
        end
        if state ~= "done" then root:CreateButton("Mark complete", function() SetMark(step, "done") end) end
        if state ~= "skipped" then root:CreateButton("Skip", function() SetMark(step, "skipped") end) end
        if state then root:CreateButton("Back to the list", function() SetMark(step, nil) end) end
    end)
end

local function RowEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.toggle then
        GameTooltip:SetText(self.toggle.label, 1, 1, 1, 1, true)
        GameTooltip:AddLine("Click: show or hide its steps.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetText(self.target and self.target.label or self.step.text, 1, 1, 1, 1, true)
    if self.target and self.target.map then
        GameTooltip:AddLine("Click: waypoint on the map. Shift-click: also open the map.", 0.8, 0.8, 0.8, true)
    elseif self.target then
        GameTooltip:AddLine("Click: track this quest.", 0.8, 0.8, 0.8, true)
    end
    if self.step then
        GameTooltip:AddLine("Right-click: mark complete or skip.", 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end

local function RowClick(self, mouseButton)
    if mouseButton == "RightButton" then
        if self.step then StepMenu(self) end
    elseif self.toggle then
        self.toggle.onClick()
    elseif self.target then
        Target(self.target)
    end
end

local function AcquireRow()
    used = used + 1
    local row = rows[used]
    if not row then
        row = CreateFrame("Button", nil, content)
        row.text = row:CreateFontString(nil, "OVERLAY")
        row.text:SetPoint("TOPLEFT")
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(true)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", RowClick)
        row:SetScript("OnEnter", RowEnter)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        rows[used] = row
    end
    row:Show()
    return row
end

-- Adds a row of wrapped text below the previous one; a target makes it clickable, and a step
-- (leveling steps only) adds the right-click menu. Returns the row; setting row.toggle afterwards
-- ({ label, onClick }) makes a left click run onClick instead.
local function AddRow(text, font, indent, target, gap, step)
    y = y + (gap or 0)
    local row = AcquireRow()
    local width = textWidth - indent
    row.text:SetFontObject(font)
    row.text:SetWidth(width)
    row.text:SetText(text)
    local height = row.text:GetStringHeight()
    row:SetSize(width, height)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", content, "TOPLEFT", indent, -y)
    row.target = target
    row.step = step
    row.toggle = nil
    row:EnableMouse(target ~= nil or step ~= nil)
    y = y + height + ROW_GAP
    return row
end

local function Coords(t)
    if t.x and t.y then return (" " .. COORD .. "%.1f, %.1f|r"):format(t.x, t.y) end
    if t.where then return " " .. COORD .. t.where .. "|r" end
    return ""
end

---------------------------------------------------------------------------
-- Content
---------------------------------------------------------------------------

local function BuildRows(guide)
    local zone = GetRealZoneText()
    local shownQuests, shownZones = {}, {}

    -- Consecutive steps in the same area share a header, so a route that returns to an area keeps
    -- its travel order. An area's notes follow its first section.
    local sections = {}
    for _, step in ipairs(guide.next) do
        local area = step.area or "Next"
        local last = sections[#sections]
        if not last or last.area ~= area then
            last = { area = area, steps = {} }
            sections[#sections + 1] = last
        end
        table.insert(last.steps, step)
    end

    -- A section whose steps are all checked off (by quest or by hand) moves to the bottom, collapsed.
    -- Its quests count as covered, so they don't come back under "Other quests in your log".
    local open, finished = {}, {}
    for _, section in ipairs(sections) do
        local allDone = true
        for _, step in ipairs(section.steps) do
            if not StepState(step) then allDone = false break end
        end
        if allDone then
            for _, step in ipairs(section.steps) do
                if step.quest then shownQuests[step.quest] = true end
            end
        end
        table.insert(allDone and finished or open, section)
    end

    local n = 0
    local function AddStep(step)
        local target = (step.map or step.quest) and {
            label = step.text, map = step.map, x = step.x, y = step.y, quest = step.quest,
        } or nil
        local state = StepState(step)
        if state then
            local icon = state == "skipped" and SKIP or CHECK
            AddRow(icon .. " " .. step.text, "GameFontDisable", 0, target, nil, step)
        else
            n = n + 1
            AddRow(n .. ". " .. step.text .. Coords(step), "GameFontHighlight", 0, target, nil, step)
            local note = QuestNote(guide, step.quest)
            if note and InLog(step.quest) then
                AddRow(NOTE .. note .. "|r", "GameFontHighlightSmall", SUB_INDENT)
            end
        end
        if step.quest then shownQuests[step.quest] = true end
    end

    for i, section in ipairs(open) do
        local area = section.area
        local header = area == zone and (area .. "  " .. HERE .. "you are here|r") or area
        AddRow(header, "GameFontNormal", 0, nil, i > 1 and SECTION_GAP or 0)
        for _, step in ipairs(section.steps) do AddStep(step) end
        if not shownZones[area] then
            for _, note in ipairs(guide.zones[area] or {}) do
                AddRow(NOTE .. "- " .. note .. "|r", "GameFontHighlightSmall", SUB_INDENT)
            end
            shownZones[area] = true
        end
    end

    -- The current zone's notes when no step is there.
    if zone and not shownZones[zone] and guide.zones[zone] then
        AddRow(zone .. "  " .. HERE .. "you are here|r", "GameFontNormal", 0, nil, used > 0 and SECTION_GAP or 0)
        for _, note in ipairs(guide.zones[zone]) do
            AddRow(NOTE .. "- " .. note .. "|r", "GameFontHighlightSmall", SUB_INDENT)
        end
    end

    -- Notes for quests in the log that no step covers.
    local others = {}
    for questId in pairs(guide.quests) do
        if not shownQuests[questId] and InLog(questId) then
            others[#others + 1] = { id = questId, title = C_QuestLog.GetTitleForQuestID(questId) or ("#" .. questId) }
        end
    end
    if #others > 0 then
        table.sort(others, function(a, b) return a.title < b.title end)
        AddRow("Other quests in your log", "GameFontNormal", 0, nil, SECTION_GAP)
        for _, quest in ipairs(others) do
            local note, place = QuestNote(guide, quest.id)
            AddRow(quest.title, "GameFontHighlight", 0, {
                label = quest.title, quest = quest.id,
                map = place and place.map, x = place and place.x, y = place and place.y,
            })
            if note then AddRow(NOTE .. note .. "|r", "GameFontHighlightSmall", SUB_INDENT) end
        end
    end

    -- Finished areas, collapsed to a header; a click shows their steps (until /reload).
    for i, section in ipairs(finished) do
        local key = StepKey(section.steps[1])
        local isOpen = expanded[key]
        local icon = isOpen and MINUS or PLUS
        local header = ("%s %s  %s%d steps done|r"):format(icon, section.area, COORD, #section.steps)
        local gap = used > 0 and (i == 1 and SECTION_GAP or ROW_GAP) or 0
        local row = AddRow(header, "GameFontDisable", 0, nil, gap)
        row.toggle = {
            label = section.area,
            onClick = function()
                expanded[key] = not expanded[key] or nil
                Render()
            end,
        }
        row:EnableMouse(true)
        if isOpen then
            for _, step in ipairs(section.steps) do AddStep(step) end
        end
    end

    if used == 0 then
        AddRow(COORD .. "Nothing here yet. Reload after Pi updates the guide.|r", "GameFontHighlight", 0)
    end
end

-- Live skill for a profession by name: Mainline's GetProfessions, or the Classic skill lines.
local function ProfessionSkill(name)
    if GetProfessions and GetProfessionInfo then
        for _, index in pairs({ GetProfessions() }) do
            local profName, _, rank, max = GetProfessionInfo(index)
            if profName == name then return rank, max end
        end
    elseif GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local lineName, isHeader, _, rank, _, _, max = GetSkillLineInfo(i)
            if not isHeader and lineName == name then return rank, max end
        end
    end
end

-- guide.professions: { { name = "Fishing", notes = { "..." }, steps = { { area, text, map, x, y } } } }
local function BuildProfessions(guide)
    local zone = GetRealZoneText()
    for i, prof in ipairs(guide.professions or {}) do
        local rank, max = ProfessionSkill(prof.name)
        local header = rank and ("%s  %s%d / %d|r"):format(prof.name, COORD, rank, max) or prof.name
        AddRow(header, "GameFontNormal", 0, nil, i > 1 and SECTION_GAP or 0)
        for _, note in ipairs(prof.notes or {}) do
            AddRow(NOTE .. "- " .. note .. "|r", "GameFontHighlightSmall", SUB_INDENT)
        end
        for _, step in ipairs(prof.steps or {}) do
            local here = step.area == zone and ("  " .. HERE .. "you are here|r") or ""
            local target = step.map and { label = step.text, map = step.map, x = step.x, y = step.y } or nil
            AddRow((step.area and (step.area .. ": ") or "") .. step.text .. Coords(step) .. here,
                "GameFontHighlight", 0, target, ROW_GAP)
        end
    end
    if used == 0 then
        AddRow(COORD .. "No profession notes yet. Ask Pi for a profession guide.|r", "GameFontHighlight", 0)
    end
end

function Render()
    if not panel or not panel:IsShown() then return end
    local guide = ns.guide or { next = {}, zones = {}, quests = {} }
    PruneMarks(guide)

    local info = {}
    if guide.updated and guide.updated > 0 then info[#info + 1] = "Updated " .. date("%b %d %H:%M", guide.updated) end
    local key = ns.CharacterKey and ns.CharacterKey()
    if guide.character and key and guide.character ~= key then
        info[#info + 1] = "|cffff8080for " .. guide.character .. "|r"
    end
    subtitle:SetText(table.concat(info, "  "))

    for i = 1, used do rows[i]:Hide() end
    used, y = 0, 0
    if db.guideTab == 2 then BuildProfessions(guide) else BuildRows(guide) end
    content:SetHeight(math.max(y, 1))
    scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()))
end

local RenderSoon = ns.Debounce(0.5, Render)

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------

-- Blizzard's panel look (ButtonFrameTemplate: portrait, title bar, close button, inset, bottom
-- button bar) at the spot where left-side panels like the spellbook open. It isn't registered as
-- a UI panel, so it doesn't push or get pushed by Blizzard's panels (that path taints).
local function CreatePanel()
    panel = CreateFrame("Frame", "HearthkitGuideFrame", UIParent, "ButtonFrameTemplate")
    panel:SetSize(WIDTH, HEIGHT)
    panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", LEFT, TOP)
    panel:SetFrameStrata("MEDIUM")
    panel:SetToplevel(true)
    panel:EnableMouse(true)
    panel:SetTitle("Guide")
    panel:SetPortraitToAsset("Interface\\Icons\\INV_Misc_Book_09")
    panel:Hide()

    subtitle = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", 64, -34)
    subtitle:SetPoint("RIGHT", -12, 0)
    subtitle:SetJustifyH("LEFT")

    -- ScrollFrameTemplate adds Blizzard's minimal scroll bar to the right and mouse-wheel scrolling.
    scroll = CreateFrame("ScrollFrame", nil, panel.Inset, "ScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", INSET, -INSET)
    scroll:SetPoint("BOTTOMRIGHT", -SCROLLBAR_SPACE, INSET)

    textWidth = WIDTH - 10 - INSET - SCROLLBAR_SPACE
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(textWidth, 1)
    scroll:SetScrollChild(content)

    local reload = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reload:SetSize(110, 22)
    reload:SetPoint("BOTTOMRIGHT", -6, 4)
    reload:SetText("Reload UI")
    reload:SetScript("OnClick", ReloadUI)
    reload:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Reload UI")
        GameTooltip:AddLine("Saves your snapshot for Pi and loads Pi's latest guide.", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    reload:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Blizzard's panel tabs below the frame, as on the character and spellbook panels.
    local function SelectTab(index)
        db.guideTab = index
        PanelTemplates_SetTab(panel, index)
        scroll:SetVerticalScroll(0)
        Render()
    end
    for i, label in ipairs(TABS) do
        local tab = CreateFrame("Button", panel:GetName() .. "Tab" .. i, panel, "PanelTabButtonTemplate")
        tab:SetID(i)
        tab:SetText(label)
        if i == 1 then
            tab:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 12, 2)
        else
            tab:SetPoint("TOPLEFT", _G[panel:GetName() .. "Tab" .. (i - 1)], "TOPRIGHT", 3, 0)
        end
        tab:SetScript("OnClick", function(self) SelectTab(self:GetID()) end)
        if PanelTemplates_TabResize then PanelTemplates_TabResize(tab, 0) end
    end
    PanelTemplates_SetNumTabs(panel, #TABS)
    PanelTemplates_SetTab(panel, db.guideTab == 2 and 2 or 1)

    -- Escape closes it through its own key handler. Registering in UISpecialFrames would make
    -- Blizzard's Escape path read an addon global, which taints Edit Mode, keybinds and unit frames
    -- (secret-value errors). Propagation can't change in combat, so there Escape passes through.
    -- Keyboard goes on only out of combat (a /reload in combat waits for it to end), with keys
    -- passing through by default.
    local armed = false
    local function ArmEscape()
        if armed or InCombatLockdown() then return end
        panel:SetPropagateKeyboardInput(true)
        panel:EnableKeyboard(true)
        armed = true
    end
    ArmEscape()
    ns:On("PLAYER_REGEN_ENABLED", ArmEscape)
    panel:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then return end
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            self:Hide()
            C_Timer.After(0, function()
                if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
            end)
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    panel:SetScript("OnShow", function()
        db.guideOpen = true
        button:SetOn(true)
        Render()
    end)
    panel:SetScript("OnHide", function()
        db.guideOpen = false
        button:SetOn(false)
    end)
end

table.insert(ns.OnLoad, function()
    ns.db.ui = ns.db.ui or {}
    db = ns.db.ui

    button = ns.CreateMinimapButton({
        name = "Guide",
        icon = "Interface\\Icons\\INV_Misc_Book_09",
        title = "Guide",
        hint = "Click to open or close Pi's leveling guide.",
        angle = 205,
        onClick = function() panel:SetShown(not panel:IsShown()) end,
    })
    CreatePanel()
    button:SetOn(false)
    if db.guideOpen then panel:Show() end
end)

ns:On("PLAYER_ENTERING_WORLD", RenderSoon)
ns:On("ZONE_CHANGED_NEW_AREA", RenderSoon)
ns:On("QUEST_ACCEPTED", RenderSoon)
ns:On("QUEST_REMOVED", RenderSoon)
ns:On("QUEST_TURNED_IN", RenderSoon)
ns:On("SKILL_LINES_CHANGED", RenderSoon)
