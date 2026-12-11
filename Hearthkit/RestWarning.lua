local addonName, ns = ...

-- Logging out or quitting outside a rest area (inn, city, sleeping bag) earns rested XP at a quarter
-- of the inn rate. The client then runs a 20-second countdown (PLAYER_CAMPING / PLAYER_QUITING);
-- this shows a warning over it until it ends or is cancelled. Logout, Quit and CancelLogout are
-- protected, so it never calls them: Blizzard's own Cancel button is the way to stay.

local HIDE_AFTER = 25 -- the countdown is 20 seconds; covers a logout that never reports back

local frame = CreateFrame("Frame", nil, UIParent)
frame:SetFrameStrata("FULLSCREEN_DIALOG")
frame:SetSize(1, 1)
frame:SetPoint("CENTER", 0, 160)
frame:Hide()

local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
text:SetPoint("CENTER")
text:SetTextColor(1, 0.25, 0.25)
text:SetText("Not in a rest area: rested XP builds 4x slower out here.\nPress Cancel to stay.")

local token = 0

local function Warn()
    if IsResting() then return end
    token = token + 1
    local mine = token
    frame:Show()
    PlaySound(SOUNDKIT.RAID_WARNING)
    C_Timer.After(HIDE_AFTER, function()
        if mine == token then frame:Hide() end
    end)
end

ns:On("PLAYER_CAMPING", Warn)
ns:On("PLAYER_QUITING", Warn)
ns:On("LOGOUT_CANCEL", function() frame:Hide() end)
