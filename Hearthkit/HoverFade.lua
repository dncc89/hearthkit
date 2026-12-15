local addonName, ns = ...

-- Fades the chat and the objective tracker out until you hover them. Hovering is checked by
-- geometry (IsMouseOver), so faded frames are found again even at 0 opacity. A group fades back out
-- cfg.fadeDelay seconds after the cursor leaves. Chat stays visible while you type and, with
-- cfg.chatInGroup, while you're in a party or raid. Only alpha
-- changes: no Blizzard frame is moved, hidden, or hooked, so the tracker's secure quest-item
-- buttons keep working in combat (they still take clicks while faded). Edit Mode keeps everything
-- visible.

local POLL = 0.1 -- seconds between hover checks

local cfg

local function EditModeOpen()
    return EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive()
end

local function ChatFrames()
    local frames = { GeneralDockManager, ChatFrameToggleVoiceDeafenButton, ChatFrameToggleVoiceMuteButton, QuickJoinToastButton }
    for i = 1, NUM_CHAT_WINDOWS do
        frames[#frames + 1] = _G["ChatFrame" .. i]
        frames[#frames + 1] = _G["ChatFrame" .. i .. "Tab"]       -- undocked tabs sit on UIParent
        frames[#frames + 1] = _G["ChatFrame" .. i .. "ButtonFrame"]
        frames[#frames + 1] = _G["ChatFrame" .. i .. "EditBox"]   -- Blizzard reparents it to UIParent
    end
    return frames
end

local groups = {
    {
        key = "chat",
        frames = ChatFrames,
        -- Shown while typing, and in a party or raid when cfg.chatInGroup is on.
        keepVisible = function()
            if cfg.chatInGroup and IsInGroup() then return true end
            return ChatFrameUtil and ChatFrameUtil.GetActiveWindow() ~= nil
        end,
    },
    {
        key = "objectives",
        -- Blizzard_ObjectiveTracker can load after Hearthkit; the global is read on every poll.
        frames = function() return { ObjectiveTrackerFrame } end,
        keepVisible = function() return false end,
    },
}

for _, group in ipairs(groups) do
    group.alpha, group.target, group.leftAt = 1, 1, nil
end

local function SetGroupAlpha(group, value)
    group.alpha = value
    for _, frame in ipairs(group.frames()) do
        if frame then frame:SetAlpha(value) end
    end
end

local function Hovered(group)
    for _, frame in ipairs(group.frames()) do
        if frame and frame:IsShown() and frame:IsMouseOver() then return true end
    end
    return false
end

local function Exempt()
    return EditModeOpen()
end

local driver = CreateFrame("Frame")
local sincePoll = POLL

driver:SetScript("OnUpdate", function(_, elapsed)
    if not cfg then return end
    sincePoll = sincePoll + elapsed
    local poll = sincePoll >= POLL
    if poll then sincePoll = 0 end

    for _, group in ipairs(groups) do
        if poll then
            local now = GetTime()
            if not cfg[group.key] or Exempt() or group.keepVisible() or Hovered(group) then
                group.target, group.leftAt = 1, nil
            else
                group.leftAt = group.leftAt or now
                if now - group.leftAt >= cfg.fadeDelay then group.target = cfg.fadedAlpha end
            end
        end
        if group.alpha ~= group.target then
            local step = elapsed / math.max(cfg.fadeTime, 0.01)
            if group.alpha < group.target then
                SetGroupAlpha(group, math.min(group.target, group.alpha + step))
            else
                SetGroupAlpha(group, math.max(group.target, group.alpha - step))
            end
        end
    end
end)

table.insert(ns.OnLoad, function()
    cfg = ns.config.hoverFade
    -- The old minimap toggle (removed) could leave the tracker hidden; show it again once.
    local ui = ns.db.ui
    if ui and ui.trackerHidden ~= nil then
        ui.trackerHidden = nil
        if ObjectiveTrackerFrame and not InCombatLockdown() then ObjectiveTrackerFrame:Show() end
    end
end)
