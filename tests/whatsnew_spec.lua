-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

describe("WhatsNew", function()
  local tracker, window, over

  local function tick(seconds) window.scripts.OnUpdate(window, seconds) end

  before_each(function()
    over = false
    tracker = Frames.tracker()
    _G.CreateFrame = tracker.CreateFrame
    _G.UIParent = Frames.new()
    _G.UISpecialFrames, _G.tinsert = {}, table.insert
    _G.C_Timer = { After = function(_, fn) fn() end }
    _G.InCombatLockdown = function() return false end
    _G.LibStub = function() return { ScrollFrame = function(parent) return Frames.new(parent) end } end
    local group = { Note = function() end, Check = function() end, Add = function() end }
    local module
    local ns = {
      newModules = { { key = "reminders", label = "Do not forget", hint = "x" } }, MODULES = {},
      ModulesFor = function() return {} end,
      RegisterModule = function(_, m) module = m end,
      WhatsNewRules = { Title = function(row) return row.label end },
      Widgets = { FLAT = {}, THEME = { bg = {}, border = {}, gold = {}, muted = {} },
        Button = function(parent) return Frames.new(parent) end,
        NewPage = function()
          return { frame = Frames.new(), Group = function() return group end, Refresh = function() end }
        end },
    }
    assert(loadfile("UI/NoticePanel.lua"))("LittleThings", ns)
    assert(loadfile("UI/WhatsNew.lua"))("LittleThings", ns)
    module.Enable()
    for _, f in ipairs(tracker.all) do
      if f.name == "LittleThingsWhatsNew" then window = f end
    end
    function window:IsMouseOver() return over end
  end)

  it("closes by itself after 30 seconds and waits under the mouse", function()
    assert.is_not_nil(tracker.text("Closes in 30 s"))
    over = true
    tick(60)
    assert.is_true(window:IsShown())
    over = false
    tick(29)
    assert.is_true(window:IsShown())
    tick(1)
    assert.is_false(window:IsShown())
  end)

  it("starts the count again after a loading screen, and does not come back once closed", function()
    tick(29)
    window.scripts.OnEvent(window, "LOADING_SCREEN_DISABLED")
    tick(29)
    assert.is_true(window:IsShown())
    tick(1)
    window.scripts.OnEvent(window, "LOADING_SCREEN_DISABLED")
    assert.is_false(window:IsShown())
  end)
end)
