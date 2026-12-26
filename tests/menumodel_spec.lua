-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
package.path = "./UI/?.lua;" .. package.path

local MenuModel = require("MenuModel")

local MODULES = {
  { key = "groupFinder", group = "Group content", label = "Group finder" },
  { key = "applicantSort", parent = "groupFinder", label = "Keys" },
  { key = "groupLeader", group = "Group content", label = "Group leader icons" },
  { key = "damageMeter", group = "Combat", label = "Damage meter" },
  { key = "journalLoot", group = "Character and loot", label = "Journal loot" },
}

local EXTRAS = { { key = "damageMeterWindows", label = "Meter windows", after = "damageMeter" } }

local function flatten(groups)
  local list = {}
  for _, group in ipairs(groups) do
    for _, entry in ipairs(group.entries) do
      list[#list + 1] = group.title .. ":" .. entry.key
    end
  end
  return list
end

describe("MenuModel.Build", function()
  it("keeps the group and module order and leaves child rows off the menu", function()
    local groups = MenuModel.Build(MODULES, EXTRAS, function() return false end)
    assert.same({
      "Group content:groupFinder",
      "Group content:groupLeader",
      "Combat:damageMeter",
      "Combat:damageMeterWindows",
      "Character and loot:journalLoot",
    }, flatten(groups))
  end)

  it("carries the labels", function()
    local groups = MenuModel.Build(MODULES, EXTRAS, function() return false end)
    assert.equals("Meter windows", groups[2].entries[2].label)
  end)

  it("collects modules without a page of their own in one entry of their group", function()
    local hasPage = function(key) return key ~= "groupLeader" and key ~= "journalLoot" end
    local groups = MenuModel.Build(MODULES, EXTRAS, function() return false end, hasPage)
    assert.same({
      "Group content:groupFinder",
      "Group content:group:Group content",
      "Combat:damageMeter",
      "Combat:damageMeterWindows",
      "Character and loot:group:Character and loot",
    }, flatten(groups))
    assert.equals("Frames and chat", groups[1].entries[2].label)
    assert.same({ "groupLeader" }, groups[1].entries[2].switches)
    assert.same({ "journalLoot" }, groups[3].entries[1].switches)
  end)

  it("puts the shared entry last and greys it only when all of its modules are off", function()
    local modules = {
      { key = "groupLeader", group = "Party and raid", label = "Leader" },
      { key = "partySolo", group = "Party and raid", label = "Solo" },
      { key = "partyCalls", group = "Party and raid", label = "Calls" },
    }
    local hasPage = function(key) return key == "partyCalls" end
    local on = {}
    local function shared()
      local entries = MenuModel.Build(modules, {}, function(key) return on[key] == true end, hasPage)[1].entries
      assert.equals("partyCalls", entries[1].key)
      return entries[2]
    end
    assert.is_false(shared().on)
    on.partySolo = true
    assert.is_true(shared().on)
  end)

  it("adds no shared entry when every module has settings", function()
    local groups = MenuModel.Build(MODULES, EXTRAS, function() return false end, function() return true end)
    for _, group in ipairs(groups) do
      for _, entry in ipairs(group.entries) do assert.is_nil(entry.switches) end
    end
  end)

  it("keeps a module with child switches on the menu", function()
    local groups = MenuModel.Build(MODULES, EXTRAS, function() return false end, function() return false end)
    assert.equals("groupFinder", groups[1].entries[1].key)
  end)

  it("marks each entry on or off from the switch lookup", function()
    local groups = MenuModel.Build(MODULES, EXTRAS, function(key) return key == "groupFinder" or key == "damageMeterWindows" end)
    assert.is_true(groups[1].entries[1].on)
    assert.is_false(groups[1].entries[2].on)
    assert.is_false(groups[2].entries[1].on)
    assert.is_true(groups[2].entries[2].on)
  end)
end)
