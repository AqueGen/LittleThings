-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns.GearCompareRules
local Import = ns.GearCompareImport
local Rows = ns.GearCompareRows
local Look = ns.GearCompareLook
local BagMarks = ns.BagMarks
local T = ns.Widgets.THEME

local GearCompare = {}

local KEY = "gearCompare"
local REFRESH_DELAY = 0.3
local TABS_W = 548
local CORNER_ID = "littlethings_gear_compare"
local DEFAULTS = { vendor = true, bags = true, tooltip = true, worse = true, trinkets = false,
    style = "percent", corner = "bottomleft", size = 13, same = 1, top = 90, low = 50 }

-- Keyed by the primaryStat index of C_SpecializationInfo.GetSpecializationInfo
local PRIMARY = { [1] = "ITEM_MOD_STRENGTH_SHORT", [2] = "ITEM_MOD_AGILITY_SHORT", [4] = "ITEM_MOD_INTELLECT_SHORT" }
local ITEM_STAT = {
    haste = "ITEM_MOD_HASTE_RATING_SHORT",
    crit = "ITEM_MOD_CRIT_RATING_SHORT",
    mastery = "ITEM_MOD_MASTERY_RATING_SHORT",
    vers = "ITEM_MOD_VERSATILITY",
}
local CLASS_ARMOR = {
    MAGE = 1, PRIEST = 1, WARLOCK = 1,
    ROGUE = 2, DRUID = 2, MONK = 2, DEMONHUNTER = 2,
    HUNTER = 3, SHAMAN = 3, EVOKER = 3,
    WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4,
}

local options
local state, readings
local verdicts = {}
local merchantMarks = {}
local incomplete, stale, queued, installed = false, false, false, false

local function Options()
    if not options then
        ns.db.gearCompareOptions = ns.db.gearCompareOptions or {}
        options = ns.db.gearCompareOptions
        ns.ApplyDefaults(options, DEFAULTS)
    end
    return options
end

local function StatNames()
    return { haste = STAT_HASTE, crit = STAT_CRITICAL_STRIKE, mastery = STAT_MASTERY, vers = STAT_VERSATILITY }
end

local function Spec()
    local index = C_SpecializationInfo.GetSpecialization()
    if not index then return nil end
    local id, name, _, _, _, primary = C_SpecializationInfo.GetSpecializationInfo(index)
    return id, name, primary
end

-- Rating, percent on the character sheet, and percent per point for each stat.
-- In combat the game can hide these values; the last readable ones stay in use.
local function Read()
    local ratingID = { haste = CR_HASTE_MELEE, crit = CR_CRIT_MELEE, mastery = CR_MASTERY, vers = CR_VERSATILITY_DAMAGE_DONE }
    local now = { rating = {}, percent = {}, perPoint = {} }
    for stat, id in pairs(ratingID) do
        local rating = GetCombatRating(id)
        if issecretvalue(rating) then
            stale = true
            return readings
        end
        now.rating[stat] = rating or 0
    end

    local mastery, coefficient = GetMasteryEffect()
    now.percent.haste = GetHaste()
    now.percent.crit = math.max(GetCritChance(), GetRangedCritChance(), GetSpellCritChance(2))
    now.percent.mastery = mastery
    now.percent.vers = (GetCombatRatingBonus(ratingID.vers) or 0) + GetVersatilityBonus(ratingID.vers)
    for stat, id in pairs(ratingID) do
        local here = GetCombatRatingBonusForCombatRatingValue(id, now.rating[stat]) or 0
        local further = GetCombatRatingBonusForCombatRatingValue(id, now.rating[stat] + 100) or 0
        now.perPoint[stat] = (further - here) / 100 * (stat == "mastery" and coefficient or 1)
    end
    stale = false
    readings = now
    return now
end

local function Guides(specID)
    return Import.Guides(ClassCodexSource, select(2, UnitClass("player")), specID)
end

-- What the player wears most of is no advice, so the order made from it stays marked as a guess.
local function GuessedSteps(ratings)
    local steps = Rules.StartingSteps(ratings)
    steps.guess = true
    return steps
end

local starts = {}

local function Saved(specID)
    return ns.db.gearCompareSteps and ns.db.gearCompareSteps[specID]
end

local function Steps(specID)
    if Saved(specID) or starts[specID] then return Saved(specID) or starts[specID] end
    local now = readings or Read()
    if not now then return nil end
    local guide = Guides(specID)[1]
    starts[specID] = guide and guide.steps or GuessedSteps(now.rating)
    return starts[specID]
