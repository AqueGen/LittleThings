-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
package.path = "./Modules/GearCompare/?.lua;" .. package.path
local Rules = require("GearCompareRules")

local function item(loc, primary, stats)
  local piece = { equipLoc = loc, primary = primary, haste = 0, crit = 0, mastery = 0, vers = 0, itemID = 1, level = 300 }
  for key, value in pairs(stats or {}) do piece[key] = value end
  return piece
end

local GUIDE = { { stat = "haste", ceiling = 1000 }, { stat = "crit" }, { stat = "mastery" }, { stat = "haste" }, { stat = "vers" } }
local FLAT = { 1, 0.8, 0.7, 0.6, 0.5 }

describe("gear compare worth", function()
  it("falls evenly from the first step to the last", function()
    local w = Rules.Weights(GUIDE, 80, 50)
    assert.near(0.8, w[1], 1e-9)
    assert.near(0.6, w[3], 1e-9)
    assert.near(0.4, w[5], 1e-9)
    assert.same({ 0.9 }, Rules.Weights({ { stat = "crit" } }, 90, 50))
  end)

  it("gives tied steps one worth and lets a step carry its own", function()
    local steps = { { stat = "haste" }, { stat = "crit", tie = true }, { stat = "mastery", worth = 112 }, { stat = "vers" } }
    local w = Rules.Weights(steps, 80, 50)
    assert.near(0.8, w[1], 1e-9)
    assert.near(0.8, w[2], 1e-9)
    assert.near(1.12, w[3], 1e-9)
    assert.near(0.4, w[4], 1e-9)
    assert.same({ 1, 1, 2, 3 }, (Rules.Ranks(steps)))
  end)

  it("counts a stat first up to its goal and by its later step above it", function()
    assert.near(100, Rules.Worth("haste", 100, 500, GUIDE, FLAT), 1e-9)
    assert.near(60, Rules.Worth("haste", 100, 1000, GUIDE, FLAT), 1e-9)
    assert.near(40 + 60 * 0.6, Rules.Worth("haste", 100, 960, GUIDE, FLAT), 1e-9)
  end)

  it("gives points past a goal with no later step, and unlisted stats, the lowest worth", function()
    local steps, weights = { { stat = "haste", ceiling = 10 }, { stat = "crit" } }, { 1, 0.5 }
    assert.near(10 + 45, Rules.Worth("haste", 100, 0, steps, weights), 1e-9)
    assert.near(50, Rules.Worth("vers", 100, 0, steps, weights), 1e-9)
  end)

  it("turns a goal percent into a rating", function()
    assert.near(780, Rules.Ceiling(22, 1100, 30, 0.025), 1e-9)
    assert.equals(0, Rules.Ceiling(5, 100, 30, 0.025))
    assert.is_nil(Rules.Ceiling(nil, 1100, 30, 0.025))
    assert.is_nil(Rules.Ceiling(22, 1100, 30, 0))
    assert.equals(1800, Rules.Ceiling(1800, 1100, 30, 0))
  end)
end)

