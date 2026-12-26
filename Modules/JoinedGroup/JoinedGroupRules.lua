-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = {}
ns.JoinedGroupRules = Rules

-- Season table: instance map of the dungeon to its teleport spell
Rules.PORTALS = {
    [1762] = 1286831,
    [1877] = 1286828,
    [2521] = 393256,
    [2813] = 1286809,
    [2825] = 1286807,
    [2859] = 1286801,
    [2923] = 1286804,
    [2993] = 1286812,
}
-- Seconds the join may come after the accepted invitation, or, when the events come the other way round, before it
Rules.WAIT, Rules.EARLY = 60, 2

-- state: pending and invitedAt until the join comes, then current for as long as the group lasts
-- info: { id, title, dungeon, mapID, role, mythicPlus }; the title is protected text and is only handed on
function Rules.Invited(state, info, now)
    if state.current and state.current.id == info.id then return end
    state.pending, state.invitedAt = info.mythicPlus and info or nil, now
    state.cameWith = state.party and state.partyAt < now - Rules.EARLY and state.party or nil
end

function Rules.Cancelled(state, id)
    if state.pending and state.pending.id == id then state.pending = nil end
end

-- party: the GUID, when the event names it
function Rules.Joined(state, now, party)
    state.joinedAt = now
    if party then state.party, state.partyAt = party, now end
end

-- A whole party that moves to a new group leaves its old one, maybe after the join: that is not the end of the new group
function Rules.Left(state, party)
    if not state.pending and party and (party == state.cameWith or state.party and party ~= state.party) then return false end
    state.current, state.joinedAt, state.wanted, state.party = nil, nil, false, nil
    return true
end

local function JoinCame(state)
    local after = state.joinedAt and state.joinedAt - state.invitedAt
    return after ~= nil and after >= -Rules.EARLY and after <= Rules.WAIT
end

-- world: { now, grouped, combat, instanceMap }
function Rules.Step(state, world)
    if state.pending then
        if world.grouped and JoinCame(state) then
            state.current, state.pending, state.wanted = state.pending, nil, true
        elseif world.now - state.invitedAt > Rules.WAIT then
            state.pending = nil
        end
    end
    if not state.current then return end
    if world.instanceMap == state.current.mapID then
        state.wanted = false
        return "close"
    end
    if state.wanted and not world.combat then
        state.wanted = false
        return "open"
    end
end

function Rules.Portal(mapID, isKnown)
    local spell = Rules.PORTALS[mapID]
    if not spell then return nil, "none" end
    return spell, isKnown(spell) and "cast" or "unlearned"
end