end

local function Save(specID, steps)
    ns.db.gearCompareSteps = ns.db.gearCompareSteps or {}
    ns.db.gearCompareSteps[specID] = steps
    starts[specID] = nil
end

local function CurrentSteps()
    local specID = Spec()
    return specID and Steps(specID) or {}
end

local function HasEffect(lines)
    for _, line in ipairs(lines or {}) do
        local text = line.leftText
        if text and not issecretvalue(text)
            and (text:find(ITEM_SPELL_TRIGGER_ONEQUIP, 1, true) == 1 or text:find(ITEM_SPELL_TRIGGER_ONUSE, 1, true) == 1) then
            return true
        end
    end
    return false
end

-- nil while the game is still loading the item
local function Facts(link, primary, tip)
    local _, _, _, _, _, _, _, _, equipLoc, _, _, classID, subclassID, _, _, setID = C_Item.GetItemInfo(link)
    local level = C_Item.GetDetailedItemLevelInfo(link)
    if not equipLoc or not level then return nil end
    local stats = C_Item.GetItemStats(link) or {}
    local facts = { link = link, itemID = C_Item.GetItemInfoInstant(link), level = level,
        effect = HasEffect(tip and tip.lines), equipLoc = equipLoc, classID = classID, subclassID = subclassID,
        setID = setID, twoHand = Rules.IsTwoHand(equipLoc, subclassID), primary = stats[PRIMARY[primary]] or 0 }
    local total = facts.primary
    for stat, key in pairs(ITEM_STAT) do
        facts[stat] = stats[key] or 0
        total = total + facts[stat]
    end
    facts.hasStats = total > 0
    local unique, _, limit, category = C_Item.GetItemUniquenessByID(link)
    facts.unique = unique
    if limit and category then facts.limit, facts.category = limit, category end
    for index, key in pairs(PRIMARY) do
        facts.otherPrimary = facts.otherPrimary or (index ~= primary and facts.primary == 0 and stats[key] ~= nil)
    end
    return facts
end

-- false when there is nothing to compare with (no specialization, stats hidden), nil while worn gear is loading
local function State()
    if state then return state end
    local specID, _, primary = Spec()
    if not specID or not PRIMARY[primary] then return false end
    local now = Read()
    local saved = now and Steps(specID)
    if not saved then return false end
    Save(specID, saved)

    local worn, complete = {}, true
    for _, slot in ipairs(Rules.WORN_SLOTS) do
        local link = GetInventoryItemLink("player", slot)
        if link then
            worn[slot] = Facts(link, primary, C_TooltipInfo.GetInventoryItem("player", slot))
            complete = complete and worn[slot] ~= nil
        end
    end
    if not complete then
        incomplete = true
        return nil
    end

    local steps = {}
    for i, step in ipairs(saved) do
        steps[i] = { stat = step.stat, tie = step.tie, worth = step.worth,
            ceiling = Rules.Ceiling(step.goal, now.rating[step.stat], now.percent[step.stat], now.perPoint[step.stat]) }
    end
    state = { specID = specID, primary = primary, worn = worn, ratings = now.rating, steps = steps,
        weights = Rules.Weights(steps, Options().top, Options().low) }
    return state
end

local function Fits(facts, link, now)
    if facts.otherPrimary or not Rules.CanJudge(facts.equipLoc) then return false end
    if facts.classID == Enum.ItemClass.Armor and facts.equipLoc ~= "INVTYPE_CLOAK"
        and facts.subclassID >= 1 and facts.subclassID <= 4 and facts.subclassID ~= CLASS_ARMOR[select(2, UnitClass("player"))] then
        return false
    end
    local specs = C_Item.GetItemSpecInfo(link)
    return not specs or #specs == 0 or tContains(specs, now.specID)
end

local function Marked(facts)
    return facts.hasStats and (facts.equipLoc ~= "INVTYPE_TRINKET" or Options().trinkets)
end

-- The comparison, false when there is nothing to say, nil while the game is still loading.
local function Judge(link)
    if not link:find("|Hitem:", 1, true) or not C_Item.IsEquippableItem(link) then return false end
    if verdicts[link] ~= nil then return verdicts[link] end
    local now = State()
    if not now then return now end
    local facts = Facts(link, now.primary, C_TooltipInfo.GetHyperlink(link))
    if not facts then
        incomplete = true
        return nil
    end
    local result = Marked(facts) and Fits(facts, link, now) and Rules.Compare(facts, now.worn, now.ratings, now.steps, now.weights) or false
    if result then result.verdict = Rules.Verdict(result, Options().same) end
    verdicts[link] = result
    return result
