-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
package.path = "./Modules/GearCompare/?.lua;" .. package.path
local Best = require("BestGearRules")

local nextID
local function item(loc, level, stats)
  nextID = nextID + 1
  local piece = { equipLoc = loc, level = level, primary = 100, haste = 0, crit = 0, mastery = 0, vers = 0, itemID = nextID }
  for key, value in pairs(stats or {}) do piece[key] = value end
  return piece
end

local function now(steps, weights, ratings)
  return { steps = steps or { { stat = "haste" }, { stat = "crit" }, { stat = "mastery" }, { stat = "vers" } },
    weights = weights or { 0.9, 0.8, 0.6, 0.5 }, ratings = ratings or { haste = 500, crit = 500, mastery = 500, vers = 500 } }
end

local function put(plan)
  local slots = {}
  for _, swap in ipairs(plan.swaps) do slots[swap.slot] = swap.new end
  return slots
end

describe("best gear", function()
  before_each(function() nextID = 0 end)

  it("takes the higher item level even with worse stats, and never a lower one", function()
    local worn = { [1] = item("INVTYPE_HEAD", 334, { haste = 90, effect = true }), [2] = item("INVTYPE_NECK", 341) }
    local helm = item("INVTYPE_HEAD", 341, { vers = 50 })
    local neck = item("INVTYPE_NECK", 334, { primary = 900, haste = 900 })
    local plan = Best.Plan(worn, { helm, neck }, now(), 1)
    assert.equal(1, #plan.swaps)
    assert.same({ 1, helm, worn[1], 7 }, { plan.swaps[1].slot, plan.swaps[1].new, plan.swaps[1].old, plan.swaps[1].levels })
    assert.same({ -90, 50 }, { plan.change.haste, plan.change.vers })
    assert.same({}, plan.checks)
  end)

  it("reaches a haste goal once for the whole set", function()
    local steps = { { stat = "haste", ceiling = 600 }, { stat = "crit" }, { stat = "haste" } }
    local worn = { [1] = item("INVTYPE_HEAD", 334, { crit = 100 }), [2] = item("INVTYPE_NECK", 334, { crit = 100 }) }
    local helm, neck = item("INVTYPE_HEAD", 334, { haste = 100 }), item("INVTYPE_NECK", 334, { haste = 100 })
    local plan = Best.Plan(worn, { helm, neck }, now(steps, { 1, 0.6, 0.2 }), 1)
    assert.equal(1, #plan.swaps)
  end)

  it("keeps the 4 piece bonus with another piece and offers the left out one for a simulation", function()
    local set = { setID = 7 }
    local worn = { [1] = item("INVTYPE_HEAD", 334, set), [3] = item("INVTYPE_SHOULDER", 334, set), [5] = item("INVTYPE_CHEST", 334, set),
      [10] = item("INVTYPE_HAND", 334, set), [7] = item("INVTYPE_LEGS", 334, set) }
    local helm, legs = item("INVTYPE_HEAD", 344), item("INVTYPE_LEGS", 341)
    local plan = Best.Plan(worn, { helm, legs }, now(), 1)
    assert.same({ [1] = helm }, put(plan))
    assert.equal(1, #plan.checks)
    assert.same({ legs, "loses", 7 }, { plan.checks[1].item, plan.checks[1].reason, plan.checks[1].slot })
  end)

  it("names the set piece that completes a bonus", function()
    local set = { setID = 7 }
    local worn = { [1] = item("INVTYPE_HEAD", 334, set), [3] = item("INVTYPE_SHOULDER", 334, set), [5] = item("INVTYPE_CHEST", 334, set),
      [7] = item("INVTYPE_LEGS", 334, { haste = 50 }) }
    local legs = item("INVTYPE_LEGS", 334, set)
    local plan = Best.Plan(worn, { legs }, now(), 1)
    assert.same({}, plan.swaps)
    assert.same({ legs, "completes", 4 }, { plan.checks[1].item, plan.checks[1].reason, plan.checks[1].pieces })
  end)

  it("picks the best pair of rings without a lower ring or a second copy", function()
    local worn = { [11] = item("INVTYPE_FINGER", 341), [12] = item("INVTYPE_FINGER", 320) }
    local a, b, low = item("INVTYPE_FINGER", 337), item("INVTYPE_FINGER", 337, { haste = 50 }), item("INVTYPE_FINGER", 318)
    local plan = Best.Plan(worn, { a, b, low }, now(), 1)
    assert.same({ [12] = b }, put(plan))
    local copy = item("INVTYPE_FINGER", 350, { itemID = b.itemID })
    local two = Best.Plan(worn, { b, copy }, now(), 1)
    assert.same({ [12] = copy }, put(two))
  end)

  it("respects a limit such as two embellished pieces", function()
    local mark = { category = 512, limit = 1 }
    local worn = { [8] = item("INVTYPE_FEET", 334, mark), [9] = item("INVTYPE_WRIST", 334) }
    local wrist = item("INVTYPE_WRIST", 341, mark)
    local plan = Best.Plan(worn, { wrist }, now(), 1)
    assert.same({}, plan.swaps)
    assert.equal("limit", plan.checks[1].reason)
  end)

  it("keeps the weapon layout and the floor of each hand", function()
    local worn = { [16] = item("INVTYPE_WEAPON", 334), [17] = item("INVTYPE_HOLDABLE", 334) }
    local staff = item("INVTYPE_2HWEAPON", 350, { twoHand = true })
    local sword, lowOff = item("INVTYPE_WEAPONMAINHAND", 341), item("INVTYPE_HOLDABLE", 330)
    local plan = Best.Plan(worn, { staff, sword, lowOff }, now(), 1)
    assert.same({ [16] = sword }, put(plan))
    assert.same({ staff, "weapons" }, { plan.checks[1].item, plan.checks[1].reason })
    assert.equal(1, #plan.checks)
    local daggers = { [16] = item("INVTYPE_WEAPON", 334), [17] = item("INVTYPE_WEAPON", 334) }
    local a, b = item("INVTYPE_WEAPON", 341), item("INVTYPE_WEAPON", 340)
    assert.same({ [16] = a, [17] = b }, put(Best.Plan(daggers, { b, a }, now(), 1)))
    local two = { [16] = item("INVTYPE_2HWEAPON", 334, { twoHand = true }) }
    assert.same({ [16] = staff }, put(Best.Plan(two, { staff, sword }, now(), 1)))
  end)

  it("sends trinkets and unrated effects of the same level to a simulation", function()
    local worn = { [13] = item("INVTYPE_TRINKET", 334), [14] = item("INVTYPE_TRINKET", 328), [2] = item("INVTYPE_NECK", 334, { effect = true }) }
    local trinket, neck = item("INVTYPE_TRINKET", 341), item("INVTYPE_NECK", 334, { haste = 80 })
    local plan = Best.Plan(worn, { trinket, neck, item("INVTYPE_TRINKET", 320) }, now(), 1)
    assert.same({}, plan.swaps)
    assert.same({ "trinket", "effect" }, { plan.checks[1].reason, plan.checks[2].reason })
    assert.equal(14, plan.checks[1].slot)
  end)

  it("takes back swaps that change next to nothing", function()
    local worn = { [1] = item("INVTYPE_HEAD", 334, { haste = 100 }) }
    local plan = Best.Plan(worn, { item("INVTYPE_HEAD", 334, { haste = 101 }) }, now(), 1)
    assert.same({}, plan.swaps)
    assert.equal(0, plan.change.haste)
  end)

  it("finds the same plan with single passes when there are too many combinations", function()
    local worn, pool = {}, {}
    for slot, loc in pairs({ [1] = "INVTYPE_HEAD", [2] = "INVTYPE_NECK", [6] = "INVTYPE_WAIST" }) do
      worn[slot] = item(loc, 334, { vers = 60 })
      pool[#pool + 1] = item(loc, 341, { haste = 70 })
      pool[#pool + 1] = item(loc, 341, { crit = 70 })
    end
    local all = Best.Plan(worn, pool, now(), 1)
    local limit = Best.MAX_TRIES
    Best.MAX_TRIES = 1
    local passes = Best.Plan(worn, pool, now(), 1)
    Best.MAX_TRIES = limit
    assert.is_true(all.exact)
    assert.is_false(passes.exact)
    assert.same(put(all), put(passes))
  end)

  it("keeps every other swap when the strongest weapon goes over a limit", function()
    local mark = { category = 512, limit = 2 }
    local worn = { [1] = item("INVTYPE_HEAD", 334), [8] = item("INVTYPE_FEET", 334, mark), [9] = item("INVTYPE_WRIST", 334, mark),
      [16] = item("INVTYPE_2HWEAPON", 334, { twoHand = true }) }
    local staff, helm = item("INVTYPE_2HWEAPON", 341, { twoHand = true, category = 512, limit = 2 }), item("INVTYPE_HEAD", 344)
    local neck = item("INVTYPE_NECK", 350, mark)
    local plan = Best.Plan(worn, { staff, helm, neck }, now(), 1)
    assert.same({ [1] = helm }, put(plan))
    assert.same({ "limit", "limit" }, { plan.checks[1].reason, plan.checks[2].reason })
  end)

  it("offers the next best piece when the best one is over a limit, rings too", function()
    local mark = { category = 512, limit = 1 }
    local worn = { [6] = item("INVTYPE_WAIST", 334), [8] = item("INVTYPE_FEET", 360, mark), [11] = item("INVTYPE_FINGER", 334), [12] = item("INVTYPE_FINGER", 334) }
    local waist, plain = item("INVTYPE_WAIST", 350, mark), item("INVTYPE_WAIST", 345)
    local ring, other = item("INVTYPE_FINGER", 350, mark), item("INVTYPE_FINGER", 340)
    local plan = Best.Plan(worn, { waist, plain, ring, other }, now(), 1)
    local slots = put(plan)
    assert.equal(plain, slots[6])
    assert.equal(other, slots[11] or slots[12])
    assert.equal(2, #plan.swaps)
    assert.same({ { waist, "limit" }, { ring, "limit" } },
      { { plan.checks[1].item, plan.checks[1].reason }, { plan.checks[2].item, plan.checks[2].reason } })
  end)

  it("puts a ring in the weaker slot when the other ring of its level has an effect", function()
    local worn = { [11] = item("INVTYPE_FINGER", 334, { haste = 20, effect = true }), [12] = item("INVTYPE_FINGER", 320, { haste = 90 }) }
    local ring = item("INVTYPE_FINGER", 334, { haste = 80 })
    local plan = Best.Plan(worn, { ring }, now(), 1)
    assert.same({ [12] = ring }, put(plan))
    assert.equal(14, plan.swaps[1].levels)
    local copy = item("INVTYPE_FINGER", 341, { effect = true, itemID = worn[11].itemID })
    local levels = 0
    for _, swap in ipairs(Best.Plan(worn, { ring, copy }, now(), 1).swaps) do levels = levels + swap.levels end
    assert.equal(21, levels)
  end)

  it("replaces the only worn ring with a stronger copy", function()
    local worn = { [12] = item("INVTYPE_FINGER", 334) }
    local copy = item("INVTYPE_FINGER", 341, { itemID = worn[12].itemID })
    local plan = Best.Plan(worn, { copy }, now(), 1)
    assert.equal(1, #plan.swaps)
    assert.same({ 12, worn[12], copy, 7 }, { plan.swaps[1].slot, plan.swaps[1].old, plan.swaps[1].new, plan.swaps[1].levels })
  end)

  it("never trades a worn effect for stats of the same level, not even along with another swap", function()
    local worn = { [1] = item("INVTYPE_HEAD", 334), [2] = item("INVTYPE_NECK", 334, { haste = 200, effect = true }) }
    local helm = item("INVTYPE_HEAD", 334, { haste = 90 })
    local plan = Best.Plan(worn, { helm, item("INVTYPE_NECK", 334, { haste = 202 }) }, now(), 1)
    assert.same({ [1] = helm }, put(plan))
    assert.same({}, plan.checks)
  end)

  it("names the piece with an effect beside the one it picked at the same level", function()
    local worn = { [2] = item("INVTYPE_NECK", 320) }
    local plain, effect = item("INVTYPE_NECK", 334, { haste = 60 }), item("INVTYPE_NECK", 334, { haste = 50, effect = true })
    local plan = Best.Plan(worn, { plain, effect }, now(), 1)
    assert.same({ [2] = plain }, put(plan))
    assert.same({ effect, plain, "effect" }, { plan.checks[1].item, plan.checks[1].old, plan.checks[1].reason })
  end)

  it("handles an empty off hand and two copies of a unique weapon", function()
    local worn = { [16] = item("INVTYPE_WEAPON", 334) }
    local sword, orb = item("INVTYPE_WEAPON", 350), item("INVTYPE_HOLDABLE", 330)
    assert.same({ [16] = sword }, put(Best.Plan(worn, { sword }, now(), 1)))
    assert.same({ [16] = sword, [17] = orb }, put(Best.Plan(worn, { sword, orb }, now(), 1)))
    local pair = { [16] = item("INVTYPE_WEAPON", 334), [17] = item("INVTYPE_WEAPON", 334) }
    local one = item("INVTYPE_WEAPON", 341, { unique = true })
    local copy = item("INVTYPE_WEAPON", 341, { unique = true, itemID = one.itemID })
    assert.equal(1, #Best.Plan(pair, { one, copy }, now(), 1).swaps)
  end)
end)
