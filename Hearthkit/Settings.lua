local addonName, ns = ...

-- Settings > AddOns > Hearthkit, built with Blizzard's Settings API: a root page (Sync, combat
-- test) with subcategory pages under it.
-- Controls read ns.config (Config.lua + this machine's changes) and write through ns.SetConfig;
-- the panel's Defaults button restores the Config.lua values. Save/Load copy the changes
-- to/from the account macro "Hearthkit" for other machines. /hk opens the panel.

local root, category, layout -- category/layout: the page being built
local settings = {}

local function Header(text, tooltip)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text, tooltip))
end

local function Snap(value, step)
    return tonumber(("%.4f"):format(math.floor(value / step + 0.5) * step))
end

-- Proxy setting bound to a config path. fallback covers paths with no Config.lua default.
local function Register(path, varType, label, fallback, step)
    local variable = "HEARTHKIT_" .. (path:gsub("%.", "_")):upper()
    local default = ns.GetDefault(path)
    if default == nil then default = fallback end

    local function get()
        local value = ns.GetConfig(path)
        if value == nil then return default end
        return value
    end
    local function set(value)
        if step then value = Snap(value, step) end
        if varType == Settings.VarType.String and value == "" then value = nil end
        ns.SetConfig(path, value)
    end
    local setting = Settings.RegisterProxySetting(category, variable, varType, label, default, get, set)
    table.insert(settings, setting)
    return setting
end

-- format is a format string or a function(value) returning the label.
local function SliderOptions(min, max, step, format)
    local options = Settings.CreateSliderOptions(min, max, step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        if type(format) == "function" then return format(value) end
        return format:format(value)
    end)
    return options
end

local function Checkbox(path, label, tooltip)
    local setting = Register(path, Settings.VarType.Boolean, label)
    Settings.CreateCheckbox(category, setting, tooltip)
    return setting
end

local function Slider(path, label, tooltip, min, max, step, format, fallback)
    local setting = Register(path, Settings.VarType.Number, label, fallback, step)
    Settings.CreateSlider(category, setting, SliderOptions(min, max, step, format), tooltip)
    return setting
end

local function Button(label, buttonText, tooltip, onClick)
    layout:AddInitializer(CreateSettingsButtonInitializer(label, buttonText, onClick, tooltip, true))
end

