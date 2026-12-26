-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = {}

Rules.STATS = { "haste", "crit", "mastery", "vers" }
Rules.MAX_STEPS = 30

local SLOT = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
    INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10,
    INVTYPE_CLOAK = 15,
}
local PAIR = { INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 } }
local OFF_HAND = { INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }
local ONE_HAND = { INVTYPE_WEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_RANGEDRIGHT = true }
local TWO_HAND = { INVTYPE_2HWEAPON = true, INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true }
local MAIN, OFF = 16, 17
local WAND = 19

Rules.SLOT, Rules.OFF_HAND, Rules.ONE_HAND = SLOT, OFF_HAND, ONE_HAND
Rules.WORN_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, MAIN, OFF }

function Rules.IsTwoHand(equipLoc, subclassID)
    return TWO_HAND[equipLoc] == true and not (equipLoc == "INVTYPE_RANGEDRIGHT" and subclassID == WAND)
end

function Rules.CanJudge(equipLoc)
    return (SLOT[equipLoc] or PAIR[equipLoc] or OFF_HAND[equipLoc] or ONE_HAND[equipLoc] or TWO_HAND[equipLoc]) ~= nil
end

-- Which worn slots the item would empty, one list per way to put it on; nil when it needs a partner first.
function Rules.Swaps(item, worn)
    local loc = item.equipLoc
    if SLOT[loc] then return { { SLOT[loc] } } end

    local pair = PAIR[loc]
    if pair then
        for _, slot in ipairs(pair) do
            if worn[slot] and worn[slot].itemID == item.itemID then return { { slot } } end
        end
        return { { pair[1] }, { pair[2] } }
    end

    local main, off = worn[MAIN], worn[OFF]
    if item.twoHand then
        if off and off.twoHand then return { { MAIN }, { OFF } } end
        return { { MAIN, OFF } }
    end
    if main and main.twoHand then return nil end
    if OFF_HAND[loc] then return { { OFF } } end
    if ONE_HAND[loc] then
        if loc == "INVTYPE_WEAPON" and off and (off.equipLoc == "INVTYPE_WEAPON" or off.equipLoc == "INVTYPE_WEAPONOFFHAND") then
            return { { MAIN }, { OFF } }
        end
        return { { MAIN } }
    end
end

-- Steps tied to the one above share its rank.
function Rules.Ranks(steps)
    local ranks, rank = {}, 0
    for i, step in ipairs(steps) do
        if i == 1 or not step.tie then rank = rank + 1 end
        ranks[i] = rank
    end
    return ranks, rank
end

-- top: worth of the first rank in % of one main stat point; low: worth of the last rank in % of the first.
-- A step's own worth, also in % of a main stat point, wins.
function Rules.Weights(steps, top, low)
    local weights = {}
    local ranks, count = Rules.Ranks(steps)
    for i, step in ipairs(steps) do
        local down = count > 1 and (ranks[i] - 1) / (count - 1) or 0
        weights[i] = step.worth and step.worth / 100 or top / 100 * (1 - (1 - low / 100) * down)
    end
    return weights
end

-- The rating at which a stat reaches its goal percent.
function Rules.Ceiling(goal, rating, percent, perPoint)
    if not goal then return nil end
    if Rules.IsRating(goal) then return goal end
    if not perPoint or perPoint <= 0 then return nil end
    return math.max(rating + (goal - percent) / perPoint, 0)
end

function Rules.Worth(stat, amount, from, steps, weights)
    local total, left = 0, amount
    for i, step in ipairs(steps) do
        if step.stat == stat and left > 0 then
            local take = step.ceiling and math.min(left, math.max(step.ceiling - from, 0)) or left
            total = total + take * weights[i]
            from, left = from + take, left - take
        end
    end
    return left > 0 and total + left * math.min(unpack(weights)) or total
end

local function Value(item, base, steps, weights)
    local total = item.primary
    for _, stat in ipairs(Rules.STATS) do
        total = total + Rules.Worth(stat, item[stat], base[stat], steps, weights)
    end
    return total
end