end

GearCompare.Now = State

-- What the character could wear now, false when it cannot, nil while the game is still loading the item.
function GearCompare.Item(link)
    local now = State()
    if not now then return now end
    local facts = Facts(link, now.primary, C_TooltipInfo.GetHyperlink(link))
    if not facts then
        incomplete = true
        return nil
    end
    if not (facts.hasStats or facts.equipLoc == "INVTYPE_TRINKET") or not Fits(facts, link, now) then return false end
    if (select(5, C_Item.GetItemInfo(link)) or 0) > UnitLevel("player") or not C_PlayerInfo.CanUseItem(facts.itemID) then return false end
    return facts
end

function GearCompare.Same()
    return Options().same
end

function GearCompare.OrderText()
    return Import.Write(CurrentSteps())
end

function GearCompare.OrderIsGuess()
    return CurrentSteps().guess == true
end

local function Mark(link)
    local result = Judge(link)
    if not result then return result end
    if not Options().worse and Rules.IsQuiet(result.verdict, result.percent) then return false end
    return true, Rules.Text(result.verdict, result.percent, Options().style), Look.COLORS[result.verdict]
end

local function JudgeBag(bag, slot)
    if not ns.IsOn(KEY) or not Options().bags or bag < Enum.BagIndex.Backpack or bag > NUM_TOTAL_EQUIPPED_BAG_SLOTS then
        return false
    end
    local link = C_Container.GetContainerItemLink(bag, slot)
    if not link then return false end
    return Mark(link)
end

local function Dress(text, button, caption, color)
    Look.Dress(text, button, caption, color, Options())
end

local mark = {
    Judge = JudgeBag,
    NewMarker = Look.New,
    Dress = Dress,
    corner = { label = "LittleThings: better or worse gear", id = CORNER_ID, priority = 2, corner = "bottom_right" },
}

local function PaintMerchant()
    for _, text in pairs(merchantMarks) do text:Hide() end
    if not ns.IsOn(KEY) or not Options().vendor or not MerchantFrame:IsShown() or MerchantFrame.selectedTab ~= 1 then return end
    for i = 1, MERCHANT_ITEMS_PER_PAGE do
        local button = _G["MerchantItem" .. i .. "ItemButton"]
        local link = button and button:IsShown() and button.hasItem and GetMerchantItemLink(button:GetID())
        if link then
            local on, caption, color = Mark(link)
            if on then
                merchantMarks[button] = merchantMarks[button] or Look.New(button)
                Dress(merchantMarks[button], button, caption, color)
                merchantMarks[button]:Show()
            end
        end
    end
end

local function Repaint()
    queued = false
    PaintMerchant()
    BagMarks.Refresh()
end

local function Forget()
    state = nil
    wipe(verdicts)
    if not queued then
        queued = true
        C_Timer.After(REFRESH_DELAY, function()
            state = nil
            wipe(verdicts)
            Repaint()
        end)
    end
end

