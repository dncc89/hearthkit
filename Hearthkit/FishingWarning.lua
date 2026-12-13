local addonName, ns = ...

-- Warns while a fishing pole is in the main hand in a shapeshift form (weapon damage counts in
-- forms on Forever). Silent text that stays until the pole is swapped out or the form is dropped.
-- It never swaps the weapon itself.

local MAIN_HAND = INVSLOT_MAINHAND or 16
local WEAPON = Enum.ItemClass.Weapon
local FISHING_POLE = Enum.ItemWeaponSubclass.Fishingpole
local GetItemInfoInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant

local frame = CreateFrame("Frame", nil, UIParent)
frame:SetFrameStrata("FULLSCREEN_DIALOG")
frame:SetSize(1, 1)
frame:SetPoint("CENTER", 0, 120)
frame:Hide()

local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
text:SetPoint("CENTER")
text:SetTextColor(1, 0.25, 0.25)
text:SetText("Fishing pole equipped!")

-- Shared with FishingMode.
function ns.IsFishingPole(id)
    if not id then return false end
    local classID, subclassID = select(6, GetItemInfoInstant(id))
    return classID == WEAPON and subclassID == FISHING_POLE
end

local function PoleEquipped()
    return ns.IsFishingPole(GetInventoryItemID("player", MAIN_HAND))
end

local function Update()
    frame:SetShown(PoleEquipped() and GetShapeshiftFormID() ~= nil)
end

ns:On("PLAYER_ENTERING_WORLD", Update)
ns:On("UPDATE_SHAPESHIFT_FORM", Update)
ns:On("PLAYER_EQUIPMENT_CHANGED", function(slot) if slot == MAIN_HAND then Update() end end)