local function BuildCamera()
    Header("Camera", "Glides to a fixed zoom distance and horizontal shift when you enter combat, take a flight, or return to normal.")
    Checkbox("camera.enabled", "Enable", "Switch camera zoom by state.")
    Slider("camera.interpolationTime", "Glide time", "Seconds to glide between distances (zoom speed caps at 50 yd/s).",
        0.1, 2, 0.1, "%.1f s")

    local maxZoom = math.floor(15 * (tonumber(GetCVar("cameraDistanceMaxZoomFactor")) or 2.6))
    local zoomOptions = SliderOptions(1, maxZoom, 0.5, "%.1f yd")
    local normal = Slider("camera.zoom.normal", "Normal zoom", "Zoom distance out of combat.", 1, maxZoom, 0.5, "%.1f yd")
    Slider("camera.idleReset", "Return to normal", "Seconds without zooming before the camera glides back to the normal (or druid form) zoom, out of combat and off a flight. 0 turns it off.",
        0, 60, 1, "%d s")

    local zoomSettings = { normal = normal }
    for _, state in ipairs({
        { key = "combat", label = "Combat zoom", tooltip = "Zoom distance while in combat." },
        { key = "taxi", label = "Flight zoom", tooltip = "Zoom distance on a flight path." },
    }) do
        local toggle = Register("camera.states." .. state.key, Settings.VarType.Boolean, state.label)
        local distance = Register("camera.zoom." .. state.key, Settings.VarType.Number, state.label, nil, 0.5)
        layout:AddInitializer(CreateSettingsCheckboxSliderInitializer(
            toggle, state.label, state.tooltip, distance, zoomOptions, state.label, state.tooltip))
        zoomSettings[state.key] = distance
    end

    for _, state in ipairs({ { "normal", "Normal" }, { "combat", "Combat" }, { "taxi", "Flight" } }) do
        Button(state[2] .. " zoom from camera", "Use current", "Set this zoom to the camera's current distance.", function()
            zoomSettings[state[1]]:SetValue(Snap(GetCameraZoom(), 0.5))
        end)
    end

    local shoulderTooltip = "Horizontal camera offset; positive moves your character left of center. A non-zero shift switches off Keep Character Centered and Reduce Unexpected Camera Movement (Accessibility > Motion Sickness), which block it."
    for _, state in ipairs({ { "normal", "Idle" }, { "combat", "Combat" }, { "taxi", "Flight" } }) do
        Slider("camera.shoulder." .. state[1], state[2] .. " shift", shoulderTooltip, -3, 3, 0.1, "%.1f yd")
    end

    if select(2, UnitClass("player")) ~= "DRUID" then return end
    Header("Druid forms", "Zoom and shift per form out of combat; combat uses the combat zoom and shift in every form. An unchecked form uses the normal zoom.")
    for _, form in ipairs({
        { "cat", "Cat form" }, { "bear", "Bear form" }, { "travel", "Travel form" },
        { "aquatic", "Aquatic form" }, { "moonkin", "Moonkin form" }, { "flight", "Flight form" },
    }) do
        local key, label = form[1], form[2]
        local tooltip = "Zoom distance in " .. label:lower() .. " out of combat."
        local toggle = Register("camera.states." .. key, Settings.VarType.Boolean, label)
        local distance = Register("camera.zoom." .. key, Settings.VarType.Number, label, nil, 0.5)
        layout:AddInitializer(CreateSettingsCheckboxSliderInitializer(
            toggle, label .. " zoom", tooltip, distance, zoomOptions, label .. " zoom", tooltip))
        Button(label .. " zoom from camera", "Use current", "Set this zoom to the camera's current distance.", function()
            distance:SetValue(Snap(GetCameraZoom(), 0.5))
        end)
        Slider("camera.shoulder." .. key, label .. " shift", shoulderTooltip, -3, 3, 0.1, "%.1f yd")
    end
end

local SERVICE_LABELS = {
    flightMaster = "Flight masters", innkeeper = "Innkeepers", banker = "Bankers",
    auctioneer = "Auctioneers", stablemaster = "Stable masters", repair = "Repair",
    battlemaster = "Battlemasters", transmogrifier = "Transmogrifiers", classTrainer = "Class trainers",
    professionTrainer = "Profession trainers", mailbox = "Mailboxes",
}

local function BuildMinimap()
    Header("Minimap markers", "Gray quests follow Blizzard's Trivial Quests tracking toggle.")
    Checkbox("quests.enabled", "Quest markers", "Show \"!\" for quests you can take, with quest levels on hover. Needs the QuestieDB addon.")
    Checkbox("quests.tooltips", "Quests on tooltips", "List a quest giver's available quests and their levels on its world tooltip.")
    Slider("quests.maxLevelAbove", "Levels above you", "Hide quests more than this many levels above your level, on markers and tooltips. Quests turn red at 5 above.",
        0, 10, 1, "+%d")
    Slider("quests.hideNearby", "Leave nearby to Blizzard", "Blizzard's own quest-giver blips can't be switched off. Within this distance only Blizzard's show (0 = always show Hearthkit's on top).",
        0, 150, 5, "%d yd")
    Checkbox("quests.townsfolk", "Service markers", "Show the checked services below at any distance. Switches off Blizzard's tracking for those types so markers don't double up; unchecked types go back to Blizzard's tracking. Profession trainers show only for professions you have, or while they offer you a quest. Mailboxes are off by default: QuestieDB's Forever positions are crowd-sourced and show many that don't exist.")
    for _, service in ipairs(ns.Services) do
        Checkbox("quests.services." .. service.key, SERVICE_LABELS[service.key] or service.key)
    end
    Slider("quests.pinSize", "Marker size", "Marker size in pixels (Blizzard's blips are 16).", 8, 24, 1, "%d px")
