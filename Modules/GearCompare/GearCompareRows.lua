-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns.GearCompareRules
local Widgets = ns.Widgets
local T = Widgets.THEME
local UI = LibStub("LibVelvet-1.0")

local Rows = {}
ns.GearCompareRows = Rows

local ROW_H, STEP_H = 26, 30
local STAT_X, STAT_W, GOAL_W, WORTH_W = 170, 146, 40, 36
local WIDTH = 552
local ARROW = "Interface\\ChatFrame\\UI-ChatIcon-Scroll"

local function Tip(region, title, text)
    region:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 1, 1)
        GameTooltip:AddLine(text, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    region:HookScript("OnLeave", GameTooltip_Hide)
end

local function Word(row, x, text)
    local word = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    word:SetPoint("LEFT", row, "LEFT", x, 0)
    word:SetTextColor(unpack(T.text))
    word:SetText(text or "")
    row.words[#row.words + 1] = word
    return word
end

-- spec: steps() the live list, names() stat to shown name, weights() the worth of each step, changed()
function Rows.Add(group, spec)
    local holder = CreateFrame("Frame", nil, group.frame)
    local rows, count = {}, 0

    local function Edit(change)
        if not group:Locked(spec) then
            change(spec.steps())
            spec.changed()
        end
        group.page:Refresh()
    end

    local function Stats()
        local names, list = spec.names(), {}
        for i, stat in ipairs(Rules.STATS) do list[i] = { value = stat, text = names[stat] } end
        return list
    end

    local function Arrow(row, x, suffix, by, title)
        local button = CreateFrame("Button", nil, row)
        button:SetSize(20, 20)
        button:SetPoint("LEFT", row, "LEFT", x, 0)
        button:SetNormalTexture(ARROW .. suffix .. "-Up")
        button:SetPushedTexture(ARROW .. suffix .. "-Down")
        button:SetHighlightTexture(ARROW .. suffix .. "-Highlight", "ADD")
        button:SetScript("OnClick", function()
            Edit(function(steps) Rules.MoveStep(steps, row.index, by) end)
        end)
        Tip(button, title, "Moves this stat in the order.")
        return button
    end

    local function Box(row, x, width, field, read, title, text)
        local box = UI.Input(row, width)
        box:SetPoint("LEFT", row, "LEFT", x, 0)
        local input = {
            get = function()
                local step = spec.steps()[row.index]
                return step and step[field] and string.format("%g", step[field])
            end,
            set = function(value)
                local step = spec.steps()[row.index]
                if step then step[field] = read(value) end
                spec.changed()
            end,
        }
        Widgets.BindInput(group, box, input)
        Tip(box, title, text)
        box.input = input
        return box
    end

    local function New(index)
        local row = CreateFrame("Frame", nil, holder)
        row.index, row.words = index, {}
        row:SetSize(WIDTH, ROW_H)
        row:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -(index - 1) * STEP_H)

        row.place = Word(row, 0)
        row.up = Arrow(row, 32, "Up", -1, "Move up")
        row.down = Arrow(row, 54, "Down", 1, "Move down")

        row.tie = UI.Checkbox(row, 18)
        row.tie:SetPoint("LEFT", row, "LEFT", 86, 0)
        row.tieText = Word(row, 108, "tied")
        row.tie:SetScript("OnClick", function(self)
            local on = self:GetChecked() and true or nil
            Edit(function(steps) steps[index].tie = on end)
        end)
        Tip(row.tie, "Tied", "Worth the same as the stat above, for guides that write Haste = Mastery.")

        row.stat = UI.Dropdown(row, Stats, STAT_W, 22, function(value)
            Edit(function(steps) steps[index].stat = value end)
        end)
        row.stat:SetPoint("LEFT", row, "LEFT", STAT_X, 0)

        Word(row, STAT_X + STAT_W + 8, "until")
        row.goal = Box(row, STAT_X + STAT_W + 34, GOAL_W, "goal", Rules.Goal, "Until",
            "Where this stat stops counting at this place. Up to 100 it is the percent on your character sheet, above 100 a rating. Empty means no limit.")
        row.unit = Word(row, STAT_X + STAT_W + 80, "%")

        Word(row, STAT_X + STAT_W + 118, "worth")
        row.worth = Box(row, STAT_X + STAT_W + 152, WORTH_W, "worth", Rules.WorthPercent, "Worth",
            "One point of this stat against one of your main stat. Grey is worked out from the place in the order; a Pawn string or your own number replaces it. Empty goes back to grey.")
        row.auto = row.worth:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.auto:SetPoint("LEFT", 6, 0)
        row.auto:SetTextColor(unpack(T.muted))
        row.auto:SetAlpha(0.6)
        row.worth:HookScript("OnEditFocusGained", function() row.auto:Hide() end)
        Word(row, STAT_X + STAT_W + 192, "%")

        row.remove = Widgets.Button(row, "x", 20)
        row.remove:SetPoint("LEFT", row, "LEFT", STAT_X + STAT_W + 212, 0)
        row.remove:SetScript("OnClick", function()
            Edit(function(steps) Rules.RemoveStep(steps, index) end)
        end)
        Tip(row.remove, "Remove", "Takes this stat out of the order.")
        return row
    end

    local function Show(box)
        Widgets.PaintInput(group, box, spec)
        if not box:HasFocus() then box:SetText(box.input.get() or "") end
    end

    group:Add(holder, function() return math.max(count * STEP_H - (STEP_H - ROW_H), 1) end, function()
        local steps, weights = spec.steps(), spec.weights()
        local ranks, enabled = Rules.Ranks(steps), not group:Locked(spec)
        count = #steps
        holder:SetSize(WIDTH, math.max(count * STEP_H, 1))
        for i, step in ipairs(steps) do
            rows[i] = rows[i] or New(i)
            local row = rows[i]
            row.place:SetText(Rules.Ordinal(ranks[i]))
            row.up:SetShown(i > 1)
            row.down:SetShown(i < count)
            row.tie:SetShown(i > 1)
            row.tieText:SetShown(i > 1)
            row.tie:SetChecked(step.tie == true)
            row.stat:Select(step.stat)
            Widgets.PaintArrow(row.up, enabled)
            Widgets.PaintArrow(row.down, enabled)
            for _, control in ipairs({ row.tie, row.stat, row.remove }) do control:SetEnabled(enabled) end
            row.remove.label:SetTextColor(unpack(enabled and T.text or T.muted))
            for _, word in ipairs(row.words) do word:SetTextColor(unpack(enabled and T.text or T.muted)) end
            Show(row.goal)
            row.unit:SetText(step.goal and Rules.IsRating(step.goal) and "rating" or "%")
            Show(row.worth)
            row.auto:SetText(string.format("%d", weights[i] * 100 + 0.5))
            row.auto:SetShown(not step.worth and not row.worth:HasFocus())
            row.remove:SetShown(count > 1)
            row:Show()
        end
        for i = count + 1, #rows do rows[i]:Hide() end
    end)
end
