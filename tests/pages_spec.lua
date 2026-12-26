-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Addon = dofile("tests/addon.lua")
local Frames = dofile("tests/frames.lua")

local function allOff(db)
  for _, key in ipairs({ "damageMeter", "characterPanel", "groupFinder", "journalLoot", "performance", "groupLeader", "saveIndicator",
    "partySolo", "groupChat", "raidMarkers", "partyCalls", "leaveGuard", "battleResGuard", "setSlots", "gearCompare", "reminders", "bagGear" }) do
    db[key] = false
  end
  return db
end

local OLD = {
  specRowLayout = { corner = "gone", x = 3, y = 4, header = "sideways", size = 30 },
  saveIndicatorRow = { point = "TOP", relativePoint = "TOP", x = 11, y = 12 },
  partyCallOptions = { grow = "diagonal", wrap = "down", click = "shout", calls = { unknown = { label = "Old" }, lust = { mark = 40, combat = "later" } }, order = { "unknown", "lust" } },
  journalLootOptions = { corner = "gone" },
  applicantPanel = { side = "above", x = 5 },
  applicantSortOptions = { by = "name" },
  raidMarkerPanel = { order = { 9, 0, 3 }, manaText = "all" },
  gearCompareOptions = { style = "word", corner = "middle" },
  gearCompareSteps = { [65] = { { stat = "haste" } } },
  battleResGuardRoles = { TANK = false },
  strata = "NOWHERE",
}

