local addonName, ns = ...

-- Round toggle buttons on the minimap's edge, drawn like Blizzard's tracking button (border ring,
-- dark disc, icon). Angles are degrees counterclockwise from the right (180 = left, 270 = bottom).
-- An off toggle shows its icon desaturated.

local RADIUS_OFFSET = 5 -- distance outside the minimap's edge

local buttons = {}

local function Place(button)
    local angle = math.rad(button.angle)
    local radius = Minimap:GetWidth() / 2 + RADIUS_OFFSET
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

-- opts: name, icon (texture path), title, hint, angle, onClick
function ns.CreateMinimapButton(opts)
    local button = CreateFrame("Button", "Hearthkit" .. opts.name .. "MinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetSize(20, 20)
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("TOPLEFT", 7, -5)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture(opts.icon)
    icon:SetPoint("TOPLEFT", 7, -6)
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    button:SetScript("OnClick", opts.onClick)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(opts.title)
        if opts.hint then GameTooltip:AddLine(opts.hint, 0.8, 0.8, 0.8, true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    function button:SetOn(on)
        self.icon:SetDesaturated(not on)
    end

    button.angle = opts.angle
    Place(button)
    buttons[#buttons + 1] = button
    return button
end

Minimap:HookScript("OnSizeChanged", function()
    for _, button in ipairs(buttons) do Place(button) end
end)
