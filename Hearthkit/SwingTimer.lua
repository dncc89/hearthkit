local addonName, ns = ...

-- Swing timer above the player frame, for the weapon in use: a ranged swing replaces the melee bars
-- and a melee swing replaces the ranged one. The off hand gets its own bar above the main hand's.
-- A finished bar stays full until the next swing, or hides out of combat.
-- Blizzard's three Edit Mode bars show for every equipped weapon, used or not, so they're made
-- invisible (alpha only) while this is on.

local WIDTH, HEIGHT = 200, 15
local FRAME_INSET = 12 -- empty space between PlayerFrame's top edge and its art
local PREVIEW_SECONDS = 3

local MAIN_HAND = Enum.PlayerSwingType.MainHand
local OFF_HAND = Enum.PlayerSwingType.OffHand
local RANGED = Enum.PlayerSwingType.Ranged

local cfg
local bars = {}

---------------------------------------------------------------------------
-- Bars
---------------------------------------------------------------------------

local function OnUpdate(self)
    local remaining = self.endTime - GetTime()
    if remaining > 0 then
        self.status:SetValue(1 - remaining / self.duration)
        self.time:SetFormattedText("%.1f", remaining)
    elseif InCombatLockdown() then
        self.status:SetValue(1)
        self.time:SetText("")
    else
        self:Hide()
    end
end

local function CreateBar(swingType, label, fillAtlas)
    local bar = CreateFrame("Frame", nil, UIParent)
    bar:SetFrameStrata("MEDIUM") -- PlayerFrame is LOW
    bar:SetSize(WIDTH, HEIGHT)
    bar:Hide()
    for _, atlas in ipairs({ "ui-swingtimerbar-background", "ui-swingtimerbar-frame" }) do
        local texture = bar:CreateTexture(nil, "BACKGROUND")
        texture:SetAtlas(atlas)
        texture:SetAllPoints()
    end

    local status = CreateFrame("StatusBar", nil, bar)
    status:SetPoint("TOPLEFT", 5, -4)
    status:SetPoint("BOTTOMRIGHT", -5, 4)
    status:SetMinMaxValues(0, 1)
    status:SetStatusBarTexture(fillAtlas)
    bar.status = status

    local pip = status:CreateTexture(nil, "OVERLAY")
    pip:SetAtlas("ui-swingtimerbar-pip", true)
    pip:SetPoint("RIGHT", status:GetStatusBarTexture(), "RIGHT")

    local name = status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", 10, 0)
    name:SetText(label)
    bar.time = status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.time:SetPoint("RIGHT", -10, 0)

    bar:SetScript("OnUpdate", OnUpdate)
    bars[swingType] = bar
end

CreateBar(MAIN_HAND, SWING_TIMER_MAIN_HAND, "ui-swingtimerbar-filling-mainhand")
CreateBar(OFF_HAND, SWING_TIMER_OFF_HAND, "ui-swingtimerbar-filling-offhand")
CreateBar(RANGED, SWING_TIMER_RANGED, "ui-swingtimerbar-filling-ranged")

local function HideBars()
    for _, bar in pairs(bars) do bar:Hide() end
end

local function StartSwing(duration, swingType)
    local bar = bars[swingType]
    if not cfg.enabled or not bar or duration <= 0 then return end
    if swingType == RANGED then
        bars[MAIN_HAND]:Hide()
        bars[OFF_HAND]:Hide()
    else
        bars[RANGED]:Hide()
    end
    bar.duration = duration
    bar.endTime = GetTime() + duration
    OnUpdate(bar)
    bar:Show()
end

-- Anchored to PlayerFrame, so the bars follow it between the center and its Edit Mode spot.
local function Place()
    for swingType, bar in pairs(bars) do
        local lane = swingType == OFF_HAND and 1 or 0
        bar:ClearAllPoints()
        bar:SetPoint("BOTTOM", PlayerFrame, "TOP", 0, cfg.y - FRAME_INSET + lane * HEIGHT)
    end
end

---------------------------------------------------------------------------
-- Blizzard's bars
---------------------------------------------------------------------------

local blizzardAlpha = {} -- frame -> the opacity its Edit Mode layout gives it

local function UpdateBlizzardBars()
    for frame, alpha in pairs(blizzardAlpha) do
        frame:SetAlpha(cfg.enabled and 0 or alpha)
    end
end

for _, frame in pairs({ SwingTimerMainHandFrame, SwingTimerOffHandFrame, SwingTimerRangedFrame }) do
    blizzardAlpha[frame] = frame:GetAlpha()
    hooksecurefunc(frame, "UpdateSystemSettingOpacity", function(self)
        blizzardAlpha[self] = self:GetAlpha()
        if cfg and cfg.enabled then self:SetAlpha(0) end
    end)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

table.insert(ns.OnLoad, function()
    cfg = ns.config.swingTimer
end)

ns.OnConfigReady(function()
    Place()
    UpdateBlizzardBars()
    ns:On("PLAYER_SWING", StartSwing)
end)

ns.OnConfigChanged("swingTimer", function()
    Place()
    UpdateBlizzardBars()
    HideBars()
    StartSwing(PREVIEW_SECONDS, MAIN_HAND)
end)

ns:On("PLAYER_EQUIPMENT_CHANGED", function(slot)
    if slot == INVSLOT_MAINHAND or slot == INVSLOT_OFFHAND or slot == INVSLOT_RANGED then HideBars() end
end)
