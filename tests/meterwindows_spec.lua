-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Frames = dofile("tests/frames.lua")

local BLIZZARD = { InputBoxTemplate = true, UICheckButtonTemplate = true, UIPanelButtonTemplate = true }

describe("Meter windows page", function()
    local ns, config, page, templates, calls, combat, windows

    local function window(w, h, locked)
        return {
            GetWidth = function() return w end,
            GetHeight = function() return h end,
            IsShown = function() return true end,
            CanMoveOrResize = function() return not locked end,
            IsLocked = function() return locked end,
        }
    end

    local function strings(parent)
        local found = {}
        local function walk(f)
            for _, child in ipairs(f.children or {}) do
                if child.text then found[child.text] = child end
                walk(child)
            end
        end
        walk(parent)
        return found
    end

    local function group(title)
        for _, g in ipairs(page.groups) do
            if g.frame.title and g.frame.title.text == title then return g end
        end
    end

    local function find(parent, kind)
        local found = {}
        local function walk(f)
            for _, child in ipairs(f.children or {}) do
                if child.kind == kind then found[#found + 1] = child end
                walk(child)
            end
        end
        walk(parent)
        return found
    end

    before_each(function()
        templates, calls, combat = {}, {}, false
        local function new(kind, parent, template)
            local f = Frames.new(parent)
            f.kind = kind
            f.children = {}
            if parent and parent.children then parent.children[#parent.children + 1] = f end
            function f:CreateFontString()
                local s = new("FontString", self)
                return s
            end
            function f:CreateTexture() return new("Texture", self) end
            if template then templates[#templates + 1] = template end
            return f
        end
        _G.CreateFrame = function(kind, _, parent, template) return new(kind, parent, template) end
        _G.InCombatLockdown = function() return combat end
        _G.GameTooltip_Hide = function() end
        _G.DAMAGE_METER_LABEL, _G.ENABLE_DAMAGE_METER = "Damage meter", "Enable Damage Meter"
        _G.C_CVar = { GetCVarBool = function() return true end, SetCVar = function(...) calls[#calls + 1] = { "cvar", ... } end }
        Frames.loadVelvet()
        windows = { window(300, 200), window(250, 180), nil }
        ns = {
            db = { damageMeter = true, strata = "HIGH", snapThreshold = 50, idleAlpha = 0.4 },
            defaults = { strata = "MEDIUM" },
            IsOn = function(key) return ns.db[key] == true end,
            Presence = { STRATA_ORDER = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" },
                ResolveStrata = function(value) return value end },
            charDb = { links = { [2] = { to = 1, point = "TOPLEFT", relPoint = "BOTTOMLEFT", gap = 2, matchWidth = true } } },
            IsAvailable = function() return true end,
            RequestReload = function(what) calls[#calls + 1] = { "reload", what } end,
            RegisterModule = function(_, module) config = module end,
            Windows = {
                BLIZZARD_WINDOW_COUNT = 3,
                Get = function(i)
                    calls.reads = (calls.reads or 0) + 1
                    return windows[i]
                end,
                SetSize = function(i, w, h)
                    calls[#calls + 1] = { "size", i, w, h }
                    return true
                end,
                Hide = function(i) calls[#calls + 1] = { "hide", i } end,
            },
            Snap = {
                ApplyLink = function(i) calls[#calls + 1] = { "apply", i } end,
                ClearLink = function(i) calls[#calls + 1] = { "clear", i } end,
                CopyCrossSize = function() return false end,
            },
        }
        for _, path in ipairs({ "UI/WidgetRules.lua", "UI/Widgets.lua", "Modules/DamageMeter/Config.lua" }) do
            assert(loadfile(path))("LittleThings", ns)
        end
    end)

    local function open(started)
        if started ~= false then config.Enable() end
        page = ns.Widgets.NewPage(CreateFrame("Frame"))
        page.enabled = function() return ns.IsOn("damageMeter") end
        config.Pages(page)
        page.frame:Show()
        page:Refresh()
        if page.frame.scripts.OnShow then page.frame.scripts.OnShow(page.frame) end
        calls.reads = nil
    end

    local function useEverything()
        for index = 1, 3 do
            local g = group(index == 1 and "Window 1 (primary)" or "Window " .. index).frame
            for _, box in ipairs(find(g, "EditBox")) do
                box:SetText("99")
                box.scripts.OnEnterPressed(box)
            end
            for _, check in ipairs(find(g, "CheckButton")) do
                check:SetChecked(true)
                check.scripts.OnClick(check)
            end
            for _, button in ipairs(find(g, "Button")) do button.scripts.OnClick(button) end
        end
        page.frame.scripts.OnUpdate(page.frame, 1)
    end

    it("stands on one page: behaviour, windows, Blizzard's own switch", function()
        open()
        local titles = {}
        for i, g in ipairs(page.groups) do titles[i] = g.frame.title.text end
        assert.same({ "Behaviour", "Meter windows", "Window 1 (primary)", "Window 2", "Window 3", "Damage meter (Blizzard)" }, titles)
    end)

    for name, setup in pairs({
        ["before the reload that starts the module"] = function() open(false) end,
        ["with the module switched off"] = function()
            open()
            ns.db.damageMeter = false
            page:Refresh()
            calls.reads = nil
        end,
    }) do
        it("never touches the meter " .. name, function()
            setup()
            local before = ns.charDb.links[2]
            useEverything()
            page:Refresh()
            assert.same({}, calls)
            assert.same({ to = 1, point = "TOPLEFT", relPoint = "BOTTOMLEFT", gap = 2, matchWidth = true }, before)
            assert.equals("attached below window 1", strings(group("Window 2").frame)["attached below window 1"].text)
        end)
    end

    it("says that the windows work after a reload only when the module is on and not started", function()
        open(false)
        assert.is_true(strings(page.frame)["Works after /reload."]:IsShown())
        ns.db.damageMeter = false
        page:Refresh()
        assert.is_false(strings(page.frame)["Works after /reload."]:IsShown())
    end)

    it("shows one line and no rows without Blizzard's meter", function()
        ns.IsAvailable = function() return false end
        ns.Windows, ns.Snap = nil, nil
        open(false)
        assert.is_nil(group("Window 1 (primary)"))
        assert.is_not_nil(strings(page.frame)["Blizzard's damage meter is not in this game, so there are no windows to set up."])
    end)

    it("shows one size in the text and in the boxes", function()
        windows[1] = window(399.6, 140.2)
        open()
        local frame = group("Window 1 (primary)").frame
        local boxes = find(frame, "EditBox")
        assert.is_not_nil(strings(frame)["400 x 140"])
        assert.equals("400", tostring(boxes[1]:GetText()))
        assert.equals("140", tostring(boxes[2]:GetText()))
    end)

    it("names the draw layers in words and keeps the saved value", function()
        open()
        assert.is_not_nil(strings(group("Behaviour").frame)["Above other windows"])
        assert.equals("HIGH", ns.db.strata)
    end)

    it("leaves Blizzard's own switch live while the module is off", function()
        open()
        ns.db.damageMeter = false
        page:Refresh()
        local checks = find(group("Damage meter (Blizzard)").frame, "CheckButton")
        assert.equals(1, #checks)
        assert.is_true(checks[1]:IsEnabled())
        checks[1]:SetChecked(false)
        checks[1].scripts.OnClick(checks[1])
        assert.same({ "cvar", "damageMeterEnabled", "0" }, calls[1])
    end)

    it("puts each window in its own group box under a visible note", function()
        open()
        assert.truthy(group("Window 1 (primary)"))
        assert.truthy(group("Window 2"))
        assert.truthy(group("Window 3"))
        local texts = strings(group("Meter windows").frame)
        local note
        for text in pairs(texts) do
            if text:find("needs a /reload", 1, true) then note = text end
        end
        assert.truthy(note)
        assert.truthy(strings(group("Window 1 (primary)").frame)["Size comes from Edit Mode."])
    end)

    it("draws no Blizzard input, checkbox or button templates", function()
        for _, template in ipairs(templates) do
            assert.is_nil(BLIZZARD[template], template)
        end
    end)

    it("resizes a window from its size box and offers the reload", function()
        open()
        local box = find(group("Window 2").frame, "EditBox")[1]
        box:SetText("320")
        box.scripts.OnEnterPressed(box)
        assert.same({ { "size", 2, 320, 180 }, { "reload", "size" } }, { calls[1], calls[2] })
    end)

    it("refuses a size typed in combat", function()
        open()
        local box = find(group("Window 2").frame, "EditBox")[1]
        combat = true
        box:SetText("320")
        box.scripts.OnEnterPressed(box)
        assert.is_nil(calls[1])
    end)

    it("keeps the link controls: gap, match, detach and hide", function()
        open()
        local g = group("Window 2").frame
        local gap = find(g, "EditBox")[3]
        gap:SetText("6")
        gap.scripts.OnEnterPressed(gap)
        assert.equals(6, ns.charDb.links[2].gap)
        local checks = find(g, "CheckButton")
        assert.is_true(checks[1]:GetChecked())
        checks[2]:SetChecked(true)
        checks[2].scripts.OnClick(checks[2])
        assert.is_true(ns.charDb.links[2].matchHeight)
        local buttons = find(g, "Button")
        buttons[1].scripts.OnClick(buttons[1])
        buttons[2].scripts.OnClick(buttons[2])
        assert.same({ "clear", 2 }, calls[#calls - 1])
        assert.same({ "hide", 2 }, calls[#calls])
    end)

    it("greys out what the primary window cannot do", function()
        open()
        local g = group("Window 1 (primary)").frame
        assert.is_false(find(g, "EditBox")[3]:IsEnabled())
        for _, check in ipairs(find(g, "CheckButton")) do assert.is_false(check:IsEnabled()) end
        for _, button in ipairs(find(g, "Button")) do assert.is_false(button:IsEnabled()) end
    end)
end)
