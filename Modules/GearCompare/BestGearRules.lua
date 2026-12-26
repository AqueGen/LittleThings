-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns and ns.GearCompareRules or require("GearCompareRules")

local Best = {}

Best.MAX_TRIES = 20000

local SINGLE = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 15 }
local RINGS = { 11, 12 }
local MAIN, OFF = 16, 17
local HANDS = { MAIN, OFF }

local function Level(item)
    return item and item.level or 0
end

local function SetCounts(gear)
    local counts = {}
    for _, item in pairs(gear) do
        if item.setID then counts[item.setID] = (counts[item.setID] or 0) + 1 end
    end
    return counts
end

local function Bonuses(gear)
    local bonuses = {}
    for setID, count in pairs(SetCounts(gear)) do
        if count >= 2 then bonuses[setID] = count >= 4 and 4 or 2 end
    end
    return bonuses
end

-- Why the gear cannot be worn as a plan: it loses an active set bonus or goes over an "equip at most N" limit.
local function Broken(gear, bonuses)
    local counts, limited = SetCounts(gear), {}
    for setID, need in pairs(bonuses) do
        if (counts[setID] or 0) < need then return "loses" end
    end
    for _, item in pairs(gear) do
        if item.category then
            limited[item.category] = (limited[item.category] or 0) + 1
            if limited[item.category] > item.limit then return "limit" end
        end
    end
end

local function HasCopies(gear)
    local one, two = gear[RINGS[1]], gear[RINGS[2]]
    if one and two and one.itemID == two.itemID then return true end
    local main, off = gear[MAIN], gear[OFF]
    return main ~= nil and off ~= nil and (main == off or (main.unique and main.itemID == off.itemID)) or false
end

local function Has(slots, slot)
    return slots[1] == slot or slots[2] == slot
end

-- The slots an item can take in the worn layout. A two-hander against two one-handers is a talent choice, not a gear choice.
local function Places(item, worn)
    local loc = item.equipLoc
    if Rules.SLOT[loc] then return { Rules.SLOT[loc] } end
    if loc == "INVTYPE_FINGER" then return RINGS end
    local main, off = worn[MAIN], worn[OFF]
    if not main then return {} end
    if item.twoHand then return main.twoHand and (off and off.twoHand and HANDS or { MAIN }) or {} end
    if main.twoHand then return {} end
    local dual = off and (off.equipLoc == "INVTYPE_WEAPON" or off.equipLoc == "INVTYPE_WEAPONOFFHAND")
    if Rules.ONE_HAND[loc] then return dual and loc == "INVTYPE_WEAPON" and HANDS or { MAIN } end
    if not Rules.OFF_HAND[loc] then return {} end
    if not off then return loc ~= "INVTYPE_WEAPONOFFHAND" and { OFF } or {} end
    return (loc == off.equipLoc or (dual and loc == "INVTYPE_WEAPONOFFHAND")) and { OFF } or {}
end

local function HoldsCopy(option, slots, old)
    for _, slot in ipairs(slots) do
        local item = option[slot]
        if item and item.itemID == old.itemID and item.level >= old.level then return true end
    end
    return false
end

-- A worn effect goes only for a higher item level or for another effect.
local function LosesEffect(option, slots, worn)
    for _, from in ipairs(slots) do
        local old = worn[from]
        if old and old.effect and not HoldsCopy(option, slots, old) then
            for _, to in ipairs(slots) do
                local new = option[to]
                if new and not new.effect and new.level <= old.level and new ~= worn[slots[1]] and new ~= worn[slots[2]]
                    and (from == to or new.equipLoc == old.equipLoc) then
                    return true
                end
            end
        end
    end
    return false
end

local function Sum(option)
    local sum = { level = 0, primary = 0, haste = 0, crit = 0, mastery = 0, vers = 0, limits = {}, sets = SetCounts(option) }
    for _, item in pairs(option) do
        sum.level, sum.primary = sum.level + item.level, sum.primary + item.primary
        for _, stat in ipairs(Rules.STATS) do sum[stat] = sum[stat] + item[stat] end
        if item.category then sum.limits[item.category] = (sum.limits[item.category] or 0) + 1 end
    end
    return sum
