-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns and ns.GearCompareRules or require("GearCompareRules")

local Import = {}

local ENGLISH = { haste = "Haste", crit = "Critical Strike", mastery = "Mastery", vers = "Versatility" }
local ALIASES = { { "haste", "haste" }, { "crit", "critical strike" }, { "crit", "critical" }, { "crit", "crit" },
    { "mastery", "mastery" }, { "vers", "versatility" }, { "vers", "vers" } }
local GOAL_WORDS = { "until", "till", "to", "до", "<" }
local TIES = { "=", "≈", "≅", "~", "/" }
local PAWN = { haste = "HasteRating", crit = "CritRating", mastery = "MasteryRating", vers = "Versatility" }
local PAWN_MAIN = { "Strength", "Agility", "Intellect" }
local MAX_WORTH = 300

-- string.lower leaves Cyrillic alone, and the client's own stat names may be Russian
local function Lower(text)
    return (text:lower()
        :gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
        :gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end))
end

local function FirstStat(text, from, aliases)
    local start, stop, stat
    for _, alias in ipairs(aliases) do
        local a, b = text:find(alias[2], from, true)
        if a and (not start or a < start or (a == start and b > stop)) then start, stop, stat = a, b, alias[1] end
    end
    return start, stop, stat
end

local function GoalIn(gap)
    gap = gap:gsub("(%d),(%d%d%d)", "%1%2")
    local found = gap:match("(%d+[.,]?%d*)%s*%%")
    for _, word in ipairs(GOAL_WORDS) do
        found = found or gap:match(word .. "%s*(%d+[.,]?%d*)")
    end
    return found and Rules.Goal(found)
end

local function IsTie(gap)
    if gap:find(">", 1, true) then return false end
    for _, sign in ipairs(TIES) do
        if gap:find(sign, 1, true) then return true end
    end
    return false
end

