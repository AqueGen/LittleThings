-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.BattleResRules
local BATTLE_RES = ns.FilterRules.BATTLE_RES
local Widgets = ns.Widgets
local T = Widgets.THEME

local BattleResGuard = {}

local REBIRTH = 20484
local INTERVAL = 0.1
local BOX_W, BOX_H = 320, 96
local ROLE_DEFAULTS = { TANK = true, HEALER = true, DAMAGER = true }

local driver, overlay, box
local elapsed = 0
local opened, dismissed = false, false

local function InitializeDb()
    ns.db.battleResGuardRoles = ns.db.battleResGuardRoles or {}
    ns.ApplyDefaults(ns.db.battleResGuardRoles, ROLE_DEFAULTS)
end

local function RoleOn()
    local spec = C_SpecializationInfo.GetSpecialization()
    local role = spec and GetSpecializationRole(spec)
    return role ~= nil and ns.db.battleResGuardRoles[role] == true
end

local function Members()
    local raid = IsInRaid()
    local prefix = raid and "raid" or "party"
    local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    local members = {}
    for i = 1, count do
        local unit = prefix .. i
        members[i] = { name = UnitName(unit), class = select(2, UnitClass(unit)),
            dead = UnitIsDeadOrGhost(unit), connected = UnitIsConnected(unit) }
    end
    return members
end

-- The Release button while the game itself would accept a click on it
local function ReleaseButton()
    local dialog = StaticPopup_FindVisible("DEATH")
    local button = dialog and dialog:GetButton1()
    if button and button:IsShown() and button:IsEnabled() and RoleOn() then
        return button, dialog
    end
end

local function Incoming()
    local incoming = UnitHasIncomingResurrection("player")
    return not issecretvalue(incoming) and incoming == true
end

local function Available()
    local charges = C_Spell.GetSpellCharges(REBIRTH)
    if Rules.ChargeState(charges, issecretvalue) == "none" then return end
    local casters = Rules.Casters(Members(), BATTLE_RES)
    if #casters > 0 then return charges, casters end
end

local function HideAll()
    opened = false
    if overlay then
        overlay:Hide()
        box:Hide()
    end
end

local function SayAvailable(target, count, casters)
    local ok, text = pcall(string.format, "Battle res available: %s", count)
    if not ok then text = "Battle res available" end
    target.title:SetText(text)
    target.detail:SetText("Can res: " .. table.concat(casters, ", "))
end

local function SayIncoming(target)
    target.title:SetText("You are being resurrected")
    target.detail:SetText("Do not release")
end

local function NewBox(parent)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame:SetSize(BOX_W, BOX_H)
    frame:SetBackdrop(Widgets.FLAT)
    frame:SetBackdropColor(unpack(T.bg))
    frame:SetBackdropBorderColor(unpack(T.border))

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("TOP", 0, -12)
    frame.title:SetTextColor(unpack(T.gold))

    frame.detail = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.detail:SetPoint("TOP", frame.title, "BOTTOM", 0, -6)
    frame.detail:SetWidth(BOX_W - 24)
    frame.detail:SetMaxLines(2)
    frame.detail:SetTextColor(unpack(T.text))

    frame.release = Widgets.Button(frame, "Release anyway", 130)
    frame.release:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", -4, 10)
    frame.wait = Widgets.Button(frame, "Wait for res", 130)
    frame.wait:SetPoint("BOTTOMLEFT", frame, "BOTTOM", 4, 10)
    return frame
end

local function Tick()
    local incoming = Incoming()
    if not incoming then dismissed = false end

    local button, dialog = ReleaseButton()
    local charges, casters
    if button and not incoming then charges, casters = Available() end
    if not button or not (incoming or charges) then
        HideAll()
        return
    end

    overlay:ClearAllPoints()
    overlay:SetAllPoints(button)
    overlay:Show()

    if not opened and (dismissed or not incoming) then
        box:Hide()
        return
    end
    if incoming then
        SayIncoming(box)
    else
        SayAvailable(box, charges.currentCharges, casters)
    end
    box:ClearAllPoints()
    box:SetPoint("BOTTOM", dialog, "TOP", 0, 8)
    box:Show()
end

local function Dismiss()
    opened, dismissed = false, true
    box:Hide()
end

local function Build()
    if overlay then
        return
    end

    overlay = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    overlay:SetFrameStrata("FULLSCREEN_DIALOG")
    overlay:SetBackdrop(Widgets.FLAT)
    overlay:SetBackdropColor(T.gold[1], T.gold[2], T.gold[3], 0.12)
    overlay:SetBackdropBorderColor(T.gold[1], T.gold[2], T.gold[3], 1)
    local hover = overlay:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.15)
    overlay:SetScript("OnClick", function()
        opened = true
        Tick()
    end)
    overlay:Hide()

    box = NewBox(UIParent)
    box:SetFrameStrata("FULLSCREEN_DIALOG")
    box:EnableMouse(true)
    box.release:SetScript("OnClick", function()
        if ReleaseButton() then RepopMe() end
        Dismiss()
    end)
    box.wait:SetScript("OnClick", Dismiss)
    box:Hide()
end

local function OnUpdate(_, delta)
    elapsed = elapsed + delta
    if elapsed < INTERVAL then
        return
    end
    elapsed = 0
    Tick()
end

local function Watch()
    if ns.IsOn("battleResGuard") and UnitIsDead("player") then
        driver:SetScript("OnUpdate", OnUpdate)
    else
        driver:SetScript("OnUpdate", nil)
        dismissed = false
        HideAll()
    end
end

function BattleResGuard.Enable()
    InitializeDb()
    Build()
    if not driver then
        driver = CreateFrame("Frame")
        driver:RegisterEvent("PLAYER_DEAD")
        driver:RegisterEvent("PLAYER_ALIVE")
        driver:RegisterEvent("PLAYER_UNGHOST")
        driver:RegisterEvent("PLAYER_ENTERING_WORLD")
        driver:SetScript("OnEvent", Watch)
    end
    Watch()
end

function BattleResGuard.OnSwitch(enabled)
    if enabled then
        BattleResGuard.Enable()
    elseif driver then
        Watch()
    end
end

local function RoleOption(role, label, hint, tooltip)
    return { label = label, hint = hint, tooltip = tooltip, default = true,
        get = function() return ns.db.battleResGuardRoles[role] end,
        set = function(value) ns.db.battleResGuardRoles[role] = value end }
end

function BattleResGuard.Pages(page)
    InitializeDb()
    local group = page:Group("Ask before release as")
    group:Check(RoleOption("TANK", "Tank", "Ask first while you are a tank", "Release asks first while your current specialization is a tank."))
    group:Check(RoleOption("HEALER", "Healer", "Ask first while you are a healer", "Release asks first while your current specialization is a healer."))
    group:Check(RoleOption("DAMAGER", "Damage dealer", "Ask first while you deal damage", "Release asks first while your current specialization deals damage."))
end

local function Sample(host, say, ...)
    local sample = NewBox(host)
    sample.release:EnableMouse(false)
    sample.wait:EnableMouse(false)
    say(sample, ...)
    return sample
end

BattleResGuard.Preview = ns.PairPreview({
    key = "battleResGuard",
    columnMin = 476,
    caption = "Preview: after a click on Release, and while somebody resurrects you",
    off = "The battle res guard is off. Turn it on above to use it in game.",
    build = function(host)
        return Sample(host, SayAvailable, 1, { "Bark", "Doom" }), Sample(host, SayIncoming)
    end,
})

BattleResGuard.key = "battleResGuard"
ns.RegisterModule("BattleResGuard", BattleResGuard)
