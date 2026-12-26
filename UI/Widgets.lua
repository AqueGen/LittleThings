-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.WidgetRules
local UI = LibStub("LibVelvet-1.0")

local Widgets = {}

Widgets.THEME = {
    bg = UI.T.bg,
    panel = UI.T.panel,
    border = UI.T.border,
    control = UI.T.control,
    gold = UI.T.gold,
    text = UI.T.text,
    muted = UI.T.muted,
    selected = UI.T.selected,
}
Widgets.FLAT = UI.FLAT

local T = Widgets.THEME
local PAD, GAP, TITLE_H = UI.PAD, UI.GAP, 32
local LABEL_W, CONTROL_W, NOTE_W = 170, 220, 540
local VALUE_GAP, VALUE_W = 8, 44

local function Locked(spec)
    return spec.combatLocked and InCombatLockdown()
end

local function ShowTooltip(owner, spec)
    local text = type(spec.tooltip) == "function" and spec.tooltip() or spec.tooltip
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(spec.label or spec.text, 1, 1, 1)
    if text then GameTooltip:AddLine(text, nil, nil, nil, true) end
    if spec.combatLocked then GameTooltip:AddLine("Not in combat.", 0.5, 0.5, 0.5, true) end
    if spec.reload then GameTooltip:AddLine("Takes effect after /reload.", 0.5, 0.5, 0.5, true) end
    GameTooltip:Show()
end

local function Hover(region, spec)
    if region.SetMotionScriptsWhileDisabled then region:SetMotionScriptsWhileDisabled(true) end
    region:SetScript("OnEnter", function(self) ShowTooltip(self, spec) end)
    region:SetScript("OnLeave", GameTooltip_Hide)
end

local function HookHover(region, spec)
    region:HookScript("OnEnter", function(self) ShowTooltip(self, spec) end)
    region:HookScript("OnLeave", GameTooltip_Hide)
end

local function AddHint(group, spec, owner, controlEnd, height, indent)
    if not spec.hint then return height, function() end end
    group.hintEnd = math.max(group.hintEnd or 0, controlEnd)
    local text = owner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetJustifyH("LEFT")
    text:SetTextColor(unpack(T.muted))
    text:SetText(spec.hint)
    local wide, below = text:GetStringWidth(), false
    local function Place()
        local room = (group.frame:GetWidth() or 0) - 2 * PAD
        local x = Rules.HintX(room, group.hintEnd, wide, group.page.hintsBelow)
        below = x == nil
        text:ClearAllPoints()
        text:SetWordWrap(below)
        if below then
            text:SetWidth(math.max(room - indent, 100))
            text:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", indent, -2)
        else
            text:SetWidth(wide + 2)
            text:SetPoint("LEFT", owner, "LEFT", x, 0)
        end
    end
    local function Height()
        Place()
        return below and height + 2 + text:GetStringHeight() or height
    end
    return Height, function(enabled) text:SetAlpha(enabled and 1 or 0.5) end
end

Widgets.AddHint = AddHint

local function AskReload(spec, valueText)
    if spec.reload then
        StaticPopup_Show("LITTLETHINGS_MODULE_RELOAD", spec.name or spec.label, valueText)
    end
end

function Widgets.Button(parent, text, width, primary)
    return UI.Button(parent, text, width, primary)
end

local Group = {}
Group.__index = Group

