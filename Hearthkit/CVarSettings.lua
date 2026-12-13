local addonName, ns = ...

-- Graphics post-processing and audio volumes, synced with the other settings through the
-- Hearthkit macro. The CVars stay the live source: the panel reads and writes them directly,
-- Save captures their current values (including changes made in Blizzard's options), and Load
-- applies them. Paths are "cvar.<Name>"; a missing path means Blizzard's default.
-- Quality and performance settings are deliberately absent: they stay per machine. Ground clutter
-- is the exception the user asked for; Blizzard's Ground Clutter quality slider overwrites it.

-- Declares the "cvar" section so ConfigStore keeps these paths (they have no Config.lua defaults).
ns.config.cvar = ns.config.cvar or {}
local CVarSettings = {
    { section = "Graphics", cvar = "Brightness", label = "Brightness", min = 0, max = 100, step = 1, format = "%d" },
    { section = "Graphics", cvar = "Contrast", label = "Contrast", min = 0, max = 100, step = 1, format = "%d" },
    { section = "Graphics", cvar = "Gamma", label = "Gamma", min = 0.3, max = 2.8, step = 0.1, format = "%.1f" },
    { section = "Graphics", cvar = "bloomUserMult", label = "Bloom", min = 0, max = 1, step = 0.2, format = "%.1f",
        tooltip = "Bloom intensity. Has an effect only with linear lighting enabled." },
    { section = "Ground clutter", cvar = "groundEffectDensity", label = "Density", min = 16, max = 256, step = 8, format = "%d",
        tooltip = "How much grass, flowers and rocks cover the ground." },
    { section = "Ground clutter", cvar = "groundEffectDist", label = "Distance", min = 32, max = 600, step = 10, format = "%d yd",
        tooltip = "How far from you ground clutter is drawn." },
    { section = "Ground clutter", cvar = "groundEffectFade", label = "Fade", min = 0, max = 600, step = 10, format = "%d yd",
        tooltip = "Where clutter starts fading out. Set it near Distance for a hard edge, lower for a soft one." },
    { section = "Audio", cvar = "Sound_MasterVolume", label = "Master volume", min = 0, max = 1, step = 0.01, percent = true },
    { section = "Audio", cvar = "Sound_SFXVolume", label = "Effects volume", min = 0, max = 1, step = 0.01, percent = true },
    { section = "Audio", cvar = "Sound_MusicVolume", label = "Music volume", min = 0, max = 1, step = 0.01, percent = true },
    { section = "Audio", cvar = "Sound_AmbienceVolume", label = "Ambience volume", min = 0, max = 1, step = 0.01, percent = true },
    { section = "Audio", cvar = "Sound_DialogVolume", label = "Dialog volume", min = 0, max = 1, step = 0.01, percent = true },
}
ns.CVarSettings = CVarSettings

local byPath = {}
for _, s in ipairs(CVarSettings) do
    s.path = "cvar." .. s.cvar
    byPath[s.path] = s
end

function CVarSettings.Default(s)
    return tonumber(GetCVarDefault(s.cvar))
end

-- Temporary overrides (Fishing mode's effects volume): while one is live, the CVar carries the
-- temporary value and held[cvar] the user's own, which the panel, Save and Load read and write
-- instead. Release puts the user's value back.
local held = {}

function CVarSettings.Override(cvar, value)
    if held[cvar] == nil then held[cvar] = GetCVar(cvar) end
    SetCVar(cvar, value)
end

function CVarSettings.Release(cvar)
    if held[cvar] == nil then return end
    SetCVar(cvar, held[cvar])
    held[cvar] = nil
end

-- The user's value: the held one during an override, the live CVar otherwise.
function CVarSettings.UserValue(cvar)
    if held[cvar] ~= nil then return held[cvar] end
    return GetCVar(cvar)
end

local function Write(cvar, value)
    if held[cvar] ~= nil then
        held[cvar] = tostring(value)
    else
        SetCVar(cvar, value)
    end
end

function CVarSettings.Get(s)
    return tonumber(CVarSettings.UserValue(s.cvar)) or CVarSettings.Default(s)
end

-- Values equal to Blizzard's default are not stored, so Load elsewhere resets them to default.
local function Record(s, value)
    local default = CVarSettings.Default(s)
    if default and math.abs(value - default) < 1e-4 then value = nil end
    ns.ConfigStore.Record(s.path, value)
end

function CVarSettings.Set(s, value)
    Write(s.cvar, value)
    Record(s, value)
end

ns.ConfigStore.OnCapture(function()
    for _, s in ipairs(CVarSettings) do
        local value = CVarSettings.Get(s)
        if value then Record(s, value) end
    end
end)

-- Load from macro (and Defaults) arrive here; nil means Blizzard's default.
ns.OnConfigChanged("cvar.", function(path, value)
    local s = byPath[path]
    if s then Write(s.cvar, value or GetCVarDefault(s.cvar)) end
end)
