-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local LeaveGuard = {}

local KEY = "leaveGuard"
local POPUP = "LITTLETHINGS_LEAVE_GROUP"
local KEY_QUESTION = "The key is still running. Leave the group?"
local RAID_QUESTION = "The raid is not finished. Leave the raid?"
local LEAVE, STAY = "Leave", "Stay"
local BORDER_INSET = 7

local installed, keyDone = false, false

StaticPopupDialogs[POPUP] = {
    text = "%s",
    button1 = LEAVE,
    button2 = STAY,
    OnAccept = function(_, leave)
        if IsInGroup() then
            leave()
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function RaidDone()
    local _, _, total, killed = GetInstanceLockTimeRemaining()
    return total > 0 and killed >= total
end

local function Question()
    if not ns.IsOn(KEY) or not IsInGroup() then
        return nil
    end
    if C_ChallengeMode.IsChallengeModeActive() then
        return not keyDone and KEY_QUESTION or nil
    end
    local _, instanceType = IsInInstance()
    if instanceType == "raid" and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and not RaidDone() then
        return RAID_QUESTION
    end
end

local function GuardMenu(_, rootDescription)
    local question = Question()
    if not question then
        return
    end
    for _, entry in rootDescription:EnumerateElementDescriptions() do
        local text = MenuUtil.GetElementText(entry)
        if not issecretvalue(text) and text == PARTY_LEAVE then
            entry:SetResponder(function()
                StaticPopup_Show(POPUP, question, nil, function() C_PartyInfo.LeaveParty() end)
            end)
        end
    end
end

local function GuardButton(button)
    local blizzard = button:GetScript("OnClick")
    button:SetScript("OnClick", function(...)
        local question = Question()
        if not question then
            return blizzard(...)
        end
        local self, mouseButton = ...
        StaticPopup_Show(POPUP, question, nil, function() blizzard(self, mouseButton) end)
    end)
end

function LeaveGuard.Enable()
    if installed then
        return
    end
    installed = true

    Menu.ModifyMenu("MENU_UNIT_SELF", GuardMenu)
    GuardButton(CompactRaidFrameManagerLeavePartyButton)

    local events = CreateFrame("Frame")
    events:RegisterEvent("GROUP_LEFT")
    events:RegisterEvent("CHALLENGE_MODE_START")
    events:RegisterEvent("CHALLENGE_MODE_COMPLETED")
    events:SetScript("OnEvent", function(_, event)
        if event ~= "GROUP_LEFT" then
            keyDone = event == "CHALLENGE_MODE_COMPLETED"
        end
        StaticPopup_Hide(POPUP)
    end)
end

function LeaveGuard.OnSwitch(enabled)
    if enabled then
        LeaveGuard.Enable()
    else
        StaticPopup_Hide(POPUP)
    end
end

function LeaveGuard.Pages(page)
    local group = page:Group("When it asks")
    group:Note("In a Mythic+ key, from the start until it is completed.")
    group:Note("In a raid, while you are inside and some bosses are still alive.")
    group:Note("Anywhere else you leave at once, as without the addon.")
    group = page:Group("Where it asks")
    group:Note("When you click 'Leave Party' in your own player menu or in Blizzard's raid manager.")
    group:Note("Leave buttons of other addons do not ask.")
end

function LeaveGuard.Sample(parent)
    local host = CreateFrame("Frame", nil, parent)
    host:SetSize(320, 104)
    local dialog = CreateFrame("Frame", nil, host)
    dialog:SetSize(320, 104)
    dialog:SetPoint("TOPLEFT", -BORDER_INSET, 0)
    CreateFrame("Frame", nil, dialog, "DialogBorderDarkTemplate")
    local text = dialog:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOP", 0, -26)
    text:SetText(KEY_QUESTION)
    for i, label in ipairs({ LEAVE, STAY }) do
        local button = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
        button:SetSize(120, 22)
        button:SetPoint(i == 1 and "BOTTOMRIGHT" or "BOTTOMLEFT", dialog, "BOTTOM", i == 1 and -6 or 6, 26)
        button:SetText(label)
        button:EnableMouse(false)
    end
    return host
end

LeaveGuard.key = KEY
ns.RegisterModule("LeaveGuard", LeaveGuard)
