-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Addon = dofile("tests/addon.lua")
local Frames = dofile("tests/frames.lua")

local SECRET = setmetatable({}, { __tostring = function() error("a secret was formatted") end })

describe("Battle res guard", function()
  local state, game, release, dialog

  local function named(text)
    for _, f in ipairs(state.frames.find("Button")) do
      if f.text == text then return f end
    end
  end
  local function box() return named("Release anyway").parentFrame end
  local function click(text) named(text).scripts.OnClick(named(text)) end
  local function overlay()
    for _, f in ipairs(state.frames.all) do
      if f.kind == "Button" and f.strata == "FULLSCREEN_DIALOG" then return f end
    end
  end
  local function driver()
    for _, f in ipairs(state.frames.all) do
      if f.events and f.events.PLAYER_UNGHOST then return f end
    end
  end
  local function tick()
    local update = driver().scripts.OnUpdate
    if update then update(driver(), 0.1) end
  end
  local function clickRelease()
    assert.is_true(overlay():IsShown())
    overlay().scripts.OnClick(overlay())
  end
  local function title() return box().title:GetText() end

  before_each(function()
    game = { dead = true, window = true, incoming = false, casters = true, released = 0, role = "HEALER",
      charges = { currentCharges = 1, maxCharges = 1, isActive = false } }
    release = Frames.new()
    dialog = { GetButton1 = function() return release end }
    state = Addon.load({ battleResGuard = true, groupFinder = false }, {}, {
      issecretvalue = function(value) return value == SECRET end,
      StaticPopup_FindVisible = function() return game.window and dialog or nil end,
      UnitIsDead = function() return game.dead end,
      UnitHasIncomingResurrection = function() return game.incoming end,
      GetSpecializationRole = function() return game.role end,
      IsInRaid = function() return false end,
      GetNumSubgroupMembers = function() return game.casters and 1 or 0 end,
      UnitName = function() return "Bark" end,
      UnitClass = function() return "Druid", "DRUID", 11 end,
      UnitIsDeadOrGhost = function() return false end,
      UnitIsConnected = function() return true end,
      RepopMe = function() game.released = game.released + 1 end,
      C_Spell = setmetatable({ GetSpellCharges = function() return game.charges end },
        { __index = function() return function() end end }),
    })
    assert.same({}, state.errors)
  end)
  after_each(function() state.unload() end)

  it("covers Release while a battle res is left, and asks only after a click", function()
    tick()
    assert.is_true(overlay():IsShown())
    assert.is_false(box():IsShown())
    clickRelease()
    assert.is_true(box():IsShown())
    assert.equals("Battle res available: 1", title())
    assert.equals("Can res: Bark", box().detail:GetText())
  end)

  it("stays away with no charge or no caster", function()
    game.casters = false
    tick()
    assert.is_false(overlay():IsShown())
    game.casters, game.charges = true, nil
    tick()
    assert.is_false(overlay():IsShown())
  end)

  it("opens by itself while somebody resurrects you, with no charge and no caster", function()
    game.casters, game.charges, game.incoming = false, nil, true
    tick()
    assert.is_true(box():IsShown())
    assert.equals("You are being resurrected", title())
    assert.equals("Do not release", box().detail:GetText())
  end)

  it("closes a box it opened itself when the cast stops", function()
    game.incoming = true
    tick()
    game.incoming = false
    tick()
    assert.is_false(box():IsShown())
    assert.is_true(overlay():IsShown())
  end)

  it("stays closed after Wait for this cast, a click opens it again, the next cast opens it itself", function()
    game.incoming = true
    tick()
    click("Wait for res")
    tick()
    assert.is_false(box():IsShown())
    clickRelease()
    assert.is_true(box():IsShown())
    click("Wait for res")
    game.incoming = false
    tick()
    game.incoming = true
    tick()
    assert.is_true(box():IsShown())
  end)

  it("still opens for a cast that starts right after Wait for res", function()
    tick()
    clickRelease()
    click("Wait for res")
    game.incoming = true
    tick()
    assert.is_true(box():IsShown())
    assert.equals("You are being resurrected", title())
  end)

  it("keeps the player's own box through a cast, while a battle res is left", function()
    tick()
    clickRelease()
    game.incoming = true
    tick()
    assert.equals("You are being resurrected", title())
    game.incoming = false
    tick()
    assert.is_true(box():IsShown())
    assert.equals("Battle res available: 1", title())
  end)

  it("closes the player's own box when the cast stops and no battle res is left", function()
    game.casters, game.incoming = false, true
    tick()
    clickRelease()
    game.incoming = false
    tick()
    assert.is_false(box():IsShown())
    assert.is_false(overlay():IsShown())
  end)

  it("releases only while the game would", function()
    tick()
    clickRelease()
    click("Release anyway")
    assert.equals(1, game.released)
    assert.is_false(box():IsShown())
    tick()
    clickRelease()
    release:SetEnabled(false)
    click("Release anyway")
    assert.equals(1, game.released)
    assert.is_false(box():IsShown())
  end)

  it("hides when the death window goes, whatever the incoming answer says", function()
    game.incoming = true
    tick()
    game.window = false
    tick()
    assert.is_false(box():IsShown())
    assert.is_false(overlay():IsShown())
  end)

  it("leaves a disabled Release, another role and the module switch alone", function()
    game.incoming = true
    release:SetEnabled(false)
    tick()
    assert.is_false(box():IsShown())
    release:SetEnabled(true)
    game.role = "TANK"
    state.db.battleResGuardRoles.TANK = false
    tick()
    assert.is_false(box():IsShown())
    game.role = "HEALER"
    tick()
    assert.is_true(box():IsShown())
    state.ns.SetSwitch("battleResGuard", false)
    assert.is_false(box():IsShown())
    assert.is_false(overlay():IsShown())
  end)

  it("takes a secret or missing incoming answer as no", function()
    for _, answer in ipairs({ SECRET, false }) do
      game.incoming = answer
      tick()
      assert.is_false(box():IsShown())
    end
    game.incoming = nil
    tick()
    assert.is_false(box():IsShown())
  end)

  it("shows a plain line when the charge count cannot be formatted", function()
    game.charges = { currentCharges = SECRET, maxCharges = 1, isActive = false }
    tick()
    clickRelease()
    assert.equals("Battle res available", title())
  end)

  it("stops looking once you are alive", function()
    game.incoming = true
    tick()
    game.dead = false
    driver().scripts.OnEvent(driver(), "PLAYER_ALIVE")
    assert.is_nil(driver().scripts.OnUpdate)
    assert.is_false(box():IsShown())
  end)
end)
