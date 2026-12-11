local addonName, ns = ...

-- On-screen notices for when the chat is faded out: ns.ShowNotice(text[, r, g, b]) shows one line
-- in the upper middle of the screen and fades it on its own (an animation group, no Blizzard fade
-- helpers). Profession skill-ups ("Fishing 166") come from the client's own skill message
-- (CHAT_MSG_SKILL), read through the localized SKILL_RANK_UP format; a message that doesn't parse,
-- or arrives as a secret value, is shown as it is.

local HOLD = 2.5 -- seconds fully shown
local FADE = 1   -- seconds to fade out
local SKILL_COLOR = { 0.55, 0.65, 1 }

local frame = CreateFrame("Frame", nil, UIParent)
frame:SetFrameStrata("HIGH")
frame:SetSize(1, 1)
frame:SetPoint("CENTER", 0, 260)
frame:Hide()

local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
text:SetPoint("CENTER")

local fade = frame:CreateAnimationGroup()
local alpha = fade:CreateAnimation("Alpha")
alpha:SetFromAlpha(1)
alpha:SetToAlpha(0)
alpha:SetStartDelay(HOLD)
alpha:SetDuration(FADE)
fade:SetScript("OnFinished", function() frame:Hide() end)

function ns.ShowNotice(message, r, g, b)
    fade:Stop()
    text:SetText(message)
    text:SetTextColor(r or 1, g or 0.82, b or 0)
    frame:SetAlpha(1)
    frame:Show()
    fade:Play()
end

-- "Your skill in %s has increased to %d." -> "^Your skill in (.+) has increased to (%d+)%.$"
local pattern
if SKILL_RANK_UP then
    pattern = SKILL_RANK_UP:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0")
    pattern = pattern:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
    pattern = "^" .. pattern .. "$"
end

ns:On("CHAT_MSG_SKILL", function(message)
    local r, g, b = unpack(SKILL_COLOR)
    if issecretvalue and issecretvalue(message) then return ns.ShowNotice(message, r, g, b) end
    local skill, rank
    if pattern then skill, rank = message:match(pattern) end
    ns.ShowNotice(skill and ("%s %s"):format(skill, rank) or message, r, g, b)
end)
