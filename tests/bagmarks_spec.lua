-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
describe("BagMarks in Baganator", function()
  local ns, widgets, shown, size
  local details = { itemLocation = { bagID = 0, slotIndex = 1 } }

  before_each(function()
    widgets, shown, size = {}, {}, {}
    _G.NUM_CONTAINER_FRAMES = 0
    _G.NumberFontNormal = { GetFont = function() return "font", 14, "OUTLINE" end }
    _G.ContainerFrameCombinedBags = { IsShown = function() return false end }
    _G.Baganator = { API = {
      RegisterCornerWidget = function(_, id, onUpdate, _, _, isFast) widgets[id] = { update = onUpdate, fast = isFast } end,
      RequestItemButtonsRefresh = function() end,
      IsCornerWidgetActive = function() return true end,
    } }
    ns = { HookInstance = function() end }
    assert(loadfile("Modules/BagMarks.lua"))("LittleThings", ns)
  end)

  after_each(function() _G.Baganator = nil end)

  local function draw(id)
    local text = { SetText = function(_, value) shown[id] = value end, SetTextColor = function() end,
      SetFont = function(_, _, value) size[id] = value end, SetSpacing = function() end }
    return widgets[id].update(text, details)
  end

  it("never waits in Baganator's retry queue", function()
    local answer
    ns.BagMarks.Enable({ Judge = function() return answer end, corner = { id = "low", label = "x", text = "Low", color = { 1, 1, 1 } } })
    assert.is_true(widgets.low.fast)
    assert.is_false(draw("low"))
    answer = true
    assert.is_true(draw("low"))
  end)

  it("shows a fixed text whatever reason the mark gives, and lifts it small above a percent", function()
    local percent = false
    ns.BagMarks.Enable({ Judge = function() return true, "Hero 321, worn Myth 334" end,
      corner = { id = "low", label = "x", text = "Low", color = { 1, 1, 1 } } })
    ns.BagMarks.Enable({ Judge = function() return percent, "-24%", { 1, 0, 0 } end,
      corner = { id = "gear", label = "x", corner = "bottom_right" } })
    assert.is_true(draw("low"))
    assert.equals("Low", shown.low)
    assert.equals(14, size.low)

    percent = true
    draw("low")
    draw("gear")
    assert.equals("Low\n ", shown.low)
    assert.equals(10, size.low)
    assert.equals("-24%", shown.gear)
  end)
end)