end

local function CVarSlider(s)
    local CVars = ns.CVarSettings
    local setting = Settings.RegisterProxySetting(category, "HEARTHKIT_CVAR_" .. s.cvar:upper(), Settings.VarType.Number,
        s.label, CVars.Default(s) or s.min,
        function() return CVars.Get(s) or s.min end,
        function(value) CVars.Set(s, Snap(value, s.step)) end)
    table.insert(settings, setting)
    local options = Settings.CreateSliderOptions(s.min, s.max, s.step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        if s.percent then return ("%d%%"):format(math.floor(value * 100 + 0.5)) end
        return s.format:format(value)
    end)
    Settings.CreateSlider(category, setting, options, s.tooltip)
end

local function BuildCVarSection(section, tooltip)
    Header(section, tooltip)
    for _, s in ipairs(ns.CVarSettings) do
        if s.section == section then CVarSlider(s) end
    end
end

local GRAIN_SIZES = { "Fine", "Medium", "Coarse" }

local function BuildGrain()
    Header("Film grain", "Grain over the game world, under the interface. Same strength in bright and dark areas.")
    Slider("grain.intensity", "Intensity", "How strong the grain is. 0 turns it off.", 0, 1, 0.05,
        function(value) return value <= 0 and "Off" or ("%d%%"):format(math.floor(value * 100 + 0.5)) end)
    Slider("grain.size", "Size", "Grain size, from fine to coarse. Looks the same at any resolution.", 1, 3, 1,
        function(value) return GRAIN_SIZES[math.floor(value + 0.5)] or "" end)
    Checkbox("grain.fixed", "Fixed", "Hold one grain pattern instead of a new one every frame.")
end

local function BuildTooltip()
    Header("Tooltip")
    Checkbox("tooltip.followCursor", "Follow cursor", "Anchor default tooltips to the cursor, opening toward the screen's center so they stay on screen. The gamepad UI keeps Blizzard's placement.")
    Slider("tooltip.opacity", "Background opacity", "Opacity of the tooltip background. 1 is Blizzard's default.",
        0.2, 1, 0.05, "%.2f")
    Checkbox("tooltip.healthBar", "Health bar", "Show the health bar under unit tooltips.")
end

local COMBAT_TEST_SECONDS = 10

local function BuildCombatTest()
    Header("Combat test", "Runs combat mode without a fight: camera combat zoom and shift, unit frames and action bars fading in. /hk test does the same from chat or a macro.")
    Button("Test combat mode", "Test", ("Simulate combat for %d seconds; close this panel to watch. Press again to end early."):format(COMBAT_TEST_SECONDS), function()
        ns.ToggleCombatTest(COMBAT_TEST_SECONDS)
    end)
end

local function BuildUnitFrames()
    Header("Unit frames", "Player, target and focus frames sit around the screen center instead of their Edit Mode position. Changes made in combat apply when it ends.")
    Checkbox("unitFrames.enabled", "Place frames at center", "Unchecking returns them to their Edit Mode position. The gamepad UI keeps Blizzard's placement.")
    Slider("unitFrames.y", "Height", "Distance of the frames' top edge from the screen center (negative = below).", -500, 500, 10, "%d")
    Slider("unitFrames.x", "Horizontal offset", "Shift the group left (negative) or right of center.", -500, 500, 10, "%d")
    Slider("unitFrames.gap", "Gap", "Space between the player and target frames.", 0, 800, 10, "%d")
    Slider("unitFrames.focusGap", "Focus gap", "Space between the target frame and the focus frame above it.", -50, 100, 5, "%d")
    Checkbox("unitFrames.idleClassic", "Edit Mode spot when idle", "With no target, no focus and no combat, move the frames back to their Edit Mode spot and keep them shown, so your own health stays in view. Overrides fading.")
    Checkbox("unitFrames.fade", "Fade without target", "Fade the frames out while you have no target, no focus and aren't in combat (when they don't go back to their Edit Mode spot).")
    Slider("unitFrames.fadedAlpha", "Faded opacity", "Opacity while faded. Below 0.5, faded frames ignore clicks so they don't block the world around your character.", 0, 1, 0.05, "%.2f")
    Slider("unitFrames.fadeDelay", "Idle delay", "Seconds to wait after losing your target, focus or combat before the frames go back to their Edit Mode spot or fade out. Blizzard hides the target frame itself right away.", 0, 5, 0.5, "%.1f s")
    Slider("unitFrames.fadeTime", "Fade time", "Seconds to fade in or out.", 0, 2, 0.1, "%.1f s")
