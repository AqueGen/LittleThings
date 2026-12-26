-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local _, ns = ...

local Rules = ns and ns.FilterRules or require("FilterRules")
local Progress = ns and ns.RaidProgress or require("RaidProgress")

local Data = {}

local function AnySecret(...)
    for i = 1, select("#", ...) do
        if issecretvalue(select(i, ...)) then return true end
    end
    return false
end

function Data.Locked()
    return C_ChatInfo ~= nil and C_ChatInfo.InChatMessagingLockdown() == true
end

function Data.Restricted()
    if Data.Locked() then return true end
    local restricted = C_RestrictedActions
    if not (restricted and restricted.IsAddOnRestrictionActive and Enum.AddOnRestrictionType) then return false end
    for _, restriction in pairs(Enum.AddOnRestrictionType) do
        if restricted.IsAddOnRestrictionActive(restriction) then return true end
    end
    return false
end

function Data.RaidEntries(applicantID, memberIndex)
    local rio = _G.RaiderIO
    if type(rio) ~= "table" or type(rio.GetProfile) ~= "function" then return nil end
    local name = C_LFGList.GetApplicantMemberInfo(applicantID, memberIndex)
    if type(name) ~= "string" or issecretvalue(name) then return nil end
    local ok, profile = pcall(rio.GetProfile, name)
    local raid = ok and type(profile) == "table" and profile.raidProfile
    return raid and raid.progress
end

function Data.Listing()
    if Data.Locked() then return nil end
    local entry = C_LFGList.GetActiveEntryInfo()
    if not entry or issecretvalue(entry) or issecretvalue(entry.activityIDs) then return nil end
    local activityID = entry.activityIDs and entry.activityIDs[1]
    if activityID == nil or issecretvalue(activityID) then return nil end
    local activity = C_LFGList.GetActivityInfoTable(activityID)
    if not activity then return nil end
    return {
        activityID = activityID,
        isMythicPlus = activity.isMythicPlusActivity == true,
        fiveMan = activity.maxNumPlayers == 5,
        isRaid = (activity.maxNumPlayers or 0) > 5 and not activity.isPvpActivity and not activity.isRatedPvpActivity,
        mapID = activity.mapID,
        raidDifficulty = Progress.Difficulty(activity),
    }
end

local function ReadBest(best)
    if not best then return nil end
    if issecretvalue(best) then return false end
    if AnySecret(best.bestRunLevel, best.finishedSuccess, best.mapScore) then return false end
    if (best.bestRunLevel or 0) <= 0 then return nil end
    return { level = best.bestRunLevel, timed = best.finishedSuccess == true, score = best.mapScore }
end

function Data.DungeonBest(applicantID, memberIndex, activityID)
    return ReadBest(C_LFGList.GetApplicantDungeonScoreForListing(applicantID, memberIndex, activityID))
end

function Data.OverallBest(applicantID, memberIndex)
    return ReadBest(C_LFGList.GetApplicantBestDungeonScore(applicantID, memberIndex))
end

function Data.Application(applicantID, listing)
    if issecretvalue(applicantID) then return nil end
    local info = C_LFGList.GetApplicantInfo(applicantID)
    if not info or issecretvalue(info) or AnySecret(info.numMembers, info.applicationStatus) then return nil end

    local status = info.applicationStatus
    local application = { members = {}, pinned = status == "invited" or status == "inviteaccepted" }
    for i = 1, info.numMembers or 0 do
        local _, class, _, _, itemLevel, _, tank, healer, damage, _, _, rating = C_LFGList.GetApplicantMemberInfo(applicantID, i)
        if AnySecret(class, itemLevel, tank, healer, damage, rating) then return nil end
        if class == nil then application.pinned = true end
        local member = {
            class = class,
            itemLevel = itemLevel,
            rating = rating,
            roles = { TANK = tank == true, HEALER = healer == true, DAMAGER = damage == true },
        }
        if listing.isMythicPlus then
            local best = Data.DungeonBest(applicantID, i, listing.activityID)
            if best == false then return nil end
            if best then
                member.dungeonLevel, member.dungeonTimed, member.dungeonScore = best.level, best.timed, best.score
            end
        end
        application.members[i] = member
    end
    return application
end

local UNITS = { "player", "party1", "party2", "party3", "party4" }

function Data.Group(listing)
    local group = { hasBloodlust = false, hasBattleRes = false, members = {} }
    if listing.fiveMan then
        group.open = { TANK = 1, HEALER = 1, DAMAGER = 3 }
    end
    for _, unit in ipairs(UNITS) do
        if UnitExists(unit) then
            local class = UnitClassBase(unit)
            if Rules.BLOODLUST[class] then group.hasBloodlust = true end
            if Rules.BATTLE_RES[class] then group.hasBattleRes = true end
            local role = UnitGroupRolesAssigned(unit)
            if role == "NONE" then
                role = unit == "player" and GetSpecializationRole(C_SpecializationInfo.GetSpecialization()) or "DAMAGER"
            end
            if group.open and group.open[role] then
                group.open[role] = math.max(0, group.open[role] - 1)
            end
            local name, realm = UnitName(unit)
            if not AnySecret(name, realm, class, role) and type(name) == "string" then
                group.members[#group.members + 1] = { name = name, realm = (realm and realm ~= "") and realm or GetNormalizedRealmName(), class = class, role = role }
            end
        end
    end
    return group
end

if ns then ns.ApplicantData = Data end
return Data
