local addonName, ns = ...

-- Minimap button that switches between the gamepad UI and mouse and keyboard, through the same
-- CVar as Settings > Gamepad > Enable Gamepad UI. The switch shows and hides secure action bars,
-- so a click in combat applies when combat ends.

local CVAR = "InputDeviceInterfaceStyle"

local button
local pending -- style to apply after combat

local function IsGamepadUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

local function Refresh()
    if button then button:SetOn(IsGamepadUI()) end
end

local function Apply(style)
    if InCombatLockdown() then
        pending = style
        return
    end
    pending = nil
    SetCVar(CVAR, style)
end

table.insert(ns.OnLoad, function()
    if not (InputUtil and InputUtil.IsGamepadUISupported and InputUtil.IsGamepadUISupported()) then return end

    button = ns.CreateMinimapButton({
        name = "Gamepad",
        icon = "Interface\\Icons\\INV_Gizmo_02",
        title = "Gamepad UI",
        hint = "Click to switch between the gamepad UI and mouse and keyboard.",
        angle = 345, -- right side; 255-285 covers the coordinates
        onClick = function()
            local current = pending or (IsGamepadUI() and Enum.InputDeviceInterfaceType.Gamepad
                or Enum.InputDeviceInterfaceType.Mkb)
            Apply(current == Enum.InputDeviceInterfaceType.Gamepad and Enum.InputDeviceInterfaceType.Mkb
                or Enum.InputDeviceInterfaceType.Gamepad)
        end,
    })
    Refresh()
end)

ns:On("PLAYER_ENTERING_WORLD", Refresh)
ns:On("INPUT_DEVICE_INTERFACE_TRANSITION", Refresh)

ns:On("PLAYER_REGEN_ENABLED", function()
    if pending then Apply(pending) end
end)