end

local function BuildActionBars()
    Header("Action bars", "Action bars, XP/reputation bars, micro menu and bags bar (in the gamepad UI, its action bar and backpack) fade out unless you have a target, are in combat, have a bag or the spellbook open, hold something on the cursor, or hover them. In the gamepad UI, any controller button press shows them too.")
    Checkbox("actionBars.fade", "Fade", "Fade the bottom UI out while none of the above applies. Keybinds still work while faded.")
    Slider("actionBars.fadedAlpha", "Faded opacity", "Opacity while faded. Below 0.5, faded frames ignore clicks so they don't block the world behind them.", 0, 1, 0.05, "%.2f")
    Slider("actionBars.fadeDelay", "Fade delay", "Seconds after the last reason to show before fading out.", 0, 5, 0.5, "%.1f s")
    Slider("actionBars.fadeTime", "Fade time", "Seconds to fade in or out.", 0, 2, 0.1, "%.1f s")
    Checkbox("actionBars.hideEndCaps", "Hide end caps", "Hide the gryphons (or wyverns) at the ends of the main action bar.")
    Checkbox("actionBars.hideBags", "Hide bags bar", "Always hide the bags bar. Bag keybinds still open your bags.")
    Checkbox("actionBars.hideMicroMenu", "Hide micro menu", "Always hide the micro menu (character, spellbook, talents…). Keybinds still open those panels, and vehicle and pet battle bars still show it.")
end

local function BuildChatPlacement()
    Header("Chat placement", "Chat stays where Edit Mode puts it, lifted only when a bottom action bar overlaps it, so it fits every screen shape.")
    Checkbox("chatPlacement.avoidActionBars", "Keep chat above action bars", "Lift the chat and its input bar above bottom action bars that overlap it. The gamepad UI keeps Blizzard's placement.")
    Slider("chatPlacement.gap", "Gap", "Space between the chat input bar and the action bar below it.", 0, 40, 1, "%d")
end

local function BuildHoverFade()
    Header("Hover fade", "Chat and the objective tracker stay faded until you hover them; chat also shows while you type.")
    Checkbox("hoverFade.chat", "Chat")
    Checkbox("hoverFade.chatInGroup", "Show chat in a group", "Keep the chat shown while you're in a party or raid.")
    Checkbox("hoverFade.objectives", "Objective tracker", "Its quest item buttons still work while faded.")
    Slider("hoverFade.fadedAlpha", "Faded opacity", "Opacity while not hovered.", 0, 1, 0.05, "%.2f")
    Slider("hoverFade.fadeDelay", "Fade delay", "Seconds after the cursor leaves before fading out.", 0, 5, 0.5, "%.1f s")
    Slider("hoverFade.fadeTime", "Fade time", "Seconds to fade in or out.", 0, 2, 0.1, "%.1f s")
end

