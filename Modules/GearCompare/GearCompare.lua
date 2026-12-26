-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns.GearCompareRules
local Look = ns.GearCompareLook
local BagMarks = ns.BagMarks
local T = ns.Widgets.THEME

local GearCompare = {}

local KEY = "gearCompare"
local REFRESH_DELAY = 0.3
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

local function StatName(stat)
    return ({ haste = STAT_HASTE, crit = STAT_CRITICAL_STRIKE, mastery = STAT_MASTERY, vers = STAT_VERSATILITY })[stat]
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

local function Steps(specID)
    ns.db.gearCompareSteps = ns.db.gearCompareSteps or {}
    local saved = ns.db.gearCompareSteps
    if not saved[specID] then
        local now = readings or Read()
        if not now then return nil end
        saved[specID] = Rules.StartingSteps(now.rating)
    end
    return saved[specID]
end

-- nil while the game is still loading the item
local function Facts(link, primary)
    local _, _, _, _, _, _, _, _, equipLoc, _, _, classID, subclassID, _, _, setID = C_Item.GetItemInfo(link)
    if not equipLoc then return nil end
    local stats = C_Item.GetItemStats(link) or {}
    local facts = { itemID = C_Item.GetItemInfoInstant(link), equipLoc = equipLoc, classID = classID, subclassID = subclassID,
        setID = setID, twoHand = Rules.IsTwoHand(equipLoc, subclassID), primary = stats[PRIMARY[primary]] or 0 }
    local total = facts.primary
    for stat, key in pairs(ITEM_STAT) do
        facts[stat] = stats[key] or 0
        total = total + facts[stat]
    end
    facts.hasStats = total > 0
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

    local worn, complete = {}, true
    for _, slot in ipairs(Rules.WORN_SLOTS) do
        local link = GetInventoryItemLink("player", slot)
        if link then
            worn[slot] = Facts(link, primary)
            complete = complete and worn[slot] ~= nil
        end
    end
    if not complete then
        incomplete = true
        return nil
    end

    local steps = {}
    for i, step in ipairs(saved) do
        steps[i] = { stat = step.stat,
            ceiling = Rules.Ceiling(step.goal, now.rating[step.stat], now.percent[step.stat], now.perPoint[step.stat]) }
    end
    state = { specID = specID, primary = primary, worn = worn, ratings = now.rating, steps = steps,
        weights = Rules.Weights(#steps, Options().top, Options().low) }
    return state
end

local function Fits(facts, link, now)
    if not facts.hasStats or facts.otherPrimary or not Rules.CanJudge(facts.equipLoc) then return false end
    if facts.equipLoc == "INVTYPE_TRINKET" and not Options().trinkets then return false end
    if facts.classID == Enum.ItemClass.Armor and facts.equipLoc ~= "INVTYPE_CLOAK"
        and facts.subclassID >= 1 and facts.subclassID <= 4 and facts.subclassID ~= CLASS_ARMOR[select(2, UnitClass("player"))] then
        return false
    end
    local specs = C_Item.GetItemSpecInfo(link)
    return not specs or #specs == 0 or tContains(specs, now.specID)
end

-- The comparison, false when there is nothing to say, nil while the game is still loading.
local function Judge(link)
    if not link:find("|Hitem:", 1, true) or not C_Item.IsEquippableItem(link) then return false end
    if verdicts[link] ~= nil then return verdicts[link] end
    local now = State()
    if not now then return now end
    local facts = Facts(link, now.primary)
    if not facts then
        incomplete = true
        return nil
    end
    local result = Fits(facts, link, now) and Rules.Compare(facts, now.worn, now.ratings, now.steps, now.weights) or false
    if result then result.verdict = Rules.Verdict(result, Options().same) end
    verdicts[link] = result
    return result
end

local function Mark(link)
    local result = Judge(link)
    if not result then return result end
    if not Options().worse and (result.verdict == "worse" or result.verdict == "same") then return false end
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

local function Changes(result, primary)
    local parts = {}
    local function Add(amount, name)
        if amount ~= 0 and name then
            local color = CreateColor(unpack(Look.COLORS[amount > 0 and "better" or "worse"]))
            parts[#parts + 1] = color:WrapTextInColorCode(string.format("%+d %s", amount, name))
        end
    end
    Add(result.change.primary, _G["SPELL_STAT" .. primary .. "_NAME"])
    for _, stat in ipairs(Rules.STATS) do Add(result.change[stat], StatName(stat)) end
    return table.concat(parts, ", ")
end

local function Headline(result)
    if result.verdict == "same" then return "About the same as what you wear" end
    return string.format("%d%% %s than what you wear", math.floor(math.abs(result.percent) + 0.5), result.percent > 0 and "better" or "worse")
end

local function OnTooltip(tooltip, data)
    if (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) or tooltip:IsForbidden() or not ns.IsOn(KEY) or not Options().tooltip then
        return
    end
    local link, guid = data and data.hyperlink, data and data.guid
    if not link or issecretvalue(link) or issecretvalue(guid) then return end
    local location = guid and C_Item.GetItemLocation(guid)
    if location and location:IsEquipmentSlot() then return end

    local result = Judge(link)
    if not result then return end
    tooltip:AddLine("LittleThings: " .. Headline(result), unpack(Look.COLORS[result.verdict]))
    local changes = Changes(result, state and state.primary or select(3, Spec()))
    if changes ~= "" then tooltip:AddLine(changes, 1, 1, 1, true) end
    if result.losesSet then tooltip:AddLine("Takes off a set piece.", unpack(Look.COLORS.caution)) end

    local effect = HasEffect(data.lines)
    for _, slot in ipairs(result.slots) do
        local worn = not effect and C_TooltipInfo.GetInventoryItem("player", slot)
        effect = effect or (worn and HasEffect(worn.lines)) or false
    end
    if effect then tooltip:AddLine("Special effects are not counted.", unpack(T.muted)) end
end

local function OnEvent(_, event)
    if not ns.IsOn(KEY) then return end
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

local Preview = { columnMin = 520 }
GearCompare.Preview = Preview
local pane, sample

function Preview.Attach(target)
    pane = target
    pane:SetCaption("Preview: the mark on four sample items")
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

local function CurrentSteps()
    local specID = Spec()
    return specID and Steps(specID) or {}
end

local PLACES = { "1st", "2nd", "3rd", "4th", "5th", "6th" }

local function NextPlace(steps, index)
    for i = index + 1, #steps do
        if steps[i].stat == steps[index].stat then return PLACES[i] end
    end
    return "last"
end

local function Summary()
    local _, name = Spec()
    local steps = CurrentSteps()
    if #steps == 0 then return "Your stats are hidden right now. Open this page out of combat." end
    local words, reached = {}, {}
    local now = readings or Read()
    for i, step in ipairs(steps) do
        words[i] = StatName(step.stat) .. (step.goal and string.format(" until %g%%", step.goal) or "")
        if step.goal and now then
            reached[#reached + 1] = string.format("%s is at %.1f%%: %s.", StatName(step.stat), now.percent[step.stat],
                now.percent[step.stat] >= step.goal and "goal reached, so more of it counts as " .. NextPlace(steps, i) or "below the goal, so it counts as " .. PLACES[i])
        end
    end
    return string.format("%s: %s. %s", name, table.concat(words, " > "), table.concat(reached, " "))
end

local function StepSpec(index)
    local function Step() return CurrentSteps()[index] end
    return {
        label = PLACES[index],
        tooltip = "The stat at this place of your guide's list. The same stat can stand twice: first until a percent, later without one. None removes the place.",
        visible = function() return index <= #CurrentSteps() + 1 end,
        options = function()
            local list = { { value = "none", text = "None" } }
            for _, stat in ipairs(Rules.STATS) do list[#list + 1] = { value = stat, text = StatName(stat) } end
            return list
        end,
        get = function() return Step() and Step().stat or "none" end,
        set = function(value)
            Rules.SetStep(CurrentSteps(), index, value ~= "none" and value or nil)
            Changed()
        end,
        side = {
            label = "Until",
            before = "until",
            after = "%",
            width = 44,
            tooltip = "The percent on your character sheet at which this stat stops counting at this place. Empty means no limit.",
            visible = function() return Step() ~= nil end,
            get = function() return Step() and Step().goal end,
            set = function(text)
                if Step() then Step().goal = Rules.Goal(text) end
                Changed()
            end,
        },
    }
end

function GearCompare.Pages(page)
    local order = page:Group("Stat order")
    order:Note("Copy the order from your class guide. A stat can stand twice: first until a percent, later without one. Each specialization keeps its own order.")
    for index = 1, Rules.MAX_STEPS do order:Dropdown(StepSpec(index)) end
    order:Note({ text = Summary })
    order:Button({ label = "Start over from my stats", width = 180,
        tooltip = "Drops this specialization's order and puts the stats you have most of first.",
        onClick = function()
            local specID = Spec()
            if specID and Read() then
                ns.db.gearCompareSteps[specID] = nil
                Changed()
            end
        end })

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

    local count = page:Group("How it counts")
    count:Note("The percent compares the stats of two items, with your main stat worth 100% per point. It is not damage or healing: a simulation is more exact. Item effects and gems are not counted.")
    count:Slider(Option("top", { label = "First stat is worth", min = 30, max = 150, step = 5, format = "%d%%",
        hint = "One point of the 1st stat against one of your main stat" }))
    count:Slider(Option("low", { label = "Last stat is worth", min = 10, max = 100, step = 5, format = "%d%%",
        hint = "Against the 1st stat. Lower makes the order matter more" }))
    count:Slider(Option("same", { label = "Same if within", min = 1, max = 10, format = "%d%%",
        hint = "Smaller differences show as =" }))
    count:Check(Option("trinkets", { label = "Trinkets", hint = "By stats only, their effects are not counted" }))
end

GearCompare.key = KEY
ns.GearCompare = GearCompare
ns.RegisterModule("GearCompare", GearCompare)