describe("gear compare", function()
  local ratings = { haste = 1138, crit = 949, mastery = 846, vers = 269 }

  it("calls haste and versatility worse than crit and mastery once haste is at its goal", function()
    local worn = { [6] = item("INVTYPE_WAIST", 217, { crit = 52, mastery = 127, itemID = 2 }) }
    local belt = item("INVTYPE_WAIST", 217, { haste = 70, vers = 108 })
    local result = Rules.Compare(belt, worn, ratings, GUIDE, FLAT)
    assert.is_true(result.percent < -5)
    assert.equals("worse", Rules.Verdict(result, 1))
    assert.equals(70, result.change.haste)
  end)

  it("calls the same belt better while haste is short of its goal", function()
    local worn = { [6] = item("INVTYPE_WAIST", 217, { crit = 52, mastery = 27, itemID = 2 }) }
    local belt = item("INVTYPE_WAIST", 217, { haste = 79 })
    local low = { haste = 500, crit = 949, mastery = 846, vers = 269 }
    assert.equals("better", Rules.Verdict(Rules.Compare(belt, worn, low, GUIDE, FLAT), 1))
  end)

  it("compares a ring with the weaker one, or with the same ring when worn", function()
    local worn = { [11] = item("INVTYPE_FINGER", 0, { crit = 200, itemID = 2 }), [12] = item("INVTYPE_FINGER", 0, { crit = 100, itemID = 3 }) }
    assert.equals(50, Rules.Compare(item("INVTYPE_FINGER", 0, { crit = 150 }), worn, ratings, GUIDE, FLAT).change.crit)
    assert.equals(-50, Rules.Compare(item("INVTYPE_FINGER", 0, { crit = 150, itemID = 2 }), worn, ratings, GUIDE, FLAT).change.crit)
  end)

  it("weighs a two-hander against both hands and stays silent on half a pair", function()
    local staff = item("INVTYPE_2HWEAPON", 600, { twoHand = true })
    local pair = { [16] = item("INVTYPE_WEAPONMAINHAND", 400), [17] = item("INVTYPE_HOLDABLE", 100) }
    assert.near(20, Rules.Compare(staff, pair, ratings, GUIDE, FLAT).percent, 1e-9)
    assert.is_nil(Rules.Compare(item("INVTYPE_HOLDABLE", 100), { [16] = staff }, ratings, GUIDE, FLAT))
    assert.is_nil(Rules.Compare(item("INVTYPE_WEAPON", 400), { [16] = staff }, ratings, GUIDE, FLAT))
    assert.same({ { 16 }, { 17 } }, Rules.Swaps(staff, { [16] = staff, [17] = staff }))
  end)

  it("knows a wand is one-handed", function()
    assert.is_false(Rules.IsTwoHand("INVTYPE_RANGEDRIGHT", 19))
    assert.is_true(Rules.IsTwoHand("INVTYPE_RANGEDRIGHT", 3))
  end)

  it("counts an empty slot as better", function()
    local result = Rules.Compare(item("INVTYPE_HEAD", 10), {}, ratings, GUIDE, FLAT)
    assert.equals(100, result.percent)
  end)

  it("warns when a set piece comes off", function()
    local worn = { [1] = item("INVTYPE_HEAD", 100, { setID = 5 }) }
    assert.equals("caution", Rules.Verdict(Rules.Compare(item("INVTYPE_HEAD", 120), worn, ratings, GUIDE, FLAT), 1))
    assert.equals("better", Rules.Verdict(Rules.Compare(item("INVTYPE_HEAD", 120, { setID = 5 }), worn, ratings, GUIDE, FLAT), 1))
  end)
end)

describe("gear compare doubt", function()
  local function verdict(new, old)
    return Rules.Verdict(Rules.Compare(item("INVTYPE_NECK", new[1], { level = new[2], effect = new[3] }),
      { [2] = item("INVTYPE_NECK", old[1], { level = old[2], effect = old[3] }) }, { haste = 0, crit = 0, mastery = 0, vers = 0 }, GUIDE, FLAT), 1)
  end

  it("lets item level decide before stats and effects", function()
    assert.equals("unsure", verdict({ 108, 321 }, { 100, 341, true }))
    assert.equals("better", verdict({ 90, 341 }, { 100, 334, true }))
    assert.equals("better", verdict({ 108, 341 }, { 100, 334, true }))
    assert.equals("worse", verdict({ 90, 321, true }, { 100, 334 }))
    assert.equals("same", verdict({ 100, 321 }, { 100, 334 }))
    assert.equals("+", Rules.Text("better", -4, "percent"))
    assert.equals("+!", Rules.Text("caution", 0, "percent"))
  end)

  it("compares a ring with the one it does not fall below in item level", function()
    local worn = { [11] = item("INVTYPE_FINGER", 0, { crit = 100, itemID = 2, level = 334 }),
      [12] = item("INVTYPE_FINGER", 0, { crit = 120, itemID = 3, level = 311 }) }
    local ring = item("INVTYPE_FINGER", 0, { crit = 150, level = 318 })
    local result = Rules.Compare(ring, worn, { haste = 0, crit = 220, mastery = 0, vers = 0 }, GUIDE, FLAT)
    assert.equals(7, result.levels)
    assert.equals("better", Rules.Verdict(result, 1))
  end)

  it("lets a special effect decide at equal item level", function()
    assert.equals("unsure", verdict({ 108, 334 }, { 100, 334, true }))
    assert.equals("unsure", verdict({ 90, 334, true }, { 100, 334 }))
    assert.equals("better", verdict({ 108, 334, true }, { 100, 334, true }))
  end)

  it("keeps a possible upgrade when worse gear is hidden", function()
    assert.is_false(Rules.IsQuiet("unsure", -6))
    assert.is_true(Rules.IsQuiet("unsure", 8))
    assert.equals("?", Rules.Text("unsure", 8, "percent"))
  end)
end)

