local addonName, ns = ...

-- Config layering. Config.lua holds the vault-synced defaults (ns.config). Settings changed in
-- game are kept per machine in HearthkitDB.settings and applied on top. Store.SaveToMacro and
-- Store.LoadFromMacro copy them to/from account macros "Hearthkit", "Hearthkit2", ..., which
-- Blizzard syncs across machines; each line is "#path=value", e.g. "#camera.interpolationTime=0.8".
-- Spoken's profile string goes along in "HearthkitSpoken", "HearthkitSpoken2", ... when Spoken is loaded.
-- Modules read ns.config live, start login work in ns.OnConfigReady, and react to changes
-- through ns.OnConfigChanged.

local Store = {}
ns.ConfigStore = Store

local MACRO_NAME = "Hearthkit"
local MACRO_ICON = 134400 -- question mark
local BODY_LIMIT = 255

local listeners = {}
local readyCallbacks = {}
local ready = false

local function Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for k, v in pairs(value) do copy[k] = Copy(v) end
    return copy
end

local function GetPath(tbl, path)
    for part in path:gmatch("[^.]+") do
        if type(tbl) ~= "table" then return nil end
        tbl = tbl[part]
    end
    return tbl
end

local function SetPath(tbl, path, value)
    local parts = {}
    for part in path:gmatch("[^.]+") do parts[#parts + 1] = part end
    for i = 1, #parts - 1 do
        tbl[parts[i]] = tbl[parts[i]] or {}
        tbl = tbl[parts[i]]
    end
    tbl[parts[#parts]] = value
end

---------------------------------------------------------------------------
-- Encoding (pure; covered by tools/test-config-store.lua)
---------------------------------------------------------------------------

local function FormatValue(value)
    if type(value) == "number" then
        return (("%.4f"):format(value):gsub("%.?0+$", ""))
    end
    return (tostring(value):gsub("[\r\n]", " "))
end

local function ParseValue(raw)
    if raw == "true" then return true end
    if raw == "false" then return false end
    return tonumber(raw) or raw
end

-- overrides -> list of macro bodies, each at most BODY_LIMIT characters.
function Store.Encode(values)
    local paths = {}
    for path in pairs(values) do paths[#paths + 1] = path end
    table.sort(paths)

    local bodies, current = {}, nil
    for _, path in ipairs(paths) do
        local line = "#" .. path .. "=" .. FormatValue(values[path])
        if #line <= BODY_LIMIT then
            if current and #current + 1 + #line <= BODY_LIMIT then
                current = current .. "\n" .. line
            else
                if current then bodies[#bodies + 1] = current end
                current = line
            end
        end
    end
    if current then bodies[#bodies + 1] = current end
    return bodies
end

-- list of macro bodies -> overrides
function Store.Decode(bodies)
    local values = {}
    for _, body in ipairs(bodies) do
        for line in body:gmatch("[^\n]+") do
            local path, raw = line:match("^#([%w_.]+)=(.*)$")
            if path then values[path] = ParseValue(raw) end
        end
    end
    return values
end

-- text -> pieces of at most BODY_LIMIT characters, in order; "" gives none.
function Store.Split(text)
    local pieces = {}
    for i = 1, #text, BODY_LIMIT do pieces[#pieces + 1] = text:sub(i, i + BODY_LIMIT - 1) end
    return pieces
end

---------------------------------------------------------------------------
-- Macro I/O
---------------------------------------------------------------------------

local function MacroName(base, i)
    return i == 1 and base or base .. i
end

local function ReadBodies(base)
    local bodies = {}
    local i = 1
    while true do
        local index = GetMacroIndexByName(MacroName(base, i))
        if not index or index == 0 then break end
        bodies[#bodies + 1] = GetMacroBody(index) or ""
        i = i + 1
    end
    return bodies
end

local function Say(message)
    print("|cffd4a85aHearthkit|r: " .. message)
end

-- Writes bodies to macros base, base2, ... and deletes leftovers from a longer earlier save.
-- Returns false when the account macros are full.
local function WriteBodies(base, bodies)
    for i, body in ipairs(bodies) do
        local name = MacroName(base, i)
        local index = GetMacroIndexByName(name)
        if index and index > 0 then
            EditMacro(index, name, MACRO_ICON, body)
        elseif GetNumMacros() < Constants.MacroConsts.MAX_ACCOUNT_MACROS then
            CreateMacro(name, MACRO_ICON, body, nil)
        else
            return false
        end
    end
    local i = #bodies + 1
    while true do
        local index = GetMacroIndexByName(MacroName(base, i))
        if not index or index == 0 then break end
        DeleteMacro(index)
        i = i + 1
    end
    return true
end

---------------------------------------------------------------------------
-- Spoken profile: its export string rides along in macros "HearthkitSpoken", "HearthkitSpoken2", ...
-- Uses Spoken's internal SpokenEnv.Options (not its public API), so every call is guarded and a
-- missing or changed Spoken only skips this part.
---------------------------------------------------------------------------

local SPOKEN_MACRO = "HearthkitSpoken"
local SPOKEN_MAX_PIECES = 9 -- macro names stop at 16 characters

local function SpokenOptions()
    local env = rawget(_G, "SpokenEnv")
    local options = type(env) == "table" and rawget(env, "Options")
    if type(options) == "table" and type(options.ProfileString) == "function"
        and type(options.ImportProfile) == "function" then
        return options
    end
end

local function SaveSpoken()
    local options = SpokenOptions()
    if not options then return end
    local ok, payload = pcall(options.ProfileString, options)
    if not ok or type(payload) ~= "string" or payload == "" then
        Say("couldn't read Spoken's profile; it was not saved.")
        return
    end
    local pieces = Store.Split(payload)
    if #pieces > SPOKEN_MAX_PIECES then
        Say("Spoken's profile is too long for the macros; it was not saved.")
    elseif WriteBodies(SPOKEN_MACRO, pieces) then
        Say(("saved Spoken's profile to %d macro(s)."):format(#pieces))
    else
        Say("account macros are full; Spoken's profile was not saved.")
    end
end

-- Returns true when a Spoken profile was imported.
local function LoadSpoken()
    local bodies = ReadBodies(SPOKEN_MACRO)
    if #bodies == 0 then return false end
    local options = SpokenOptions()
    if not options then
        Say("Spoken isn't loaded; its saved profile was skipped.")
        return false
    end
    local ok, imported = pcall(options.ImportProfile, options, table.concat(bodies))
    if not ok or not imported then
        Say("Spoken rejected the saved profile; it was not loaded.")
        return false
    end
    if type(options.profileLayout) == "table" and type(options.profileLayout.Refresh) == "function" then
        pcall(options.profileLayout.Refresh, options.profileLayout)
    end
    Say("loaded Spoken's profile from the macro.")
    return true
end

---------------------------------------------------------------------------
-- Save / Load
---------------------------------------------------------------------------

local function Notify(path, value)
    for _, listener in ipairs(listeners) do
        if path:sub(1, #listener.prefix) == listener.prefix then listener.fn(path, value) end
    end
end

-- Replaces the in-game overrides with `fresh`, reverting paths it no longer sets to Config.lua.
-- Values whose type differs from the Config.lua default are ignored, and so are paths whose
-- top-level section no longer exists (settings of removed features). A string default takes any
-- value as text, since the macro reads a name like "2" back as a number.
local function ApplyOverrides(fresh, notify)
    local accepted = {}
    for path, value in pairs(fresh) do
        local default = GetPath(ns.defaults, path)
        if type(default) == "string" and type(value) ~= "string" then value = tostring(value) end
        local section = type(ns.defaults[path:match("^[^.]+")]) == "table"
        if section and (default == nil or type(default) == type(value)) then accepted[path] = value end
    end
    for path in pairs(ns.db.settings) do
        if accepted[path] == nil then
            SetPath(ns.config, path, Copy(GetPath(ns.defaults, path)))
            if notify then Notify(path, GetPath(ns.config, path)) end
        end
    end
    for path, value in pairs(accepted) do
        SetPath(ns.config, path, value)
        if notify then Notify(path, value) end
    end
    ns.db.settings = accepted
end

local captures = {}

-- fn records live values (e.g. CVars changed in Blizzard's options) via Store.Record. Runs
-- before Save, so they are written, and before Load, so values missing from the macro reset.
function Store.OnCapture(fn)
    table.insert(captures, fn)
end

local function Capture()
    for _, fn in ipairs(captures) do fn() end
end

-- Writes the current in-game overrides to the Hearthkit macros, then Spoken's profile to its
-- own. Returns true when Hearthkit's settings were saved.
function Store.SaveToMacro()
    if InCombatLockdown() then
        Say("macros can't be edited in combat.")
        return false
    end
    Capture()
    local bodies = Store.Encode(ns.db.settings)
    if not WriteBodies(MACRO_NAME, bodies) then
        Say("account macros are full; settings were not saved.")
        return false
    end
    if #bodies == 0 then
        Say("nothing differs from Config.lua; the Hearthkit macro was removed.")
    else
        Say(("saved settings to %d macro(s)."):format(#bodies))
    end
    SaveSpoken()
    return true
end

-- Replaces this machine's in-game settings with the Hearthkit macros, and Spoken's profile with
-- its macros. Returns true when either was loaded.
function Store.LoadFromMacro()
    local spoken = LoadSpoken()
    local bodies = ReadBodies(MACRO_NAME)
    if #bodies == 0 then
        Say("no Hearthkit macro found.")
        return spoken
    end
    Capture()
    ApplyOverrides(Store.Decode(bodies), true)
    Say("loaded settings from the Hearthkit macro.")
    return true
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------

function ns.GetConfig(path)
    return GetPath(ns.config, path)
end

function ns.GetDefault(path)
    return GetPath(ns.defaults, path)
end

-- Records a value as this machine's setting without notifying listeners (the caller already
-- applied it, e.g. a CVar). nil clears it.
function Store.Record(path, value)
    SetPath(ns.config, path, value)
    if value == nil or value == GetPath(ns.defaults, path) then
        ns.db.settings[path] = nil
    else
        ns.db.settings[path] = value
    end
end

function ns.SetConfig(path, value)
    SetPath(ns.config, path, value)
    if value == GetPath(ns.defaults, path) then
        ns.db.settings[path] = nil
    else
        ns.db.settings[path] = value
    end
    Notify(path, value)
end

-- fn(path, value) runs when a setting under prefix (e.g. "quests") changes after login.
function ns.OnConfigChanged(prefix, fn)
    table.insert(listeners, { prefix = prefix, fn = fn })
end

-- fn runs at login once settings are applied (immediately if that already happened).
function ns.OnConfigReady(fn)
    if ready then fn() else table.insert(readyCallbacks, fn) end
end

table.insert(ns.OnLoad, function()
    ns.defaults = Copy(ns.config)
    local saved = ns.db.settings or {}
    ns.db.settings = {}
    ApplyOverrides(saved, false)
end)

ns:On("PLAYER_LOGIN", function()
    ready = true
    for _, fn in ipairs(readyCallbacks) do fn() end
    wipe(readyCallbacks)
end)