end

-- In every plan b can stand for a and the plan gets no worse.
local function Covered(a, b, bonuses)
    for category, count in pairs(b.limits) do
        if count > (a.limits[category] or 0) then return false end
    end
    for setID, count in pairs(a.sets) do
        if bonuses[setID] and count > (b.sets[setID] or 0) then return false end
    end
    if a.level ~= b.level then return a.level < b.level end
    if a.primary > b.primary then return false end
    for _, stat in ipairs(Rules.STATS) do
        if a[stat] > b[stat] then return false end
    end
    return true
end

-- options[1] is the worn gear. Of two equal options the first one stays.
local function Needed(options, slots, worn, bonuses)
    local open, sums, needed = {}, {}, {}
    for i, option in ipairs(options) do
        if i == 1 or not (HasCopies(option) or LosesEffect(option, slots, worn)) then
            open[#open + 1], sums[#sums + 1] = option, Sum(option)
        end
    end
    for i, option in ipairs(open) do
        local covered = false
        for j = 1, #open do
            covered = covered or (i ~= j and Covered(sums[i], sums[j], bonuses) and not (i < j and Covered(sums[j], sums[i], bonuses)))
        end
        if not covered then needed[#needed + 1] = option end
    end
    return needed
end

local function Fitting(slot, worn, pool)
    local items = { worn[slot] }
    for _, item in ipairs(pool) do
        if item.level >= Level(worn[slot]) and Has(Places(item, worn), slot) then items[#items + 1] = item end
    end
    return items
end

local function SingleOptions(slot, worn, pool)
    local options = { { [slot] = worn[slot] } }
    for _, item in ipairs(Fitting(slot, worn, pool)) do options[#options + 1] = { [slot] = item } end
    return options
end

local function RingOptions(worn, pool)
    local one, two = worn[RINGS[1]], worn[RINGS[2]]
    local options, rings = { { [RINGS[1]] = one, [RINGS[2]] = two } }, {}
    for _, slot in ipairs(RINGS) do rings[#rings + 1] = worn[slot] end
    for _, item in ipairs(pool) do
        if item.equipLoc == "INVTYPE_FINGER" then rings[#rings + 1] = item end
    end
    local high, low = math.max(Level(one), Level(two)), math.min(Level(one), Level(two))
    for i, a in ipairs(rings) do
        if not (one and two) and a.level >= high then options[#options + 1] = { [two and RINGS[2] or RINGS[1]] = a } end
        for j = i + 1, #rings do
            local b = rings[j]
            if math.max(a.level, b.level) >= high and math.min(a.level, b.level) >= low then
                options[#options + 1] = { [RINGS[1]] = a, [RINGS[2]] = b }
            end
        end
    end
    return options
end

local function WeaponOptions(worn, pool)
    local options = { { [MAIN] = worn[MAIN], [OFF] = worn[OFF] } }
    if not worn[MAIN] then return options end
    local mains, offs = Fitting(MAIN, worn, pool), Fitting(OFF, worn, pool)
    -- Of two equal options the first one stays: the stronger weapon goes to the main hand.
    table.sort(mains, function(a, b) return a.level > b.level end)
    for _, a in ipairs(mains) do
        if not worn[OFF] then options[#options + 1] = { [MAIN] = a } end
        for _, b in ipairs(offs) do options[#options + 1] = { [MAIN] = a, [OFF] = b } end
    end
    return options
end

-- Main stat plus the worth of every secondary stat, counted once for the whole set, so a goal is reached once.
local function Scorer(worn, slots, now)
    local base = {}
    for _, stat in ipairs(Rules.STATS) do
        base[stat] = now.ratings[stat]
        for _, slot in ipairs(slots) do base[stat] = base[stat] - (worn[slot] and worn[slot][stat] or 0) end
        base[stat] = math.max(base[stat], 0)
    end
    return function(gear)
        local total = 0
        for _, slot in ipairs(slots) do total = total + (gear[slot] and gear[slot].primary or 0) end
        for _, stat in ipairs(Rules.STATS) do
            local amount = 0
            for _, slot in ipairs(slots) do amount = amount + (gear[slot] and gear[slot][stat] or 0) end
            total = total + Rules.Worth(stat, amount, base[stat], now.steps, now.weights)
        end
        return total
    end
end

local function TotalLevel(gear)
    local total = 0
    for _, item in pairs(gear) do total = total + item.level end
    return total
end

local function With(gear, option, slots)
    local copy = {}
    for slot, item in pairs(gear) do copy[slot] = item end
    for _, slot in ipairs(slots) do copy[slot] = option[slot] end
    return copy
end

local function TryAll(groups, worn, bonuses, score)
    local gear, best, bestLevel, bestScore = With(worn, {}, {}), nil, 0, 0
    local function Walk(index, level)
        local group = groups[index]
        if not group then
            if (best and level < bestLevel) or Broken(gear, bonuses) then return end
            local points = score(gear)
            if not best or level > bestLevel or points > bestScore then
                best, bestLevel, bestScore = With(gear, {}, {}), level, points
            end
            return
        end
        for _, option in ipairs(group.options) do
            local sum = level
            for _, slot in ipairs(group.slots) do
                gear[slot] = option[slot]
                sum = sum + Level(option[slot])
            end
            Walk(index + 1, sum)
        end
    end
    Walk(1, 0)
    return best
end

local function TryPasses(groups, worn, bonuses, score)
    local gear = With(worn, {}, {})
    local level, points = TotalLevel(gear), score(gear)
    local improved = true
    while improved do
        improved = false
        for _, group in ipairs(groups) do
            for _, option in ipairs(group.options) do
                local try = With(gear, option, group.slots)
                local tryLevel, tryPoints = TotalLevel(try), score(try)
                if (tryLevel > level or (tryLevel == level and tryPoints > points)) and not Broken(try, bonuses) then
                    gear, level, points, improved = try, tryLevel, tryPoints, true
                end
            end
        end
    end
    return gear
end

-- Takes back the swaps of an equal item level when all of them together change next to nothing.
local function DropNoise(gear, groups, worn, bonuses, score, same)
    local reverted, bare, any = With(gear, {}, {}), With(gear, {}, {}), false
    for _, group in ipairs(groups) do
        local before, after, changed = 0, 0, false
        for _, slot in ipairs(group.slots) do
            before, after = before + Level(worn[slot]), after + Level(gear[slot])
            changed = changed or gear[slot] ~= worn[slot]
        end
        if changed and before == after then
            any = true
            reverted, bare = With(reverted, worn, group.slots), With(bare, {}, group.slots)
        end
    end
    if not any or Broken(reverted, bonuses) then return gear end
    local old = score(reverted)
    local worth = old - score(bare)
    if worth > 0 and (score(gear) - old) / worth * 100 < same then return reverted end
    return gear
end

local function Swaps(gear, groups, worn)
    local swaps = {}
    for _, group in ipairs(groups) do
        local stays, out, into = {}, {}, {}
        for _, slot in ipairs(group.slots) do
            if gear[slot] then stays[gear[slot]] = true end
        end
        for _, slot in ipairs(group.slots) do
            if worn[slot] and stays[worn[slot]] then
                stays[worn[slot]] = nil
            elseif worn[slot] or gear[slot] then
                out[#out + 1] = { slot = slot, item = worn[slot] }
            end
        end
        for _, slot in ipairs(group.slots) do
            if stays[gear[slot]] then into[#into + 1] = gear[slot] end
        end
        if group.slots == RINGS then
            table.sort(out, function(a, b) return Level(a.item) < Level(b.item) end)
            table.sort(into, function(a, b) return a.level < b.level end)
        end
        for i, item in ipairs(into) do
            local old = out[i].item
            swaps[#swaps + 1] = { slot = out[i].slot, old = old, new = item, levels = old and item.level - old.level or 0 }
        end
    end
    return swaps
end

local function OtherWeapons(item, gear)
    if not gear[MAIN] or not (item.twoHand or Rules.ONE_HAND[item.equipLoc] or Rules.OFF_HAND[item.equipLoc]) then return false end
    local level = gear[OFF] and (gear[MAIN].level + gear[OFF].level) / 2 or gear[MAIN].level
    return item.level > level and #Places(item, gear) == 0
end

-- Why a piece that is not in the plan still needs a look in this slot.
local function Reason(item, slot, gear, worn, bonuses, score, same)
    local old, option = gear[slot], With(gear, { [slot] = item }, { slot })
    if HasCopies(option) then return nil end
    local broken = Broken(option, bonuses)
    if item.level > Level(old) then return broken end
    if broken then return nil end
    local pieces = (SetCounts(gear)[item.setID] or 0) + 1
    if item.setID and item.level >= Level(worn[slot]) and (pieces == 2 or pieces == 4) and (not old or old.setID ~= item.setID) then
        return "completes", pieces
    end
    if not old or item.level ~= old.level or (item.effect or false) == (old.effect or false) then return nil end
    if item.effect then return "effect" end
    local points = score(gear)
    local worth = points - score(With(gear, {}, { slot }))
    return worth > 0 and (score(option) - points) / worth * 100 >= same and "effect" or nil
end

-- Pieces a stat count cannot settle: another weapon layout, a trinket, a lost or gained set bonus, an effect at the same item level.
local function Checks(gear, worn, pool, bonuses, score, same)
    local checks, used = {}, {}
    for _, item in pairs(gear) do used[item] = true end
    for _, item in ipairs(pool) do
        local slot, reason, pieces
        if used[item] then
            reason = nil
        elseif item.equipLoc == "INVTYPE_TRINKET" then
            slot = Level(gear[13]) <= Level(gear[14]) and 13 or 14
            reason = item.level > Level(gear[slot]) and "trinket" or nil
        elseif OtherWeapons(item, gear) then
            slot, reason = MAIN, "weapons"
        else
            for _, place in ipairs(Places(item, gear)) do
                if not reason then
                    slot = place
                    reason, pieces = Reason(item, slot, gear, worn, bonuses, score, same)
                end
            end
        end
        if reason then checks[#checks + 1] = { item = item, slot = slot, old = gear[slot], reason = reason, pieces = pieces } end
    end
    return checks
end

-- worn: slot -> item; pool: what lies in the bags and the bank; now: ratings, steps and weights as in Rules.Compare
function Best.Plan(worn, pool, now, same)
    local bonuses = Bonuses(worn)
    local groups, slots, tries = {}, {}, 1
    local function Add(groupSlots, options)
        options = Needed(options, groupSlots, worn, bonuses)
        for _, slot in ipairs(groupSlots) do slots[#slots + 1] = slot end
        groups[#groups + 1] = { slots = groupSlots, options = options }
        tries = tries * #options
    end
    for _, slot in ipairs(SINGLE) do Add({ slot }, SingleOptions(slot, worn, pool)) end
    Add(RINGS, RingOptions(worn, pool))
    Add(HANDS, WeaponOptions(worn, pool))

    local score = Scorer(worn, slots, now)
    local exact = tries <= Best.MAX_TRIES
    local gear = (exact and TryAll or TryPasses)(groups, worn, bonuses, score) or worn
    gear = DropNoise(gear, groups, worn, bonuses, score, same)

    local change = { primary = 0, haste = 0, crit = 0, mastery = 0, vers = 0 }
    for stat in pairs(change) do
        for _, slot in ipairs(slots) do
            change[stat] = change[stat] + (gear[slot] and gear[slot][stat] or 0) - (worn[slot] and worn[slot][stat] or 0)
        end
    end
    return { swaps = Swaps(gear, groups, worn), checks = Checks(gear, worn, pool, bonuses, score, same), change = change, exact = exact }
end

if ns then ns.BestGearRules = Best end
return Best
