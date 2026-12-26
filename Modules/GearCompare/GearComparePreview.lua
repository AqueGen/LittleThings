-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns.GearCompareRules

local Look = {}
ns.GearCompareLook = Look

Look.COLORS = {
    better = { 0.35, 1, 0.35 },
    caution = { 1, 0.78, 0.2 },
    same = { 0.8, 0.8, 0.8 },
    unsure = { 0.8, 0.8, 0.8 },
    worse = { 1, 0.4, 0.35 },
}

local CORNERS = {
    bottomleft = { "BOTTOMLEFT", 2, 2 },
    bottomright = { "BOTTOMRIGHT", -1, 2 },
    topleft = { "TOPLEFT", 2, -2 },
    topright = { "TOPRIGHT", -1, -2 },
}
local FONT = "NumberFontNormal"

function Look.New(button)
    return button:CreateFontString(nil, "OVERLAY", FONT, 7)
end

function Look.Dress(text, button, caption, color, options)
    local corner = CORNERS[options.corner] or CORNERS.bottomleft
    local path, _, flags = _G[FONT]:GetFont()
    text:SetFont(path, options.size, flags)
    text:ClearAllPoints()
    text:SetPoint(corner[1], button, corner[1], corner[2], corner[3])
    text:SetText(caption)
    local room, width = button:GetWidth() - 2, text:GetStringWidth()
    if width > room then text:SetFont(path, math.floor(options.size * room / width), flags) end
    text:SetTextColor(unpack(color))
end

local ICON, STEP, CAPTION_H = 37, 88, 16
local SAMPLES = {
    { verdict = "better", percent = 11, icon = 135040, label = "Better" },
    { verdict = "same", percent = 0, icon = 132492, label = "About the same" },
    { verdict = "worse", percent = -8, icon = 132939, label = "Worse" },
    { verdict = "caution", percent = 5, icon = 133126, label = "Breaks a set" },
    { verdict = "unsure", percent = 8, icon = 133345, label = "Simulate" },
}

function Look.Sample(parent, options)
    local host = CreateFrame("Frame", nil, parent)
    host:SetSize((#SAMPLES - 1) * STEP + ICON, ICON + CAPTION_H + 4)
    host.cells = {}
    for i, sample in ipairs(SAMPLES) do
        local cell = CreateFrame("Frame", nil, host)
        cell:SetSize(ICON, ICON)
        cell:SetPoint("TOPLEFT", host, "TOPLEFT", (i - 1) * STEP, 0)
        cell.icon = cell:CreateTexture(nil, "ARTWORK")
        cell.icon:SetAllPoints()
        cell.icon:SetTexture(sample.icon)
        cell.text = Look.New(cell)
        cell.label = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cell.label:SetPoint("TOP", cell, "BOTTOM", 0, -4)
        cell.label:SetText(sample.label)
        host.cells[i] = cell
    end
    function host.Paint()
        for i, sample in ipairs(SAMPLES) do
            local cell = host.cells[i]
            Look.Dress(cell.text, cell, Rules.Text(sample.verdict, sample.percent, options.style), Look.COLORS[sample.verdict], options)
            local quiet = not options.worse and Rules.IsQuiet(sample.verdict, sample.percent)
            cell.text:SetShown(not quiet)
        end
    end
    host.Paint()
    return host
end
