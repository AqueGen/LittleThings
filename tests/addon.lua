-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

local Addon = {}

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end

local plainXpcall = xpcall

local real = {
  xpcall = function(fn, handler, ...)
    local args, count = { ... }, select("#", ...)
    return plainXpcall(function() return fn(unpack(args, 1, count)) end, handler)
  end,
  CopyTable = copy,
  wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
  tContains = function(list, value)
    for _, item in ipairs(list) do if item == value then return true end end
    return false
  end,
  tinsert = table.insert,
  strmatch = string.match,
  Round = function(value) return math.floor(value + 0.5) end,
  issecretvalue = function() return false end,
  UnitClass = function() return "Paladin", "PALADIN", 2 end,
  UnitLevel = function() return 90 end,
  GetServerTime = function() return 0 end,
  GetTime = function() return 0 end,
  date = os.date,
  GetEffectiveScale = function() return 1 end,
  GetCombatRating = function(id) return id * 10 end,
  GetCombatRatingBonus = function() return 0 end,
  GetCombatRatingBonusForCombatRatingValue = function(_, value) return value / 50 end,
  GetHaste = function() return 10 end,
  GetCritChance = function() return 10 end,
  GetRangedCritChance = function() return 10 end,
  GetSpellCritChance = function() return 10 end,
  GetMasteryEffect = function() return 10, 1 end,
  GetVersatilityBonus = function() return 0 end,
  GetNumClasses = function() return 1 end,
  GetSpecializationInfoForClassID = function(_, i) return 64 + i, "Spec " .. i, "", 1, i == 1 and "HEALER" or "TANK" end,
  CR_HASTE_MELEE = 18, CR_CRIT_MELEE = 9, CR_MASTERY = 26, CR_VERSATILITY_DAMAGE_DONE = 29,
}

local NAMESPACES = {
  C_SpecializationInfo = {
    GetSpecialization = function() return 1 end,
    GetSpecializationInfo = function(i) return 64 + i, "Spec " .. i, "", 1, i == 1 and "HEALER" or "TANK", 4 end,
    GetNumSpecializationsForClassID = function() return 3 end,
  },
  C_CreatureInfo = { GetClassInfo = function() return { classID = 2, classFile = "PALADIN" } end },
  C_DamageMeter = { IsDamageMeterAvailable = function() return true end },
  C_CVar = {
    GetCVar = function() return "0" end,
    GetCVarBool = function() return false end,
  },
}

-- Loads every file of the TOC over a stubbed game and logs in with the given saved variables
function Addon.load(db, charDb, globals)
  local state = { combat = false, popups = {}, timers = {}, errors = {}, cvars = {} }
  local frames = Frames.tracker()
  local env = {}
  for k, v in pairs(real) do env[k] = v end
  for name, namespace in pairs(NAMESPACES) do
    env[name] = setmetatable(copy(namespace), { __index = function() return function() end end })
  end
  env.C_CVar.SetCVar = function(...) state.cvars[#state.cvars + 1] = { ... } end
  env.LibStub = false
  local number = 0
  env.Enum = setmetatable({}, { __index = function(enums, name)
    enums[name] = setmetatable({}, { __index = function(values, key)
      number = number + 1
      values[key] = number
      return number
    end })
    return enums[name]
  end })
  env.StaticPopupDialogs, env.UISpecialFrames, env.SlashCmdList = {}, {}, {}
  env.StaticPopup_Show = function(name) state.popups[#state.popups + 1] = name end
  env.InCombatLockdown = function() return state.combat end
  env.CreateFrame = frames.CreateFrame
  env.geterrorhandler = function() return function(err) state.errors[#state.errors + 1] = tostring(err) end end
  env.C_Timer = { After = function(_, fn) state.timers[#state.timers + 1] = fn end, NewTicker = function() return { Cancel = function() end } end }
  env.GameTooltip = Frames.new()
  env.LittleThingsDB, env.LittleThingsCharDB = db, charDb
  for k, v in pairs(globals or {}) do env[k] = v end

  local kept = {}
  for k in pairs(env) do kept[k] = rawget(_G, k) end
  for k, v in pairs(env) do rawset(_G, k, v or nil) end
  local before = {}
  for k in pairs(_G) do before[k] = true end
  local meta = getmetatable(_G)
  setmetatable(_G, { __index = function(_, name)
    if type(name) ~= "string" or name:find("^LittleThings") or name:find("^DamageMeter") then return nil end
    if name:find("^RAID_TARGET_") or name:find("^WORLD_MARKER") or name == "LFGListFrame" or name == "LibStub" or name == "ClassCodexSource" then return nil end
    if name:find("^[%u%d_]+$") then return name end
    if name:find("Frame$") or name == "UIParent" or name:find("^NumberFont") then
      local f = frames.CreateFrame("Frame")
      rawset(_G, name, f)
      return f
    end
    if name:find("^%u") then return setmetatable({}, { __call = function() end, __index = function() return function() end end }) end
  end })

  function state.unload()
    setmetatable(_G, meta)
    for k in pairs(_G) do if not before[k] then rawset(_G, k, nil) end end
    for k in pairs(env) do rawset(_G, k, kept[k]) end
  end

  local ns = {}
  state.ns, state.frames = ns, frames
  local ok, err = pcall(function()
  Frames.loadVelvet()
  CreateColor = function(...) return { WrapTextInColorCode = function(_, text) return text end, ... } end
  for line in io.lines("LittleThings.toc") do
    local path = line:gsub("%s+$", "")
    if path:find("%.lua$") and not path:find("^#") then
      assert(loadfile((path:gsub("\\", "/"))))("LittleThings", ns)
    end
  end
  for _, f in ipairs(frames.all) do
    if f.kind == "Frame" and f.events and f.events.PLAYER_LOGIN then f.scripts.OnEvent(f, "PLAYER_LOGIN") end
  end
  end)
  if not ok then
    state.unload()
    error(err, 0)
  end
  state.db, state.charDb = LittleThingsDB, LittleThingsCharDB
  return state
end

Addon.copy = copy

return Addon
