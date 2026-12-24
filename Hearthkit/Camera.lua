local addonName, ns = ...

-- Glides the camera to a fixed zoom distance and horizontal shift per state from config: taxi,
-- then combat (shared by every form), then fishing (a fishing pole in the main hand), then a druid
-- form out of combat, then normal.

local MAX_ZOOM_SPEED = 50 -- client cap for the cameraZoomSpeed CVar (yd/s)
local MIN_DELTA = 0.25    -- ignore differences smaller than this (yd)
local RECHECK_DELAY = 0.5 -- taxi flag can lag behind PLAYER_CONTROL_* events
local SHOULDER_CVAR = "test_cameraOverShoulder" -- yd; positive moves the camera right
local MAIN_HAND = INVSLOT_MAINHAND or 16
local GetItemInfoInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
local PREVIEW_HOLD = 2    -- seconds a dragged other-state shift stays before returning

-- GetShapeshiftFormID values for druid forms (Classic and Mainline IDs).
local FORM_STATES = {
    [1] = "cat", [5] = "bear", [8] = "bear", [3] = "travel", [4] = "aquatic",
    [27] = "flight", [29] = "flight", [31] = "moonkin", [35] = "moonkin",
}

local cfg, db
local state = "normal"
local inCombat = false
local glide       -- { target = yd } while a glide is running
local glideToken = 0
local shift       -- { from, to, elapsed, duration } while a shoulder glide is running
local shiftFrame = CreateFrame("Frame")
shiftFrame:Hide()

local function FormState()
    local id = GetShapeshiftFormID()
    if not id or (issecretvalue and issecretvalue(id)) then return nil end
    local key = FORM_STATES[id]
    if key and cfg.states[key] then return key end
end

local function PoleEquipped()
    local id = GetInventoryItemID("player", MAIN_HAND)
    if not id then return false end
    local classID, subclassID = select(6, GetItemInfoInstant(id))
    return classID == Enum.ItemClass.Weapon and subclassID == Enum.ItemWeaponSubclass.Fishingpole
end

local function ResolveState()
    if cfg.states.taxi and UnitOnTaxi("player") then return "taxi" end
    if cfg.states.combat and inCombat then return "combat" end
    if cfg.states.fishing and PoleEquipped() then return "fishing" end
    return FormState() or "normal"
end

-- The glide borrows cameraZoomSpeed; db.savedSpeed survives a crash or /reload mid-glide.
local function RestoreSpeed()
    if db.savedSpeed then
        SetCVar("cameraZoomSpeed", db.savedSpeed)
        db.savedSpeed = nil
    end
    glide = nil
end

local selfZoom = false -- true while GlideTo calls CameraZoomIn/Out, so the hooks skip it

local function GlideTo(target)
    -- CameraZoomIn/Out move the camera's target distance, so chain from the running glide's target.
    local from = glide and glide.target or GetCameraZoom()
    local delta = target - from
    local distance = math.abs(delta)
    if distance < MIN_DELTA then return end

    local speed = math.min(MAX_ZOOM_SPEED, distance / math.max(cfg.interpolationTime, 0.01))
    db.savedSpeed = db.savedSpeed or GetCVar("cameraZoomSpeed")
    SetCVar("cameraZoomSpeed", speed)
    selfZoom = true
    if delta > 0 then
        CameraZoomOut(distance)
    else
        CameraZoomIn(distance)
    end
    selfZoom = false

    glide = { target = target }
    glideToken = glideToken + 1
    local token = glideToken
    C_Timer.After(distance / speed + 0.1, function()
        if token == glideToken then RestoreSpeed() end
    end)
end

-- After idleReset seconds without zoom input, out of combat and off a flight, the camera glides
-- back to the current state's zoom (normal, fishing or druid form). Waits while the settings panel is open
-- so "Use current" can read a hand-set distance.
local idleToken = 0
local function ScheduleIdleReset()
    idleToken = idleToken + 1
    local delay = cfg.idleReset
    if not delay or delay <= 0 then return end
    local token = idleToken
    C_Timer.After(delay, function()
        if token ~= idleToken or not cfg.enabled or inCombat then return end
        if state == "combat" or state == "taxi" then return end
        if SettingsPanel and SettingsPanel:IsShown() then
            ScheduleIdleReset()
            return
        end
        if cfg.zoom[state] then GlideTo(cfg.zoom[state]) end
    end)
end

local function OnZoomInput()
    if selfZoom or not db or not cfg.enabled then return end
    ScheduleIdleReset()
end
hooksecurefunc("CameraZoomIn", OnZoomInput)
hooksecurefunc("CameraZoomOut", OnZoomInput)

-- The Motion Sickness options Keep Character Centered and Reduce Unexpected Camera Movement
-- override the shoulder offset, so a non-zero shift switches them off. The gamepad UI forces
-- CameraKeepCharacterCentered on through a temporary CVar (camera follow on stick), which wins
-- over the saved value, so the temporary value is overridden too: here, and whenever Blizzard
-- sets it again while a shift is on.
local BLOCKING_CVARS = { "CameraKeepCharacterCentered", "CameraReduceUnexpectedMovement" }
local BLOCKING = { CameraKeepCharacterCentered = true, CameraReduceUnexpectedMovement = true }

