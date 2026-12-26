-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
describe("JoinedGroupRules", function()
  local Rules, state

  local function group(id, mapID)
    return { id = id or 7, title = "t", dungeon = "Murder Row", mapID = mapID or 2813, role = "HEALER", mythicPlus = true }
  end

  local function step(now, world)
    world = world or {}
    world.now = now
    if world.grouped == nil then world.grouped = true end
    return Rules.Step(state, world)
  end

  local function join(info, now)
    Rules.Invited(state, info, now)
    Rules.Joined(state, now)
  end

  before_each(function()
    local ns = {}
    assert(loadfile("Modules/JoinedGroup/JoinedGroupRules.lua"))("LittleThings", ns)
    Rules, state = ns.JoinedGroupRules, {}
  end)

  it("opens once per group, whatever order the events come in", function()
    Rules.Joined(state, 0)
    Rules.Invited(state, group(), 1)
    assert.equals("open", step(1))
    Rules.Invited(state, group(), 2)
    Rules.Joined(state, 2)
    assert.is_nil(step(2))
  end)

  it("does not take the party you were already in for the join", function()
    Rules.Invited(state, group(), 0)
    assert.is_nil(step(0))
    Rules.Joined(state, 1)
    assert.equals("open", step(1))
  end)

  it("drops an invitation that never became a group", function()
    join(group(), 0)
    assert.is_nil(step(59, { grouped = false }))
    assert.is_nil(step(61, { grouped = false }))
    assert.is_nil(step(62))
    assert.is_nil(state.current)
  end)

  it("does not count a join long before or after the invitation", function()
    Rules.Joined(state, 0)
    Rules.Invited(state, group(), 61)
    assert.is_nil(step(61))
  end)

  it("does not take a friend's party joined a moment ago for the join", function()
    Rules.Joined(state, 0, "old")
    Rules.Invited(state, group(), 30)
    assert.is_nil(step(30))
    Rules.Joined(state, 31, "new")
    assert.equals("open", step(31))
  end)

  it("drops an accepted invitation that is cancelled after all", function()
    Rules.Invited(state, group(), 0)
    Rules.Cancelled(state, 8)
    assert.equals(7, state.pending.id)
    Rules.Cancelled(state, 7)
    Rules.Joined(state, 5, "friends")
    assert.is_nil(step(5))
  end)

  it("keeps the new group when the party you came with is left after the join", function()
    for _, named in ipairs({ true, false }) do
      state = {}
      Rules.Joined(state, 0, "old")
      Rules.Invited(state, group(), 30)
      Rules.Joined(state, 31, named and "new" or nil)
      assert.equals("open", step(31))
      assert.is_false(Rules.Left(state, "old"))
      assert.equals(7, state.current.id)
      Rules.Joined(state, 32, "new")
      assert.is_true(Rules.Left(state, "new"))
      assert.is_nil(state.current)
    end
  end)

  it("ends the old group when it is left before the next join", function()
    Rules.Invited(state, group(7), 0)
    Rules.Joined(state, 0, "a")
    step(0)
    Rules.Invited(state, group(8), 100)
    assert.is_true(Rules.Left(state, "a"))
    assert.is_nil(state.current)
    Rules.Joined(state, 101, "b")
    assert.equals("open", step(101))
    assert.equals(8, state.current.id)
  end)

  it("waits for the end of combat, however long it takes", function()
    join(group(), 0)
    assert.is_nil(step(1, { combat = true }))
    assert.is_nil(step(300, { combat = true }))
    assert.equals("open", step(301))
  end)

  it("closes inside the dungeon and stays open in another instance", function()
    join(group(), 0)
    step(0)
    assert.is_nil(step(9, { instanceMap = 2521 }))
    assert.equals("close", step(9, { instanceMap = 2813 }))
    assert.is_nil(step(10))
  end)

  it("does not open any more once you are in the dungeon", function()
    join(group(), 0)
    assert.is_nil(step(0, { combat = true }))
    assert.equals("close", step(1, { instanceMap = 2813 }))
    assert.is_nil(step(2))
  end)

  it("opens again for the next group, also with the same search result", function()
    join(group(), 0)
    step(0)
    Rules.Left(state)
    assert.is_nil(state.current)
    Rules.Invited(state, group(), 30)
    assert.is_nil(step(30))
    Rules.Joined(state, 31)
    assert.equals("open", step(31))
  end)

  it("takes the later of two invitations", function()
    Rules.Invited(state, group(7), 0)
    join(group(8, 2521), 1)
    assert.equals("open", step(1))
    assert.equals(8, state.current.id)
  end)

  it("ignores groups that are not Mythic+", function()
    local raid = group()
    raid.mythicPlus = false
    join(raid, 0)
    assert.is_nil(step(0))
    assert.is_nil(state.current)
  end)

  it("knows the portal of a dungeon and whether you can cast it", function()
    assert.same({ 1286809, "cast" }, { Rules.Portal(2813, function() return true end) })
    assert.same({ 1286809, "unlearned" }, { Rules.Portal(2813, function() return false end) })
    assert.equals("none", select(2, Rules.Portal(1, function() return true end)))
  end)
end)