local function BuildSync()
    Header("Sync", "Changes here are kept on this machine. Save copies them into the account macro \"Hearthkit\", which Blizzard syncs; Load on another machine applies them there. Spoken's profile goes along when Spoken is loaded.")
    Button("Save to macro", "Save", "Write this machine's changes and Spoken's current profile into the Hearthkit macros.", function()
        ns.ConfigStore.SaveToMacro()
    end)
    Button("Load from macro", "Load", "Replace this machine's changes, and this character's Spoken profile, with the Hearthkit macros.", function()
        if ns.ConfigStore.LoadFromMacro() then
            for _, setting in ipairs(settings) do setting:NotifyUpdate() end
        end
    end)
end

local function EquipmentSetOptions()
    local container = Settings.CreateControlTextContainer()
    container:Add("", "None (pole from bags)")
    local current = ns.GetConfig("fishingMode.equipmentSet")
    local found = current == nil or current == ""
    if C_EquipmentSet then
        for _, id in ipairs(C_EquipmentSet.GetEquipmentSetIDs() or {}) do
            local name = C_EquipmentSet.GetEquipmentSetInfo(id)
            if name then
                container:Add(name, name)
                if name == current then found = true end
            end
        end
    end
    -- A synced set this character doesn't have stays selectable instead of reading as None.
    if not found then container:Add(current, current .. " (not on this character)") end
    return container:GetData()
end

local function BuildFishing()
    Header("Fishing mode", "While on (minimap button or /hk fish), Space casts Fishing and reels in the bobber, one action per press. Combat gives Space back to Jump.")
    local setting = Register("fishingMode.equipmentSet", Settings.VarType.String, "Fishing set")
    local CreateDropdown = Settings.CreateDropdown or Settings.CreateDropDown
    CreateDropdown(category, setting, EquipmentSetOptions, "Equipment set put on when you cast without a fishing pole. None, or a set this character doesn't have, uses the first fishing pole in your bags. Your gear goes back on when you move while fishing, enter combat or turn the mode off.")
    Slider("fishingMode.sfxVolume", "Effects volume", "Effects volume while the mode is on, so the bobber's splash is easy to hear. A higher volume of your own is never lowered; yours comes back when the mode turns off.",
        0, 1, 0.05, function(value) return ("%d%%"):format(math.floor(value * 100 + 0.5)) end)
end

-- Pages: the root keeps Sync and the combat test; each subcategory groups related sections.
local function Page(name, ...)
    category, layout = Settings.RegisterVerticalLayoutSubcategory(root, name)
    for i = 1, select("#", ...) do select(i, ...)() end
end

table.insert(ns.OnLoad, function()
    root, layout = Settings.RegisterVerticalLayoutCategory("Hearthkit")
    category = root
    BuildSync()
    BuildCombatTest()
    Page("Camera", BuildCamera)
    Page("Interface", BuildUnitFrames, BuildActionBars, BuildChatPlacement, BuildHoverFade, BuildTooltip)
    Page("Map", BuildMinimap)
    Page("Graphics & Audio",
        function() BuildCVarSection("Graphics", "Post-processing only; quality and performance settings stay per machine.") end,
        function() BuildCVarSection("Ground clutter", "Grass, flowers and rocks in the open world. Moving Blizzard's Ground Clutter slider in Graphics overwrites these; raids use their own raid graphics values.") end,
        BuildGrain,
        function() BuildCVarSection("Audio") end)
    Page("Fishing", BuildFishing)
    Settings.RegisterAddOnCategory(root)
end)

SLASH_HEARTHKIT1 = "/hearthkit"
SLASH_HEARTHKIT2 = "/hk"
SlashCmdList.HEARTHKIT = function(msg)
    local command = msg:lower():match("^%s*(%S*)%s*$")
    if command == "test" then
        ns.ToggleCombatTest(COMBAT_TEST_SECONDS)
        return
    elseif command == "fish" then
        ns.ToggleFishingMode()
        return
    elseif command == "trash" then
        ns.Trash.Toggle()
        return
    end
    Settings.OpenToCategory(root:GetID())
end
