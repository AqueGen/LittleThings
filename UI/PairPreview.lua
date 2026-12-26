-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

-- A preview of two still samples: side by side in the band on top, one under the other beside the column.
-- spec: key, columnMin, caption, off, build(host) returning both samples, paint(first, second)
local GAP = 16
local BAND_FROM = 400

function ns.PairPreview(spec)
    local Preview = { columnMin = spec.columnMin }
    local pane, host, first, second

    function Preview.Attach(target)
        pane = target
        host = CreateFrame("Frame", nil, pane.stage)
        pane:SetCaption(spec.caption)
    end

    function Preview.Refresh()
        if not pane or not pane:IsVisible() then return end
        if not first then first, second = spec.build(host) end
        if spec.paint then spec.paint(first, second) end
        local w1, h1, w2, h2 = first:GetWidth(), first:GetHeight(), second:GetWidth(), second:GetHeight()
        local w, h
        first:ClearAllPoints()
        second:ClearAllPoints()
        if pane:GetWidth() > BAND_FROM then
            w, h = w1 + GAP + w2, math.max(h1, h2)
            first:SetPoint("LEFT", host, "LEFT", 0, 0)
            second:SetPoint("RIGHT", host, "RIGHT", 0, 0)
        else
            w, h = math.max(w1, w2), h1 + GAP + h2
            first:SetPoint("TOP", host, "TOP", 0, 0)
            second:SetPoint("BOTTOM", host, "BOTTOM", 0, 0)
        end
        host:SetSize(w, h)
        pane:SetOff(not ns.IsOn(spec.key) and spec.off or nil)
        pane:Fit(host, w, h)
    end

    return Preview
end
