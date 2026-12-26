-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")
local POPUP = "LITTLETHINGS_LEAVE_GROUP"

describe("LeaveGuard", function()
  local state, module, left, blizzard, shown, hidden, menus, button, original, events

  local function entry(text)
    local e = { text = text, responder = "blizzard" }
    function e:SetResponder(fn) self.responder = fn end
    return e
  end

  local function open(...)
    local entries = { ... }
    menus[1](nil, { EnumerateElementDescriptions = function() return ipairs(entries) end })
  end

  local function accept() StaticPopupDialogs[POPUP].OnAccept(nil, shown[#shown].data) end

  before_each(function()
    state = { on = true, group = true, key = true, bosses = 8, killed = 0 }
    left, blizzard, shown, hidden, menus, events = {}, 0, {}, 0, {}, nil
    _G.StaticPopupDialogs = {}
    _G.PARTY_LEAVE = "Leave Party"
    _G.issecretvalue = function(v) return v == "secret" end
    _G.LE_PARTY_CATEGORY_INSTANCE = 2
    _G.IsInGroup = function(category) if category then return state.finder end return state.group end
    _G.IsInInstance = function() return state.instance ~= nil, state.instance or "none" end
    _G.GetInstanceLockTimeRemaining = function() return 0, false, state.bosses, state.killed end
    _G.C_ChallengeMode = { IsChallengeModeActive = function() return state.key end }
    _G.C_PartyInfo = {
      LeaveParty = function(...) left[#left + 1] = select("#", ...) end,
    }
    _G.StaticPopup_Show = function(which, text, _, data) shown[#shown + 1] = { which = which, text = text, data = data } end
    _G.StaticPopup_Hide = function(which) if which == POPUP then hidden = hidden + 1 end end
    _G.MenuUtil = { GetElementText = function(e) return e.text end }
    _G.Menu = { ModifyMenu = function(tag, fn)
      assert.equals("MENU_UNIT_SELF", tag)
      menus[#menus + 1] = fn
    end }
    _G.CreateFrame = function()
      events = Frames.new()
      return events
    end
    button = Frames.new()
    original = function() blizzard = blizzard + 1 end
    button:SetScript("OnClick", original)
    _G.CompactRaidFrameManagerLeavePartyButton = button
    local ns = {
      IsOn = function() return state.on end,
      RegisterModule = function(_, m) module = m end,
    }
    assert(loadfile("Modules/LeaveGuard.lua"))("LittleThings", ns)
  end)

  local function click() button:GetScript("OnClick")(button, "LeftButton") end

  local function switch(on)
    state.on = on
    module.OnSwitch(on)
  end

  it("registers nothing while the switch is off", function()
    switch(false)
    assert.equals(0, #menus)
    assert.equals(original, button:GetScript("OnClick"))
  end)

  it("asks from the menu and does not leave", function()
    module.Enable()
    local leave = entry("Leave Party")
    open(leave)
    leave.responder()
    assert.equals(POPUP, shown[1].which)
    assert.equals("The key is still running. Leave the group?", shown[1].text)
    assert.equals(0, #left)
  end)

  local function fire(event) events:GetScript("OnEvent")(events, event) end

  local function raid()
    state.key, state.instance = false, "raid"
    module.Enable()
  end

  local function leavesAtOnce()
    local leave = entry("Leave Party")
    open(leave)
    assert.equals("blizzard", leave.responder)
    local asked, ran = #shown, blizzard
    click()
    assert.equals(asked, #shown)
    assert.equals(ran + 1, blizzard)
  end

  it("asks in a raid with bosses left", function()
    raid()
    state.killed = 7
    click()
    assert.equals("The raid is not finished. Leave the raid?", shown[1].text)
  end)

  it("asks in a raid when the game reports no bosses", function()
    raid()
    state.bosses = 0
    click()
    assert.equals(1, #shown)
  end)

  it("leaves a finished raid at once", function()
    raid()
    state.killed = 8
    leavesAtOnce()
  end)

  it("leaves a Raid Finder group at once", function()
    raid()
    state.finder = true
    leavesAtOnce()
  end)

  it("leaves at once before the key starts", function()
    state.key, state.instance = false, "party"
    module.Enable()
    leavesAtOnce()
  end)

  it("leaves at once after the key is completed and asks again in the next one", function()
    module.Enable()
    click()
    fire("CHALLENGE_MODE_COMPLETED")
    assert.equals(1, hidden)
    leavesAtOnce()
    fire("CHALLENGE_MODE_START")
    click()
    assert.equals(2, #shown)
  end)

  it("leaves on accept, once and with no argument", function()
    module.Enable()
    local leave = entry("Leave Party")
    open(leave)
    leave.responder()
    accept()
    assert.same({ 0 }, left)
  end)

  it("asks from the raid manager button, accept runs Blizzard's own script", function()
    module.Enable()
    click()
    assert.equals(1, #shown)
    assert.equals(0, blizzard)
    accept()
    assert.equals(1, blizzard)
    assert.equals(0, #left)
  end)

  it("runs Blizzard's script at once outside a group", function()
    state.group = false
    module.Enable()
    click()
    assert.equals(0, #shown)
    assert.equals(1, blizzard)
  end)

  it("leaves other menu entries alone", function()
    module.Enable()
    local focus, leave = entry("Set Focus"), entry("Leave Party")
    open(focus, leave)
    assert.equals("blizzard", focus.responder)
    assert.is_function(leave.responder)
  end)

  it("skips an entry with a secret text", function()
    module.Enable()
    _G.PARTY_LEAVE = "secret"
    local name = entry("secret")
    open(name)
    assert.equals("blizzard", name.responder)
  end)

  it("does nothing without that entry", function()
    module.Enable()
    local focus = entry("Set Focus")
    open(focus)
    assert.equals("blizzard", focus.responder)
  end)

  it("works as Blizzard made it after the switch goes off", function()
    module.Enable()
    click()
    switch(false)
    assert.equals(1, hidden)
    local leave = entry("Leave Party")
    open(leave)
    assert.equals("blizzard", leave.responder)
    click()
    assert.equals(1, #shown)
    assert.equals(1, blizzard)
  end)

  it("installs once when switched off and on again", function()
    module.Enable()
    switch(false)
    switch(true)
    assert.equals(1, #menus)
    click()
    assert.equals(1, #shown)
    accept()
    assert.equals(1, blizzard)
  end)

  it("closes the question when the group ends", function()
    module.Enable()
    click()
    state.group = false
    fire("GROUP_LEFT")
    assert.equals(1, hidden)
    accept()
    assert.equals(0, blizzard)
  end)
end)
