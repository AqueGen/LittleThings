-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local MenuModel = {}

local function HasChild(modules, key)
    for _, row in ipairs(modules) do
        if row.parent == key then return true end
    end
    return false
end

function MenuModel.Build(modules, extras, isOn, hasPage)
    local groups, byTitle = {}, {}
    for _, row in ipairs(modules) do
        if not row.parent then
            local group = byTitle[row.group]
            if not group then
                group = { title = row.group, entries = {} }
                byTitle[row.group] = group
                groups[#groups + 1] = group
            end
            local own = HasChild(modules, row.key) or not hasPage or hasPage(row.key)
            for _, extra in ipairs(extras) do
                if extra.after == row.key then own = true end
            end
            if own then
                group.entries[#group.entries + 1] = { key = row.key, label = row.label, on = isOn(row.key) == true }
                for _, extra in ipairs(extras) do
                    if extra.after == row.key then
                        group.entries[#group.entries + 1] = { key = extra.key, label = extra.label, on = isOn(extra.key) == true }
                    end
                end
            else
                group.rest = group.rest or { key = "group:" .. group.title, label = "Frames and chat", on = false, switches = {} }
                group.rest.switches[#group.rest.switches + 1] = row.key
                group.rest.on = group.rest.on or isOn(row.key) == true
            end
        end
    end
    for _, group in ipairs(groups) do
        group.entries[#group.entries + 1] = group.rest
    end
    return groups
end

if ns then ns.MenuModel = MenuModel end
return MenuModel