local function Changes(result, primary)
    local parts = {}
    local function Add(amount, name)
        if amount ~= 0 and name then
            local color = CreateColor(unpack(Look.COLORS[amount > 0 and "better" or "worse"]))
            parts[#parts + 1] = color:WrapTextInColorCode(string.format("%+d %s", amount, name))
        end
    end
    Add(result.change.primary, _G["SPELL_STAT" .. primary .. "_NAME"])
    for _, stat in ipairs(Rules.STATS) do Add(result.change[stat], StatNames()[stat]) end
    return table.concat(parts, ", ")
end

function GearCompare.Changes(result)
    return Changes(result, select(3, Spec()))
end

local function Headline(result)
    local levels, percent = math.floor(math.abs(result.levels) + 0.5), math.floor(math.abs(result.percent) + 0.5)
    local item = levels == 0 and "same item level"
        or string.format("%d item level%s %s", levels, levels == 1 and "" or "s", result.levels > 0 and "higher" or "lower")
    local stats = percent == 0 and "about the same by stats" or string.format("%d%% %s by stats alone", percent, result.percent > 0 and "better" or "worse")
    local verdict = result.verdict == "unsure" and "not sure, " or result.levels > 0 and "better, " or ""
    return verdict .. (result.levels > 0 and item .. ", " .. stats or stats .. ", " .. item)
end

local function EffectNote(result)
    local where = result.effect > 0 and "This item has" or result.effect < 0 and "The worn piece has" or "Both have"
    return where .. " a special effect that stats cannot rate."
end

-- Items in bags come with a guid and often without a hyperlink. nil for worn gear.
local function TooltipLink(data)
    local guid, link = data and data.guid, data and data.hyperlink
    if issecretvalue(guid) or issecretvalue(link) then return nil end
    if guid and guid ~= "" then
        local location = C_Item.GetItemLocation(guid)
        if location and location:IsEquipmentSlot() then return nil end
        link = C_Item.GetItemLinkByGUID(guid) or link
    end
    return link ~= "" and link or nil
end

local function OnTooltip(tooltip, data)
    if (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) or tooltip:IsForbidden() or not ns.IsOn(KEY) or not Options().tooltip then
        return
    end
    local link = TooltipLink(data)
    if not link then return end

    local result = Judge(link)
    if not result then return end
    tooltip:AddLine("LittleThings: " .. Headline(result), unpack(Look.COLORS[result.verdict]))
    local changes = Changes(result, state and state.primary or select(3, Spec()))
    if changes ~= "" then tooltip:AddLine(changes, 1, 1, 1, true) end
    if result.losesSet then tooltip:AddLine("Takes off a set piece.", unpack(Look.COLORS.caution)) end
    if CurrentSteps().guess then tooltip:AddLine("The stat order is a guess. Set yours in LittleThings.", unpack(Look.COLORS.caution)) end
    if result.anyEffect then tooltip:AddLine(EffectNote(result), unpack(T.muted)) end
    if result.verdict == "unsure" or (result.anyEffect and result.levels == 0) then
        tooltip:AddLine("Simulate before you swap.", unpack(Look.COLORS.caution))
    end
end

local function OnEvent(_, event)
    if not ns.IsOn(KEY) then return end
    if event == "PLAYER_SPECIALIZATION_CHANGED" then GearCompare.OnSpec() end
    if event == "GET_ITEM_INFO_RECEIVED" then
        if not incomplete then return end
        incomplete = false
    elseif event == "PLAYER_REGEN_ENABLED" and not stale then
        return
    end
    Forget()
end

local function Install()
    if installed then return end
    installed = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnTooltip)
    hooksecurefunc("MerchantFrame_UpdateMerchantInfo", PaintMerchant)
    hooksecurefunc("MerchantFrame_UpdateBuybackInfo", PaintMerchant)

    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    events:RegisterEvent("MERCHANT_SHOW")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    events:RegisterUnitEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
    events:SetScript("OnEvent", OnEvent)
end

function GearCompare.Enable()
    Install()
    state = nil
    wipe(verdicts)
    BagMarks.Enable(mark)
    PaintMerchant()
end

function GearCompare.OnSwitch(enabled)
    if enabled then
        GearCompare.Enable()
    elseif installed then
        Repaint()
    end
end

local Preview = { columnMin = 588 }
GearCompare.Preview = Preview
local pane, sample

function Preview.Attach(target)
    pane = target
    pane:SetCaption("Preview: the mark on sample items")
end

function Preview.Refresh()
    if not pane or not pane:IsVisible() then return end
    sample = sample or Look.Sample(pane.stage, Options())
    sample.Paint()
    pane:SetOff(not ns.IsOn(KEY) and "Better or worse gear is off. Turn it on above to see the marks." or nil)
    pane:Fit(sample, sample:GetWidth(), sample:GetHeight())
end

function GearCompare.Sample(parent)
    return Look.Sample(parent, Options())
end

local function Changed()
    Forget()
    Preview.Refresh()
end

local function Option(key, spec)
    spec.default = DEFAULTS[key]
    spec.get = function() return Options()[key] end
    spec.set = function(value)
        Options()[key] = value
        Changed()
    end
    return spec
end

local replaced = {}
local unread = false
local orderPage, viewed

-- The specialization whose order the page shows
local function Viewed()
    return viewed or (Spec())
end

local function ViewedSteps()
    local specID = Viewed()
    return specID and Steps(specID) or {}
end

local function View(specID)
    viewed, unread = specID, false
end

local function ViewCurrent()
    if orderPage then orderPage:Commit() end
    wipe(starts)
    View((Spec()))
end

-- Keeps the order it replaces, for Undo
local function Replace(steps)
    local specID = Viewed()
    if not specID then return end
    local old = ViewedSteps()
    local same = Import.Write(old) == Import.Write(steps)
    if same and Saved(specID) then return end
    if not same then replaced[specID] = old end
    Save(specID, steps)
    Changed()
end