function Group:Add(frame, height, refresh, visible)
    self.items[#self.items + 1] = { frame = frame, height = height, refresh = refresh, visible = visible }
end

function Group:Check(spec)
    local group = self
    local check = UI.Checkbox(self.frame, 22)
    check.text = check:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    check.text:SetPoint("LEFT", check, "RIGHT", 4, 0)
    check.text:SetText(spec.label)
    check:SetHitRectInsets(0, -(check.text:GetStringWidth() + 6), 0, 0)
    local height, paintHint = AddHint(group, spec, check, 26 + check.text:GetStringWidth(), 24, 26)
    local function Refresh()
        check:SetChecked(spec.get() and true or false)
        local enabled = not Locked(spec) and (not spec.enabled or spec.enabled())
        check:SetEnabled(enabled)
        check.text:SetTextColor(unpack(enabled and T.text or T.muted))
        paintHint(enabled)
    end
    check:SetScript("OnClick", function(self)
        if Locked(spec) then
            Refresh()
            return
        end
        local on = self:GetChecked() and true or false
        spec.set(on)
        AskReload(spec, on and "on" or "off")
        group.page:Refresh()
    end)
    Hover(check, spec)
    self:Add(check, height, Refresh, spec.visible)
end

function Group:CheckGrid(specs, columns, cellWidth)
    local group = self
    local ROW_H = 18
    local box = self.frame
    local holder = CreateFrame("Frame", nil, box)
    local checks, refreshers = {}, {}
    local function Place()
        local fit = Rules.Columns(columns, cellWidth, (box:GetWidth() or 0) - 2 * PAD)
        local cells, height = Rules.Grid(#specs, fit, cellWidth, ROW_H)
        for i, check in ipairs(checks) do
            check:ClearAllPoints()
            check:SetPoint("TOPLEFT", holder, "TOPLEFT", cells[i].x, -cells[i].y)
        end
        holder:SetSize(fit * cellWidth, math.max(height, 1))
        return math.max(height, 1)
    end
    for i, spec in ipairs(specs) do
        local check = UI.Checkbox(holder, 16)
        checks[i] = check
        check.text = check:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        check.text:SetPoint("LEFT", check, "RIGHT", 3, 0)
        check.text:SetWidth(cellWidth - 24)
        check.text:SetJustifyH("LEFT")
        check.text:SetWordWrap(false)
        check.text:SetText(spec.label)
        check:SetHitRectInsets(0, -(cellWidth - 20), 0, 0)
        refreshers[i] = function()
            check:SetChecked(spec.get() and true or false)
            local enabled = not Locked(spec)
            check:SetEnabled(enabled)
            check.text:SetTextColor(unpack(enabled and T.text or T.muted))
        end
        check:SetScript("OnClick", function(self)
            if Locked(spec) then
                refreshers[i]()
                return
            end
            local on = self:GetChecked() and true or false
            spec.set(on)
            AskReload(spec, on and "on" or "off")
            group.page:Refresh()
        end)
        Hover(check, spec)
    end
    Place()
    self:Add(holder, Place, function()
        for _, refresh in ipairs(refreshers) do refresh() end
    end)
end

function Group:Slider(spec)
    local holder = CreateFrame("Frame", nil, self.frame)
    local controlEnd = LABEL_W + CONTROL_W + VALUE_GAP + VALUE_W
    holder:SetSize(controlEnd, 22)
    holder:EnableMouse(true)
    Hover(holder, spec)
    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT")
    label:SetWidth(LABEL_W - 8)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(spec.label)
    local slider = UI.Slider(holder, CONTROL_W)
    slider:SetPoint("LEFT", holder, "LEFT", LABEL_W, 0)
    local readout = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    readout:SetPoint("LEFT", holder, "LEFT", LABEL_W + CONTROL_W + VALUE_GAP, 0)
    readout:SetWidth(VALUE_W)
    readout:SetJustifyH("LEFT")
    readout:SetWordWrap(false)
    local format = spec.format or "%d"
    local function Caption(value)
        readout:SetText(format:format(value))
    end
    HookHover(slider.widget, spec)
    slider:Setup(spec.min, spec.max, spec.step or 1)
    local function SetShown(value)
        slider:SetValue(value, true)
        Caption(slider:GetValue())
    end
    slider.onChange = function(value)
        if Locked(spec) then
            SetShown(spec.get())
            return
        end
        spec.set(value)
        Caption(value)
    end
    local height, paintHint = AddHint(self, spec, holder, controlEnd, 24, 0)
    self:Add(holder, height, function()
        SetShown(spec.get())
        local locked = Locked(spec) or (spec.enabled and not spec.enabled())
        slider:SetEnabled(not locked)
        label:SetTextColor(unpack(locked and T.muted or T.text))
        readout:SetTextColor(unpack(locked and T.muted or T.text))
        paintHint(not locked)
    end, spec.visible)
end

local function BindInput(group, box, spec)
    local function Commit(self)
        if Locked(spec) then
            self:SetText(spec.get() or "")
            return
        end
        local text = self:GetText()
        if text ~= tostring(spec.get() or "") then
            spec.set(text)
            group.page:Refresh()
        end
    end
    box:SetScript("OnEnterPressed", function(self)
        Commit(self)
        self:ClearFocus()
    end)
    box:HookScript("OnEditFocusGained", function(self) group.page.editing = self end)
    box:HookScript("OnEditFocusLost", Commit)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText(spec.get() or "")
        self:ClearFocus()
    end)
end

Widgets.BindInput = BindInput

-- One set of controls below for several owners, such as one per specialization. A field still being typed in is saved to the old owner.
function Group:Tabs(spec)
    local group = self
    local holder = CreateFrame("Frame", nil, self.frame)
    holder:SetSize(spec.width, 32)
    local tabs = UI.Segments(holder, spec.options, spec.width, 26, function(value)
        group.page:Commit()
        spec.set(value)
        group.page:Refresh()
    end)
    tabs:SetPoint("BOTTOMLEFT")
    self:Add(holder, 32, function()
        for index, button in ipairs(tabs.buttons) do button.label:SetText(spec.text(spec.options[index])) end
        tabs:Select(spec.get())
    end, spec.visible)
end

function Group:Dropdown(spec)
    local group = self
    local holder = CreateFrame("Frame", nil, self.frame)
    holder:SetSize(LABEL_W + CONTROL_W, 26)
    holder:EnableMouse(true)
    Hover(holder, spec)
    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT")
    label:SetWidth(LABEL_W - 8)
    label:SetJustifyH("LEFT")
    label:SetText(spec.label)
    local dropdown = CreateFrame("DropdownButton", nil, holder, "WowStyle1DropdownTemplate")
    dropdown:SetPoint("LEFT", holder, "LEFT", LABEL_W, 0)
    dropdown:SetWidth(CONTROL_W)
    local function Options()
        return type(spec.options) == "function" and spec.options() or spec.options
    end
    dropdown:SetupMenu(function(_, root)
        for _, option in ipairs(Options()) do
            root:CreateRadio(option.text,
                function(value) return spec.get() == value end,
                function(value)
                    if Locked(spec) then return end
                    spec.set(value)
                    AskReload(spec, "to " .. option.text)
                    group.page:Refresh()
                end,
                option.value)
        end
    end)
    HookHover(dropdown, spec)
    local height, paintHint = AddHint(self, spec, holder, LABEL_W + CONTROL_W, 26, 0)
    self:Add(holder, height, function()
        local current = spec.get()
        local options = Options()
        if spec.default ~= nil and #options > 0 and Rules.Known(options, current, spec.default) ~= current then
            spec.set(spec.default)
        end
        dropdown:GenerateMenu()
        local enabled = not Locked(spec) and (not spec.enabled or spec.enabled())
        dropdown:SetEnabled(enabled)
        label:SetTextColor(unpack(enabled and T.text or T.muted))
        paintHint(enabled)
    end, spec.visible)
end

function Group:Input(spec)
    local group = self
    local holder = CreateFrame("Frame", nil, self.frame)
    local width = spec.width or CONTROL_W
    holder:SetSize(LABEL_W + width + 28, 26)
    holder:EnableMouse(true)
    Hover(holder, spec)
    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT")
    label:SetWidth(LABEL_W - 8)
    label:SetJustifyH("LEFT")
    label:SetText(spec.label)
    local box = UI.Input(holder, width)
    box:SetPoint("LEFT", holder, "LEFT", LABEL_W, 0)
    if spec.maxBytes then box:SetMaxBytes(spec.maxBytes) end
    if spec.selectAll then box:HookScript("OnEditFocusGained", function(self) self:HighlightText() end) end
    HookHover(box, spec)
    local icon
    if spec.icon then
        icon = holder:CreateTexture(nil, "ARTWORK")
        icon:SetSize(22, 22)
        icon:SetPoint("LEFT", box, "RIGHT", 6, 0)
    end
    BindInput(group, box, spec)
    local height, paintHint = AddHint(self, spec, holder, LABEL_W + width + 28, 26, 0)
    self:Add(holder, height, function()
        if not box:HasFocus() then
            box:SetText(tostring(spec.get() or ""))
            if spec.selectAll then box:SetCursorPosition(0) end
        end
        if icon then icon:SetTexture(spec.icon()) end
        local enabled = not Locked(spec) and (not spec.enabled or spec.enabled())
        box:SetEnabled(enabled)
        label:SetTextColor(unpack(enabled and T.text or T.muted))
        paintHint(enabled)
    end, spec.visible)
end

local LIST_ROW_H = 24

local function ArrowButton(parent, texture, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(20, 20)
    button:SetNormalTexture(texture .. "-Up")
    button:SetPushedTexture(texture .. "-Down")
    button:SetHighlightTexture(texture .. "-Highlight", "ADD")
    button:SetScript("OnClick", onClick)
    return button
end

function Group:List(spec)
    local group = self
    local width = spec.width or (LABEL_W + CONTROL_W)
    local holder = CreateFrame("Frame", nil, self.frame)
    local rows = {}
    local function Row(index)
        if rows[index] then return rows[index] end
        local row = CreateFrame("Button", nil, holder)
        row:SetSize(width, LIST_ROW_H)
        row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(index - 1) * LIST_ROW_H)
        row.back = row:CreateTexture(nil, "BACKGROUND")
        row.back:SetAllPoints()
        row.back:SetColorTexture(unpack(T.selected))
        row:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(LIST_ROW_H - 4, LIST_ROW_H - 4)
        row.icon:SetPoint("LEFT", 2, 0)
        row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.text:SetPoint("RIGHT", row, "RIGHT", -48, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            local focus = GetCurrentKeyBoardFocus()
            if focus then focus:ClearFocus() end
            spec.select(self.id)
            group.page:Refresh()
        end)
        if spec.move then
            row.up = ArrowButton(row, "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp", function()
                spec.move(row.id, -1)
                group.page:Refresh()
            end)
            row.up:SetPoint("RIGHT", row, "RIGHT", -24, 0)
            row.down = ArrowButton(row, "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown", function()
                spec.move(row.id, 1)
                group.page:Refresh()
            end)
            row.down:SetPoint("RIGHT", row, "RIGHT", -2, 0)
        end
        rows[index] = row
        return row
    end
    local count = 0
    local function Height()
        return math.max(count, 1) * LIST_ROW_H
    end
    self:Add(holder, Height, function()
        local items = spec.items()
        count = #items
        holder:SetSize(width, Height())
        local selected = spec.selected()
        for index, item in ipairs(items) do
            local row = Row(index)
            row.id = item.id
            row.icon:SetTexture(item.icon)
            row.icon:SetDesaturated(item.desaturate and true or false)
            row.text:SetText(item.text)
            row:SetAlpha(item.dim and 0.5 or 1)
            row.back:SetShown(item.id == selected)
            if row.up then
                row.up:SetShown(item.id == selected)
                row.down:SetShown(item.id == selected)
            end
            row:Show()
        end
        for index = count + 1, #rows do
            rows[index]:Hide()
        end
    end, spec.visible)
end

function Group:Button(spec)
    local group = self
    local button = Widgets.Button(self.frame, spec.text or spec.label, spec.width or 180)
    button:SetScript("OnClick", function()
        if Locked(spec) then return end
        spec.onClick()
        group.page:Refresh()
    end)
    Hover(button, spec)
    local height, paintHint = AddHint(self, spec, button, spec.width or 180, 22, 0)
    self:Add(button, height, function()
        local enabled = not Locked(spec)
        button:SetEnabled(enabled)
        button.label:SetTextColor(unpack(enabled and T.text or T.muted))
        paintHint(enabled)
    end, spec.visible)
end

function Group:Note(spec)
    if type(spec) == "string" then spec = { text = spec } end
    local box = self.frame
    local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetWidth(NOTE_W)
    text:SetJustifyH("LEFT")
    text:SetTextColor(unpack(spec.color or T.muted))
    local live = type(spec.text) == "function" and function() text:SetText(spec.text()) end or nil
    if not live then text:SetText(spec.text) end
    -- Wraps to the box on a narrow window, never wider than a comfortable line
    self:Add(text, function()
        local room = (box:GetWidth() or 0) - 2 * PAD
        text:SetWidth(room > 100 and math.min(NOTE_W, room) or NOTE_W)
        return text:GetStringHeight()
    end, live, spec.visible)
end

function Group:Scoped(predicate)
    local group, proxy = self, {}
    for _, name in ipairs({ "Check", "Slider", "Dropdown", "Input", "Button", "Note" }) do
        proxy[name] = function(_, spec)
            if type(spec) == "string" then spec = { text = spec } end
            local own = spec.visible
            spec.visible = own and function() return predicate() and own() end or predicate
            return group[name](group, spec)
        end
    end
    return proxy
end

local Page = {}
Page.__index = Page

function Widgets.NewPage(host)
    local frame = CreateFrame("Frame", nil, host)
    frame:SetPoint("TOPLEFT")
    frame:SetPoint("TOPRIGHT")
    frame:SetHeight(1)
    frame:Hide()
    return setmetatable({ frame = frame, groups = {} }, Page)
end

function Page:Group(title)
    local box = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    -- Anchored from the start so notes measure the box's width on the page's first layout
    box:SetPoint("TOPLEFT")
    box:SetPoint("RIGHT", self.frame, "RIGHT", -PAD, 0)
    box.title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    box.title:SetPoint("TOPLEFT", PAD, -8)
    box.title:SetText(title or "")
    UI.PaintGroup(box, title and title ~= "" and box.title or nil)
    local group = setmetatable({ page = self, frame = box, items = {}, visible = self.visible }, Group)
    self.groups[#self.groups + 1] = group
    return group
end

local function Height(item)
    return type(item.height) == "function" and item.height() or item.height
end

local function LayoutGroup(group)
    local heights = {}
    for index, item in ipairs(group.items) do
        local shown = not item.visible or item.visible()
        item.frame:SetShown(shown)
        if shown and item.refresh then item.refresh() end
        heights[index] = { height = Height(item), shown = shown }
    end
    local offsets, total = Rules.Stack(heights, GAP)
    for index, item in ipairs(group.items) do
        if offsets[index] then
            item.frame:ClearAllPoints()
            item.frame:SetPoint("TOPLEFT", group.frame, "TOPLEFT", PAD, -(TITLE_H + offsets[index]))
        end
    end
    return TITLE_H + total + PAD
end

function Page:Refresh()
    local blocks = {}
    for index, group in ipairs(self.groups) do
        local shown = not group.visible or group.visible()
        group.frame:SetShown(shown)
        local height = shown and LayoutGroup(group) or nil
        group.frame:SetHeight(height or 1)
        blocks[index] = { height = height or 0, shown = shown }
    end
    local offsets, total = Rules.Stack(blocks, PAD)
    for index, group in ipairs(self.groups) do
        if offsets[index] then
            group.frame:ClearAllPoints()
            group.frame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -offsets[index])
            group.frame:SetPoint("RIGHT", self.frame, "RIGHT", -PAD, 0)
        end
    end
    self.frame:SetHeight(math.max(total, 1))
    self.frame:GetParent():SetHeight(math.max(total, 1))
end

-- Saves the field that is still being typed in
function Page:Commit()
    if self.editing and self.editing:HasFocus() then self.editing:ClearFocus() end
end

function Page:Fail()
    for _, group in ipairs(self.groups) do
        group.frame:Hide()
    end
    self.groups = {}
    self.visible = nil
    self:Group("This page failed to build"):Note("The error is in the error log (BugSack). Every other page still works.")
end

ns.Widgets = Widgets
