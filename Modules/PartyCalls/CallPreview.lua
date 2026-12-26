-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.CallRules
local Panel = ns.PartyCallPanel

local CAPTION = "Preview: every call that is switched on"
local EMPTY = "Preview: no call is switched on"
local OFF = "Party calls are off. Turn them on above to use them in game."

local pane, host, panel
local cells = {}

local Preview = { columnMin = 542 }
ns.PartyCallPreview = Preview

function Preview.Attach(target)
    pane = target
    host = CreateFrame("Frame", nil, pane.stage)
end

function Preview.Refresh()
    if not pane or not pane:IsVisible() then return end
    if not panel then
        panel = CreateFrame("Frame", nil, host, "BackdropTemplate")
        panel:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    end
    local db = ns.PartyCalls.options
    local used = 0
    for _, id in ipairs(db.order) do
        local call = db.calls[id]
        if call.enabled and Rules.Text(call) then
            used = used + 1
            cells[used] = cells[used] or Panel.NewCell(panel, "Frame")
            Panel.DressCell(cells[used], db, call, db.labels)
        end
    end
    local width, height = Panel.CellSize(db, db.labels, Panel.LabelLines(cells, used, db.labels))
    local spots, w, h, anchor = Rules.Grid(used, { grow = db.grow, wrap = db.wrap, perRow = db.perRow,
        cellW = width, cellH = height, gap = db.gap, pad = db.pad })
    for i, cell in ipairs(cells) do
        cell:SetShown(i <= used)
        if i <= used then
            cell:SetSize(width, height)
            cell:ClearAllPoints()
            cell:SetPoint(anchor, panel, anchor, spots[i].x, spots[i].y)
        end
    end
    Panel.PaintBackground(panel, db, db.border)
    panel:SetSize(w, h)
    panel:SetScale(db.scale)
    panel:SetShown(used > 0)
    host:SetSize(w * db.scale, h * db.scale)
    pane:SetCaption(used > 0 and CAPTION or EMPTY)
    pane:SetOff(not ns.IsOn("partyCalls") and OFF or nil)
    pane:Fit(host, w * db.scale, h * db.scale)
end
