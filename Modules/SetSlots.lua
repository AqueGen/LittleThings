-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local SetSlots = {}

local KEY = "setSlots"
local SLOTS = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Finger0", [12] = "Finger1", [13] = "Trinket0", [14] = "Trinket1", [15] = "Back",
    [16] = "MainHand", [17] = "SecondaryHand", [19] = "Tabard" }

local TICK = "Interface\\Buttons\\UI-CheckBox-Check"
local IGNORED = "Interface\\PaperDollInfoFrame\\UI-GearManager-LeaveItem-Transparent"

local GOLD, GREY, HOVER = { 0.75, 0.65, 0.4 }, { 0.38, 0.38, 0.38 }, { 1, 0.82, 0 }

local marks, veils, chosen = {}, {}, {}
local bar, created, edited, queued, painted

local function Button(slot)
    return _G["Character" .. SLOTS[slot] .. "Slot"]
end

local function Naming()
    return GearManagerPopupFrame:IsShown() and GearManagerPopupFrame.mode == IconSelectorPopupFrameModes.New
end

local function Editing()
    local pane = PaperDollFrame.EquipmentManagerPane
    return ns.IsOn(KEY) and pane:IsVisible() and (pane.selectedSetID ~= nil or Naming())
end

-- Shows the choice through widget calls only: Blizzard's own flag on the slot button, written from here, would taint it.
local function Paint()
    queued = false
    if not bar then return end
    local on = Editing()
    if not on and not painted then return end
    painted = on
    bar:SetShown(on)
    for slot, mark in pairs(marks) do
        local ignored = on and C_EquipmentSet.IsSlotIgnoredForSave(slot)
        mark:SetShown(on)
        mark:Set(ignored)
        veils[slot]:SetShown(ignored)
        -- Blizzard shows and hides its big sign on every slot update, so only its alpha is ours
        Button(slot).ignoreTexture:SetAlpha(on and 0 or 1)
    end
end

local function Queue()
    if queued then return end
    queued = true
    C_Timer.After(0, Paint)
end

local function Choose(slot, ignore)
    if ignore then C_EquipmentSet.IgnoreSlotForSave(slot) else C_EquipmentSet.UnignoreSlotForSave(slot) end
end

local function Changed()
    local pane = PaperDollFrame.EquipmentManagerPane
    if pane.selectedSetID then
        edited = { setID = pane.selectedSetID, slots = {} }
        for slot in pairs(SLOTS) do edited.slots[slot] = C_EquipmentSet.IsSlotIgnoredForSave(slot) end
        pane.SaveSet:Enable()
    end
    Paint()
end

-- Blizzard reads the saved slots of the selected set again on every bag update, which drops a change before Save.
local function KeepEdit()
    local pane = PaperDollFrame.EquipmentManagerPane
    if edited and edited.setID ~= pane.selectedSetID then edited = nil end
    if edited then
        for slot, ignored in pairs(edited.slots) do Choose(slot, ignored) end
        pane.SaveSet:Enable()
    end
    Queue()
end

local function DropEdit()
    edited = nil
    Queue()
end

local function ChooseAll(ignore)
    for slot in pairs(SLOTS) do Choose(slot, ignore) end
    Changed()
end

local function Tip(owner)
    local title, text = owner.Tip()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end

local function Fill(frame, layer, inset)
    local fill = frame:CreateTexture(nil, layer)
    fill:SetPoint("TOPLEFT", inset, -inset)
    fill:SetPoint("BOTTOMRIGHT", -inset, inset)
    return fill
end

local function Icon(mark, texture, size, x)
    local icon = mark:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetPoint("CENTER", x, 0)
    icon:SetTexture(texture)
    return icon
end

