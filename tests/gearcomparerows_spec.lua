-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

describe("gear compare rows", function()
  local ns, frames, page, steps, changes

  before_each(function()
    frames = Frames.tracker()
    _G.CreateFrame = frames.CreateFrame
    _G.InCombatLockdown = function() return false end
    _G.GameTooltip_Hide = function() end
    Frames.loadVelvet()
    ns = {}
    for _, path in ipairs({ "UI/WidgetRules.lua", "UI/Widgets.lua", "Modules/GearCompare/GearCompareRules.lua", "Modules/GearCompare/GearCompareRows.lua" }) do
      assert(loadfile(path))("LittleThings", ns)
    end
    steps, changes = { { stat = "haste", goal = 22 }, { stat = "crit" }, { stat = "vers", worth = 40 } }, 0
    page = ns.Widgets.NewPage(Frames.new())
    ns.GearCompareRows.Add(page:Group("Order"), { steps = function() return steps end,
      names = function() return { haste = "Haste", crit = "Crit", mastery = "Mastery", vers = "Vers" } end,
      weights = function() return ns.GearCompareRules.Weights(steps, 90, 50) end,
      changed = function() changes = changes + 1 end })
    page:Refresh()
  end)

  it("shows goals and own worths, and the worked out worth beside an empty one", function()
    local box = frames.find("EditBox")
    assert.equals("22", box[1].text)
    assert.equals("", box[3].text)
    assert.equals("40", box[6].text)
    assert.is_not_nil(frames.text("90"))
  end)

  it("stores what the player types and drops it when emptied", function()
    local box = frames.find("EditBox")
    box[3].text = "1800"
    box[3]:GetScript("OnEnterPressed")(box[3])
    assert.equals(1800, steps[2].goal)
    assert.is_not_nil(frames.text("rating"))
    box[6].text = ""
    box[6]:GetScript("OnEnterPressed")(box[6])
    assert.is_nil(steps[3].worth)
    assert.is_true(changes >= 2)
  end)

  it("ties a stat to the one above, so both share a place", function()
    local tie = frames.find("CheckButton")[2]
    tie.checked = true
    tie:GetScript("OnClick")(tie)
    assert.is_true(steps[2].tie)
    assert.is_nil(frames.text("3rd"))
  end)

  it("changes nothing and greys every control while the page is locked", function()
    local before = #steps
    page.groups[1].enabled = function() return false end
    page:Refresh()
    for _, kind in ipairs({ "EditBox", "CheckButton", "Button" }) do
      for _, control in ipairs(frames.find(kind)) do
        assert.is_false(control.enabled, kind)
        if control:GetScript("OnEnterPressed") then
          control.text = "50"
          control:GetScript("OnEnterPressed")(control)
        elseif control:GetScript("OnClick") and not control.options then
          control:GetScript("OnClick")(control)
        end
      end
    end
    assert.same({ 0, before, 22 }, { changes, #steps, steps[1].goal })
  end)

  it("picks a stat from the list", function()
    local drop
    for _, button in ipairs(frames.find("Button")) do drop = drop or button.onSelect and button end
    assert.equals("Haste", drop.label.text)
    drop.onSelect("mastery")
    assert.equals("mastery", steps[1].stat)
    assert.equals("Mastery", drop.label.text)
  end)

  it("saves the field being typed in to the old tab before another one opens", function()
    local orders, tab = { a = steps, b = { { stat = "mastery" }, { stat = "crit" } } }, "a"
    page:Group("Tabs"):Tabs({ width = 200, options = { { value = "a", text = "A" }, { value = "b", text = "B" } },
      text = function(option) return option.text end, get = function() return tab end,
      set = function(value) tab, steps = value, orders[value] end })
    local box = frames.find("EditBox")[3]
    box:GetScript("OnEditFocusGained")(box)
    box.focused, box.text = true, "1800"
    function box:ClearFocus()
      self.focused = false
      self:GetScript("OnEditFocusLost")(self)
    end
    for _, button in ipairs(frames.find("Button")) do
      if button.value == "b" then button:GetScript("OnClick")(button) end
    end
    assert.equals(1800, orders.a[2].goal)
    assert.is_nil(orders.b[2].goal)
    assert.equals("b", tab)
  end)
end)
