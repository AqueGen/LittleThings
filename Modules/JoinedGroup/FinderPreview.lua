-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local DIM = 0.35

ns.RegisterModule("FinderPreview", { key = "groupFinder", Preview = ns.PairPreview({
    key = "groupFinder",
    columnMin = 476,
    caption = "Preview: Group keystones and Group you joined",
    off = "The group finder tools are off. Turn them on above to use them in game.",
    build = function(host)
        return ns.PartyKeys.Sample(host), ns.JoinedGroupCard.Sample(host)
    end,
    paint = function(keys, card)
        keys:SetAlpha(ns.db.partyKeys and 1 or DIM)
        card:SetAlpha(ns.db.joinedGroup and 1 or DIM)
    end,
}) })