function Rules.Compare(item, worn, ratings, steps, weights)
    local best
    for _, slots in ipairs(Rules.Swaps(item, worn) or {}) do
        local old = { primary = 0, haste = 0, crit = 0, mastery = 0, vers = 0 }
        local losesSet, pieces, level, wornEffect = false, 0, 0, false
        for _, slot in ipairs(slots) do
            local piece = worn[slot]
            if piece then
                for stat, amount in pairs(old) do old[stat] = amount + piece[stat] end
                losesSet = losesSet or (piece.setID ~= nil and piece.setID ~= item.setID)
                pieces, level, wornEffect = pieces + 1, level + piece.level, wornEffect or piece.effect
            end
        end

        local base, change = {}, { primary = item.primary - old.primary }
        for _, stat in ipairs(Rules.STATS) do
            base[stat] = math.max(ratings[stat] - old[stat], 0)
            change[stat] = item[stat] - old[stat]
        end
        local before, after = Value(old, base, steps, weights), Value(item, base, steps, weights)
        local levels = pieces > 0 and item.level - level / pieces or 0
        local keeps = levels >= 0
        if not best or (keeps and not best.keeps) or (keeps == best.keeps and after - before > best.gain) then
            best = { keeps = keeps, gain = after - before, change = change, losesSet = losesSet,
                levels = levels,
                effect = (item.effect and 1 or 0) - (wornEffect and 1 or 0), anyEffect = item.effect or wornEffect,
                percent = before > 0 and (after - before) / before * 100 or 100 }
        end
    end
    return best
end

-- Item level decides before stats. At equal level an effect on one side leaves it open: the percent has no effects in it.
function Rules.Verdict(result, same)
    local gain = result.losesSet and "caution" or "better"
    if result.levels > 0 then return gain end
    if math.abs(result.percent) < same then return "same" end
    if result.percent < 0 then return result.levels == 0 and result.effect > 0 and "unsure" or "worse" end
    return (result.levels < 0 or result.effect < 0) and "unsure" or gain
end

-- What the "Worse and equal gear too" switch hides
function Rules.IsQuiet(verdict, percent)
    return verdict == "worse" or verdict == "same" or (verdict == "unsure" and percent > 0)
end

function Rules.Text(verdict, percent, style)
    if verdict == "same" then return "=" end
    if verdict == "unsure" then return "?" end
    local mark = verdict == "caution" and "!" or ""
    if style == "sign" or (verdict ~= "worse" and percent < 0.5) then return (verdict == "worse" and "-" or "+") .. mark end
    return string.format("%+d%%%s", math.max(-99, math.min(99, math.floor(percent + 0.5))), mark)
end

function Rules.StartingSteps(ratings)
    local steps, place = {}, {}
    for i, stat in ipairs(Rules.STATS) do
        steps[i], place[stat] = { stat = stat }, i
    end
    table.sort(steps, function(a, b)
        if ratings[a.stat] ~= ratings[b.stat] then return ratings[a.stat] > ratings[b.stat] end
        return place[a.stat] < place[b.stat]
    end)
    return steps
end

function Rules.AddStep(steps, stat)
    if #steps < Rules.MAX_STEPS then steps[#steps + 1] = { stat = stat } end
end

-- The last step always stays.
function Rules.RemoveStep(steps, index)
    if #steps < 2 then return end
    local after = steps[index + 1]
    if after and not steps[index].tie then after.tie = nil end
    table.remove(steps, index)
end

-- Ties belong to the place, not to the stat that moves through it.
function Rules.MoveStep(steps, index, by)
    local a, b = steps[index], steps[index + by]
    if not a or not b then return end
    steps[index], steps[index + by] = b, a
    a.tie, b.tie = b.tie, a.tie
end

-- Up to 100 a goal is a percent on the character sheet, above it a rating.
function Rules.IsRating(goal)
    return goal > 100
end

function Rules.Goal(text)
    local goal = tonumber(((tostring(text):match("%d[%d.,]*") or ""):gsub(",", ".")))
    if goal and goal > 0 and goal < 100000 then return goal end
end

function Rules.GoalText(goal)
    return string.format(Rules.IsRating(goal) and "%g rating" or "%g%%", goal)
end

function Rules.WorthPercent(text)
    local worth = tonumber((tostring(text):match("%d+")))
    return worth and math.min(worth, 300) or nil
end

function Rules.Ordinal(n)
    local tail = n % 100
    if tail >= 11 and tail <= 13 then return n .. "th" end
    return n .. (({ "st", "nd", "rd" })[n % 10] or "th")
end

if ns then ns.GearCompareRules = Rules end
return Rules
