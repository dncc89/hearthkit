local addonName, ns = ...

-- Film grain over the 3D world: a noise tile (Media/Grain.tga, white or black texels with alpha)
-- repeated across the screen and jumped to a random UV offset on every rendered frame, as Unity's
-- grain does (a fixed rate like 24/s holds each pattern for an uneven 2-3 frames at 60 Hz, which
-- reads as a few patterns cycling).
-- Two layers of the same tile at slightly different scales, each randomly mirrored on every
-- jump, so the tile's repeat never lines up into a visible pattern. It sits under the whole UI
-- (a WorldFrame child at the bottom of BACKGROUND strata), so text stays clean. Grain size is set
-- as texels across the screen height, independent of what the client reports as screen pixels.
-- Fixed grain holds one pattern (re-rolled only when settings or the screen size change).
-- No luminance response: addons can't read the rendered image, so grain is even everywhere.

local TEXTURE = "Interface\\AddOns\\Hearthkit\\Media\\Grain.tga"
local TILE = 512         -- texels per side of Grain.tga (tools/gen-grain.lua)
local MAX_ALPHA = 0.3    -- combined grain opacity at intensity 1 (100% on the slider)
local SIZES = { 2880, 1440, 720 } -- texels across the screen height: fine, medium, coarse
-- Second layer's texel scale: irrational-ish, so the two tile grids never share a period.
local LAYER_SCALES = { 1, 1.1347 }

local cfg
local frame
local layers = {} -- { texture, repeatX, repeatY }

local function Layout()
    local width, height = WorldFrame:GetSize()
    local aspect = height > 0 and width / height or 16 / 9
    local texelsY = SIZES[cfg.size] or SIZES[1]
    for i, layer in ipairs(layers) do
        -- Whole texel spans, so a mirrored jump (which starts from the far edge) stays on the grid too.
        local spanY = math.floor(texelsY / LAYER_SCALES[i] + 0.5)
        layer.repeatY = spanY / TILE
        layer.repeatX = math.floor(spanY * aspect + 0.5) / TILE
    end
end

local function Jump()
    for _, layer in ipairs(layers) do
        -- Whole-texel offsets: a fractional one changes how texels blend into screen pixels, so the
        -- grain would turn sharper and softer from jump to jump and read as pulsing.
        local u0, v0 = math.random(0, TILE - 1) / TILE, math.random(0, TILE - 1) / TILE
        local u1, v1 = u0 + layer.repeatX, v0 + layer.repeatY
        if math.random() < 0.5 then u0, u1 = u1, u0 end
        if math.random() < 0.5 then v0, v1 = v1, v0 end
        layer.texture:SetTexCoord(u0, u1, v0, v1)
    end
end


local function Create()
    frame = CreateFrame("Frame", nil, WorldFrame)
    frame:SetAllPoints(WorldFrame)
    frame:SetFrameStrata("BACKGROUND")
    frame:SetFrameLevel(0)
    for i in ipairs(LAYER_SCALES) do
        local texture = frame:CreateTexture(nil, "BACKGROUND", nil, i - 1)
        texture:SetAllPoints()
        texture:SetTexture(TEXTURE, "REPEAT", "REPEAT", "LINEAR")
        texture:SetBlendMode("BLEND")
        layers[i] = { texture = texture }
    end
end

local function Apply()
    if not cfg then return end
    if cfg.intensity <= 0 then
        if frame then
            frame:SetScript("OnUpdate", nil)
            frame:Hide()
        end
        return
    end
    if not frame then Create() end
    Layout()
    -- Independent layers add up like noise (by the square root), so each gets 1/sqrt(n) of the total.
    local alpha = math.min(cfg.intensity, 1) * MAX_ALPHA / math.sqrt(#layers)
    for _, layer in ipairs(layers) do layer.texture:SetAlpha(alpha) end
    Jump()
    frame:SetScript("OnUpdate", not cfg.fixed and Jump or nil)
    frame:Show()
end

table.insert(ns.OnLoad, function()
    cfg = ns.config.grain
end)

ns.OnConfigReady(Apply)
ns.OnConfigChanged("grain", Apply)
ns:On("DISPLAY_SIZE_CHANGED", Apply)
