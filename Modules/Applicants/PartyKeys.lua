-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Keys = ns.KeystoneRules

local PartyKeys = {}

local WIDTH = 214
local PAD = 10
local ROW_HEIGHT = 20
local MAX_ROWS = 5
local SAMPLE = { { 14, "Murder Row", "You" }, { 12, "Skyreach", "Bark" }, { 10, "Pit of Saron", "Doom" } }

local keys = {}
local panel
local rows = {}
local enabled = false

local function Library()
    return LibStub and LibStub("LibKeystone", true)
end

local function Creation()
    return LFGListFrame and LFGListFrame.EntryCreation
end

local function On()
    return ns.IsOn("partyKeys")
end

local function UnitFullName(unit)
    local name, realm = UnitNameUnmodified(unit)
    if not name or issecretvalue(name) then return nil end
    if realm and realm ~= "" and not issecretvalue(realm) then return name .. "-" .. realm end
    return name
end

local function Members()
    local members = { UnitFullName("player") }
    for i = 1, 4 do
        local name = UnitExists("party" .. i) and UnitFullName("party" .. i)
        if name then members[#members + 1] = name end
    end
    return members
end

local function Row(parent, index)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT", PAD + 2, -PAD - 22 - (index - 1) * ROW_HEIGHT)
    text:SetPoint("RIGHT", -PAD - 2, 0)
    text:SetHeight(ROW_HEIGHT)
    text:SetJustifyH("LEFT")
    return text
end

local function Write(text, level, dungeon, name)
    text:SetText(("|cffffd100+%d|r %s  |cff999999%s|r"):format(level, dungeon, name))
end

local function Height(count)
    return PAD * 2 + 22 + count * ROW_HEIGHT
end

local function Skin(parent)
    local frame = CreateFrame("Frame", nil, parent, "TooltipBackdropTemplate")
    frame:SetWidth(WIDTH)
    local background = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetPoint("TOPLEFT", 3, -3)
    background:SetPoint("BOTTOMRIGHT", -3, 3)
    background:SetColorTexture(0.04, 0.04, 0.06, 0.96)
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", PAD, -PAD)
    title:SetText("Group keystones")
    return frame
end

local function Refresh()
    if not panel then return end
    local creation = Creation()
    local list = On() and creation:IsVisible() and creation.selectedCategory == GROUP_FINDER_CATEGORY_ID_DUNGEONS
        and Keys.Rows(keys, UnitFullName("player"), Members()) or {}
    local shown = math.min(#list, MAX_ROWS)
    for index = 1, shown do
        local row = list[index]
        local dungeon = C_ChallengeMode.GetMapUIInfo(row.challengeMapID) or "?"
        rows[index] = rows[index] or Row(panel, index)
        Write(rows[index], row.level, dungeon, Ambiguate(row.name, "short"))
        rows[index]:Show()
    end
    for index = shown + 1, #rows do
        rows[index]:Hide()
    end
    panel:SetHeight(Height(shown))
    if ns.ApplicantFilter and ns.ApplicantFilter.PlaceBeside then ns.ApplicantFilter.PlaceBeside(panel) end
    panel:SetShown(shown > 0)
end

local function OnKey(level, challengeMapID, _, name)
    keys[name] = { level = level, challengeMapID = challengeMapID }
    Refresh()
end

local function Request()
    local lib = Library()
    if lib and On() then lib.Request("PARTY") end
end

local function Build()
    local creation = Creation()
    panel = Skin(creation)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:Hide()

    creation:HookScript("OnShow", function()
        Request()
        Refresh()
    end)
    creation:HookScript("OnHide", Refresh)
    hooksecurefunc("LFGListEntryCreation_Select", Refresh)
end

function PartyKeys.Enable()
    if enabled or not Creation() then return end
    local lib = Library()
    if not lib then return end
    enabled = true
    lib.Register(PartyKeys, OnKey)
    Build()

    local events = CreateFrame("Frame")
    events:RegisterEvent("GROUP_ROSTER_UPDATE")
    events:SetScript("OnEvent", function()
        if Creation():IsVisible() then Request() end
        Refresh()
    end)
end

function PartyKeys.OnSwitch(on)
    if on then
        PartyKeys.Enable()
        Request()
    end
    Refresh()
end

function PartyKeys.Sample(parent)
    local frame = Skin(parent)
    for index, key in ipairs(SAMPLE) do
        Write(Row(frame, index), unpack(key))
    end
    frame:SetHeight(Height(#SAMPLE))
    return frame
end

ns.PartyKeys = PartyKeys
PartyKeys.key = "partyKeys"
ns.RegisterModule("PartyKeys", PartyKeys)
