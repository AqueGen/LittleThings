-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local SetSlots = {}

local KEY = "setSlots"
local SLOTS = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrist", [10] = "Hands", [11] = "Finger0", [12] = "Finger1", [13] = "Trinket0", [14] = "Trinket1", [15] = "Back",
    [16] = "MainHand", [17] = "SecondaryHand", [19] = "Tabard" }

local TICK = "Interface\\Buttons\\UI-CheckBox-Check"
local IGNORED = "Interface\\PaperDollInfoFrame\\UI-GearManager-LeaveItem-Transparent"

local checks, chosen = {}, {}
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
    for slot, check in pairs(checks) do
        local ignored = on and C_EquipmentSet.IsSlotIgnoredForSave(slot)
        check:SetShown(on)
        check:SetChecked(not ignored)
        Button(slot).ignoreTexture:SetShown(ignored)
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

local function Tip(owner, title, text)
    owner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", GameTooltip_Hide)
end

local function Edge(frame, layer, inset)
    local edge = frame:CreateTexture(nil, layer, nil, -8)
    edge:SetPoint("TOPLEFT", inset, -inset)
    edge:SetPoint("BOTTOMRIGHT", -inset, inset)
    edge:SetColorTexture(0.75, 0.65, 0.4)
end

local function BarButton(parent, texture, x)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(26, 26)
    button:SetPoint("LEFT", x, 0)
    Edge(button, "BACKGROUND", 0)
    local fill = button:CreateTexture(nil, "BORDER")
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    fill:SetColorTexture(0.08, 0.08, 0.08)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexture(texture)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    return button
end

local function Bar(parent, gap)
    local host = CreateFrame("Frame", nil, parent)
    host:SetSize(52 + gap, 26)
    return host, BarButton(host, TICK, 0), BarButton(host, IGNORED, 26 + gap)
end

local function Check(parent, slotFrame)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(22, 22)
    check:SetPoint("TOPLEFT", slotFrame, "TOPLEFT", -3, 3)
    Edge(check, "BACKGROUND", 3)
    return check
end

local function Build()
    local pane = PaperDollFrame.EquipmentManagerPane
    local includeAll, ignoreAll
    bar, includeAll, ignoreAll = Bar(pane, 8)
    bar:SetFrameLevel(200)
    bar:SetPoint("BOTTOM", CharacterModelScene, "BOTTOM", 0, 26)
    bar:Hide()
    includeAll:SetScript("OnClick", function() ChooseAll(false) end)
    ignoreAll:SetScript("OnClick", function() ChooseAll(true) end)
    Tip(includeAll, "Include all slots", "The set changes every slot.")
    Tip(ignoreAll, "Ignore all slots", "The set leaves every slot alone. Then tick the slots it should change.")
    for slot in pairs(SLOTS) do
        local check = Check(pane, Button(slot))
        check:SetFrameLevel(200)
        check:SetScript("OnClick", function(self)
            Choose(slot, not self:GetChecked())
            Changed()
        end)
        Tip(check, "In this set", "Unticked slots are left alone.")
        check:Hide()
        checks[slot] = check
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
    panel:Note("Open the Equipment Manager tab. The ticks and the two buttons show while you name a new set or have a set selected.")
    panel:Note("For an existing set, press Save to keep a change. Save also stores the gear you wear in the ticked slots.")
    local group = page:Group("New sets")
    group:Check({ label = "Start with every slot ignored", hint = "Tick only the slots the set should change",
        tooltip = "Off keeps Blizzard's start: only the shirt and the tabard are ignored.",
        get = function() return ns.db.setSlotsIgnoreAll end,
        set = function(value) ns.db.setSlotsIgnoreAll = value end })
end

local SAMPLE = { { slot = 1, icon = 133117 }, { slot = 5, icon = 132624 }, { slot = 10, icon = 132938 },
    { slot = 13, icon = 133434, ticked = true }, { slot = 14, icon = 134430, ticked = true }, { slot = 16, icon = 135005 } }

function SetSlots.Sample(parent)
    local host = CreateFrame("Frame", nil, parent)
    host:SetSize(#SAMPLE * 48, 78)
    for i, item in ipairs(SAMPLE) do
        local cell = CreateFrame("Frame", nil, host)
        cell:SetSize(38, 38)
        cell:SetPoint("TOPLEFT", (i - 1) * 48 + 3, -3)
        local icon = cell:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints()
        icon:SetTexture(GetInventoryItemTexture("player", item.slot) or item.icon)
        if not item.ticked then
            local ignored = cell:CreateTexture(nil, "OVERLAY")
            ignored:SetAllPoints()
            ignored:SetTexture(IGNORED)
        end
        local check = Check(cell, cell)
        check:SetChecked(item.ticked or false)
        check:EnableMouse(false)
    end
    local buttons, includeAll, ignoreAll = Bar(host, 110)
    buttons:SetPoint("BOTTOMLEFT", 3, 0)
    for button, text in pairs({ [includeAll] = "Include all slots", [ignoreAll] = "Ignore all slots" }) do
        button:EnableMouse(false)
        local label = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", button, "RIGHT", 6, 0)
        label:SetText(text)
    end
    return host
end

SetSlots.key = KEY
ns.SetSlots = SetSlots
ns.RegisterModule("SetSlots", SetSlots)
