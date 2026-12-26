-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = {}
ns.RemindersRules = Rules

-- Upgrade track (trackStringID) to its crest currency, this season's; a higher id is a better track
Rules.CREST = { [971] = 3442, [972] = 3443, [973] = 3444, [974] = 3445, [978] = 3446 }
Rules.BONUS_ROLL = 3418
Rules.KEEP = 28 * 86400

function Rules.Key(name, realm)
    return name .. "-" .. realm
end

function Rules.Crests(pieces, held)
    local count = {}
    for _, piece in ipairs(pieces) do
        local current, max = piece.current or 0, piece.max or 0
        if piece.track and Rules.CREST[piece.track] and current > 0 and current < max then
            count[piece.track] = (count[piece.track] or 0) + 1
        end
    end
    local found = {}
    for track, number in pairs(count) do
        local currency = Rules.CREST[track]
        local crests = held[currency] or 0
        if crests > 0 then
            found[#found + 1] = { track = track, currency = currency, pieces = number, crests = crests }
        end
    end
    table.sort(found, function(a, b) return a.track > b.track end)
    return found
end

local function Old(snapshot, now)
    return now - (snapshot.seen or 0) > Rules.KEEP
end

function Rules.Other(snapshot, now)
    if Old(snapshot, now) then return nil end
    if snapshot.waiting then return "waiting" end
    if snapshot.unlocked and now >= snapshot.reset then return "probably" end
end

function Rules.Others(characters, own, now)
    local found = {}
    for key, snapshot in pairs(characters) do
        local state = key ~= own and Rules.Other(snapshot, now)
        if state then
            found[#found + 1] = { key = key, name = snapshot.name, class = snapshot.class, state = state, seen = snapshot.seen }
        end
    end
    table.sort(found, function(a, b)
        if a.state ~= b.state then return a.state == "waiting" end
        return a.key < b.key
    end)
    return found
end

function Rules.Prune(characters, now)
    for key, snapshot in pairs(characters) do
        if Old(snapshot, now) then characters[key] = nil end
    end
end

local OTHER = { waiting = "%s: vault waiting, seen %s", probably = "%s: vault probably waiting, seen %s" }

function Rules.Lines(input)
    local options, lines = input.options, {}
    if options.vault and input.vault then
        lines[#lines + 1] = { key = "vault", text = "Great Vault: a reward is waiting" }
    end
    for _, crest in ipairs(options.crests and input.crests or {}) do
        local pieces = crest.pieces == 1 and "1 piece" or crest.pieces .. " pieces"
        lines[#lines + 1] = { key = "crests", currency = crest.currency,
            text = ("%s to upgrade, you have %d %s"):format(pieces, crest.crests, input.currencyName(crest.currency)) }
    end
    if options.rolls and input.rolls > 0 then
        lines[#lines + 1] = { key = "rolls", currency = Rules.BONUS_ROLL,
            text = ("You have %d %s"):format(input.rolls, input.currencyName(Rules.BONUS_ROLL)) }
    end
    for _, other in ipairs(options.others and input.others or {}) do
        lines[#lines + 1] = { key = "others", class = other.class,
            text = OTHER[other.state]:format(other.name, input.date(other.seen)) }
    end
    return lines
end
