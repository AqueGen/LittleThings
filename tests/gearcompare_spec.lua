-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

local SECRET = {}

describe("GearCompare", function()
  local ns, items, worn, ratings, haste, specs, mark, tip, timers, onEvent, onTooltip, merchant

  local function link(id) return "|Hitem:" .. id .. "::|h[x]|h" end

  local function add(id, loc, int, stats, extra)
    local item = { loc = loc, classID = 4, subclassID = 1, stats = { ITEM_MOD_INTELLECT_SHORT = int } }
    for key, value in pairs(stats) do item.stats[key] = value end
    for key, value in pairs(extra or {}) do item[key] = value end
    items[link(id)] = item
  end

  before_each(function()
    items, worn, specs, tip, timers = {}, {}, {}, {}, {}
    ratings, haste = { [18] = 1138, [9] = 949, [26] = 846, [29] = 269 }, 28.4
    _G.CR_HASTE_MELEE, _G.CR_CRIT_MELEE, _G.CR_MASTERY, _G.CR_VERSATILITY_DAMAGE_DONE = 18, 9, 26, 29
    _G.STAT_HASTE, _G.STAT_CRITICAL_STRIKE, _G.STAT_MASTERY, _G.STAT_VERSATILITY = "Haste", "Critical Strike", "Mastery", "Versatility"
    _G.SPELL_STAT4_NAME = "Intellect"
    _G.ITEM_SPELL_TRIGGER_ONEQUIP, _G.ITEM_SPELL_TRIGGER_ONUSE = "Equip:", "Use:"
    _G.issecretvalue = function(value) return value == SECRET end
    _G.GetCombatRating = function(id) return ratings[id] end
    _G.GetCombatRatingBonus = function(id) return ratings[id] / 50 end
    _G.GetCombatRatingBonusForCombatRatingValue = function(_, value) return value / 50 end
    _G.GetHaste = function() return haste end
    _G.GetCritChance = function() return 27 end
    _G.GetRangedCritChance = function() return 27 end
    _G.GetSpellCritChance = function() return 27 end
    _G.GetMasteryEffect = function() return 45, 1.5 end
    _G.GetVersatilityBonus = function() return 0 end
    _G.GetInventoryItemLink = function(_, slot) return worn[slot] end
    _G.UnitClass = function() return "Warlock", "WARLOCK", 9 end
    _G.tContains = function(list, value)
      for _, v in ipairs(list) do if v == value then return true end end
      return false
    end
    _G.wipe = function(t) for k in pairs(t) do t[k] = nil end end
    _G.C_SpecializationInfo = {
      GetSpecialization = function() return 2 end,
      GetSpecializationInfo = function() return 266, "Demonology", "", 1, "DAMAGER", 4 end,
    }
    _G.C_Item = {
      GetItemInfo = function(l)
        local item = items[l]
        if not item or item.loading then return nil end
        return "x", l, 4, 380, 1, "", "", 1, item.loc, 1, 1, item.classID, item.subclassID, 1, 1, item.setID
      end,
      GetItemInfoInstant = function(l) return tonumber(l:match("item:(%d+)")) end,
      GetItemUniquenessByID = function() return false end,
      GetItemStats = function(l) return items[l].stats end,
      GetDetailedItemLevelInfo = function(l) return items[l].level or 300 end,
      GetItemSpecInfo = function(l) return specs[l] end,
      IsEquippableItem = function() return true end,
      GetItemLocation = function() end,
    }
    local bag = {}
    _G.C_Container = { GetContainerItemLink = function(_, slot) return bag[slot] end }
    _G.Bag = bag
    _G.C_TooltipInfo = { GetInventoryItem = function() return { lines = { { leftText = "Equip: sometimes more" } } } end,
      GetHyperlink = function(l) return { lines = { { leftText = items[l].effect and "Equip: sometimes more" or "x" } } } end }
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.Enum = { BagIndex = { Backpack = 0 }, ItemClass = { Armor = 4 }, TooltipDataType = { Item = 0 } }
    _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
    _G.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) onTooltip = fn end }
    _G.GameTooltip = { IsForbidden = function() return false end, AddLine = function(_, text) tip[#tip + 1] = text end }
    _G.CreateColor = function() return { WrapTextInColorCode = function(_, text) return text end } end
    _G.NumberFontNormal = { GetFont = function() return "font", 14, "OUTLINE" end }
    _G.MERCHANT_ITEMS_PER_PAGE = 2
    _G.MerchantFrame = Frames.new()
    MerchantFrame.selectedTab = 1
    merchant = {}
    for i = 1, 2 do
      local button = Frames.new()
      button.hasItem = true
      function button:GetID() return i end
      function button:CreateFontString()
        self.caption = Frames.new(self)
        return self.caption
      end
      _G["MerchantItem" .. i .. "ItemButton"] = button
      merchant[i] = button
    end
    _G.GetMerchantItemLink = function(i) return merchant[i].link end
    _G.hooksecurefunc = function() end
    _G.CreateFrame = function()
      local f = Frames.new()
      function f:SetScript(_, fn) onEvent = fn end
      return f
    end

    ns = { db = { gearCompare = true }, Widgets = { THEME = { muted = { 1, 1, 1 } } },
      IsOn = function(key) return ns.db[key] == true end,
      RegisterModule = function() end,
      ApplyDefaults = function(target, defaults)
        for key, value in pairs(defaults) do if target[key] == nil then target[key] = value end end
      end,
      GearCompareRows = {},
      BagMarks = { Enable = function(m) mark = m end, Refresh = function() end } }
    for _, name in ipairs({ "GearCompareRules", "GearCompareImport", "GearComparePreview", "GearCompare" }) do
      assert(loadfile("Modules/GearCompare/" .. name .. ".lua"))("LittleThings", ns)
    end

    add(1, "INVTYPE_WAIST", 217, { ITEM_MOD_CRIT_RATING_SHORT = 52, ITEM_MOD_MASTERY_RATING_SHORT = 127 })
    add(2, "INVTYPE_WAIST", 217, { ITEM_MOD_HASTE_RATING_SHORT = 70, ITEM_MOD_VERSATILITY = 108 })
    worn[6] = link(1)
    ns.db.gearCompareSteps = { [266] = { { stat = "haste", goal = 22 }, { stat = "crit" }, { stat = "mastery" }, { stat = "haste" }, { stat = "vers" } } }
  end)

  local function judge(l)
    _G.Bag[1] = l
    return mark.Judge(0, 1)
  end

  it("marks the haste belt worse above the haste goal and better below it", function()
    ns.GearCompare.Enable()
    local on, text = judge(link(2))
    assert.is_true(on)
    assert.equals("-", text:sub(1, 1))

    haste = 5
    items[link(2)].stats.ITEM_MOD_HASTE_RATING_SHORT, items[link(2)].stats.ITEM_MOD_VERSATILITY = 178, 0
    onEvent(nil, "PLAYER_EQUIPMENT_CHANGED")
    on, text = judge(link(2))
    assert.equals("?", text)
    items[link(2)].effect = true
    onEvent(nil, "PLAYER_EQUIPMENT_CHANGED")
    on, text = judge(link(2))
    assert.equals("+", text:sub(1, 1))
  end)

  it("says why gear of a lower item level is no upgrade", function()
    haste = 5
    items[link(2)].stats.ITEM_MOD_HASTE_RATING_SHORT, items[link(2)].stats.ITEM_MOD_VERSATILITY = 178, 0
    items[link(2)].level = 280
    ns.GearCompare.Enable()
    onTooltip(GameTooltip, { hyperlink = link(2), lines = {} })
    assert.is_truthy(tip[1]:find("not sure, %d+%% better by stats alone, 20 item levels lower"))
    assert.equals("The worn piece has a special effect that stats cannot rate.", tip[3])
    assert.equals("Simulate before you swap.", tip[4])
  end)

  it("marks vendor items and clears them on the buyback tab", function()
    merchant[1].link, merchant[2].link = link(2), "|Hcurrency:5|h[x]|h"
    ns.GearCompare.Enable()
    assert.is_true(merchant[1].caption.shown)
    assert.is_nil(merchant[2].caption)
    MerchantFrame.selectedTab = 2
    ns.GearCompare.OnSwitch(false)
    assert.is_false(merchant[1].caption.shown)
  end)

  it("says nothing about gear the player would not wear", function()
    ns.GearCompare.Enable()
    add(3, "INVTYPE_WAIST", 217, {}, { subclassID = 4 })
    add(4, "INVTYPE_WAIST", nil, { ITEM_MOD_AGILITY_SHORT = 300 })
    add(5, "INVTYPE_TRINKET", 300, {}, { subclassID = 0 })
    add(6, "INVTYPE_FINGER", nil, { ITEM_MOD_CRIT_RATING_SHORT = 90 }, { subclassID = 0 })
    specs[link(6)] = { 65 }
    for id = 3, 6 do assert.is_false(judge(link(id))) end
  end)

  it("answers nil while an item loads and repaints once it has", function()
    ns.GearCompare.Enable()
    items[link(2)].loading = true
    assert.is_nil(judge(link(2)))
    items[link(2)].loading = nil
    onEvent(nil, "GET_ITEM_INFO_RECEIVED")
    assert.equals(1, #timers)
    assert.is_true((judge(link(2))))
  end)

  it("keeps the last readable stats in combat and gives up without any", function()
    ns.GearCompare.Enable()
    ratings[18] = SECRET
    assert.is_false(judge(link(2)))
    ratings[18] = 1138
    onEvent(nil, "PLAYER_EQUIPMENT_CHANGED")
    assert.is_true((judge(link(2))))
    ratings[18] = SECRET
    onEvent(nil, "PLAYER_EQUIPMENT_CHANGED")
    assert.is_true((judge(link(2))))
  end)

  it("hides worse gear on request and explains the verdict in the tooltip", function()
    ns.GearCompare.Enable()
    onTooltip(GameTooltip, { hyperlink = link(2), lines = {} })
    assert.is_truthy(tip[1]:find("worse by stats alone, same item level", 1, true))
    assert.equals("+70 Haste, -52 Critical Strike, -127 Mastery, +108 Versatility", tip[2])
    assert.equals("The worn piece has a special effect that stats cannot rate.", tip[3])
    ns.db.gearCompareOptions.worse = false
    assert.is_false(judge(link(2)))
  end)

  it("explains bag items, which come with a guid and no hyperlink, and skips worn gear", function()
    ns.GearCompare.Enable()
    local equipped = false
    C_Item.GetItemLinkByGUID = function(guid) return guid == "Item-1" and link(2) or nil end
    C_Item.GetItemLocation = function() return { IsEquipmentSlot = function() return equipped end } end
    onTooltip(GameTooltip, { guid = "Item-1", lines = {} })
    assert.is_truthy(tip[1]:find("worse by stats alone, same item level", 1, true))
    local lines = #tip

    equipped = true
    onTooltip(GameTooltip, { guid = "Item-1", hyperlink = link(2), lines = {} })
    onTooltip(GameTooltip, { guid = SECRET, hyperlink = link(2), lines = {} })
    onTooltip(GameTooltip, { guid = "", hyperlink = "", lines = {} })
    assert.equals(lines, #tip)
  end)

  it("starts a new specialization from the player's own ratings", function()
    ns.db.gearCompareSteps = nil
    ns.GearCompare.Enable()
    judge(link(2))
    assert.equals("haste", ns.db.gearCompareSteps[266][1].stat)
    assert.equals("vers", ns.db.gearCompareSteps[266][4].stat)
    onTooltip(GameTooltip, { hyperlink = link(2), lines = {} })
    assert.equals("The stat order is a guess. Set yours in LittleThings.", tip[3])
  end)

  it("starts from a Class Codex guide when there is one", function()
    ns.db.gearCompareSteps = nil
    ns.GearCompareImport.Guides = function() return { { name = "x", steps = { { stat = "haste", goal = 22 }, { stat = "crit" } } } } end
    ns.GearCompare.Enable()
    judge(link(2))
    assert.equals(22, ns.db.gearCompareSteps[266][1].goal)
    assert.is_nil(ns.db.gearCompareSteps[266].guess)
  end)

  describe("page", function()
    local active, page, controls, refreshed, commits
    local SPECS = { { 265, "Affliction" }, { 266, "Demonology" }, { 267, "Destruction" } }

    before_each(function()
      active, controls, refreshed, commits = 2, {}, 0, 0
      C_SpecializationInfo.GetSpecialization = function() return active end
      C_SpecializationInfo.GetSpecializationInfo = function(index) return SPECS[index][1], SPECS[index][2], "", 1, "DAMAGER", 4 end
      C_SpecializationInfo.GetNumSpecializationsForClassID = function() return 3 end
      ns.Window = { Refresh = function() refreshed = refreshed + 1 end }
      ns.GearCompareRows.Add = function(_, spec) controls.rows = spec end
      local group = setmetatable({}, { __index = function(_, kind)
        return function(_, spec) controls[type(spec) == "table" and spec.label or kind] = spec end
      end })
      page = { Group = function() return group end, Commit = function() commits = commits + 1 end }
      ns.GearCompare.Enable()
      ns.GearCompare.Pages(page)
      page.OnOpen()
    end)

    it("opens on the played specialization and edits the chosen one only", function()
      local own = ns.db.gearCompareSteps[266]
      assert.equals(266, controls.Tabs.get())
      local function Texts()
        local texts = {}
        for i, tab in ipairs(controls.Tabs.options) do texts[i] = controls.Tabs.text(tab):gsub("^|T.-|t ", "") end
        return texts
      end
      assert.same({ "Affliction", "Demonology (now)", "Destruction" }, Texts())
      controls.Tabs.set(265)
      assert.same({ "Affliction", "Demonology (now)", "Destruction" }, Texts())
      controls["Import or share"].set("Mastery > Crit > Haste > Versatility")
      assert.equals("mastery", ns.db.gearCompareSteps[265][1].stat)
      assert.equals("mastery", controls.rows.steps()[1].stat)
      assert.equals(own, ns.db.gearCompareSteps[266])
      assert.equals("Haste until 22% > Critical Strike > Mastery > Haste > Versatility", ns.GearCompare.OrderText())
      page.OnOpen()
      assert.equals(266, controls.Tabs.get())
      assert.equals(own, controls.rows.steps())
    end)

    it("undoes the order of the chosen specialization", function()
      controls.Tabs.set(265)
      local before = controls["Import or share"].get()
      controls["Import or share"].set("Mastery > Crit > Haste > Versatility")
      controls.Tabs.set(267)
      assert.is_false(controls.Undo.visible())
      controls.Tabs.set(265)
      controls.Undo.onClick()
      assert.equals(before, controls["Import or share"].get())
    end)

    local function editFirst()
      local row = controls.rows
      row.steps()[1].goal = 30
      row.changed()
    end

    it("only shows the start order of an unsaved specialization until something is edited", function()
      controls.Tabs.set(265)
      assert.equals(4, #controls.rows.steps())
      assert.is_true(controls.rows.steps().guess)
      controls.Tabs.set(267)
      assert.is_nil(ns.db.gearCompareSteps[265])
      assert.is_nil(ns.db.gearCompareSteps[267])
    end)

    it("saves the first row edit under the specialization on the page", function()
      controls.Tabs.set(265)
      editFirst()
      controls.Tabs.set(267)
      page.OnOpen()
      assert.equals(30, ns.db.gearCompareSteps[265][1].goal)
      assert.is_nil(ns.db.gearCompareSteps[265].guess)
      assert.is_nil(ns.db.gearCompareSteps[267])
      assert.equals(22, ns.db.gearCompareSteps[266][1].goal)
      controls.Tabs.set(265)
      assert.equals(30, controls.rows.steps()[1].goal)
    end)

    it("saves a Class Codex start order on the first edit, and when it is picked or pasted as it is", function()
      ns.GearCompareImport.Guides = function()
        return { { name = "Icy Veins: general", steps = { { stat = "haste", goal = 22 }, { stat = "crit" } } } }
      end
      controls.Tabs.set(265)
      assert.equals("Icy Veins: general", controls["Ready order"].get())
      editFirst()
      assert.same({ { stat = "haste", goal = 30 }, { stat = "crit" } }, ns.db.gearCompareSteps[265])
      controls.Tabs.set(267)
      controls["Ready order"].set("Icy Veins: general")
      assert.equals(22, ns.db.gearCompareSteps[267][1].goal)
      ns.db.gearCompareSteps[267] = nil
      controls["Import or share"].set("Haste until 22% > Crit")
      assert.equals(22, ns.db.gearCompareSteps[267][1].goal)
      assert.is_false(controls.Undo.visible())
    end)

    it("follows a change of specialization while it is open", function()
      controls.Tabs.set(267)
      commits, active = 0, 1
      onEvent(nil, "PLAYER_SPECIALIZATION_CHANGED")
      assert.equals(265, controls.Tabs.get())
      assert.same({ 1, 1 }, { commits, refreshed })
    end)
  end)

  it("shrinks a mark that is wider than the icon", function()
    local text, button, size = Frames.new(), Frames.new(), nil
    function button:GetWidth() return 37 end
    function text:SetFont(_, value) size = value end
    function text:GetStringWidth() return 70 end
    ns.GearCompareLook.Dress(text, button, "+24%!", { 1, 1, 1 }, { corner = "bottomleft", size = 18 })
    assert.equals(9, size)
  end)
end)