-- A small plate with a tick or the ignore sign, on a slot and on the two buttons for all slots
local function Mark(parent, size, tickSize, signSize, fixed)
    local mark = CreateFrame("Button", nil, parent)
    mark:SetSize(size, size)
    local edge, plate = Fill(mark, "BACKGROUND", 0), Fill(mark, "BORDER", 1)
    plate:SetColorTexture(0.05, 0.05, 0.05)
    local tick, sign = Icon(mark, TICK, tickSize, 0.5), Icon(mark, IGNORED, signSize, 0)
    mark:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    local rest = GREY
    function mark:Set(ignored)
        rest = (ignored or fixed) and GREY or GOLD
        tick:SetShown(not ignored)
        sign:SetShown(ignored)
        edge:SetColorTexture(unpack(self:IsMouseOver() and HOVER or rest))
    end
    mark:SetScript("OnEnter", function(self)
        edge:SetColorTexture(unpack(HOVER))
        if self.Tip then Tip(self) end
    end)
    mark:SetScript("OnLeave", function()
        edge:SetColorTexture(unpack(rest))
        GameTooltip:Hide()
    end)
    return mark
end

local function SlotMark(parent, slotFrame)
    local mark = Mark(parent, 16, 18, 17)
    mark:SetPoint("TOPLEFT", slotFrame, "TOPLEFT", 0, 0)
    return mark
end

local function Veil(slotFrame)
    local veil = slotFrame:CreateTexture(nil, "ARTWORK", nil, 7)
    veil:SetAllPoints()
    veil:SetColorTexture(0, 0, 0, 0.65)
    veil:Hide()
    return veil
end

local function Bar(parent)
    local host = CreateFrame("Frame", nil, parent)
    host:SetSize(84, 28)
    Fill(host, "BACKGROUND", 0):SetColorTexture(unpack(GREY))
    Fill(host, "BORDER", 1):SetColorTexture(0.03, 0.03, 0.03)
    local label = host:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", 8, 0)
    label:SetText("All")
    local includeAll, ignoreAll = Mark(host, 24, 28, 25, true), Mark(host, 24, 28, 25, true)
    includeAll:SetPoint("RIGHT", -30, 0)
    ignoreAll:SetPoint("RIGHT", -2, 0)
    includeAll:Set(false)
    ignoreAll:Set(true)
    return host, includeAll, ignoreAll
end

local function Build()
    local pane = PaperDollFrame.EquipmentManagerPane
    local includeAll, ignoreAll
    bar, includeAll, ignoreAll = Bar(pane)
    bar:SetFrameLevel(200)
    bar:SetPoint("BOTTOM", CharacterMainHandSlot, "TOPRIGHT", 2.5, 12)
    bar:Hide()
    includeAll:SetScript("OnClick", function() ChooseAll(false) end)
    ignoreAll:SetScript("OnClick", function() ChooseAll(true) end)
    includeAll.Tip = function() return "Include all slots", "The set changes every slot." end
    ignoreAll.Tip = function() return "Ignore all slots", "The set leaves every slot alone. Then click the slots it should change." end
    for slot in pairs(SLOTS) do
        local mark = SlotMark(pane, Button(slot))
        mark:SetFrameLevel(200)
        mark:SetHitRectInsets(-3, -3, -3, -3)
        mark.Tip = function()
            if C_EquipmentSet.IsSlotIgnoredForSave(slot) then return "Ignored", "The set leaves this slot alone. Click to include it." end
            return "In this set", "Click to ignore this slot."
        end
        mark:SetScript("OnClick", function(self)
            Choose(slot, not C_EquipmentSet.IsSlotIgnoredForSave(slot))
            Changed()
            Tip(self)
        end)
        mark:Hide()
        marks[slot], veils[slot] = mark, Veil(Button(slot))
    end
end

local function SameSlots(setID, slots)
    local saved = C_EquipmentSet.GetIgnoredSlots(setID)
    for slot in pairs(SLOTS) do
        if (saved[slot] or false) ~= (slots[slot] or false) then return false end
    end
    return true
end

-- Blizzard hides the name window before it creates the set, and hiding clears the chosen slots.
local function KeepSlots()
    local setID = created and C_EquipmentSet.GetEquipmentSetID(created.name)
    if not setID then return end
    local slots = created.slots
    created = nil
    if SameSlots(setID, slots) then return end
    C_EquipmentSet.ClearIgnoredSlotsForSave()
    for slot in pairs(slots) do C_EquipmentSet.IgnoreSlotForSave(slot) end
    local _, icon = C_EquipmentSet.GetEquipmentSetInfo(setID)
    C_EquipmentSet.SaveEquipmentSet(setID, icon)
    C_EquipmentSet.ClearIgnoredSlotsForSave()
    PaperDollEquipmentManagerPane_Update()
