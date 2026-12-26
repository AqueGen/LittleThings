-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local ns = {}
assert(loadfile("Modules/Reminders/RemindersRules.lua"))("LittleThings", ns)
local Rules = ns.RemindersRules
local DAY = 86400

local function texts(input)
  input.options = input.options or { vault = true, crests = true, rolls = true, others = true }
  input.rolls = input.rolls or 0
  input.currencyName = function(id) return ({ [3445] = "Hero Mistcrest", [3418] = "Nebulous Voidcore" })[id] end
  input.date = function() return "3 Dec" end
  local found = {}
  for i, line in ipairs(Rules.Lines(input)) do found[i] = line.text end
  return found
end

describe("RemindersRules", function()
  it("counts worn pieces below the top rank of a known track, with crests in hand", function()
    assert.same({ { track = 974, currency = 3445, pieces = 2, crests = 266 } }, Rules.Crests({
      { track = 974, current = 2, max = 6 }, { track = 974, current = 5, max = 6 }, { track = 974, current = 6, max = 6 },
      { track = 973, current = 1, max = 6 }, { track = 974, current = 1, max = 0 }, { track = 1, current = 1, max = 6 }, {},
    }, { [3445] = 266, [3444] = 0 }))
  end)

  it("puts the best track first", function()
    local found = Rules.Crests({ { track = 972, current = 1, max = 6 }, { track = 978, current = 1, max = 6 }, { track = 973, current = 1, max = 6 } },
      { [3443] = 1, [3446] = 1, [3444] = 1 })
    assert.same({ 978, 973, 972 }, { found[1].track, found[2].track, found[3].track })
  end)

  it("knows a waiting vault, and one that opened with the weekly reset", function()
    assert.equals("waiting", Rules.Other({ waiting = true, seen = 100, reset = 200 }, 150))
    assert.is_nil(Rules.Other({ unlocked = true, seen = 100, reset = 200 }, 150))
    assert.equals("probably", Rules.Other({ unlocked = true, seen = 100, reset = 200 }, 200))
    assert.is_nil(Rules.Other({ seen = 100, reset = 200 }, 300))
    assert.is_nil(Rules.Other({ waiting = true, seen = 100, reset = 200 }, 101 + Rules.KEEP))
  end)

  it("lists other characters, waiting ones first, never the own one", function()
    local characters = {
      ["A-X"] = { name = "A", unlocked = true, reset = 0, seen = 1 },
      ["B-X"] = { name = "B", waiting = true, reset = 0, seen = 1 },
      ["B-Y"] = { name = "B", waiting = true, reset = 0, seen = 1 },
      ["C-X"] = { name = "C", waiting = true, reset = 0, seen = 1 },
    }
    local keys = {}
    for i, other in ipairs(Rules.Others(characters, "C-X", 2)) do keys[i] = other.key end
    assert.same({ "B-X", "B-Y", "A-X" }, keys)
  end)

  it("keeps two characters with one name apart by realm, and drops old snapshots", function()
    assert.are_not.equal(Rules.Key("Aque", "Kazzak"), Rules.Key("Aque", "Ravencrest"))
    local characters = { old = { seen = 0 }, new = { seen = 2 * DAY } }
    Rules.Prune(characters, 29 * DAY)
    assert.is_nil(characters.old)
    assert.is_truthy(characters.new)
  end)

  it("words each line", function()
    assert.same({ "Great Vault: a reward is waiting" }, texts({ vault = true }))
    assert.same({ "2 pieces to upgrade, you have 266 Hero Mistcrest" }, texts({ crests = { { currency = 3445, pieces = 2, crests = 266 } } }))
    assert.same({ "1 piece to upgrade, you have 5 Hero Mistcrest" }, texts({ crests = { { currency = 3445, pieces = 1, crests = 5 } } }))
    assert.same({ "You have 3 Nebulous Voidcore" }, texts({ rolls = 3 }))
    assert.same({ "Aque: vault waiting, seen 3 Dec", "Aque: vault probably waiting, seen 3 Dec" },
      texts({ others = { { name = "Aque", state = "waiting" }, { name = "Aque", state = "probably" } } }))
  end)

  it("says nothing about an unknown vault or a switched-off option", function()
    assert.same({}, texts({}))
    assert.same({}, texts({ vault = false }))
    assert.same({}, texts({ options = {}, vault = true, rolls = 3, crests = { { currency = 3445, pieces = 1, crests = 5 } },
      others = { { name = "Aque", state = "waiting" } } }))
  end)
end)
