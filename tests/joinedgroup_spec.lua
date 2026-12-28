-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

describe("JoinedGroup", function()
  local HOME = 1
  local GUARDED = { "SetPoint", "ClearAllPoints", "SetSize", "Show", "Hide", "SetAttribute", "SetFrameLevel" }
  local state, module, ns, printed, handlers, drivers, tracker, secret

  local function guard(f)
    for _, name in ipairs(GUARDED) do
      local real = f[name]
      f[name] = function(...)
        assert(not state.combat, name .. " on a protected frame in combat")
        return real(...)
      end
    end
  end

  -- The driver as Blizzard runs it: at once when it is set, later in OnUpdate
  local function drive()
    for frame in pairs(drivers) do frame.shown = not state.combat and state.grouped end
  end

  local function fire(event, ...)
    for _, f in ipairs(tracker.all) do
      if f.events and f.events[event] then f.scripts.OnEvent(f, event, ...) end
    end
  end

  local function button()
    for _, f in ipairs(tracker.all) do
      if f.template == "SecureActionButtonTemplate" then return f end
    end
  end

  local function castable()
    local b = button()
    return b ~= nil and b:IsVisible()
  end

  local function shown() return state.panel:IsOpen() end

  local function has(text) return tracker.text(text) ~= nil end

  local function combat(on)
    if on then fire("PLAYER_REGEN_DISABLED") end
    state.combat = on
    if not on then fire("PLAYER_REGEN_ENABLED") end
    drive()
  end

  local function join(id)
    fire("LFG_LIST_APPLICATION_STATUS_UPDATED", id or 7, "inviteaccepted", "invited", "+12 chill")
    state.grouped = true
    fire("GROUP_JOINED", HOME, "guid")
    fire("LFG_LIST_JOINED_GROUP", id or 7, "+12 chill")
    fire("GROUP_ROSTER_UPDATE")
  end

  local function leave()
    state.grouped = false
    fire("GROUP_LEFT", HOME, "guid")
  end

  before_each(function()
    state = { on = true, grouped = false, combat = false, known = true, instance = 0, now = 100, role = "HEALER",
      duration = {}, activityIDs = { 55 },
      activity = { fullName = "Murder Row (Mythic Keystone)", mapID = 2813, isMythicPlusActivity = true } }
    printed, drivers, secret = {}, {}, {}
    tracker = Frames.tracker()
    _G.CreateFrame = function(kind, name, parent, template)
      local f = tracker.CreateFrame(kind, name, parent, template)
      f.events, f.attributes = {}, {}
      function f:RegisterEvent(event) self.events[event] = true end
      function f:RegisterUnitEvent(event, unit) self.events[event] = unit end
      function f:SetAttribute(key, value) self.attributes[key] = value end
      function f:GetAttribute(key) return self.attributes[key] end
      function f:SetCooldownFromDurationObject(duration) self.duration = duration end
      function f:Clear() self.duration = nil end
      if template == "SecureActionButtonTemplate" then
        guard(f)
        guard(parent)
      end
      return f
    end
    _G.UIParent = Frames.new()
    _G.LE_PARTY_CATEGORY_HOME = HOME
    _G.RegisterStateDriver = function(frame, kind, values)
      assert(not state.combat and kind == "visibility")
      drivers[frame] = values
      drive()
    end
    _G.UnregisterStateDriver = function(frame)
      assert(not state.combat)
      drivers[frame] = nil
    end
    _G.GetTime = function() return state.now end
    _G.IsInGroup = function(category) return category == HOME and state.grouped end
    _G.InCombatLockdown = function() return state.combat end
    _G.GetInstanceInfo = function() return "", "", 0, "", 0, 0, false, state.instance end
    _G.issecretvalue = function(value) return value ~= nil and secret[value] == true end
    _G.C_AddOns = { IsAddOnLoaded = function() return state.polaris end }
    _G.C_SpellBook = { IsSpellKnown = function() return state.known end }
    _G.C_Spell = { GetSpellTexture = function(spell) return spell end,
      GetSpellCooldownDuration = function() return state.duration end }
    _G.C_LFGList = {
      GetSearchResultInfo = function()
        if state.activityIDs then return { activityIDs = state.activityIDs } end
      end,
      GetActivityInfoTable = function() return state.activity end,
      GetApplicationInfo = function(id) return id, "inviteaccepted", nil, 0, state.role end,
    }
    ns = {
      db = {},
      IsOn = function() return state.on end,
      Print = function(text) printed[#printed + 1] = text end,
      RegisterModule = function(_, m) module = m end,
      ApplyDefaults = function(t, d) for k, v in pairs(d) do if t[k] == nil then t[k] = v end end end,
      IconButtons = { ROLE_ATLAS = { HEALER = "healer" } },
      Widgets = { FLAT = {}, THEME = { bg = {}, border = {}, gold = {}, text = {}, muted = {} },
        Button = function(p)
          state.close = Frames.new(p)
          return state.close
        end },
      PanelDock = { GhostDrag = function(_, _, opts)
        state.drag = opts
        return {}
      end },
      PanelMove = { Register = function(_, spec) state.move = spec end },
    }
    _G.Round = function(v) return math.floor(v + 0.5) end
    for _, path in ipairs({ "UI/NoticePanel.lua", "Modules/JoinedGroup/JoinedGroupRules.lua" }) do
      assert(loadfile(path))("LittleThings", ns)
    end
    local new = ns.NoticePanel.New
    ns.NoticePanel.New = function(spec)
      state.panel = new(spec)
      return state.panel
    end
    for _, path in ipairs({ "Modules/JoinedGroup/JoinedGroupCard.lua", "Modules/JoinedGroup/JoinedGroup.lua" }) do
      assert(loadfile(path))("LittleThings", ns)
    end
    module.Enable()
  end)

  it("opens one card and prints one line, although several events come", function()
    join()
    assert.is_true(shown())
    assert.is_true(has("Murder Row"))
    assert.is_true(has("+12 chill"))
    assert.is_true(has("Healer"))
    assert.same({ "Joined: Murder Row - +12 chill - Healer. /lt group shows it again." }, printed)
  end)

  it("does nothing for an application that was not accepted, or a group that is not Mythic+", function()
    fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 7, "declined", "applied", "x")
    state.grouped = true
    fire("GROUP_JOINED", HOME, "guid")
    assert.is_false(shown())
    state.activity.isMythicPlusActivity = false
    join(8)
    assert.is_false(shown())
    assert.same({}, printed)
  end)

  it("gives no card and no error when the game hides or lacks the group's data", function()
    local hidden = setmetatable({}, { __index = function() error("a secret table was read") end })
    state.activityIDs, secret[hidden] = hidden, true
    join()
    state.activityIDs = { 55 }
    secret = { [55] = true }
    join()
    secret, state.activityIDs = {}, {}
    join()
    state.activityIDs = nil
    join()
    state.activityIDs, state.activity = { 55 }, nil
    join()
    assert.is_false(shown())
  end)

  it("shows the card without a role the game does not tell", function()
    state.role = nil
    join()
    assert.is_true(shown())
    assert.same({ "Joined: Murder Row - +12 chill. /lt group shows it again." }, printed)
  end)

  it("casts the dungeon's portal from a button that never touches the card", function()
    join()
    assert.is_true(castable())
    assert.equals("spell", button():GetAttribute("type"))
    assert.equals(1286809, button():GetAttribute("spell"))
    local container = button():GetParent()
    assert.equals("[combat] hide; [group] show; hide", drivers[container])
    assert.equals(UIParent, container:GetParent())
    for _, point in ipairs(container.points) do assert.equals(UIParent, point[2]) end
    for _, point in ipairs(button().points) do assert.equals(container, point[2]) end
  end)

  it("puts the button exactly over the picture on the card", function()
    join()
    local container = button():GetParent()
    assert.same({ container:GetSize() }, { state.panel.frame:GetSize() })
    assert.same(state.panel.frame.points, container.points)
    assert.same({ "TOPRIGHT", container, "TOPRIGHT", -ns.NoticePanel.PAD, -ns.NoticePanel.HEAD }, button().points[1])
  end)

  it("moves the button with the card", function()
    join()
    function UIParent:GetCenter() return 800, 450 end
    function UIParent:GetTop() return 900 end
    state.drag.release({ GetLeft = function() return 100 end, GetWidth = function() return 344 end, GetTop = function() return 700 end })
    assert.same({ "TOP", UIParent, "TOP", -528, -200 }, button():GetParent().points[1])
  end)

  it("takes the button away with the card", function()
    join()
    state.close.scripts.OnClick()
    drive()
    assert.is_false(castable())
    assert.is_nil(next(drivers))
  end)

  it("hides the button in combat and says so", function()
    join()
    combat(true)
    assert.is_false(castable())
    assert.is_true(shown())
    assert.is_true(has("Portal available after combat"))
    combat(false)
    assert.is_true(castable())
    assert.is_true(has("Click the icon for the portal"))
  end)

  it("closes at once when the group is left in combat, and the old portal does not come back", function()
    join()
    combat(true)
    leave()
    assert.is_false(shown())
    state.grouped = true
    combat(false)
    assert.is_false(castable())
    assert.is_nil(next(drivers))
  end)

  it("shows a group joined in combat after it, with its own portal", function()
    join()
    combat(true)
    leave()
    state.activity = { fullName = "Ruby Life Pools (Mythic Keystone)", mapID = 2521, isMythicPlusActivity = true }
    join(8)
    assert.is_false(shown())
    combat(false)
    assert.is_true(shown())
    assert.is_true(castable())
    assert.equals(393256, button():GetAttribute("spell"))
  end)

  it("does not offer a portal you have not learned, or one it does not know", function()
    state.known = false
    join()
    assert.is_true(shown())
    assert.is_true(has("Portal not learned"))
    assert.is_nil(button())
    leave()
    state.known, state.activity.mapID = true, 1
    join()
    assert.is_true(shown())
    assert.is_false(has("Portal not learned"))
    assert.is_nil(button())
  end)

  it("closes when you enter the dungeon, not when you enter another instance", function()
    join()
    state.instance = 2521
    fire("PLAYER_ENTERING_WORLD")
    assert.is_true(shown())
    state.instance = 2813
    fire("PLAYER_ENTERING_WORLD")
    assert.is_false(shown())
  end)

  it("closes by itself with its button, but not when it was opened by hand", function()
    local frame = state.panel.frame
    join()
    function frame:IsMouseOver() return false end
    assert.is_true(has("Closes in 30 s"))
    frame.scripts.OnUpdate(frame, 30)
    drive()
    assert.is_false(shown())
    assert.is_false(castable())
    module.Reopen()
    assert.is_true(shown())
    assert.is_nil(frame.scripts.OnUpdate)
  end)

  it("closes when you use the dungeon's portal, not after another spell", function()
    join()
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 393256)
    secret = { [1286809] = true }
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1286809)
    assert.is_true(shown())
    secret = {}
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1286809)
    drive()
    assert.is_false(shown())
    assert.is_false(castable())
    module.Reopen()
    assert.is_true(shown())
  end)

  it("ignores spells while there is no group", function()
    assert.has_no.errors(function() fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1286809) end)
  end)

  it("keeps the card when a finder group inside the instance ends", function()
    join()
    fire("GROUP_LEFT", 2, "guid")
    assert.is_true(shown())
  end)

  it("shows the portal's cooldown, and none when the game gives none", function()
    join()
    assert.equals(state.duration, button().cooldown.duration)
    state.duration = nil
    fire("SPELL_UPDATE_COOLDOWN")
    assert.is_nil(button().cooldown.duration)
    combat(true)
    state.duration = {}
    fire("SPELL_UPDATE_COOLDOWN")
    assert.is_nil(button().cooldown.duration)
    combat(false)
    assert.equals(state.duration, button().cooldown.duration)
  end)

  it("reads a listing that was hidden at the invitation once the game shows it", function()
    state.activityIDs = nil
    join()
    state.now = 400
    fire("GROUP_ROSTER_UPDATE")
    assert.is_false(shown())
    state.activityIDs = { 55 }
    fire("PLAYER_ENTERING_WORLD")
    assert.is_true(shown())
    assert.equals(1, #printed)
  end)

  it("opens one card for a member of a party that moves to the new group", function()
    state.grouped = true
    fire("GROUP_JOINED", HOME, "old")
    state.now = 130
    fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 7, "inviteaccepted", "invited", "+12 chill")
    assert.is_false(shown())
    fire("LFG_LIST_JOINED_GROUP", 7, "+12 chill")
    fire("GROUP_LEFT", HOME, "old")
    fire("GROUP_JOINED", HOME, "guid")
    assert.is_true(shown())
    assert.equals(1, #printed)
    leave()
    assert.is_false(shown())
  end)

  it("leaves the button alone when the card is dragged or reset in combat", function()
    join()
    combat(true)
    function UIParent:GetCenter() return 800, 450 end
    function UIParent:GetTop() return 900 end
    state.drag.release({ GetLeft = function() return 100 end, GetWidth = function() return 344 end, GetTop = function() return 700 end })
    combat(false)
    assert.same({ "TOP", UIParent, "TOP", -528, -200 }, button():GetParent().points[1])
  end)

  it("opens again by hand while the group lasts", function()
    module.Reopen()
    assert.equals("No group to show.", printed[1])
    join()
    state.close.scripts.OnClick()
    combat(true)
    module.Reopen()
    assert.equals("The group card opens out of combat only.", printed[3])
    combat(false)
    module.Reopen()
    assert.is_true(shown())
    assert.is_true(castable())
    leave()
    module.Reopen()
    assert.equals("No group to show.", printed[4])
  end)

  it("shows a picture of the button in Move panels, not the button", function()
    state.move.setMoving(true)
    assert.is_true(state.panel.frame:IsShown())
    assert.is_true(has("Click the icon for the portal"))
    assert.is_nil(button())
  end)

  it("closes and forgets the group when it is switched off, also in combat", function()
    join()
    combat(true)
    state.on = false
    module.OnSwitch(false)
    assert.is_false(shown())
    combat(false)
    assert.is_false(castable())
    state.on = true
    module.OnSwitch(true)
    module.Reopen()
    assert.equals("No group to show.", printed[2])
  end)

  it("names Keystone Polaris only when it is there", function()
    local notes = 0
    local page = { Group = function() return { Note = function() notes = notes + 1 end } end }
    module.Pages(page)
    assert.equals(0, notes)
    state.polaris = true
    module.Pages(page)
    assert.equals(1, notes)
  end)
end)
