local addonName, ns = ...

local frame = CreateFrame("Frame")
local handlers = {}

-- Modules subscribe with ns:On(event, fn); fn receives the event payload.
function ns:On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        frame:RegisterEvent(event)
    end
    table.insert(handlers[event], fn)
end

local function Dispatch(event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        list[i](...)
    end
end

frame:SetScript("OnEvent", function(_, event, ...)
    Dispatch(event, ...)
end)

-- Combat test: runs the modules' combat handlers (camera zoom, combat frames) without a fight.
-- Sends PLAYER_REGEN_DISABLED to Hearthkit's handlers only, then PLAYER_REGEN_ENABLED after
-- `seconds` or on the next toggle. A real fight takes over: its own end event restores things.
local testing, testToken = false, 0

local function EndCombatTest()
    testing = false
    testToken = testToken + 1
    if not InCombatLockdown() then Dispatch("PLAYER_REGEN_ENABLED") end
end

-- Returns true if a test started, false if it ended (or can't run in combat).
function ns.ToggleCombatTest(seconds)
    if InCombatLockdown() then return false end
    if testing then
        EndCombatTest()
        return false
    end
    testing = true
    testToken = testToken + 1
    local token = testToken
    Dispatch("PLAYER_REGEN_DISABLED")
    C_Timer.After(seconds, function()
        if token == testToken then EndCombatTest() end
    end)
    return true
end

ns:On("ADDON_LOADED", function(loaded)
    if loaded ~= addonName then return end
    HearthkitDB = HearthkitDB or {}
    ns.db = HearthkitDB
    for _, fn in ipairs(ns.OnLoad) do fn() end
end)

-- Modules add init functions here; they run once SavedVariables are ready.
ns.OnLoad = {}

-- Background jobs: ns.RunAsync(fn) runs fn in a coroutine spread across frames.
-- Inside fn, call ns.Yield() in loops; it pauses once the per-frame budget is spent.
local FRAME_BUDGET_MS = 4
local jobs = {}
local sliceStart = 0
local runner = CreateFrame("Frame")
runner:Hide()

function ns.Yield()
    if debugprofilestop() - sliceStart > FRAME_BUDGET_MS then
        coroutine.yield()
    end
end

function ns.RunAsync(fn)
    table.insert(jobs, coroutine.create(fn))
    runner:Show()
end

runner:SetScript("OnUpdate", function(self)
    local job = jobs[1]
    if not job then
        self:Hide()
        return
    end
    sliceStart = debugprofilestop()
    local ok, err = coroutine.resume(job)
    if not ok then
        geterrorhandler()(err)
    end
    if coroutine.status(job) == "dead" then
        table.remove(jobs, 1)
    end
end)

-- Returns a trigger that runs fn once, delay seconds after the first call of a burst.
function ns.Debounce(delay, fn)
    local pending = false
    return function()
        if pending then return end
        pending = true
        C_Timer.After(delay, function()
            pending = false
            fn()
        end)
    end
end
