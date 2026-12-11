local addonName, ns = ...

-- /hk trash toggles a small list of the cheapest bag stacks (lowest vendor value: sell price x
-- count, lower quality first on a tie). Left-click a row destroys that stack; right-click keeps
-- the item off the list for good (HearthkitDB.trashKeep, by item ID). The list refreshes as the
-- bags change. Never listed: unopened containers (trunks, lockboxes), quest items and keys, items
-- without a vendor value (hearthstone and the like), blue quality and above, locked slots.
-- Closes with its X or /hk trash, not Escape (UISpecialFrames taints; see PROJECT_MAP gotchas).

local ROWS = 10
local ROW_HEIGHT = 22
local WIDTH = 320
local QUEST_CLASS = Enum.ItemClass and Enum.ItemClass.Questitem or 12
local KEY_CLASS = Enum.ItemClass and Enum.ItemClass.Key or 13
local RARE = Enum.ItemQuality and Enum.ItemQuality.Rare or 3

local Trash = {}
ns.Trash = Trash

-- items: { bag, slot, itemID, count, quality, sellPrice, classID, hasLoot, hasNoValue, isQuest,
-- isLocked }. Returns the eligible stacks, cheapest first, each with .value set.
function Trash.Rank(items, keep)
    local ranked = {}
    for _, item in ipairs(items) do
        local eligible = not item.hasLoot and not item.hasNoValue and not item.isQuest
            and not item.isLocked and not keep[item.itemID]
            and item.classID ~= QUEST_CLASS and item.classID ~= KEY_CLASS
            and (item.quality or 0) < RARE
            and (item.sellPrice or 0) > 0
        if eligible then
            item.value = item.sellPrice * item.count
            ranked[#ranked + 1] = item
        end
    end
    table.sort(ranked, function(a, b)
        if a.value ~= b.value then return a.value < b.value end
        if (a.quality or 0) ~= (b.quality or 0) then return (a.quality or 0) < (b.quality or 0) end
        if a.bag ~= b.bag then return (a.bag or 0) < (b.bag or 0) end
        return (a.slot or 0) < (b.slot or 0)
    end)
    return ranked
end

local function BagItems()
    local items = {}
    local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    for bag = 0, lastBag do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then
                local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
                local sellPrice, classID = select(11, C_Item.GetItemInfo(info.itemID))
                items[#items + 1] = {
                    bag = bag, slot = slot, itemID = info.itemID, count = info.stackCount or 1,
                    quality = info.quality, sellPrice = sellPrice, classID = classID,
                    hasLoot = info.hasLoot, hasNoValue = info.hasNoValue, isLocked = info.isLocked,
                    isQuest = quest and (quest.isQuestItem or quest.questID) and true or false,
                    link = info.hyperlink, icon = info.iconFileID,
                }
            end
        end
    end
    return items
end

local function StillThere(item)
    local info = C_Container.GetContainerItemInfo(item.bag, item.slot)
    return info and info.itemID == item.itemID and (info.stackCount or 1) == item.count
end

---------------------------------------------------------------------------
-- List
---------------------------------------------------------------------------

local panel, rows, emptyText

local function Refresh()
    if not panel or not panel:IsShown() then return end
    local ranked = Trash.Rank(BagItems(), ns.db.trashKeep)
    for i, row in ipairs(rows) do
        local item = ranked[i]
        row.item = item
        if item then
            row.icon:SetTexture(item.icon)
            row.name:SetText((item.link or item.itemID) .. (item.count > 1 and (" x" .. item.count) or ""))
            row.value:SetText(GetCoinTextureString(item.value))
            row:Show()
        else
            row:Hide()
        end
    end
    emptyText:SetShown(#ranked == 0)
end

local function Destroy(item)
    if InCombatLockdown() or not StillThere(item) then return end
    ClearCursor()
    C_Container.PickupContainerItem(item.bag, item.slot)
    if CursorHasItem() then DeleteCursorItem() end
end

local function CreateRow(index)
    local row = CreateFrame("Button", nil, panel)
    row:SetSize(WIDTH - 24, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 12, -28 - (index - 1) * ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW_HEIGHT - 4, ROW_HEIGHT - 4)
    row.icon:SetPoint("LEFT", 2, 0)
    row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.value:SetPoint("RIGHT", -4, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.value, "LEFT", -8, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row:SetScript("OnClick", function(self, button)
        local item = self.item
        if not item then return end
        if button == "RightButton" then
            ns.db.trashKeep[item.itemID] = true
        else
            Destroy(item)
        end
        Refresh()
    end)
    row:SetScript("OnEnter", function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetBagItem(self.item.bag, self.item.slot)
        GameTooltip:AddLine("Left-click: destroy  ·  Right-click: never list", 0.6, 0.8, 1)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function CreatePanel()
    panel = CreateFrame("Frame", nil, UIParent, "BasicFrameTemplateWithInset")
    panel:SetSize(WIDTH, 36 + ROWS * ROW_HEIGHT)
    panel:SetPoint("RIGHT", UIParent, "RIGHT", -260, 0)
    panel:SetFrameStrata("DIALOG")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetScript("OnShow", Refresh)
    panel:Hide()

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", 0, -5)
    title:SetText("Cheapest in bags")

    emptyText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    emptyText:SetPoint("TOP", 0, -40)
    emptyText:SetText("Nothing safe to destroy.")

    rows = {}
    for i = 1, ROWS do rows[i] = CreateRow(i) end
end

function Trash.Toggle()
    if not panel then CreatePanel() end
    panel:SetShown(not panel:IsShown())
end

table.insert(ns.OnLoad, function()
    ns.db.trashKeep = ns.db.trashKeep or {}
end)

ns:On("BAG_UPDATE_DELAYED", Refresh)
