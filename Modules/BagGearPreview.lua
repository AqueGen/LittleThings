-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local TILE_W, TILE_H, ICON = 150, 64, 37
local DIM = 0.25
local EPIC = { 0.64, 0.21, 0.93 }

local function Tile(host, icon, mark, label)
    local tile = CreateFrame("Frame", nil, host)
    tile:SetSize(TILE_W, TILE_H)
    local item = CreateFrame("Frame", nil, tile)
    item:SetSize(ICON, ICON)
    item:SetPoint("TOP")
    local texture = item:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints()
    texture:SetTexture(icon)
    local border = item:CreateTexture(nil, "OVERLAY")
    border:SetAllPoints()
    border:SetTexture("Interface\\Common\\WhiteIconFrame")
    border:SetVertexColor(unpack(EPIC))
    tile.mark = ns.BagMarks.NewIcon(item, mark)
    tile.text = tile:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tile.text:SetPoint("BOTTOM")
    tile.text:SetText(label)
    return tile
end

local function Paint(tile, on)
    tile.mark:SetAlpha(on and 1 or DIM)
    tile.text:SetTextColor(unpack(on and ns.Widgets.THEME.text or ns.Widgets.THEME.muted))
end

ns.RegisterModule("BagGearPreview", { key = "bagGear", Preview = ns.PairPreview({
    key = "bagGear",
    columnMin = 476,
    caption = "Preview: the marks in Blizzard's bags. Baganator shows \"Low\" and \"WB\" in the icon corner.",
    off = "Gear in bags is off. Turn it on above to see the marks in your bags.",
    build = function(host)
        return Tile(host, "Interface\\Icons\\INV_Chest_Plate06", ns.LowLevelGear.mark, "Low level gear"),
            Tile(host, "Interface\\Icons\\INV_Helmet_06", ns.WarbandGear.mark, "Warband gear")
    end,
    paint = function(low, warband)
        Paint(low, ns.db.lowLevelGear)
        Paint(warband, ns.db.warbandGear)
    end,
}) })
