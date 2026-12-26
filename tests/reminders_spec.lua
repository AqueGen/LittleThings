-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

describe("Reminders", function()
  local state, module, ns, timers, printed, handler, registered

  local function fire(event, ...) handler(nil, event, ...) end

  local function enter(isInitialLogin, isReload)
    fire("PLAYER_ENTERING_WORLD", isInitialLogin, isReload)
    fire("LOADING_SCREEN_DISABLED")
  end

  local function run()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
  end

  local function texts()
    local found = {}
    for _, row in ipairs(state.panel.body.children) do
      if row:IsShown() then found[#found + 1] = row.text:GetText() end
    end
    return found
  end

  local function shown() return state.panel ~= nil and state.panel:IsOpen() end

  local function load()
    timers, printed, registered = {}, {}, {}
    local tracker = Frames.tracker()
    _G.CreateFrame = function(kind, name, parent, template)
      local f = tracker.CreateFrame(kind, name, parent, template)
      function f:RegisterEvent(event) registered[event] = true end
      local set = f.SetScript
      function f:SetScript(event, fn)
        if event == "OnEvent" then handler = fn end
        set(self, event, fn)
      end
      return f
    end
    _G.UIParent = Frames.new()
    _G.UISpecialFrames, _G.tinsert = {}, table.insert
    _G.date = function() return "03 Dec" end
    _G.GetServerTime = function() return state.now end
    _G.UnitName = function() return state.name end
    _G.UnitClass = function() return "Shaman", "SHAMAN" end
    _G.GetRealmName = function() return "Kazzak" end
    _G.GetClassAtlas = function(class) return "classicon-" .. class end
    _G.InCombatLockdown = function() return state.combat end
    _G.IsInInstance = function() return state.instance end
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.C_DateAndTime = { GetSecondsUntilWeeklyReset = function() return 1000 end }
    _G.C_WeeklyRewards = {
      HasAvailableRewards = function() return state.vault end,
      GetActivities = function() return { { progress = state.progress, threshold = 1 } } end,
    }
    _G.C_CurrencyInfo = { GetCurrencyInfo = function(id)
      return { name = "Currency " .. id, quantity = state.held[id] or 0, iconFileID = id }
    end }
    _G.GetInventoryItemLink = function(_, slot) return state.worn[slot] end
    _G.C_Item = { GetItemUpgradeInfo = function(link)
      assert.is_string(link)
      return state.upgrade[link]
    end }
    ns = {
      db = state.db,
      IsOn = function() return state.on end,
      Print = function(text) printed[#printed + 1] = text end,
      RegisterModule = function(_, m) module = m end,
      ApplyDefaults = function(t, d) for k, v in pairs(d) do if t[k] == nil then t[k] = v end end end,
      Widgets = { FLAT = {}, THEME = { bg = {}, border = {}, gold = {}, text = {}, muted = {} }, Button = function(p) return Frames.new(p) end },
      PanelDock = { GhostDrag = function() return {} end },
      PanelMove = { Register = function(_, spec) state.move = spec end },
    }
    for _, path in ipairs({ "Modules/Reminders/RemindersRules.lua", "UI/NoticePanel.lua" }) do
      assert(loadfile(path))("LittleThings", ns)
    end
    local new = ns.NoticePanel.New
    ns.NoticePanel.New = function(spec)
      state.panel = new(spec)
      return state.panel
    end
    assert(loadfile("Modules/Reminders/Reminders.lua"))("LittleThings", ns)
    if state.on then module.Enable() end
  end

  before_each(function()
    state = { on = true, now = 5000, name = "Aque", db = {}, held = {}, worn = {}, upgrade = {}, vault = false, progress = 0 }
    load()
  end)

  it("opens once after login with what waits, 5 seconds in", function()
    state.vault = true
    enter(true, false)
    fire("WEEKLY_REWARDS_UPDATE")
    assert.is_false(shown())
    run()
    assert.is_true(shown())
    assert.same({ "Great Vault: a reward is waiting" }, texts())
  end)

  it("claims nothing about the vault while its data is not here, and opens when it comes late", function()
    enter(true, false)
    run()
    assert.is_false(shown())
    assert.is_nil(next(ns.db.reminderCharacters))
    state.vault = true
    fire("WEEKLY_REWARDS_UPDATE")
    assert.is_true(shown())
  end)

  it("counts its wait from the end of the loading screen", function()
    state.vault = true
    fire("PLAYER_ENTERING_WORLD", true, false)
    assert.equals(0, #timers)
    fire("LOADING_SCREEN_DISABLED")
    assert.equals(1, #timers)
    run()
    assert.is_true(shown())
  end)

  it("does not open after a /reload or a loading screen", function()
    state.vault = true
    enter(false, true)
    fire("WEEKLY_REWARDS_UPDATE")
    enter(false, false)
    run()
    assert.is_false(shown())
  end)

  it("waits for the end of combat, or for leaving the instance", function()
    for _, place in ipairs({ { "combat", "PLAYER_REGEN_ENABLED" }, { "instance", "LOADING_SCREEN_DISABLED" } }) do
      state[place[1]] = true
      state.vault = true
      load()
      enter(true, false)
      run()
      fire("WEEKLY_REWARDS_UPDATE")
      assert.is_false(shown())
      state[place[1]] = false
      fire(place[2])
      assert.is_true(shown())
    end
  end)

  it("closes on combat and on entering an instance, and does not come back in the session", function()
    state.vault = true
    enter(true, false)
    run()
    fire("PLAYER_REGEN_DISABLED")
    assert.is_false(shown())
    fire("PLAYER_REGEN_ENABLED")
    fire("WEEKLY_REWARDS_UPDATE")
    assert.is_false(shown())
  end)

  it("does not open later in the session when nothing waited at login", function()
    enter(true, false)
    fire("WEEKLY_REWARDS_UPDATE")
    run()
    state.held[3418] = 1
    fire("PLAYER_REGEN_ENABLED")
    enter(false, false)
    fire("WEEKLY_REWARDS_UPDATE")
    assert.is_false(shown())
  end)

  it("saves a waiting vault at once when it is switched on or after a /reload", function()
    state.vault, state.on = true, false
    load()
    state.on = true
    module.OnSwitch(true)
    assert.is_true(ns.db.reminderCharacters["Aque-Kazzak"].waiting)
    ns.db.reminderCharacters["Aque-Kazzak"] = nil
    enter(false, true)
    assert.is_true(ns.db.reminderCharacters["Aque-Kazzak"].waiting)
  end)

  it("drops the vault line and saves it when the reward is claimed", function()
    state.vault, state.held[3418] = true, 3
    enter(true, false)
    run()
    assert.equals(2, #texts())
    assert.is_true(ns.db.reminderCharacters["Aque-Kazzak"].waiting)
    state.vault = false
    fire("WEEKLY_REWARDS_UPDATE")
    assert.same({ "You have 3 Currency 3418" }, texts())
    assert.is_false(ns.db.reminderCharacters["Aque-Kazzak"].waiting)
  end)

  it("follows spent crests while it is open, and closes when nothing is left", function()
    state.worn[1], state.upgrade.helm = "helm", { trackStringID = 974, currentLevel = 5, maxLevel = 6 }
    state.held[3445] = 20
    enter(true, false)
    run()
    assert.same({ "1 piece to upgrade, you have 20 Currency 3445" }, texts())
    state.upgrade.helm = { trackStringID = 974, currentLevel = 6, maxLevel = 6 }
    fire("CURRENCY_DISPLAY_UPDATE")
    fire("PLAYER_EQUIPMENT_CHANGED")
    assert.equals(1, #timers)
    run()
    assert.is_false(shown())
  end)

  it("lists the vault of other characters seen before, not its own", function()
    state.progress = 1
    fire("WEEKLY_REWARDS_UPDATE")
    assert.same({ name = "Aque", class = "SHAMAN", waiting = false, unlocked = true, reset = 6000, seen = 5000 },
      ns.db.reminderCharacters["Aque-Kazzak"])
    state.now = 7000
    module.Open()
    assert.same({ "Nothing is waiting." }, printed)
    state.name = "Lock"
    load()
    module.Open()
    assert.same({ "Aque: vault probably waiting, seen 3 Dec" }, texts())
  end)

  it("keeps the last snapshot while the vault is unknown", function()
    state.db.reminderCharacters = { ["Aque-Kazzak"] = { name = "Aque", waiting = true, seen = 4000, reset = 6000 } }
    enter(true, false)
    run()
    assert.equals(4000, ns.db.reminderCharacters["Aque-Kazzak"].seen)
  end)

  it("opens by hand out of combat only", function()
    state.vault = true
    state.combat = true
    module.Open()
    assert.same({ "Reminders open out of combat only." }, printed)
    assert.is_false(shown())
    state.combat = false
    module.Open()
    assert.is_true(shown())
  end)

  it("closes by itself after login, but stays when it is opened by hand", function()
    state.vault = true
    enter(true, false)
    run()
    local frame = state.panel.frame
    function frame:IsMouseOver() return false end
    frame.scripts.OnUpdate(frame, 29)
    assert.is_true(shown())
    frame.scripts.OnUpdate(frame, 1)
    assert.is_false(shown())
    module.Open()
    assert.is_true(shown())
    assert.is_nil(frame.scripts.OnUpdate)
  end)

  it("offers Move panels with samples before the first reminder", function()
    assert.equals("reminders", state.move.key)
    state.move.setMoving(true)
    assert.is_true(state.move.frame():IsShown())
    assert.equals(4, #texts())
    state.move.setMoving(false)
    assert.is_false(state.move.frame():IsShown())
  end)

  it("is quiet while off, and closes when it is switched off", function()
    state.vault = true
    module.Open()
    state.on = false
    module.OnSwitch(false)
    assert.is_false(shown())
    enter(true, false)
    fire("WEEKLY_REWARDS_UPDATE")
    run()
    assert.is_false(shown())
    module.Open()
    assert.same({ "Turn on Do not forget in /lt first." }, printed)
  end)

  it("starts live when it is switched on in the session", function()
    state.on = false
    load()
    state.on, state.vault = true, true
    module.OnSwitch(true)
    assert.is_true(registered.WEEKLY_REWARDS_UPDATE)
    module.Open()
    assert.is_true(shown())
  end)
end)
