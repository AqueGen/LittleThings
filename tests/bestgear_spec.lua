-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
describe("best gear list", function()
  local ns, module, bags, facts, onEvent, viewable

  before_each(function()
    bags, facts, viewable = {}, {}, {}
    local events = {}
    ns = { Widgets = { THEME = {} }, BestGearRules = {}, GearCompareLook = {}, IsOn = function() return true end,
      RegisterModule = function(_, m) module = m end, GearCompare = { Item = function(link) return facts[link] end } }
    _G.C_Container = { GetContainerNumSlots = function(bag) return bags[bag] and #bags[bag] or 0 end,
      GetContainerItemLink = function(bag, slot) return bags[bag][slot] end }
    _G.C_Item = { IsEquippableItem = function(link) return link ~= "potion" end, IsBound = function(place) return place.bag ~= 1 end }
    _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
    _G.Enum = { BankType = { Character = 0, Account = 2 }, BagIndex = { Backpack = 0 } }
    _G.NUM_BAG_SLOTS = 4
    _G.C_Bank = { CanViewBank = function(kind) return viewable[kind] ~= nil end, FetchPurchasedBankTabIDs = function(kind) return viewable[kind] end }
    _G.C_Timer = { After = function(_, fn) fn() end }
    _G.CopyTable = function(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
    _G.date = function() return "16:20" end
    _G.CreateFrame = function()
      return { RegisterEvent = function() end, RegisterUnitEvent = function() end, SetScript = function(_, _, fn) onEvent = fn end }
    end
    assert(loadfile("Modules/GearCompare/BestGear.lua"))("LittleThings", ns)
    module.Enable()
  end)

  it("reads the bags, and keeps the bank after it closes", function()
    bags = { [0] = { "helm", "potion" }, [1] = { "helm" }, [6] = { "ring" }, [15] = { "cloak" } }
    facts = { helm = { level = 341 }, ring = { level = 334 }, cloak = false }
    viewable = { [0] = { 6 }, [2] = { 15 } }
    assert.equal(2, #ns.BestGear.Pool())
    onEvent(nil, "BANKFRAME_OPENED")
    assert.equal(3, #ns.BestGear.Pool())
    bags[6] = { "potion" }
    onEvent(nil, "BAG_UPDATE_DELAYED")
    assert.equal(2, #ns.BestGear.Pool())
    bags[6] = { "potion", "ring" }
    onEvent(nil, "BAG_UPDATE_DELAYED")
    viewable = {}
    bags[6] = nil
    onEvent(nil, "BANKFRAME_CLOSED")
    onEvent(nil, "BAG_UPDATE_DELAYED")
    local pool = ns.BestGear.Pool()
    assert.equal(3, #pool)
    assert.not_equal(pool[1], pool[2])
    assert.same({ "bags", false, true, "bank" }, { pool[1].place, pool[1].binds, pool[2].binds, pool[3].place })
  end)

  it("waits while the game is loading an item", function()
    bags = { [0] = { "unknown" } }
    assert.is_nil(ns.BestGear.Pool())
  end)

  it("says in words why a piece is listed", function()
    local plain, dressed = { link = "item:1:::::" }, { link = "item:2:7355::::" , effect = true }
    assert.equal("7 item levels higher. The worn piece has an effect stats cannot rate. You lose the old gems or enchant. Binds on equip",
      ns.BestGear.SwapNote({ old = dressed, new = { link = plain.link, binds = true }, levels = 7 }))
    assert.equal("Same item level, better by stats alone", ns.BestGear.SwapNote({ old = plain, new = plain, levels = 0 }))
    assert.equal("Completes your 4 piece bonus", ns.BestGear.CheckNote({ reason = "completes", pieces = 4 }))
  end)
end)
