local addonName, ns = ...

-- Keeps the chat window and its input bar clear of the bottom action bars. Chat stays where Edit
-- Mode puts it; when a shown bottom bar overlaps it horizontally (e.g. on a narrower 16:10
-- screen, where the centered bars reach into the chat's corner), the chat is lifted until the
-- input bar sits cfg.gap above the highest such bar. Chat isn't protected, so this works in
-- combat too. The gamepad UI keeps Blizzard's placement.

local cfg
local base    -- ChatFrame1's Edit Mode point, captured before any lift
local lifting = false

local BAR_NAMES = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "StanceBar", "PetActionBar", "PossessActionBar" }

local function EditModeOpen()
    return EditModeManagerFrame and EditModeManagerFrame:IsEditModeActive()
end
local function IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

-- Frame edges in screen pixels, so frames with different scales compare correctly.
local function Rect(frame)
    local left, bottom, width, height = frame:GetRect()
    if not left then return nil end
    local s = frame:GetEffectiveScale()
    return left * s, bottom * s, (left + width) * s, (bottom + height) * s
end

-- Lowest pixel of the chat including its input bar (the input bar hangs below the window).
local function ChatRect()
    local left, bottom, right, top = Rect(ChatFrame1)
    if not left then return nil end
    local editBox = ChatFrame1EditBox
    if editBox then
        local _, editBottom = Rect(editBox)
        if editBottom then
            bottom = math.min(bottom, editBottom)
        else
            bottom = bottom - editBox:GetHeight() * editBox:GetEffectiveScale()
        end
    end
    return left, bottom, right, top
end

local function NeededLift()
    local left, bottom, right, top = ChatRect()
    if not left then return 0 end
    local gap = cfg.gap * UIParent:GetEffectiveScale()
    local clearAt = bottom
    for _, name in ipairs(BAR_NAMES) do
        local bar = _G[name]
        if bar and bar:IsShown() then
            local barLeft, barBottom, barRight, barTop = Rect(bar)
            -- Only bars beside or below the chat, overlapping it horizontally.
            if barLeft and barRight > left and barLeft < right and barBottom < top then
                clearAt = math.max(clearAt, barTop + gap)
            end
        end
    end
    return (clearAt - bottom) / ChatFrame1:GetEffectiveScale()
end

local function SetChatPoint(lift)
    lifting = true
    local point, relativeTo, relativePoint, x, y = unpack(base)
    ChatFrame1:ClearAllPoints()
    ChatFrame1:SetPoint(point, relativeTo, relativePoint, x, y + lift)
    lifting = false
end

-- While Edit Mode is open the chat is left alone, so it sits exactly where you drag it.
local function Apply()
    if not cfg or not ChatFrame1 or EditModeOpen() then return end
    if not base then base = { ChatFrame1:GetPoint(1) } end
    if #base == 0 then return end
    SetChatPoint(0)
    if cfg.avoidActionBars and not IsGamepadUI() then
        local lift = NeededLift()
        if lift > 0.5 then SetChatPoint(lift) end
    end
end

local ApplySoon = ns.Debounce(0.2, Apply)

-- Edit Mode re-anchoring the chat gives a fresh base; re-anchoring a bar changes the overlap.
if ChatFrame1 and ChatFrame1.ApplySystemAnchor then
    hooksecurefunc(ChatFrame1, "ApplySystemAnchor", function()
        if lifting then return end
        base = { ChatFrame1:GetPoint(1) }
        ApplySoon()
    end)
end

for _, name in ipairs(BAR_NAMES) do
    local bar = _G[name]
    if bar then
        if bar.ApplySystemAnchor then hooksecurefunc(bar, "ApplySystemAnchor", ApplySoon) end
        bar:HookScript("OnShow", ApplySoon)
        bar:HookScript("OnHide", ApplySoon)
    end
end

table.insert(ns.OnLoad, function()
    cfg = ns.config.chatPlacement
end)

ns.OnConfigReady(ApplySoon)
ns.OnConfigChanged("chatPlacement", ApplySoon)
ns:On("DISPLAY_SIZE_CHANGED", ApplySoon)
ns:On("UI_SCALE_CHANGED", ApplySoon)
ns:On("EDIT_MODE_LAYOUTS_UPDATED", ApplySoon)

-- Entering Edit Mode drops the lift to show the real position; leaving it takes wherever the
-- chat ended up as the new base.
if EditModeManagerFrame then
    EditModeManagerFrame:HookScript("OnShow", function()
        if base and #base > 0 then SetChatPoint(0) end
    end)
    EditModeManagerFrame:HookScript("OnHide", function()
        if ChatFrame1 then base = { ChatFrame1:GetPoint(1) } end
        ApplySoon()
    end)
end