end

local function OnNameWindow()
    chosen = {}
    -- Blizzard sets its own two ignored slots right after it opens the window
    C_Timer.After(0, function()
        if ns.IsOn(KEY) and ns.db.setSlotsIgnoreAll and Naming() then ChooseAll(true) end
        Paint()
    end)
end

function SetSlots.Enable()
    if bar then return end
    Build()
    hooksecurefunc(C_EquipmentSet, "IgnoreSlotForSave", function(slot) chosen[slot] = true end)
    hooksecurefunc(C_EquipmentSet, "UnignoreSlotForSave", function(slot) chosen[slot] = nil end)
    hooksecurefunc(C_EquipmentSet, "CreateEquipmentSet", function(name)
        if not ns.IsOn(KEY) then return end
        created = { name = name, slots = CopyTable(chosen) }
        -- The game has already sent EQUIPMENT_SETS_CHANGED for this set when the hook runs
        KeepSlots()
    end)
    hooksecurefunc("PaperDollItemSlotButton_Update", Queue)
    hooksecurefunc(C_EquipmentSet, "SaveEquipmentSet", DropEdit)
    hooksecurefunc("PaperDollEquipmentManagerPane_Update", KeepEdit)
    PaperDollFrame.EquipmentManagerPane:HookScript("OnShow", Queue)
    PaperDollFrame.EquipmentManagerPane:HookScript("OnHide", DropEdit)
    GearManagerPopupFrame:HookScript("OnShow", OnNameWindow)
    GearManagerPopupFrame:HookScript("OnHide", Queue)

    local events = CreateFrame("Frame")
    events:RegisterEvent("EQUIPMENT_SETS_CHANGED")
    events:SetScript("OnEvent", KeepSlots)
end

function SetSlots.OnSwitch(enabled)
    if enabled then SetSlots.Enable() end
    edited = nil
    Paint()
end

function SetSlots.Pages(page)
    local panel = page:Group("On the character panel")
    panel:Note("Open the Equipment Manager tab. Every slot gets a mark while you name a new set or have a set selected. Click it to include or ignore the slot. The two buttons above the weapons do it for all slots.")
    panel:Note("For an existing set, press Save to keep a change. Save also stores the gear you wear in the slots of the set.")
    local group = page:Group("New sets")
    group:Check({ label = "Start with every slot ignored", hint = "Then click only the slots the set should change",
        tooltip = "Off keeps Blizzard's start: only the shirt and the tabard are ignored.",
        get = function() return ns.db.setSlotsIgnoreAll end,
        set = function(value) ns.db.setSlotsIgnoreAll = value end })
end

local SAMPLE = { { slot = 1, icon = 133117 }, { slot = 5, icon = 132624 }, { slot = 10, icon = 132938 },
    { slot = 13, icon = 133434, ticked = true }, { slot = 14, icon = 134430, ticked = true }, { slot = 16, icon = 135005 } }

function SetSlots.Sample(parent)
    local host = CreateFrame("Frame", nil, parent)
    host:SetSize(#SAMPLE * 46, 78)
    for i, item in ipairs(SAMPLE) do
        local cell = CreateFrame("Frame", nil, host)
        cell:SetSize(38, 38)
        cell:SetPoint("TOPLEFT", (i - 1) * 46, -2)
        local icon = cell:CreateTexture(nil, "BORDER")
        icon:SetAllPoints()
        icon:SetTexture(GetInventoryItemTexture("player", item.slot) or item.icon)
        Veil(cell):SetShown(not item.ticked)
        local mark = SlotMark(cell, cell)
        mark:Set(not item.ticked)
        mark:EnableMouse(false)
    end
    local buttons, includeAll, ignoreAll = Bar(host)
    buttons:SetPoint("BOTTOMLEFT", 0, 2)
    includeAll:EnableMouse(false)
    ignoreAll:EnableMouse(false)
    return host
end

SetSlots.key = KEY
ns.SetSlots = SetSlots
ns.RegisterModule("SetSlots", SetSlots)
