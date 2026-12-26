-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Widgets = ns.Widgets
local Best = ns.BestGearRules
local Look = ns.GearCompareLook
local T = Widgets.THEME

local BestGear = {}

local W, MAX_H, TITLE_H, PAD, ROW_H, ICON = 600, 560, 28, 12, 38, 30
local BAR_W, TEXT_X = 20, 190
local REFRESH_DELAY = 0.3
local PLACE = { bags = "in bags", bank = "in bank", warband = "in Warband bank" }

local frame, scroll, host, queued
local rows, titles = {}, {}
local bank = { entries = {} }

local function ReadBag(entries, bag, place)
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
        local link = C_Container.GetContainerItemLink(bag, slot)
        if link and C_Item.IsEquippableItem(link) then
            local bound = C_Item.IsBound(ItemLocation:CreateFromBagAndSlot(bag, slot))
            entries[#entries + 1] = { link = link, place = place, binds = not bound }
        end
    end
end

local function ReadBank()
    if not bank.open then return end
    local entries = {}
    for place, kind in pairs({ bank = Enum.BankType.Character, warband = Enum.BankType.Account }) do
        if C_Bank.CanViewBank(kind) then
            for _, bag in ipairs(C_Bank.FetchPurchasedBankTabIDs(kind)) do ReadBag(entries, bag, place) end
        end
    end
    bank.entries, bank.time = entries, date("%H:%M")
end

-- Each piece gets its own table, two copies of one item are two pieces. nil while the game is still loading an item.
function BestGear.Pool()
    local entries = {}
    for bag = Enum.BagIndex.Backpack, NUM_BAG_SLOTS do ReadBag(entries, bag, "bags") end
    for _, entry in ipairs(bank.entries) do entries[#entries + 1] = entry end

    local pool, known, loading = {}, {}, false
    for _, entry in ipairs(entries) do
        local link = entry.link
        if known[link] == nil then
            local facts = ns.GearCompare.Item(link)
            loading = loading or facts == nil
            known[link] = facts or false
        end
        if known[link] then
            local item = CopyTable(known[link])
            item.place, item.binds = entry.place, entry.binds
            pool[#pool + 1] = item
        end
    end
    if loading then return nil end
    return pool
end

local function Name(item)
    return item and (item.link:gsub("|H.-|h%[(.-)%]|h", "%1")) or "empty"
end

local function HasExtras(link)
    local extras = link:match("item:%d+:([%d:]*)")
    if not extras then return false end
    local enchant, a, b, c, d = extras:match("^(%d*):(%d*):(%d*):(%d*):(%d*)")
    for _, id in ipairs({ enchant or "", a or "", b or "", c or "", d or "" }) do
        if id ~= "" and id ~= "0" then return true end
    end
    return false
end

function BestGear.SwapNote(swap)
    local notes = {}
    if not swap.old then
        notes[1] = "Fills an empty slot"
    elseif swap.levels > 0 then
        notes[1] = string.format("%d item level%s higher", swap.levels, swap.levels == 1 and "" or "s")
    else
        notes[1] = "Same item level, better by stats alone"
    end
    if swap.new.effect or (swap.old and swap.old.effect) then
        notes[#notes + 1] = (swap.new.effect and "It" or "The worn piece") .. " has an effect stats cannot rate"
    end
    if swap.old and HasExtras(swap.old.link) then notes[#notes + 1] = "You lose the old gems or enchant" end
    if swap.new.binds then notes[#notes + 1] = "Binds on equip" end
    return table.concat(notes, ". ")
end

function BestGear.CheckNote(check)
    if check.reason == "trinket" then return "Stats cannot rate a trinket's effect" end
    if check.reason == "weapons" then return "Higher item level, but another weapon setup" end
    if check.reason == "loses" then return "Higher item level, but it takes off a set bonus" end
    if check.reason == "limit" then return "Higher item level, but over the limit for pieces of this kind" end
    if check.reason == "completes" then return "Completes your " .. check.pieces .. " piece bonus" end
    return "Same item level, an effect decides"
end

local function ItemButton(row)
    local button = CreateFrame("Button", nil, row)
    button:SetSize(ICON, ICON)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    button.level = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.level:SetPoint("BOTTOMRIGHT", -1, 1)
    button:SetScript("OnEnter", function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.item.link)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    function button:Set(item)
        self.item = item
        self.icon:SetTexture(item and C_Item.GetItemIconByID(item.link) or nil)
        self.level:SetText(item and item.level or "")
    end
    return button
end

local function Row(index)
    if rows[index] then return rows[index] end
    local row = CreateFrame("Frame", nil, host)
    row:SetHeight(ROW_H)
    row.slot = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.slot:SetPoint("LEFT", row, "TOPLEFT", 0, -ROW_H / 2)
    row.slot:SetWidth(96)
    row.slot:SetJustifyH("LEFT")
    row.slot:SetTextColor(unpack(T.muted))
    row.old, row.new = ItemButton(row), ItemButton(row)
    row.old:SetPoint("LEFT", row, "TOPLEFT", 100, -ROW_H / 2)
    row.arrow = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.arrow:SetPoint("LEFT", row.old, "RIGHT", 6, 0)
    row.arrow:SetText(">")
    row.arrow:SetTextColor(unpack(T.muted))
    row.new:SetPoint("LEFT", row.old, "RIGHT", 22, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("TOPLEFT", row.new, "TOPRIGHT", 8, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.note:SetPoint("TOPLEFT", row.new, "TOPRIGHT", 8, -18)
    row.note:SetJustifyH("LEFT")
    row.note:SetSpacing(2)
    row.note:SetTextColor(unpack(T.muted))
    row.place = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.place:SetPoint("RIGHT", row, "TOPRIGHT", 0, -ROW_H / 2)
    row.place:SetTextColor(unpack(T.muted))
    row.name:SetPoint("RIGHT", row.place, "LEFT", -10, 0)
    rows[index] = row
    return row
end

local function Line(index)
    if not titles[index] then
        titles[index] = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        titles[index]:SetJustifyH("LEFT")
        titles[index]:SetWidth(W - 2 * PAD - BAR_W)
    end
    return titles[index]
end

local function Paint(plan, message)
    for _, row in ipairs(rows) do row:Hide() end
    for _, title in ipairs(titles) do title:Hide() end
    local y, lines, used = 0, 0, 0

    local function Text(text, color, font, gap)
        lines = lines + 1
        local line = Line(lines)
        line:SetFontObject(font or "GameFontHighlightSmall")
        line:SetTextColor(unpack(color or T.text))
        line:SetText(text)
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", 0, -y)
        line:Show()
        y = y + line:GetStringHeight() + (gap or 6)
    end
    local function Item(slot, old, new, note)
        used = used + 1
        local row = Row(used)
        row.slot:SetText(_G[new.equipLoc] or "")
        row.old:Set(old)
        row.new:Set(new)
        row.name:SetText(Name(new))
        row.place:SetText(PLACE[new.place] or "")
        row.note:SetWidth(W - 2 * PAD - BAR_W - TEXT_X - row.place:GetStringWidth() - 10)
        row.note:SetText(note)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetPoint("TOPRIGHT", 0, -y)
        row:Show()
        row:SetHeight(math.max(ROW_H, 28 + row.note:GetStringHeight()))
        y = y + row:GetHeight()
    end

    if message then
        Text(message)
    else
        Text("Item level first, then your stat order: " .. ns.GearCompare.OrderText(), T.muted)
        if ns.GearCompare.OrderIsGuess() then Text("The stat order is a guess. Set yours on the module's page.", Look.COLORS.caution) end
        y = y + 6
        if #plan.swaps > 0 then
            Text("Swap", T.gold, "GameFontNormal")
            for _, swap in ipairs(plan.swaps) do Item(swap.slot, swap.old, swap.new, BestGear.SwapNote(swap)) end
            y = y + 8
            Text("In total: " .. ns.GearCompare.Changes(plan), nil, nil, 16)
        else
            Text(#plan.checks > 0 and "No sure swaps."
                or "You already wear the best by item level and your stat order.", nil, nil, 16)
        end
        if #plan.checks > 0 then
            Text("Check with a simulation", T.gold, "GameFontNormal")
            for _, check in ipairs(plan.checks) do Item(check.slot, check.old, check.item, BestGear.CheckNote(check)) end
            y = y + 10
        end
        if not plan.exact then Text("Too many pieces to try every combination: another set may be a little better.", T.muted) end
        Text(bank.time and "Bank as of " .. bank.time .. "." or "Open your bank to include what lies there.", T.muted)
        Text("Effects, gems and enchants are not counted.", T.muted, nil, 0)
    end
    host:SetHeight(math.max(y, 1))
    frame:SetHeight(math.min(TITLE_H + 2 * PAD + y, MAX_H))
    local scrolls = TITLE_H + 2 * PAD + y > MAX_H
    local right = scrolls and PAD + BAR_W or PAD
    if scroll.ScrollBar then scroll.ScrollBar:SetShown(scrolls) end
    scroll:SetPoint("BOTTOMRIGHT", -right, PAD)
    host:SetWidth(W - PAD - right)
end

local function Refresh()
    queued = false
    if not frame or not frame:IsShown() then return end
    if InCombatLockdown() then return Paint(nil, "The list waits for the end of combat.") end
    local now = ns.GearCompare.Now()
    if now == false then return Paint(nil, "Your stats are hidden right now, or you have no specialization.") end
    local pool = now and BestGear.Pool()
    if not pool then return Paint(nil, "Loading your items...") end
    Paint(Best.Plan(now.worn, pool, now, ns.GearCompare.Same()))
end

local function Queue()
    if queued then return end
    queued = true
    C_Timer.After(REFRESH_DELAY, Refresh)
end

local function Build()
    frame = CreateFrame("Frame", "LittleThingsBestGear", UIParent, "BackdropTemplate")
    tinsert(UISpecialFrames, "LittleThingsBestGear")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetBackdrop(Widgets.FLAT)
    frame:SetBackdropColor(unpack(T.bg))
    frame:SetBackdropBorderColor(unpack(T.border))
    frame:Hide()
    frame:SetSize(W, 200)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetDontSavePosition(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    local name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetPoint("TOPLEFT", PAD, -8)
    name:SetTextColor(unpack(T.gold))
    name:SetText("Best gear from what you have")
    local close = Widgets.Button(frame, "X", 22)
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() frame:Hide() end)

    scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", PAD, -(TITLE_H + PAD / 2))
    host = CreateFrame("Frame", nil, scroll)
    host:SetHeight(1)
    scroll:SetScrollChild(host)
end

function BestGear.Toggle()
    if not ns.IsOn("gearCompare") then
        ns.Print("turn on Better or worse gear first, the list uses its stat order")
        return
    end
    if not frame then Build() end
    frame:SetShown(not frame:IsShown())
    Refresh()
end

function BestGear.Enable()
    local events = CreateFrame("Frame")
    for _, event in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED",
        "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do events:RegisterEvent(event) end
    events:RegisterUnitEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
    events:SetScript("OnEvent", function(_, event)
        if not ns.IsOn("gearCompare") then return end
        if event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" then
            bank.open = event == "BANKFRAME_OPENED"
            C_Timer.After(REFRESH_DELAY, ReadBank)
        elseif event == "BAG_UPDATE_DELAYED" then
            ReadBank()
        end
        if frame and frame:IsShown() then Queue() end
    end)
end

ns.BestGear = BestGear
ns.RegisterModule("BestGear", BestGear)