local function Edited()
    local steps = ViewedSteps()
    unread, steps.guess = false, nil
    if Viewed() then Save(Viewed(), steps) end
    Changed()
end

local function ImportText(text)
    local steps = Import.Parse(text, StatNames())
    unread = steps == nil
    if steps then Replace(steps) end
end

local picked
local function CurrentGuide()
    local now, first = Import.Write(ViewedSteps()), nil
    for _, guide in ipairs(Guides(Viewed())) do
        if Import.Write(guide.steps) == now then
            if guide.name == picked then return picked end
            first = first or guide.name
        end
    end
    return first or "own"
end

-- What your stats reach now. They belong to the specialization you play, so another one has nothing to say.
local function Goals()
    local now, ranks = readings or Read(), Rules.Ranks(ViewedSteps())
    local steps, names, lines = ViewedSteps(), StatNames(), {}
    if #steps == 0 then return "Your stats are hidden right now. Open this page out of combat." end
    if Viewed() ~= Spec() then return "" end
    for i, step in ipairs(steps) do
        if step.goal and now then
            local rating = Rules.IsRating(step.goal)
            local have = rating and now.rating[step.stat] or now.percent[step.stat]
            local place = "last"
            for j = #steps, i + 1, -1 do
                if steps[j].stat == step.stat then place = Rules.Ordinal(ranks[j]) end
            end
            lines[#lines + 1] = string.format(rating and "%s is at %d rating: %s." or "%s is at %.1f%%: %s.", names[step.stat], have,
                have >= step.goal and "goal reached, so more of it counts as " .. place or "below the goal, so it counts as " .. Rules.Ordinal(ranks[i]))
        end
    end
    return table.concat(lines, "\n")
end

function GearCompare.OnSpec()
    if not orderPage then return end
    ViewCurrent()
    ns.Window.Refresh()
end

local function SpecTabs()
    local tabs = {}
    for index = 1, C_SpecializationInfo.GetNumSpecializationsForClassID((select(3, UnitClass("player")))) do
        local id, name, _, icon = C_SpecializationInfo.GetSpecializationInfo(index)
        tabs[index] = { value = id, name = name or "", icon = icon or 0 }
    end
    return tabs
end

local function TabText(tab)
    local text = string.format("|T%d:14:14:0:0:64:64:5:59:5:59|t %s", tab.icon, tab.name)
    return tab.value == Spec() and text .. " (now)" or text
end

local function SpecNote(tabs)
    local id, name = Spec()
    if not id then return "Each specialization keeps its own order." end
    if Viewed() == id then return "You play this specialization now. Each one keeps its own order, and the marks follow the one you play." end
    for _, tab in ipairs(tabs) do
        if tab.value == Viewed() then return string.format("You play %s now. This order takes over when you switch to %s.", name, tab.name) end
    end
    return ""
end

