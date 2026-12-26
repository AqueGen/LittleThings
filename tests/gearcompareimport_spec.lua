-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
package.path = "./Modules/GearCompare/?.lua;" .. package.path
local Import = require("GearCompareImport")

local RU = { haste = "Скорость", crit = "Критический удар", mastery = "Искусность", vers = "Универсальность" }

local function read(text, names)
  local steps = Import.Parse(text, names)
  return steps and Import.Write(steps)
end

describe("gear compare import", function()
  it("reads a guide's line with a goal, a repeat and a tie", function()
    local want = "Haste until 22% > Critical Strike = Mastery > Haste > Versatility"
    assert.equals(want, read("Haste to 22% > Crit = Mastery > Haste > Vers"))
    assert.equals(want, read("1. Haste (until 22%)\n2. Critical Strike / Mastery\n3. Haste\n4. Versatility"))
    assert.equals(want, read(want))
  end)

  it("reads a goal in rating and leaves list numbers alone", function()
    assert.equals("Haste until 1800 rating > Mastery", read("Haste (until 1,800 rating) > Mastery"))
    assert.equals("Haste > Mastery > Critical Strike", read("1. Haste 2. Mastery 3. Crit"))
    assert.equals("Haste > Mastery", read("Haste >= Mastery"))
  end)

  it("reads the client's own stat names in any case", function()
    assert.equals("Haste until 22% > Critical Strike > Mastery > Versatility",
      read("Скорость до 22% > критический удар > ИСКУСНОСТЬ > Универсальность", RU))
  end)

  it("reads a Pawn string as an order with worths", function()
    assert.equals("Critical Strike worth 60% = Versatility worth 60% > Mastery worth 50% > Haste worth 40%",
      read('( Pawn: v1: "Demo": Class=Warlock, Spec=Demonology, Intellect=10.00, CritRating=6.00, Versatility=6.00, MasteryRating=5.00, HasteRating=4.00 )'))
    assert.equals("Critical Strike > Haste", read('( Pawn: v1: "x": CritRating=6.1, HasteRating=6.0 )'))
  end)

  it("keeps worths through its own shared text", function()
    local text = "Haste until 22% worth 112% > Critical Strike worth 60% = Mastery"
    assert.equals(text, read(text))
  end)

  it("answers nil for text without a stat", function()
    assert.is_nil(Import.Parse("hello 22%"))
    assert.is_nil(Import.Parse("( Pawn: v1: )"))
  end)
end)

describe("gear compare guides", function()
  local source = { icyveins = {
    reference = { heroNames = { diabolist = "Diabolist" } },
    data = { WARLOCK = { demonology = { statPriority = {
      all = {
        all = { secondary = { { { stat = "haste", note = "to 22%" } }, { "crit", "mastery" }, { "haste" }, { "versatility" } } },
        pvp = { secondary = { { "versatility" }, { "haste" } } },
      },
      diabolist = { mplus = { secondary = { { "crit" } } } },
    } } } } } }

  it("lists the orders of one specialization, general first", function()
    local guides = Import.Guides(source, "WARLOCK", 266)
    local names = {}
    for i, guide in ipairs(guides) do names[i] = guide.name end
    assert.same({ "Icy Veins: general", "Icy Veins: PvP", "Icy Veins: Diabolist, Mythic+" }, names)
    assert.equals("Haste until 22% > Critical Strike = Mastery > Haste > Versatility", Import.Write(guides[1].steps))
  end)

  it("stays empty without the addon or when its data looks different", function()
    assert.same({}, Import.Guides(nil, "WARLOCK", 266))
    assert.same({}, Import.Guides(source, "WARLOCK", 265))
    assert.same({}, Import.Guides({ icyveins = { data = "x" }, ugg = 5 }, "WARLOCK", 266))
  end)
end)