local function changed(before, after, path, list)
  for key, value in pairs(before) do
    local where = path .. "." .. tostring(key)
    if type(value) == "table" and type(after[key]) == "table" then
      changed(value, after[key], where, list)
    elseif after[key] ~= value then
      list[#list + 1] = where
    end
  end
  return list
end

describe("settings pages of modules that are off", function()
  local addon

  after_each(function() if addon then addon.unload() end end)

  local function openAll()
    for _, row in ipairs(addon.ns.MODULES) do addon.ns.Window.Show(row.parent or row.key) end
  end

  for name, profile in pairs({ fresh = {}, partial = { battleResGuardRoles = { TANK = false }, partyCallOptions = { scale = 1.5 } }, old = OLD }) do
    it("change no saved value on a " .. name .. " profile", function()
      addon = Addon.load(allOff(Addon.copy(profile)), {})
      local before, charBefore = Addon.copy(addon.db), Addon.copy(addon.charDb)
      openAll()
      openAll()
      assert.same({}, addon.errors)
      assert.same({}, changed(before, addon.db, "db", {}))
      assert.same({}, changed(charBefore, addon.charDb, "char", {}))
      assert.is_nil(addon.db.window)
      if not profile.gearCompareSteps then assert.is_nil(addon.db.gearCompareSteps) end
      assert.same({}, addon.popups)
      assert.same({}, addon.cvars)
    end)
  end
end)

describe("a locked page", function()
  local addon, page, group, writes, on, own

  before_each(function()
    addon = Addon.load({}, {})
    writes, on, own = {}, true, true
    page = addon.ns.Widgets.NewPage(CreateFrame("Frame"))
    page.enabled = function() return on end
    group = page:Group("Group")
  end)
  after_each(function() if addon then addon.unload() end end)

  local LOCKS = {
    ["its module off"] = function() on = false end,
    ["its own condition off"] = function() own = false end,
    combat = function() addon.combat = true end,
  }

  local function spec(extra)
    local out = { label = "Row", reload = true, combatLocked = true, enabled = function() return own end,
      get = function() return 5 end, set = function(value) writes[#writes + 1] = value end }
    for k, v in pairs(extra or {}) do out[k] = v end
    return out
  end
  local function last(kind)
    local found = addon.frames.find(kind)
    return found[#found]
  end
  local function click(f) f.scripts.OnClick(f) end

  local CONTROLS = {
    check = function()
      group:Check(spec())
      local box = last("CheckButton")
      return function() click(box) end
    end,
    ["check grid"] = function()
      group:CheckGrid({ spec() }, 1, 100)
      local box = last("CheckButton")
      return function() click(box) end
    end,
    slider = function()
      local made
      local real = LibStub("LibVelvet-1.0").Slider
      LibStub("LibVelvet-1.0").Slider = function(...) made = real(...) return made end
      group:Slider(spec({ min = 1, max = 9 }))
      LibStub("LibVelvet-1.0").Slider = real
      return function() made.onChange(7) end
    end,
    dropdown = function()
      local made
      local real = LibStub("LibVelvet-1.0").Dropdown
      LibStub("LibVelvet-1.0").Dropdown = function(...) made = real(...) return made end
      group:Dropdown(spec({ options = { { value = 5, text = "Five" }, { value = 6, text = "Six" } } }))
      LibStub("LibVelvet-1.0").Dropdown = real
      return function()
        made:Select(6)
        return made.onSelect(6)
      end
    end,
    input = function()
      group:Input(spec())
      local box = last("EditBox")
      return function()
        box:SetText("8")
        box.scripts.OnEnterPressed(box)
      end
    end,
    button = function()
      group:Button(spec({ onClick = function() writes[#writes + 1] = "click" end }))
      local button = last("Button")
      return function() click(button) end
    end,
    ["list arrow"] = function()
      group:List(spec({ items = function() return { { id = 1, text = "One" }, { id = 2, text = "Two" } } end,
        selected = function() return 1 end, select = function() end, move = function(id) writes[#writes + 1] = id end }))
      page:Refresh()
      local buttons = addon.frames.find("Button")
      return function() click(buttons[#buttons]) end
    end,
  }

  for control, build in pairs(CONTROLS) do
    it("lets a " .. control .. " write while nothing locks it", function()
      local use = build()
      page:Refresh()
      use()
      assert.equals(1, #writes)
    end)
    for name, lock in pairs(LOCKS) do
      it("keeps a " .. control .. " from writing with " .. name, function()
        local use = build()
        page:Refresh()
        lock()
        use()
        assert.same({}, writes)
        assert.same({}, addon.popups)
      end)
    end
  end

  it("drops a half-typed text and shows the saved one again", function()
    group:Input(spec())
    local box = last("EditBox")
    function box:ClearFocus()
      self.focused = false
      self.scripts.OnEditFocusLost(self)
    end
    page:Refresh()
    box.scripts.OnEditFocusGained(box)
    box.focused, box.text = true, "77"
    addon.combat = true
    page:Refresh()
    assert.same({}, writes)
    assert.is_false(box.focused)
    assert.equals("5", tostring(box.text))
  end)

  it("keeps the choice in a list live", function()
    local selected
    group:List({ items = function() return { { id = 1, text = "One" }, { id = 2, text = "Two" } } end,
      selected = function() return selected end, select = function(id) selected = id end })
    page:Refresh()
    on = false
    page:Refresh()
    local rows = addon.frames.find("Button")
    click(rows[#rows])
    assert.equals(2, selected)
  end)

  it("shows what the game uses for an unknown saved choice and saves nothing", function()
    group:Dropdown(spec({ get = function() return "gone" end, default = 6, options = { { value = 5, text = "Five" }, { value = 6, text = "Six" } } }))
    group:Dropdown(spec({ label = "Step", get = function() return 9 end, default = 6, unknown = "Skipped", options = { { value = 6, text = "Six" } } }))
    page:Refresh()
    assert.is_not_nil(addon.frames.text("Six"))
    assert.is_not_nil(addon.frames.text("Skipped"))
    assert.same({}, writes)
  end)
end)

describe("Window.Show", function()
  local addon

  after_each(function() if addon then addon.unload() end end)

  it("makes the position table only when the window is moved", function()
    addon = Addon.load({}, {})
    addon.ns.Window.Show("groupFinder")
    assert.is_nil(addon.db.window)
    for _, f in ipairs(addon.frames.all) do
      if f.scripts.OnDragStop and f.parentFrame and f.parentFrame.name == "LittleThingsSettings" then f.scripts.OnDragStop(f) end
    end
    assert.is_table(addon.db.window)
  end)

  it("names the switch of a page Enable and keeps the name of a tool", function()
    addon = Addon.load({}, {})
    addon.ns.Window.Show("groupFinder")
    assert.is_not_nil(addon.frames.text("Enable"))
    assert.is_not_nil(addon.frames.text("Group keystones"))
  end)
end)

describe("the menu", function()
  local addon

  after_each(function() if addon then addon.unload() end end)

  it("lists the modules under plain headings, with one shared entry", function()
    addon = Addon.load({}, {})
    local ns = addon.ns
    local list = {}
    for _, group in ipairs(ns.MenuModel.Build(ns.MODULES, ns.IsOn, function(key)
      for _, module in ipairs(ns.ModulesFor(key)) do if module.Pages or module.Preview then return true end end
    end)) do
      for _, entry in ipairs(group.entries) do list[#list + 1] = group.title .. ": " .. entry.label end
    end
    assert.same({ "Party and raid: Group finder", "Party and raid: Raid marker panel", "Party and raid: Party calls",
      "Party and raid: Ask before leaving", "Party and raid: Frames and chat", "Combat: Save indicator", "Combat: Battle res guard",
      "Combat: Damage meter", "Character and loot: Character panel", "Character and loot: Equipment set slots",
      "Character and loot: Journal loot", "Character and loot: Better or worse gear", "Character and loot: Do not forget",
      "Character and loot: Gear in bags", "System: Performance" }, list)
  end)
end)

describe("the signature", function()
  local addon

  before_each(function() addon = Addon.load({ groupFinder = false }, {}) end)
  after_each(function() addon.unload() end)

  it("stays in the bottom left corner, under the last menu entry in the smallest window", function()
    addon.ns.Window.Show()
    local signature
    for _, f in ipairs(addon.frames.find("FontString")) do
      if type(f.text) == "string" and f.text:find("in Ukraine") then signature = f end
    end
    local place = Frames.point(signature, "BOTTOMLEFT")
    assert.equals(signature.parentFrame, place[2])
    assert.is_not_nil(Frames.point(signature.parentFrame, "BOTTOMLEFT"))
    local lowest = 0
    for _, f in ipairs(addon.frames.find("Button")) do
      local top = f.parentFrame == signature.parentFrame and Frames.point(f, "TOPLEFT")
      if top then lowest = math.max(lowest, f:GetHeight() - top[5]) end
    end
    local TITLE_H, MIN_H, LINE = 28, 560, 14
    assert.is_true(lowest > 0)
    assert.is_true(lowest <= MIN_H - TITLE_H - place[5] - LINE)
  end)
end)
