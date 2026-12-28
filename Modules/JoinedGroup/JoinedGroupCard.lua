-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.JoinedGroupRules
local Panel = ns.NoticePanel
local T = ns.Widgets.THEME

local Card = {}
ns.JoinedGroupCard = Card

local KEY, NAME = "joinedGroup", "Group you joined"
local WIDTH, HEIGHT, ICON, ROLE = 344, 62, 40, 18
local DRIVER = "[combat] hide; [group] show; hide"
local SAMPLE = { title = "+12 weekly, no rush", dungeon = "Murder Row", mapID = 2813, role = "HEALER" }

Card.ROLES = { TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage" }

local notice, face, info, portal, container, button
local armed = false

local function IsKnown(spell)
    return C_SpellBook.IsSpellKnown(spell)
end

local function Line(body, template, color, width, y)
    local text = body:CreateFontString(nil, "OVERLAY", template)
    text:SetPoint("TOPLEFT", 0, y)
    text:SetWidth(width)
    text:SetWordWrap(false)
    text:SetJustifyH("LEFT")
    text:SetTextColor(unpack(color))
    return text
end

local function NewFace(body)
    local room = WIDTH - 2 * Panel.PAD
    local new = {
        dungeon = Line(body, "GameFontHighlight", T.text, room - ICON - 8, 0),
        title = Line(body, "GameFontHighlightSmall", T.muted, room - ICON - 8, -19),
        role = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
        roleIcon = body:CreateTexture(nil, "ARTWORK"),
        portal = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"),
        icon = body:CreateTexture(nil, "ARTWORK"),
    }
    new.roleIcon:SetSize(ROLE, ROLE)
    new.roleIcon:SetPoint("BOTTOMLEFT")
    new.role:SetPoint("LEFT", new.roleIcon, "RIGHT", 6, 0)
    new.role:SetTextColor(unpack(T.text))
    new.portal:SetPoint("RIGHT", body, "BOTTOMRIGHT", 0, ROLE / 2)
    new.portal:SetTextColor(unpack(T.muted))
    new.icon:SetSize(ICON, ICON)
    new.icon:SetPoint("TOPRIGHT")
    new.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return new
end

-- The icon is a still picture; the button that casts lies over it, in a frame of its own
local function Paint(target, group, spell, status, combat)
    target.dungeon:SetText(group.dungeon)
    target.title:SetText(group.title)
    local role = Card.ROLES[group.role]
    target.role:SetText(role or "")
    target.roleIcon:SetShown(role ~= nil)
    if role then target.roleIcon:SetAtlas(ns.IconButtons.ROLE_ATLAS[group.role]) end
    local cast = status == "cast"
    target.icon:SetShown(cast)
    if cast then
        target.icon:SetTexture(C_Spell.GetSpellTexture(spell))
        target.icon:SetDesaturated(combat)
        target.icon:SetAlpha(combat and 0.4 or 1)
    end
    target.portal:SetText(cast and (combat and "Portal available after combat" or "Click the icon for the portal")
        or status == "unlearned" and "Portal not learned" or "")
end

local function PaintSample(target)
    Paint(target, SAMPLE, Rules.PORTALS[SAMPLE.mapID], "cast", false)
end

local function PaintInfo(combat)
    local spell, status = Rules.Portal(info.mapID, IsKnown)
    Paint(face, info, spell, status, combat)
    return status == "cast" and spell or nil
end

local function BuildButton()
    container = CreateFrame("Frame", nil, UIParent)
    container:Hide()
    container:SetFrameStrata("HIGH")
    container:SetFrameLevel(notice.frame:GetFrameLevel() + 20)
    container:SetClampedToScreen(true)
    button = CreateFrame("Button", "LittleThingsPortalButton", container, "SecureActionButtonTemplate")
    button:SetSize(ICON, ICON)
    button:SetPoint("TOPRIGHT", container, "TOPRIGHT", -Panel.PAD, -Panel.HEAD)
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type", "spell")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints()
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(self:GetAttribute("spell"))
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function PaintCooldown()
    if not (armed and portal) or InCombatLockdown() then return end
    local duration = C_Spell.GetSpellCooldownDuration(portal, true)
    if duration then
        button.cooldown:SetCooldownFromDurationObject(duration)
    else
        button.cooldown:Clear()
    end
end

-- Brings the protected frames in line with the card. In combat nothing here may run: the driver hides the button there,
-- and PLAYER_REGEN_ENABLED comes back before the driver's next update could show an old portal.
-- The container has the card's size, place and clamping instead of an anchor to it, which would protect the card.
local function Settle()
    if InCombatLockdown() then return end
    if not portal then
        if armed then
            UnregisterStateDriver(container, "visibility")
            container:Hide()
            armed = false
        end
        return
    end
    if not container then BuildButton() end
    local place = ns.db.joinedGroupPanel
    button:SetAttribute("spell", portal)
    button.icon:SetTexture(C_Spell.GetSpellTexture(portal))
    container:SetSize(notice.frame:GetSize())
    container:ClearAllPoints()
    container:SetPoint("TOP", UIParent, "TOP", place.x, place.y)
    RegisterStateDriver(container, "visibility", DRIVER)
    armed = true
    PaintCooldown()
end

local handlers = { PLAYER_REGEN_ENABLED = Settle, SPELL_UPDATE_COOLDOWN = PaintCooldown }

local function OnEvent(_, event)
    if handlers[event] then handlers[event]() end
    if info and event ~= "SPELL_UPDATE_COOLDOWN" then PaintInfo(event == "PLAYER_REGEN_DISABLED") end
end

function Card.Enable()
    if notice then return end
    ns.db.joinedGroupPanel = ns.db.joinedGroupPanel or {}
    notice = Panel.New({ id = KEY, name = NAME, width = WIDTH, place = function() return ns.db.joinedGroupPanel end,
        sample = function() PaintSample(face) end,
        onPlace = Settle,
        onClose = function()
            info, portal = nil, nil
            Settle()
        end })
    face = NewFace(notice.body)
    notice:SetBodyHeight(HEIGHT)
    local events = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "SPELL_UPDATE_COOLDOWN" }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", OnEvent)
end

-- Out of combat only; seconds: how long the card stays, without a limit when nil
function Card.Open(group, seconds)
    info = group
    portal = PaintInfo(false)
    notice:Open(seconds)
end

function Card.Close()
    if notice then notice:Close() end
end

function Card.Sample(parent)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    local body, close, countdown = Panel.Skin(frame, NAME, WIDTH)
    countdown:SetText(Panel.CountdownText(Panel.STAY))
    close:EnableMouse(false)
    body:SetHeight(HEIGHT)
    frame:SetHeight(Panel.Height(HEIGHT))
    PaintSample(NewFace(body))
    return frame
end
