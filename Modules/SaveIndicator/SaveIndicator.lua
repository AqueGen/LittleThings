-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.SaveRules

local SaveIndicator = {}
ns.SaveIndicator = SaveIndicator

local DEFAULTS = { x = 0, y = -140, scale = 1, fade = false, fadeAlpha = 0,
    showTime = true, showDR = true, off = {} }

local events

local function Repair(db)
    if db.point and db.point ~= "CENTER" then
        db.x, db.y = DEFAULTS.x, DEFAULTS.y
    end
    db.point, db.relativePoint = nil, nil
    ns.ApplyDefaults(db, DEFAULTS)
    return db
end

local options = ns.PageTable("saveIndicator", "saveIndicatorRow", Repair)
SaveIndicator.options = options

function SaveIndicator.Refresh()
    local center = ns.IsOn("saveIndicator") and Rules.Where({ instanceType = select(2, IsInInstance()) })
    if ns.SaveCenter then ns.SaveCenter.Apply(center) end
end

local function Place()
    if ns.SaveCenter then ns.SaveCenter.Place() end
end

local function ResetPosition()
    local db = ns.db.saveIndicatorRow
    db.x, db.y = DEFAULTS.x, DEFAULTS.y
    Place()
    ns.Window.Refresh()
end

local function Fade()
    if ns.SaveCenter then ns.SaveCenter.Fade() end
end

function SaveIndicator.Enable()
    ns.db.saveIndicatorRow = Repair(ns.db.saveIndicatorRow or {})
    if not events and ns.SaveCenter then
        ns.PanelMove.Register("saveIndicator", { name = "Save indicator", frame = ns.SaveCenter.PreviewFrame,
            setMoving = function(on) ns.SaveCenter.SetMoving(on and ns.IsOn("saveIndicator")) end,
            reset = ResetPosition, stopDrag = ns.SaveCenter.StopDrag })
    end
    if not events then
        events = CreateFrame("Frame")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        events:SetScript("OnEvent", SaveIndicator.Refresh)
    end
    SaveIndicator.Refresh()
end

local pageFrame

local function SyncPreview()
    if ns.SaveCenter then
        ns.SaveCenter.SetPreview(pageFrame ~= nil and pageFrame:IsVisible() and ns.IsOn("saveIndicator"))
    end
end

function SaveIndicator.OnSwitch(enabled)
    if enabled then
        SaveIndicator.Enable()
    elseif events then
        SaveIndicator.Refresh()
    end
    SyncPreview()
end

local function Option(key, spec, apply)
    spec.default = DEFAULTS[key]
    spec.combatLocked = true
    spec.get = function() return options[key] end
    spec.set = function(value)
        options[key] = value
        if apply then apply() end
        ns.SaveRowPreview.Refresh()
    end
    return spec
end

function SaveIndicator.Pages(page)
    if page.frame then
        pageFrame = page.frame
        page.frame:HookScript("OnShow", SyncPreview)
        page.frame:HookScript("OnHide", SyncPreview)
    end

    local row = page:Group("Save row")
    row:Check(Option("showTime", { label = "Time left", reload = true,
        hint = "Seconds left inside each icon", tooltip = "Seconds left inside each icon." }))
    row:Check(Option("showDR", { label = "Damage reduction", reload = true,
        hint = "Reduction shown under each icon", tooltip = "The reduction under each icon, orange under 20%." }))
    row:Slider(Option("scale", { label = "Scale", min = 0.5, max = 2, step = 0.05, format = "%.2f",
        hint = "Size of the whole row", tooltip = "Size of the whole row." }, Place))
    row:Slider(Option("x", { label = "Horizontal offset", min = -1000, max = 1000,
        hint = "Pixels right of the screen centre, minus is left", tooltip = "Pixels right of the screen centre; 0 is centred. Dragging the row sets it for you." }, Place))
    row:Slider(Option("y", { label = "Vertical offset", min = -600, max = 600,
        hint = "Pixels above the screen centre, minus is below", tooltip = "Pixels above the screen centre. Dragging the row sets it for you." }, Place))
    row:Button({ label = "Test",
        hint = "Shows a sample row over the game", tooltip = "Shows a sample row (Sentinel -24%, Pain Suppression -40%) that stays after this window closes, so you can see it over the game. Press again to hide it.",
        onClick = function()
            if ns.SaveCenter then ns.SaveCenter.ToggleDemo() end
        end })
    row:Button({ label = "Centre horizontally", combatLocked = true,
        hint = "Centres the row on the screen", tooltip = "Puts the row in the middle of the screen, keeping its height.",
        onClick = function()
            ns.db.saveIndicatorRow.x = 0
            Place()
            ns.Window.Refresh()
        end })
    row:Button({ label = "Reset position", combatLocked = true,
        hint = "Puts the row back at its default place", tooltip = "Moves the row back below the centre of the screen.",
        onClick = ResetPosition })
    ns.PanelDock.FadeOptions(row, options, Fade, "row")

    local tracked = Rules.Groups(ns.SaveData, select(2, UnitClass("player")))
    local group = page:Group("Tracked saves")
    for _, part in ipairs({
        { key = "yours", title = "Your class" },
        { key = "external", title = "Externals from other classes" },
    }) do
        group:Note(part.title)
        local specs = {}
        for _, id in ipairs(tracked[part.key]) do
            local entry = ns.SaveData[id]
            specs[#specs + 1] = { label = ("|T%s:14|t %s |cff999999%s|r"):format(C_Spell.GetSpellTexture(id) or 134400, entry.name, Rules.Text(entry)),
                name = entry.name, reload = true, combatLocked = true,
                tooltip = "Shows this save in the row.",
                get = function() return not options.off[id] end,
                set = function(value) options.off[id] = (not value) or nil end }
        end
        group:CheckGrid(specs, 3, 220)
    end
end

SaveIndicator.key = "saveIndicator"
SaveIndicator.Preview = ns.SaveRowPreview
ns.RegisterModule("SaveIndicator", SaveIndicator)