local function IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

local function AllowShift(target)
    if target == 0 then return end
    for _, name in ipairs(BLOCKING_CVARS) do
        local value = GetCVar(name)
        if value and value ~= "0" then SetCVar(name, "0") end
        if IsGamepadUI() and C_CVar.SetTempCVar then C_CVar.SetTempCVar(name, "0") end
    end
end

if C_CVar and C_CVar.SetTempCVar then
    hooksecurefunc(C_CVar, "SetTempCVar", function(name, value)
        if not BLOCKING[name] or tostring(value) == "0" then return end
        local current = tonumber(GetCVar(SHOULDER_CVAR))
        if current and current ~= 0 then C_CVar.SetTempCVar(name, "0") end
    end)
end

-- The shoulder offset has no speed CVar, so it is eased frame by frame over interpolationTime.
shiftFrame:SetScript("OnUpdate", function(self, elapsed)
    shift.elapsed = shift.elapsed + elapsed
    local t = math.min(shift.elapsed / shift.duration, 1)
    t = t * t * (3 - 2 * t)
    SetCVar(SHOULDER_CVAR, shift.from + (shift.to - shift.from) * t)
    if shift.elapsed >= shift.duration then
        shift = nil
        self:Hide()
    end
end)

local function ShiftTo(target)
    local current = tonumber(GetCVar(SHOULDER_CVAR))
    if not target or not current then return end
    AllowShift(target)
    if math.abs(target - current) < 0.01 then
        shift = nil
        shiftFrame:Hide()
        return
    end
    shift = { from = current, to = target, elapsed = 0, duration = math.max(cfg.interpolationTime, 0.01) }
    shiftFrame:Show()
end

local function Evaluate()
    if not db or not cfg.enabled then return end
    local nextState = ResolveState()
    if nextState == state then return end

    state = nextState

    local target = cfg.zoom[state]
    if target then GlideTo(target) end
    ShiftTo(cfg.shoulder[state])
end

local function EvaluateSoon()
    Evaluate()
    C_Timer.After(RECHECK_DELAY, Evaluate)
end

table.insert(ns.OnLoad, function()
    cfg = ns.config.camera
    ns.db.camera = ns.db.camera or {}
    ns.db.camera.zoom = nil -- recorded zooms from older versions
    db = ns.db.camera
    RestoreSpeed()
end)

-- Setting a test_ CVar raises an experimental-feature prompt every session. Its Accept button runs
-- nothing (only Disable does: ResetTestCvars), so dropping the event equals agreeing. Mainline routes
-- it through GameEvent; older clients through UIParent. Repeated at login in case the routing is
-- registered after addons load.
local function SuppressExperimentalPrompt()
    local event = "EXPERIMENTAL_CVAR_CONFIRMATION_NEEDED"
    if GameEvent and GameEvent.UnregisterInternalEvent then GameEvent.UnregisterInternalEvent(event) end
    UIParent:UnregisterEvent(event)
end
table.insert(ns.OnLoad, SuppressExperimentalPrompt)

ns:On("PLAYER_LOGIN", SuppressExperimentalPrompt)

ns:On("PLAYER_ENTERING_WORLD", function()
    if not db then return end
    inCombat = InCombatLockdown()
    state = ResolveState()
    if cfg.enabled then ShiftTo(cfg.shoulder[state]) end
end)

-- Dragging a shift slider sets the CVar directly so the camera follows the handle. Another
-- state's value stays on screen for PREVIEW_HOLD seconds after the last change, then the
-- current state's shift glides back.
local previewToken = 0
ns.OnConfigChanged("camera.shoulder", function(path, value)
    if not db or not cfg.enabled then return end
    local key = path:match("^camera%.shoulder%.(%a+)$")
    if not key or not value or not GetCVar(SHOULDER_CVAR) then
        ShiftTo(cfg.shoulder[state])
        return
    end
    shift = nil
    shiftFrame:Hide()
    AllowShift(value)
    SetCVar(SHOULDER_CVAR, value)
    previewToken = previewToken + 1
    if key == state then return end
    local token = previewToken
    C_Timer.After(PREVIEW_HOLD, function()
        if token == previewToken then ShiftTo(cfg.shoulder[state]) end
    end)
end)

-- InCombatLockdown() is still false inside PLAYER_REGEN_DISABLED, so track combat from the events.
ns:On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    Evaluate()
end)

ns:On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    Evaluate()
end)

ns:On("PLAYER_CONTROL_LOST", EvaluateSoon)
ns:On("PLAYER_CONTROL_GAINED", EvaluateSoon)
ns:On("UPDATE_SHAPESHIFT_FORM", Evaluate)
ns:On("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot == MAIN_HAND then Evaluate() end
end)

ns:On("PLAYER_LOGOUT", function()
    if db then RestoreSpeed() end
end)
