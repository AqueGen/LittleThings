-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

describe("NoticePanel", function()
  local ns, place, on, notice, drag, spec, samples, stopped, close

  before_each(function()
    place, on, samples, stopped, spec = {}, true, 0, 0, nil
    local tracker = Frames.tracker()
    _G.CreateFrame = tracker.CreateFrame
    _G.UIParent = Frames.new()
    function UIParent:GetCenter() return 800, 450 end
    function UIParent:GetTop() return 900 end
    _G.UISpecialFrames, _G.tinsert = {}, table.insert
    _G.Round = function(v) return math.floor(v + 0.5) end
    ns = {
      IsOn = function() return on end,
      ApplyDefaults = function(t, d) for k, v in pairs(d) do if t[k] == nil then t[k] = v end end end,
      Widgets = { FLAT = {}, THEME = { bg = {}, border = {}, gold = {}, muted = {} },
        Button = function(parent) close = Frames.new(parent) return close end },
      PanelDock = { GhostDrag = function(_, _, opts)
        drag = opts
        return { MouseDown = function() end, Start = function() end, Stop = function() stopped = stopped + 1 end }
      end },
      PanelMove = { Register = function(_, s) spec = s end },
    }
    assert(loadfile("UI/NoticePanel.lua"))("LittleThings", ns)
    notice = ns.NoticePanel.New({ id = "reminders", name = "Do not forget", width = 340, place = function() return place end,
      sample = function() samples = samples + 1 end })
  end)

  it("starts hidden and opens at the saved place, top centre on a new install", function()
    assert.is_false(notice.frame:IsShown())
    notice:Open()
    assert.is_true(notice.frame:IsShown())
    assert.is_true(notice:IsOpen())
    assert.same({ "TOP", UIParent, "TOP", 0, -120 }, notice.frame.points[1])
  end)

  it("closes on its button", function()
    notice:Open()
    close.scripts.OnClick()
    assert.is_false(notice.frame:IsShown())
    assert.is_false(notice:IsOpen())
  end)

  it("is not hidden by Blizzard when a centre window opens or a loading screen comes", function()
    assert.same({}, UISpecialFrames)
  end)

  it("shows with samples in Move panels, and hides again unless it was open", function()
    spec.setMoving(true)
    assert.is_true(notice.frame:IsShown())
    assert.equals(1, samples)
    spec.setMoving(false)
    assert.is_false(notice.frame:IsShown())
    notice:Open()
    spec.setMoving(true)
    assert.equals(1, samples)
    spec.setMoving(false)
    assert.is_true(notice.frame:IsShown())
  end)

  describe("with a time limit", function()
    local over

    local function tick(seconds) notice.frame.scripts.OnUpdate(notice.frame, seconds) end

    before_each(function()
      over = false
      function notice.frame:IsMouseOver() return over end
      notice:Open(30)
    end)

    it("closes when the time is over", function()
      tick(29.5)
      assert.is_true(notice:IsOpen())
      tick(0.5)
      assert.is_false(notice:IsOpen())
      assert.is_nil(notice.frame.scripts.OnUpdate)
    end)

    it("waits under the mouse and in Move panels", function()
      over = true
      tick(60)
      over = false
      spec.setMoving(true)
      tick(60)
      assert.is_true(notice:IsOpen())
      spec.setMoving(false)
      tick(30)
      assert.is_false(notice:IsOpen())
    end)

    it("stays when it is opened again without a limit", function()
      notice:Open()
      assert.is_nil(notice.frame.scripts.OnUpdate)
      assert.is_true(notice:IsOpen())
    end)

    it("shows whole seconds", function()
      assert.equals("Closes in 30 s", ns.NoticePanel.CountdownText(29.2))
    end)
  end)

  it("stays out of Move panels while its module is off", function()
    on = false
    spec.setMoving(true)
    assert.is_false(notice.frame:IsShown())
  end)

  it("saves the dropped place, and Reset positions puts it back", function()
    drag.release({ GetLeft = function() return 100 end, GetWidth = function() return 340 end, GetTop = function() return 700.4 end })
    assert.same({ x = -530, y = -200 }, place)
    assert.same({ "TOP", UIParent, "TOP", -530, -200 }, notice.frame.points[1])
    spec.reset()
    assert.same({ x = 0, y = -120 }, place)
    assert.same({ "TOP", UIParent, "TOP", 0, -120 }, notice.frame.points[1])
  end)

  it("tells its module about every placing and closing", function()
    local calls = {}
    local own = ns.NoticePanel.New({ id = "other", name = "Other", width = 340, place = function() return place end,
      sample = function() end, onPlace = function() calls[#calls + 1] = "place" end, onClose = function() calls[#calls + 1] = "close" end })
    own:Open()
    spec.reset()
    close.scripts.OnClick()
    assert.same({ "place", "place", "close" }, calls)
  end)
end)
