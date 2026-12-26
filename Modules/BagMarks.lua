-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local BagMarks = {}

local MARKER_SIZE = 14
local REFRESH_DELAY = 0.5
local LIFTED_SIZE, LIFTED_GAP = 10, 1

local marks = {}
local cornersRegistered = {}
local refreshQueued = false
local installed = false

local function ContainerFrames()
    local frames = { ContainerFrameCombinedBags }
    for i = 1, NUM_CONTAINER_FRAMES do
        frames[#frames + 1] = _G["ContainerFrame" .. i]
    end
    return frames
end

function BagMarks.NewIcon(button, mark)
    local marker = button:CreateTexture(nil, "OVERLAY", nil, 7)
    marker:SetAtlas(mark.atlas)
    marker:SetSize(MARKER_SIZE, MARKER_SIZE)
    marker:SetPoint("TOPRIGHT", button, "TOPRIGHT", -2, -2)
    return marker
end

local function PaintFrame(frame)
    for _, button in frame:EnumerateValidItems() do
        for _, mark in ipairs(marks) do
            local on, text, color = mark.Judge(button:GetBagID(), button:GetID())
            on = on == true
            local marker = mark.markers[button]
            if on and not marker then
                marker = (mark.NewMarker or BagMarks.NewIcon)(button, mark)
                mark.markers[button] = marker
            end
            if marker then
                marker:SetShown(on)
                if on and mark.Dress then
                    mark.Dress(marker, button, text, color)
                end
            end
        end
    end
end

function BagMarks.Refresh()
    refreshQueued = false
    if not installed then
        return
    end
    for _, frame in ipairs(ContainerFrames()) do
        if frame:IsShown() then
            PaintFrame(frame)
        end
    end
    if next(cornersRegistered) then
        Baganator.API.RequestItemButtonsRefresh()
    end
end

function BagMarks.QueueRefresh()
    if not refreshQueued then
        refreshQueued = true
        C_Timer.After(REFRESH_DELAY, BagMarks.Refresh)
    end
end

-- Both bottom corners of one icon are too narrow for "Low" and "-24%" side by side.
local function PercentBeside(bag, slot)
    for _, mark in ipairs(marks) do
        if mark.corner.corner == "bottom_right" and BagMarks.CornerActive(mark.corner.id) and mark.Judge(bag, slot) then
            return true
        end
    end
    return false
end

-- The empty second line lifts the small text between the item level and the percent; Baganator owns the anchor.
local function WriteFixed(widget, caption, lifted)
    local font, size, flags = NumberFontNormal:GetFont()
    widget:SetFont(font, lifted and LIFTED_SIZE or size, flags)
    widget:SetSpacing(lifted and LIFTED_GAP or 0)
    widget:SetText(lifted and caption .. "\n " or caption)
end

-- Enable runs at PLAYER_LOGIN, after every addon that is not load-on-demand,
-- so Baganator is either loaded by now or not installed.
-- isFast and never nil: Baganator retries nil and slow widgets from a queue, and one error there
-- leaves every later item without marks. Each mark asks for a refresh itself when its item data arrives.
local function RegisterCorner(mark)
    local corner = mark.corner
    if cornersRegistered[corner.id] or not (Baganator and Baganator.API and Baganator.API.RegisterCornerWidget) then
        return
    end
    cornersRegistered[corner.id] = true
    Baganator.API.RegisterCornerWidget(corner.label, corner.id, function(widget, details)
        local location = details.itemLocation
        if not (location and location.bagID and location.slotIndex) then
            return false
        end
        local on, text, color = mark.Judge(location.bagID, location.slotIndex)
        if on and corner.text then
            WriteFixed(widget, corner.text, PercentBeside(location.bagID, location.slotIndex))
        elseif on then
            widget:SetText(text)
            widget:SetTextColor(unpack(color))
        end
        return on == true
    end, function(itemButton)
        local text = itemButton:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        if corner.text then
            text:SetTextColor(unpack(corner.color))
        end
        text.sizeFont = true
        return text
    end, { corner = corner.corner or "bottom_left", priority = corner.priority }, true)
end

function BagMarks.CornerActive(id)
    return cornersRegistered[id] == true and Baganator.API.IsCornerWidgetActive(id)
end

-- mark: Judge(bag, slot) returning true to mark (it checks its own switch), plus text and color
-- for a mark that differs per item. Blizzard's bags: atlas, or NewMarker(button) with
-- Dress(marker, button, text, color). Baganator: corner = { label, id, text, color, priority, corner }.
function BagMarks.Enable(mark)
    if not mark.markers then
        mark.markers = setmetatable({}, { __mode = "k" })
        marks[#marks + 1] = mark
    end
    if not installed then
        installed = true
        for _, frame in ipairs(ContainerFrames()) do
            ns.HookInstance(frame, "UpdateItems", PaintFrame)
        end
    end
    RegisterCorner(mark)
    BagMarks.Refresh()
end

ns.BagMarks = BagMarks