function GearCompare.Pages(page)
    orderPage = page
    page.OnOpen = ViewCurrent
    ViewCurrent()

    local best = page:Group("Best gear from what you have")
    best:Button({ label = "Show the list", width = 180, tooltip = "Looks at what you wear, your bags and your bank as one set. /lt best opens it too.",
        onClick = function() ns.BestGear.Toggle() end })
    best:Note("Which pieces to change: item level first, then your stat order, with your set bonus kept. Open your bank once to count what lies there.")

    local order = page:Group("Stat order")
    order:Note({ color = T.gold, text = "Do not follow any order blindly: it is common advice, not an answer for your character. Simulate first. Only a simulation (Raidbots Top Gear, SimulationCraft) shows what is better for you." })
    local tabs = SpecTabs()
    order:Tabs({ options = tabs, width = TABS_W, text = TabText, get = Viewed, set = View, visible = function() return #tabs > 1 end })
    order:Note({ text = function() return SpecNote(tabs) end, visible = function() return #tabs > 1 end })
    order:Note({ text = "This order is a guess: the stats you have most of come first. Pick a ready order, paste a guide's line or set your own.",
        color = Look.COLORS.caution, visible = function() return ViewedSteps().guess == true end })
    order:Dropdown({ label = "Ready order", hint = "Guide orders from the installed addon Class Codex",
        tooltip = "Replaces the order below with a guide's order for the specialization chosen above. Class Codex carries them and updates them; LittleThings only reads them.",
        visible = function() return #Guides(Viewed()) > 0 end,
        options = function()
            local list = { { value = "own", text = "My own order" } }
            for _, guide in ipairs(Guides(Viewed())) do list[#list + 1] = { value = guide.name, text = guide.name } end
            return list
        end,
        get = CurrentGuide,
        set = function(name)
            for _, guide in ipairs(Guides(Viewed())) do
                if guide.name == name then
                    picked = name
                    Replace(guide.steps)
                end
            end
        end })
    order:Input({ label = "Import or share", width = 340, selectAll = true,
        hint = "Paste a guide's line or a Pawn string and press Enter. Copy it to share",
        tooltip = "Reads text such as Haste until 22% > Critical Strike = Mastery > Versatility, in English or your game's language, and Pawn strings with their weights. It replaces the order below.",
        get = function() return Import.Write(ViewedSteps()) end,
        set = ImportText })
    order:Note({ text = "No stat found in that text. The order stays as it was.", color = Look.COLORS.worse, visible = function() return unread end })
    Rows.Add(order, { steps = ViewedSteps, names = StatNames,
        weights = function() return Rules.Weights(ViewedSteps(), Options().top, Options().low) end,
        changed = Edited })
    order:Button({ label = "Add a stat", width = 180, visible = function() return #ViewedSteps() > 0 and #ViewedSteps() < Rules.MAX_STEPS end,
        tooltip = "Adds a place at the end. A stat can stand many times: until a percent or a rating first, later again.",
        onClick = function()
            Rules.AddStep(ViewedSteps(), "vers")
            Edited()
        end })
    order:Note({ text = Goals, visible = function() return Goals() ~= "" end })
    order:Button({ label = "Start over from my stats", width = 180,
        tooltip = "Puts the stats you have most of first.",
        onClick = function()
            local now = Read()
            if now then Replace(GuessedSteps(now.rating)) end
        end })
    order:Button({ label = "Undo", width = 180, visible = function() return replaced[Viewed() or 0] ~= nil end,
        tooltip = "Brings back the order from before the last import, ready order or start over.",
        onClick = function() Replace(replaced[Viewed()]) end })

    local where = page:Group("Where it shows")
    where:Check(Option("vendor", { label = "Vendor", hint = "Marks on gear a vendor sells" }))
    where:Check(Option("bags", { label = "Bags", hint = "Marks in Blizzard's bags and Baganator",
        tooltip = "In Baganator it is the corner widget \"LittleThings: better or worse gear\", bottom right. Move it or turn it off under Icon Corners on the Icons tab of Baganator's settings." }))
    where:Check(Option("tooltip", { label = "Item tooltip", hint = "The percent and what you gain and lose, under any bag addon" }))

    local look = page:Group("Mark")
    look:Dropdown(Option("style", { label = "Shows", options = {
        { value = "percent", text = "Percent" }, { value = "sign", text = "Plus or minus only" } } }))
    look:Check(Option("worse", { label = "Worse and equal gear too", hint = "Off marks only better gear" }))
    look:Dropdown(Option("corner", { label = "Corner", options = {
        { value = "bottomleft", text = "Bottom left" }, { value = "bottomright", text = "Bottom right" },
        { value = "topleft", text = "Top left" }, { value = "topright", text = "Top right" } } }))
    look:Slider(Option("size", { label = "Text size", min = 9, max = 18, hint = "Corner and size are for vendors and Blizzard's bags. Baganator sets its own" }))

    -- The rows show the worth these two sliders give
    local function Shared(spec)
        local set = spec.set
        spec.set = function(value)
            set(value)
            page:Refresh()
        end
        return spec
    end
    local count = page:Group("How it counts")
    count:Note("The percent compares the stats of two items, with your main stat worth 100% per point. It is not damage or healing. Special effects and gems are not counted. Gear of a higher item level always counts as better. A ? means the stats favor lower gear, or an effect at the same item level could change the result: simulate before you swap.")
    count:Slider(Shared(Option("top", { label = "First stat is worth", min = 30, max = 150, step = 5, format = "%d%%",
        hint = "Against one point of your main stat, for places without their own worth" })))
    count:Slider(Shared(Option("low", { label = "Last stat is worth", min = 10, max = 100, step = 5, format = "%d%%",
        hint = "Against the 1st stat. Lower makes the order matter more" })))
    count:Slider(Option("same", { label = "Same if within", min = 1, max = 10, format = "%d%%",
        hint = "Smaller differences show as =" }))
    count:Check(Option("trinkets", { label = "Trinkets", hint = "By stats only, their effects are not counted" }))
end

GearCompare.key = KEY
ns.GearCompare = GearCompare
ns.RegisterModule("GearCompare", GearCompare)
