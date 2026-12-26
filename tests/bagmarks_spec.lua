-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
describe("BagMarks in Baganator", function()
  it("never waits in Baganator's retry queue", function()
    local update, fast
    _G.NUM_CONTAINER_FRAMES = 0
    _G.ContainerFrameCombinedBags = { IsShown = function() return false end }
    _G.Baganator = { API = {
      RegisterCornerWidget = function(_, _, onUpdate, _, _, isFast) update, fast = onUpdate, isFast end,
      RequestItemButtonsRefresh = function() end,
    } }
    local ns = { HookInstance = function() end }
    assert(loadfile("Modules/BagMarks.lua"))("LittleThings", ns)

    local answer
    ns.BagMarks.Enable({ Judge = function() return answer end, corner = { id = "x", label = "x" } })
    _G.Baganator = nil

    local details = { itemLocation = { bagID = 0, slotIndex = 1 } }
    assert.is_true(fast)
    assert.is_false(update({}, details))
    answer = true
    assert.is_true(update({}, details))
  end)
end)