local function FromPawn(text)
    local weights = {}
    for key, value in text:gmatch("(%a+)%s*=%s*(%d+%.?%d*)") do weights[key] = tonumber(value) end
    local main = 0
    for _, key in ipairs(PAWN_MAIN) do main = math.max(main, weights[key] or 0) end

    local steps = {}
    for _, stat in ipairs(Rules.STATS) do
        local weight = weights[PAWN[stat]]
        if weight then steps[#steps + 1] = { stat = stat, weight = weight, place = #steps } end
    end
    table.sort(steps, function(a, b)
        if a.weight ~= b.weight then return a.weight > b.weight end
        return a.place < b.place
    end)
    local previous
    for _, step in ipairs(steps) do
        step.tie = previous == step.weight or nil
        step.worth = main > 0 and math.min(math.floor(step.weight / main * 100 + 0.5), MAX_WORTH) or nil
        previous, step.weight, step.place = step.weight, nil, nil
    end
    return steps
end

local function FromWords(text, names)
    local aliases = {}
    for _, alias in ipairs(ALIASES) do aliases[#aliases + 1] = alias end
    for stat, name in pairs(names or {}) do aliases[#aliases + 1] = { stat, Lower(name) } end

    text = Lower(text)
    local steps, tie = {}, nil
    local _, stop, stat = FirstStat(text, 1, aliases)
    while stat and #steps < Rules.MAX_STEPS do
        local nextStart, nextStop, nextStat = FirstStat(text, stop + 1, aliases)
        local gap = text:sub(stop + 1, (nextStart or #text + 1) - 1)
        local worth = tonumber(gap:match("worth%s*(%d+)"))
        gap = gap:gsub("worth%s*%d+%s*%%?", "")
        steps[#steps + 1] = { stat = stat, goal = GoalIn(gap), worth = worth and math.min(worth, MAX_WORTH), tie = tie }
        tie = IsTie(gap) or nil
        stop, stat = nextStop, nextStat
    end
    return steps
end

-- A guide line ("Haste to 22% > Crit = Mastery"), a Pawn string or our own shared text; nil without a stat in it.
-- names: the client's own stat names.
function Import.Parse(text, names)
    local steps = text:find("Pawn:", 1, true) and FromPawn(text) or FromWords(text, names)
    return #steps > 0 and steps or nil
end

function Import.Write(steps, names)
    names = names or ENGLISH
    local out = {}
    for i, step in ipairs(steps) do
        if i > 1 then out[#out + 1] = step.tie and " = " or " > " end
        out[#out + 1] = names[step.stat]
        if step.goal then out[#out + 1] = " until " .. Rules.GoalText(step.goal) end
        if step.worth then out[#out + 1] = string.format(" worth %d%%", step.worth) end
    end
    return table.concat(out)
end

-- The guide orders of the Class Codex addon, when it is installed. Its data is only read.
local GUIDES = { { "icyveins", "Icy Veins" }, { "ugg", "U.GG" } }
local GUIDE_STAT = { haste = "haste", crit = "crit", mastery = "mastery", versatility = "vers" }
local CONTENT = { { "all", "general" }, { "raid", "raid" }, { "mplus", "Mythic+" }, { "single-target", "single target" },
    { "aoe", "area damage" }, { "damage", "damage" }, { "pvp", "PvP" } }
local SPEC = {
    [250] = "blood", [251] = "frost", [252] = "unholy", [577] = "havoc", [581] = "vengeance", [1480] = "devourer",
    [102] = "balance", [103] = "feral", [104] = "guardian", [105] = "restoration",
    [1467] = "devastation", [1468] = "preservation", [1473] = "augmentation",
    [253] = "beast-mastery", [254] = "marksmanship", [255] = "survival", [62] = "arcane", [63] = "fire", [64] = "frost",
    [268] = "brewmaster", [270] = "mistweaver", [269] = "windwalker", [65] = "holy", [66] = "protection", [70] = "retribution",
    [256] = "discipline", [257] = "holy", [258] = "shadow", [259] = "assassination", [260] = "outlaw", [261] = "subtlety",
    [262] = "elemental", [263] = "enhancement", [264] = "restoration",
    [265] = "affliction", [266] = "demonology", [267] = "destruction", [71] = "arms", [72] = "fury", [73] = "protection",
}

-- Another addon's table can change shape in any update: a missing or odd level reads as nil
local function Dig(node, ...)
    for _, key in ipairs({ ... }) do
        if type(node) ~= "table" then return nil end
        node = node[key]
    end
    return node
end

local function GuideSteps(tiers)
    local steps = {}
    for _, tier in ipairs(type(tiers) == "table" and tiers or {}) do
        for i, entry in ipairs(type(tier) == "table" and tier or {}) do
            local qualified = type(entry) == "table"
            local stat = GUIDE_STAT[qualified and entry.stat or entry]
            if stat and #steps < Rules.MAX_STEPS then
                steps[#steps + 1] = { stat = stat, tie = i > 1 or nil, goal = qualified and GoalIn(tostring(entry.note or "")) or nil }
            end
        end
    end
    return steps
end

-- { { name = "Icy Veins: general", steps = {...} }, ... } for one specialization
function Import.Guides(source, class, specID)
    local found = {}
    for _, guide in ipairs(GUIDES) do
        local orders = Dig(source, guide[1], "data", class, SPEC[specID], "statPriority")
        local heroes = {}
        for hero in pairs(type(orders) == "table" and orders or {}) do heroes[#heroes + 1] = hero end
        table.sort(heroes, function(a, b)
            if (a == "all") ~= (b == "all") then return a == "all" end
            return a < b
        end)
        for _, hero in ipairs(heroes) do
            for _, content in ipairs(CONTENT) do
                local steps = GuideSteps(Dig(orders, hero, content[1], "secondary"))
                if #steps > 0 then
                    local heroName = hero ~= "all" and (Dig(source, guide[1], "reference", "heroNames", hero) or hero) .. ", " or ""
                    found[#found + 1] = { name = guide[2] .. ": " .. heroName .. content[2], steps = steps }
                end
            end
        end
    end
    return found
end

if ns then ns.GearCompareImport = Import end
return Import
