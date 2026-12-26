-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Widgets = ns.Widgets
local T = Widgets.THEME

local NoticePanel = {}
ns.NoticePanel = NoticePanel

local HEAD, PAD = 32, 12
NoticePanel.HEAD, NoticePanel.PAD = HEAD, PAD
local START = { x = 0, y = -120 }

-- Title, close button and body, shared by the panel on screen and its samples in the settings
function NoticePanel.Skin(frame, name, width)
    frame:SetWidth(width)
    frame:SetBackdrop(Widgets.FLAT)
    frame:SetBackdropColor(unpack(T.bg))
    frame:SetBackdropBorderColor(unpack(T.border))
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", PAD, -8)
    title:SetTextColor(unpack(T.gold))
    title:SetText(name)
    local close = Widgets.Button(frame, "X", 22)
    close:SetPoint("TOPRIGHT", -3, -3)
    local body = CreateFrame("Frame", nil, frame)
    body:SetPoint("TOPLEFT", PAD, -HEAD)
    body:SetSize(width - 2 * PAD, 1)
    return body, close
end

function NoticePanel.Height(bodyHeight)
    return HEAD + bodyHeight + PAD
end

-- Not in UISpecialFrames: Blizzard hides those on every loading screen and when a centre window such as the Great Vault opens
-- spec: id (the module's switch key), name, width, place() for the saved { x, y }, sample() to fill the body in Move panels
-- optional: onPlace() after every placing, onClose() after every closing
function NoticePanel.New(spec)
    ns.ApplyDefaults(spec.place(), START)
    local notice, open = {}, false
    local frameName = "LittleThingsNotice_" .. spec.id
    local frame = CreateFrame("Frame", frameName, UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    local body, close = NoticePanel.Skin(frame, spec.name, spec.width)
    notice.frame, notice.body = frame, body

    local function Place()
        local place = spec.place()
        frame:ClearAllPoints()
        frame:SetPoint("TOP", UIParent, "TOP", place.x, place.y)
        if spec.onPlace then spec.onPlace() end
    end

    function notice:SetBodyHeight(height)
        body:SetHeight(height)
        frame:SetHeight(NoticePanel.Height(height))
    end

    function notice:IsOpen()
        return open
    end

    function notice:Open()
        open = true
        Place()
        frame:Show()
    end

    function notice:Close()
        open = false
        frame:Hide()
        if spec.onClose then spec.onClose() end
    end

    function notice:SetMoving(on)
        if on then
            if not open then spec.sample() end
            Place()
            frame:Show()
        elseif not open then
            frame:Hide()
        end
    end

    close:SetScript("OnClick", function() notice:Close() end)

    local drag = ns.PanelDock.GhostDrag(spec.id, frame, { name = frameName .. "Mover", release = function(mover)
        local place = spec.place()
        place.x = Round(mover:GetLeft() + mover:GetWidth() / 2 - UIParent:GetCenter())
        place.y = Round(mover:GetTop() - UIParent:GetTop())
        Place()
    end })
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnMouseDown", function() drag.MouseDown() end)
    frame:SetScript("OnDragStart", function() drag.Start() end)
    frame:SetScript("OnDragStop", function() drag.Stop() end)

    ns.PanelMove.Register(spec.id, { key = spec.id, name = spec.name, frame = function() return frame end,
        setMoving = function(on) notice:SetMoving(on and ns.IsOn(spec.id)) end,
        reset = function()
            local place = spec.place()
            place.x, place.y = START.x, START.y
            Place()
        end,
        stopDrag = function() drag.Stop() end })
    return notice
end