describe("gear compare text", function()
  it("shows a signed percent, capped at 99", function()
    assert.equals("+11%", Rules.Text("better", 11.2, "percent"))
    assert.equals("-7%", Rules.Text("worse", -6.6, "percent"))
    assert.equals("+99%", Rules.Text("better", 240, "percent"))
    assert.equals("+5%!", Rules.Text("caution", 5, "percent"))
    assert.equals("=", Rules.Text("same", 0.4, "percent"))
  end)

  it("shows only the sign on request", function()
    assert.equals("+", Rules.Text("better", 11, "sign"))
    assert.equals("-", Rules.Text("worse", -11, "sign"))
  end)
end)

describe("gear compare stat order", function()
  it("starts from the highest rating", function()
    local order = {}
    for i, step in ipairs(Rules.StartingSteps({ haste = 5, crit = 9, mastery = 5, vers = 1 })) do order[i] = step.stat end
    assert.same({ "crit", "haste", "mastery", "vers" }, order)
  end)

  local function shape(steps)
    local out = {}
    for i, step in ipairs(steps) do out[i] = (step.tie and "=" or "") .. step.stat end
    return table.concat(out, " ")
  end

  it("adds steps up to the cap and never removes the last one", function()
    local steps = { { stat = "haste" } }
    for _ = 1, 40 do Rules.AddStep(steps, "vers") end
    assert.equals(30, #steps)
    for _ = 1, 40 do Rules.RemoveStep(steps, 1) end
    assert.equals(1, #steps)
  end)

  it("keeps ties in place when a step moves or goes", function()
    local steps = { { stat = "haste" }, { stat = "crit", tie = true }, { stat = "mastery" }, { stat = "vers", tie = true } }
    Rules.MoveStep(steps, 2, -1)
    assert.equals("crit =haste mastery =vers", shape(steps))
    Rules.MoveStep(steps, 1, -1)
    Rules.MoveStep(steps, 4, 1)
    Rules.RemoveStep(steps, 3)
    assert.equals("crit =haste vers", shape(steps))
    Rules.RemoveStep(steps, 1)
    assert.equals("haste vers", shape(steps))
  end)

  it("reads a goal as a percent or a rating", function()
    assert.equals(22, Rules.Goal("22%"))
    assert.equals(22.5, Rules.Goal("22,5"))
    assert.equals("22.5%", Rules.GoalText(22.5))
    assert.equals("1800 rating", Rules.GoalText(Rules.Goal("1800")))
    assert.is_nil(Rules.Goal(""))
    assert.is_nil(Rules.Goal("0"))
  end)

  it("names places", function()
    local names = {}
    for i, n in ipairs({ 1, 2, 3, 4, 11, 12, 21, 22 }) do names[i] = Rules.Ordinal(n) end
    assert.same({ "1st", "2nd", "3rd", "4th", "11th", "12th", "21st", "22nd" }, names)
  end)
end)
