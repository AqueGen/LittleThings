-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.JoinedGroupRules
local Card = ns.JoinedGroupCard

local JoinedGroup = {}
ns.JoinedGroup = JoinedGroup

local KEY = "joinedGroup"
local HOME = LE_PARTY_CATEGORY_HOME

local state = {}
local events, unread

-- The title may be protected text: it is only shown and joined, never looked into
local function Read(id, title)
    local result = C_LFGList.GetSearchResultInfo(id)
    if not result or issecretvalue(result) or issecretvalue(result.activityIDs) then return end
    local activityID = result.activityIDs and result.activityIDs[1]
    if not activityID or issecretvalue(activityID) then return end
    local activity = C_LFGList.GetActivityInfoTable(activityID)
    if not activity then return end
    local role = select(5, C_LFGList.GetApplicationInfo(id))
    if issecretvalue(role) then role = nil end
    -- "Murder Row (Mythic Keystone)"
    local dungeon = activity.fullName:gsub("%s*%b()$", "")
    return { id = id, title = title, dungeon = dungeon, mapID = activity.mapID, role = role,
        mythicPlus = activity.isMythicPlusActivity }
end

local function Announce(info)
    local role = Card.ROLES[info.role]
    ns.Print("Joined: " .. info.dungeon .. " - " .. info.title .. (role and " - " .. role or "") .. ". /lt group shows it again.")
end

-- The game can hide the listing inside an instance, so an unread invitation is read again on the next event
local function ReadInvitation()
    local info = unread and Read(unread.id, unread.title)
    if not info then return end
    Rules.Invited(state, info, unread.at)
    unread = nil
end

local function Step(instanceMap)
    ReadInvitation()
    local action = Rules.Step(state, { now = GetTime(), grouped = IsInGroup(HOME), combat = InCombatLockdown(),
        instanceMap = instanceMap })
    if action == "open" then
        Card.Open(state.current, ns.NoticePanel.STAY)
        Announce(state.current)
    elseif action == "close" then
        Card.Close()
    end
end

local function Invited(id, title)
    local now = GetTime()
    if unread and unread.id == id and now - unread.at <= Rules.WAIT then return end
    unread = { id = id, title = title, at = now }
    ReadInvitation()
end

local handlers = {}

function handlers.LFG_LIST_APPLICATION_STATUS_UPDATED(id, status, _, title)
    if status ~= "inviteaccepted" then
        Rules.Cancelled(state, id)
        if unread and unread.id == id then unread = nil end
        return
    end
    Invited(id, title)
    Step()
end

function handlers.LFG_LIST_JOINED_GROUP(id, title)
    Invited(id, title)
    Rules.Joined(state, GetTime())
    Step()
end

function handlers.GROUP_JOINED(category, party)
    if category ~= HOME then return end
    Rules.Joined(state, GetTime(), not issecretvalue(party) and party or nil)
    Step()
end

function handlers.GROUP_LEFT(category, party)
    if category ~= HOME then return end
    if Rules.Left(state, not issecretvalue(party) and party or nil) then Card.Close() end
end

function handlers.GROUP_ROSTER_UPDATE() Step() end

function handlers.PLAYER_REGEN_ENABLED() Step() end

-- The portal lands in front of the dungeon, so no instance is entered yet
function handlers.UNIT_SPELLCAST_SUCCEEDED(_, _, spell)
    if not state.current or issecretvalue(spell) or spell ~= Rules.PORTALS[state.current.mapID] then return end
    Card.Close()
end

function handlers.PLAYER_ENTERING_WORLD()
    Step((select(8, GetInstanceInfo())))
end

function JoinedGroup.Reopen()
    if not ns.IsOn(KEY) then
        ns.Print("Turn on Group you joined in /lt first.")
    elseif not state.current then
        ns.Print("No group to show.")
    elseif InCombatLockdown() then
        ns.Print("The group card opens out of combat only.")
    else
        Card.Open(state.current)
    end
end

function JoinedGroup.Enable()
    if events then return end
    Card.Enable()
    events = CreateFrame("Frame")
    for event in pairs(handlers) do
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            events:RegisterUnitEvent(event, "player")
        else
            events:RegisterEvent(event)
        end
    end
    events:SetScript("OnEvent", function(_, event, ...)
        if ns.IsOn(KEY) then handlers[event](...) end
    end)
end

function JoinedGroup.OnSwitch(enabled)
    if enabled then
        JoinedGroup.Enable()
    else
        state, unread = {}, nil
        Card.Close()
    end
end

function JoinedGroup.Pages(page)
    if not C_AddOns.IsAddOnLoaded("KeystonePolaris") then return end
    page:Group():Note("Keystone Polaris can show its own window for the same group. Turn it off in its settings if you want only one.")
end

JoinedGroup.Sample = Card.Sample
JoinedGroup.key = KEY
ns.RegisterModule("JoinedGroup", JoinedGroup)
