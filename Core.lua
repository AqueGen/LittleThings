-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

ns.defaults = {
    damageMeter = false,
    characterPanel = false,
    groupFinder = true,
    applicantSort = true,
    applicantOrder = true,
    classFilter = true,
    summarySite = false,
    partyKeys = true,
    signUpRoles = true,
    joinedGroup = false,
    logLink = true,
    journalLoot = true,
    performance = false,
    smoothGarbageCollection = true,
    openWorldCleanup = true,
    groupLeader = false,
    saveIndicator = false,
    partySolo = false,
    groupChat = false,
    raidMarkers = false,
    partyCalls = false,
    leaveGuard = false,
    battleResGuard = false,
    setSlots = false,
    setSlotsIgnoreAll = false,
    gearCompare = false,
    reminders = false,
    bagGear = true,
    lowLevelGear = false,
    warbandGear = false,

    format = true,
    snap = true,
    snapThreshold = 50,
    idleAlpha = 0.4,
    strata = "MEDIUM",
}

ns.charDefaults = {
    links = {},
}

ns.MODULES = {
    { key = "groupFinder", group = "Party and raid", label = "Group finder", live = true, hint = "Add tools to the premade group finder", tooltip = "Tools for the premade group finder. They cover applicant keys, sorting and a filter panel, the group's keystones, and a Warcraft Logs link in player menus. Each has its own switch on the Group finder page." },
    { key = "applicantSort", parent = "groupFinder", label = "Applicant keys and progress", section = "Applicants", live = true, hint = "Show best keys and raid progress on applicants", tooltip = "Applies while your group is listed. Each Mythic+ applicant shows their best key anywhere and in the listed dungeon, beside the rating. With Raider.IO, each raid applicant shows their progress in the listed raid." },
    { key = "applicantOrder", parent = "groupFinder", label = "Sort Mythic+ applicants", section = "Applicants", live = false, hint = "Sort applicants by rating or item level", tooltip = "Applies when your group is listed for a Mythic+ dungeon. Applicants who pass the filter panel come first. The rest follow in the order chosen below: rating, item level or rating in the listed dungeon. Other listings keep Blizzard's order. So does the list while the game restricts addons (combat, boss encounters, an active key, chat lockdown). Reordering the list can make Blizzard's applicant viewer log errors from LFGList.lua when someone joins or leaves the group." },
    { key = "classFilter", parent = "groupFinder", label = "Applicant filter panel", section = "Applicants", live = true, hint = "Filter applicants by class, role and item level", tooltip = "A filter panel beside the group finder while you look through applicants. It shows classes with counts, roles and a minimum item level. In 5-player listings it also offers only the roles your group still needs, and Bloodlust or battle res. Applicants who fail are dimmed. In a Mythic+ listing with Sort Mythic+ applicants on, they go below the rest. Everything on the panel is saved per character." },
    { key = "partyKeys", parent = "groupFinder", label = "Group keystones", section = "Other tools", live = true, hint = "List the keystones your group shares", tooltip = "A list beside the group creation screen. It shows the keystones your group shares, yours first. It needs players running DBM, BigWigs or another addon with LibKeystone. The list only shows. The game lets only its own code fill in a listing, so the dungeon, difficulty and title stay yours to pick." },
    { key = "signUpRoles", parent = "groupFinder", label = "Sign-up role icons", section = "Other tools", live = true, hint = "Pick your sign-up roles on the search panel", tooltip = "Tank, healer and damage icons at the top of the premade group search. They show the roles you sign up with. These are the Dungeon Finder roles, which one-click sign-up addons read too. Click an icon to switch that role." },
    { key = "joinedGroup", parent = "groupFinder", label = "Group you joined", section = "Other tools", live = true, hint = "Show which Mythic+ group you joined, with its portal", tooltip = "A card when you join a Mythic+ group from the group finder: the dungeon, the group's title, your role and a button for the dungeon's portal if you have learned it. One line in chat says the same, only you see it. The card closes by itself after 30 seconds, when you use the portal, enter the dungeon or leave the group. /lt group shows it again. The portal button hides in combat." },
    { key = "logLink", parent = "groupFinder", label = "Warcraft Logs link in player menus", section = "Other tools", live = true, hint = "Copy a player's Warcraft Logs page from menus", tooltip = "Right-click a player anywhere to copy their Warcraft Logs page, opened on the Mythic+ season. Off leaves every menu exactly as Blizzard built it. The /wcl command works either way." },
    { key = "summarySite", parent = "groupFinder", label = "Key Scout", section = "Other tools", live = true, hint = "Open applicant comparisons on the Key Scout website", tooltip = "Links to the Key Scout summary site (aquegen-hub.vercel.app/scout). A Compare applicants button on your listing copies a compare page link. The page ranks every Mythic+ applicant by their logs and by what their class adds to the group, and shows the best group for your open slots. Player menus get a Summary page entry. Paste a link into the browser, or press Open link from clipboard on an open page. The site uses your own Warcraft Logs API key, saved on the site." },
    { key = "groupLeader", group = "Party and raid", label = "Group leader icons", live = true, hint = "Mark the group leader and raid assistants", tooltip = "A crown on the group leader and an assistant icon on raid assistants. Shown on Blizzard's party and raid frames." },
    { key = "partySolo", group = "Party and raid", label = "Party frames when solo", live = true, hint = "Keep the party frame up while solo", tooltip = "Keeps Blizzard's party frame up while you are not in a group, with your own frame in it. Needs Use Raid-Style Party Frames in Edit Mode. If you leave a group mid-fight, it comes back after combat." },
    { key = "raidMarkers", group = "Party and raid", label = "Raid marker panel", live = true, hint = "Show a movable panel of markers and ready check", tooltip = "A movable panel for target markers, world markers, ready check, pull countdown and role check. It shows in a party, and to the raid leader or assistants. The page has options for solo, party, raid and combat visibility. Two key bindings place world markers at the cursor." },
    { key = "partyCalls", group = "Party and raid", label = "Party calls", live = true, hint = "Post short calls to party chat with one click", tooltip = "A movable panel of buttons that post short calls to party chat, such as lust now, lust next pack, I need a save and out of mana. You can add your own. Each button shows only for the roles and the situation you set. Party only, not raid; Show when solo keeps the panel up outside a group, with the buttons greyed." },
    { key = "leaveGuard", group = "Party and raid", label = "Ask before leaving", live = true, hint = "Ask before you leave a running key or an unfinished raid", tooltip = "Asks first when you leave the group while a Mythic+ key is running, or while you are inside a raid with bosses left. Before the start, after the end and in every other group you leave at once. Works on Leave Party in your own player menu and on Blizzard's raid manager. Leave buttons of other addons are not changed." },
    { key = "groupChat", group = "Party and raid", label = "Group chat on Enter", live = true, hint = "Open chat in your group's channel with Enter", tooltip = "Enter opens chat in your group's channel every time. That is instance chat in a Dungeon Finder, Raid Finder or battleground group, raid in a raid, party in a party, say when you are alone. With your own party inside a finder or battleground group, party, raid or instance chat stays on the one you used last. Whispers and replies are left as they are. Typing a command such as /g still switches for that message." },
    { key = "saveIndicator", group = "Combat", label = "Save indicator", live = true, hint = "Show saves that cut damage taken by 20% or more", tooltip = "A small row of icons near the centre of the screen. It shows saves that cut damage taken by 20% or more, with the time left and the reduction. Sentinel's reduction falls with its stacks. Shown everywhere except battlegrounds and arenas." },
    { key = "battleResGuard", group = "Combat", label = "Battle res guard", live = true, hint = "Ask before Release while you can still be resurrected", tooltip = "Applies when you are dead. While somebody is resurrecting you, a box above the death window says so. In Mythic+ or on a raid boss, Release also asks first while battle res charges are left and someone alive in the group can cast one. The page has a switch per role: tank, healer, damage." },
    { key = "damageMeter", group = "Combat", label = "Damage meter", hint = "Tidy numbers, snapping and fading for the meter", tooltip = "Adds to Blizzard's built-in damage meter. It gives readable numbers, window snapping and idle transparency, and a window page for the meter's windows." },
    { key = "characterPanel", group = "Character and loot", label = "Character panel", live = true, hint = "Switch spec and loot spec from the character panel", tooltip = "One-click specialization and loot specialization icons next to the character panel." },
    { key = "setSlots", group = "Character and loot", label = "Equipment set slots", live = true, hint = "Choose the slots a set changes, one by one or all at once", tooltip = "While you name a new equipment set or have one selected, every slot on the character panel gets a mark: click it to include or ignore the slot. Ignored slots go dark. Two buttons above the weapons include or ignore all slots. New sets can start with every slot ignored. A new set keeps the slots you picked." },
    { key = "journalLoot", group = "Character and loot", label = "Journal loot", live = true, hint = "Show which specs each journal item drops for", tooltip = "Icons on every loot row of the Adventure Guide. Each shows which specializations the item drops for." },
    { key = "gearCompare", group = "Character and loot", label = "Better or worse gear", live = true, hint = "Show on the icon if gear beats what you wear", tooltip = "A percent on gear at a vendor and in your bags: green is better than what you wear in that slot, red is worse. It counts your main stat and your own order of secondary stats, set per specialization, such as Haste until 22%, then Critical Strike, then Mastery. Works with Blizzard's bags and Baganator. With any other bag addon, read the line in the item tooltip." },
    { key = "reminders", group = "Character and loot", label = "Do not forget", live = true, hint = "After login, show what is waiting for you", tooltip = "A small panel once after you log in, only when something waits: a Great Vault reward, crests for gear you wear, unused bonus rolls, or a vault on another character. It closes by itself after 30 seconds. It never opens by itself in combat or in an instance. Open it with /lt reminders when you are out of combat." },
    { key = "bagGear", group = "Character and loot", label = "Gear in bags", live = true, hint = "Mark worse or Warbound gear in your bags", tooltip = "Marks on gear in your bags. Low level gear marks pieces on a lower upgrade track than what you wear in that slot. Warband gear marks pieces that are Warbound until equipped. Each has its own switch below." },
    { key = "lowLevelGear", parent = "bagGear", section = "Bag marks", label = "Low level gear", live = true, hint = "Mark bag gear below what you wear", tooltip = "Marks gear in your bags on a lower upgrade track than what you wear in that slot. It never marks Myth-track items, uncollected appearances, tier pieces, trinkets, weapons or items not yet bound. It shows as a tooltip line under any bag addon and a red cross on Blizzard's bags. In Baganator it shows \"Low\" in the bottom left icon corner, under the equipment set mark, from the corner widget \"LittleThings: low level gear\". Move it or turn it off under Icon Corners on the Icons tab of Baganator's settings." },
    { key = "warbandGear", parent = "bagGear", section = "Bag marks", label = "Warband gear", live = true, hint = "Mark Warbound-until-equipped gear", tooltip = "Marks gear in your bags that is Warbound until equipped, so it can go to another character before it binds. It shows as a warband icon on Blizzard's bags. In Baganator it shows \"WB\" in the bottom left icon corner, from the corner widget \"LittleThings: warband gear\". Move it or turn it off under Icon Corners on the Icons tab of Baganator's settings." },
    { key = "performance", group = "System", label = "Performance", live = true, hint = "Raise frame rate and trim addon memory", tooltip = "A button that sets the game's graphics options for frame rate. It shows every change before it is made. Another button puts your own settings back. The page also has smoother garbage collection, and a button that collects it now." },
}

local rows = {}
for _, row in ipairs(ns.MODULES) do
    rows[row.key] = row
end

function ns.IsOn(key)
    local row = rows[key]
    local parent = row and row.parent
    return ns.db[key] == true and (parent == nil or ns.db[parent] == true)
end

-- A saved table as its settings page sees it. While the module is off the page reads a repaired copy, so opening it changes nothing saved.
function ns.PageTable(key, field, repair)
    local copy
    local function Current()
        if ns.IsOn(key) then
            copy = nil
            return ns.db[field]
        end
        copy = copy or repair(CopyTable(ns.db[field] or {}))
        return copy
    end
    return setmetatable({}, {
        __index = function(_, name) return Current()[name] end,
        __newindex = function(_, name, value) Current()[name] = value end,
    })
end

local modules = {}
local moduleOrder = {}

-- Modules register themselves at file scope and are enabled at PLAYER_LOGIN,
-- after the saved variables exist. Enable order follows registration order,
-- which follows the TOC. A module names the switch it belongs to; the switch
-- is read once at login, so flipping one takes a reload.
function ns.RegisterModule(name, module)
    if modules[name] then
        return
    end

    modules[name] = module
    table.insert(moduleOrder, module)
end

function ns.Print(message)
    print("|cff33ff99LittleThings|r: " .. message)
end

-- One reload prompt per session. A size or a show that goes through
-- Blizzard's own code runs it inside our taint (docs/DECISIONS.md), and a
-- reload is what clears that: Blizzard restores the size and the window
-- itself at login, untainted. Asking once is enough - the taint does
-- not get worse, and the popup would otherwise follow every keystroke.
local reloadRequested = false

StaticPopupDialogs["LITTLETHINGS_RELOAD"] = {
    text = "LittleThings changed a window's %s through Blizzard's code. Until the UI is reloaded the meter carries the addon's taint and logs a warning per row in combat. Reload now?",
    button1 = RELOADUI,
    button2 = CANCEL,
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

function ns.RequestReload(what)
    if reloadRequested then
        return
    end

    reloadRequested = true
    StaticPopup_Show("LITTLETHINGS_RELOAD", what)
end

function ns.IsAvailable()
    return DamageMeter ~= nil
        and DamageMeterSessionWindowMixin ~= nil
        and DamageMeterEntryMixin ~= nil
end

-- Rows that carry a death recap render a timestamp rather than a number, so
-- the formatting has to leave them alone. deathRecapID is documented
-- NeverSecret, so reading it in combat is safe.
function ns.HasDeathRecap(source)
    return type(source.deathRecapID) == "number" and source.deathRecapID ~= 0
end

-- Mixin methods are copied onto a frame when the frame is created, so hooking
-- a mixin table only reaches frames created after the hook. Everything that
-- already exists at PLAYER_LOGIN has to be hooked one frame at a time. The
-- flag keeps a frame from being hooked twice.
-- Keyed by method and handler together: two modules legitimately hook the same
-- method with different handlers and both must install, and one module
-- legitimately hooks several methods with one shared handler - which a
-- handler-only key silently collapsed into a single hook.
function ns.HookInstance(frame, methodName, handler)
    frame.dmtHooks = frame.dmtHooks or {}

    local key = methodName .. tostring(handler)

    if frame.dmtHooks[key] then
        return
    end

    frame.dmtHooks[key] = true
    hooksecurefunc(frame, methodName, handler)
end

-- One timer for every module that repaints or re-attaches from outside
-- Blizzard's render pass. Five times a second is the ceiling of how long
-- Blizzard's own state can show before ours is on top of it again, and the
-- work per tick is a walk over the visible bars.
ns.SWEEP_INTERVAL = 0.2

local sweeps = {}
local frameSweeps = {}

function ns.OnSweep(func)
    table.insert(sweeps, func)
end

-- Every frame, not every interval. OnUpdate runs after the frame's events
-- have been handled and before it is drawn, so work done here lands on top of
-- whatever Blizzard's event handlers just did and is what the player sees.
-- The callback decides for itself whether this frame needs it.
function ns.OnFrame(func)
    table.insert(frameSweeps, func)
end

local function StartSweeps()
    if #sweeps == 0 and #frameSweeps == 0 then
        return
    end

    local elapsed = 0
    local driver = CreateFrame("Frame", nil, UIParent)

    local function OnUpdate(_, delta)
        -- The engine runs OnUpdate handlers in registration order, and a
        -- ScrollBox that defers a full update registers its own handler in the
        -- same frame - after ours, so its repaint would land on top of our
        -- paint. Re-registering every frame keeps ours at the end of the list.
        driver:SetScript("OnUpdate", nil)
        driver:SetScript("OnUpdate", driver.OnUpdate)

        for _, func in ipairs(frameSweeps) do
            func()
        end

        elapsed = elapsed + delta

        if elapsed < ns.SWEEP_INTERVAL then
            return
        end

        elapsed = 0

        for _, func in ipairs(sweeps) do
            func()
        end
    end

    driver.OnUpdate = OnUpdate
    driver:SetScript("OnUpdate", OnUpdate)
end

function ns.ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then
            target[key] = (type(value) == "table") and {} or value
        end
    end
end

-- The addon has run under two earlier names here, so a player who used it
-- before a rename would otherwise lose every window, link and size. Adopt the
-- newest old table once, then drop the old ones so the migration cannot run
-- twice.
--
-- The old variables are still declared in the TOC, because a SavedVariable
-- that is not declared is not loaded. Once a release has shipped under the new
-- name for a while, the declarations and this function come out.
local function AdoptOldSavedVariables()
    if LittleThingsDB == nil then
        LittleThingsDB = DamageMeterCompanionDB or DamageMeterTweaksDB
        if LittleThingsDB and LittleThingsDB.damageMeter == nil then
            LittleThingsDB.damageMeter = true
        end
    end

    if LittleThingsCharDB == nil then
        LittleThingsCharDB = DamageMeterCompanionCharDB or DamageMeterTweaksCharDB
    end

    DamageMeterCompanionDB = nil
    DamageMeterCompanionCharDB = nil
    DamageMeterTweaksDB = nil
    DamageMeterTweaksCharDB = nil
end

local function InitializeSavedVariables()
    -- Gear in bags only groups two switches that shipped on their own, so it is not news
    if LittleThingsDB and LittleThingsDB.bagGear == nil then
        LittleThingsDB.bagGear = true
    end
    ns.newModules = ns.WhatsNewRules.NewRows(LittleThingsDB, ns.MODULES)
    AdoptOldSavedVariables()

    LittleThingsDB = LittleThingsDB or {}
    LittleThingsCharDB = LittleThingsCharDB or {}
    ns.WhatsNewRules.MarkSeen(LittleThingsDB, ns.MODULES)

    if LittleThingsDB.groupFinder == nil then
        for _, row in ipairs(ns.MODULES) do
            if row.parent == "groupFinder" and LittleThingsDB[row.key] then
                LittleThingsDB.groupFinder = true
            end
        end
    end

    ns.ApplyDefaults(LittleThingsDB, ns.defaults)
    ns.ApplyDefaults(LittleThingsCharDB, ns.charDefaults)

    -- The snap distance default moved from 15 to 50 after the first version
    -- shipped. ApplyDefaults only fills nils, so a profile that already carries
    -- the old default would never see the new one. Move it once, and only when
    -- it is still exactly the old default - a value the player chose is theirs.
    if not LittleThingsDB.snapThresholdDefaultMoved then
        LittleThingsDB.snapThresholdDefaultMoved = true

        if LittleThingsDB.snapThreshold == 15 then
            LittleThingsDB.snapThreshold = ns.defaults.snapThreshold
        end
    end

    ns.db = LittleThingsDB
    ns.charDb = LittleThingsCharDB
end

-- A module whose hooks cannot be undone takes a reload to switch; the popup
-- offers one now and otherwise leaves the switch saved for the next login.
StaticPopupDialogs["LITTLETHINGS_MODULE_RELOAD"] = {
    text = "%s is switched %s. It takes effect after the UI is reloaded. Reload now?",
    button1 = RELOADUI,
    button2 = "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function Registered(key)
    local found = {}
    for _, registered in ipairs(moduleOrder) do
        if registered.key == key then
            found[#found + 1] = registered
        end
    end
    return found
end

ns.ModulesFor = Registered

function ns.SetSwitch(key, value)
    ns.db[key] = value
    for _, row in ipairs(ns.MODULES) do
        if row.key == key or row.parent == key then
            for _, registered in ipairs(Registered(row.key)) do
                if registered.OnSwitch then
                    registered.OnSwitch(ns.IsOn(row.key))
                end
            end
        end
    end
    ns.Window.Refresh()
end

local function IsEnabled(module)
    if module.key and not ns.IsOn(module.key) then
        return false
    end

    if module.key == "damageMeter" and not ns.IsAvailable() then
        return false
    end

    return true
end

local function RegisterSettingsSignpost()
    local panel = CreateFrame("Frame")

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("LittleThings")

    local blurb = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    blurb:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    blurb:SetWidth(520)
    blurb:SetJustifyH("LEFT")
    blurb:SetText("Every LittleThings setting is in its own window. Open it with |cffffd100/lt|r or the button below.")

    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(180, 24)
    open:SetPoint("TOPLEFT", blurb, "BOTTOMLEFT", 0, -16)
    open:SetText("Open LittleThings")
    open:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() then
            SettingsPanel:Close(true)
            if SettingsPanel:IsShown() then
                return
            end
        end
        ns.OpenSettings()
    end)

    local signature = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    signature:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -16)
    signature:SetText("|cFF0057B7Made|r |cFFFFD700in Ukraine|r")

    ns.category = Settings.RegisterCanvasLayoutCategory(panel, "LittleThings")
    Settings.RegisterAddOnCategory(ns.category)
end

function ns.OpenSettings(key)
    ns.Window.Show(key)
end

-- Prints what the design assumes about secrecy and CVar access so the
-- assumptions can be checked instead of trusted. Run it once in combat and
-- once out of combat.
function ns.Probe()
    local window = DamageMeter:GetPrimarySessionWindow()
    local dataProvider = window and window:GetScrollBox():GetDataProvider()
    local elementData = dataProvider and dataProvider:Find(1)

    ns.Print("in combat: " .. tostring(UnitAffectingCombat("player")))

    if not elementData then
        ns.Print("no entries in the primary window, deal some damage first")
    else
        ns.Print(("totalAmount secret: %s, amountPerSecond secret: %s, sessionTotalAmount secret: %s, deathRecapID secret: %s"):format(
            tostring(issecretvalue(elementData.totalAmount)),
            tostring(issecretvalue(elementData.amountPerSecond)),
            tostring(issecretvalue(elementData.sessionTotalAmount)),
            tostring(issecretvalue(elementData.deathRecapID))))
    end

    -- The rows above hold whatever Blizzard fetched last, which was probably
    -- during combat. This is a fetch made right now, and it is the one that
    -- decides whether anything can become readable again after a pull.
    local ok, session = pcall(C_DamageMeter.GetCombatSessionFromType,
        Enum.DamageMeterSessionType.Current, Enum.DamageMeterType.DamageDone)
    local fresh = ok and session and session.combatSources and session.combatSources[1]

    if not fresh then
        ns.Print("fresh fetch: no current session data" .. (ok and "" or (" - " .. tostring(session))))
    else
        ns.Print(("fresh fetch right now: sourceGUID secret %s, totalAmount secret %s, name secret %s"):format(
            tostring(issecretvalue(fresh.sourceGUID)),
            tostring(issecretvalue(fresh.totalAmount)),
            tostring(issecretvalue(fresh.name))))
    end

    local current = C_CVar.GetCVar("damageMeterEnabled")
    local ok, err = pcall(C_CVar.SetCVar, "damageMeterEnabled", current)
    ns.Print("SetCVar(damageMeterEnabled) allowed: " .. tostring(ok) .. (ok and "" or (" - " .. tostring(err))))

    -- Which operations a Secret amount survives. The percentage in the
    -- Complete mode needs one of these to work in combat.
    if elementData and issecretvalue(elementData.totalAmount) then
        local value, total = elementData.totalAmount, elementData.sessionTotalAmount
        local attempts = {
            { "value / total", function() return value / total end },
            { "value * 100", function() return value * 100 end },
            { "Round(value)", function() return Round(value) end },
            { "math.floor(value)", function() return math.floor(value) end },
            { "format %d", function() return ("%d"):format(value) end },
            { "format %.0f", function() return ("%.0f"):format(value) end },
            { "FormatPercentage(value)", function() return FormatPercentage(value) end },
            { "statusbar ratio", function()
                local bar = CreateFrame("StatusBar")
                bar:SetMinMaxValues(0, total)
                bar:SetValue(value)
                return bar:GetValue()
            end },
        }

        for _, attempt in ipairs(attempts) do
            local ok, result = pcall(attempt[2])
            ns.Print(("%s: %s%s"):format(attempt[1], ok and "ok" or "ERR", ok and (", secret " .. tostring(issecretvalue(result))) or (" - " .. tostring(result))))
        end
    end
end

-- One line per window: what the addon can see about it, for bug reports.
function ns.Diagnose()
    ns.Print(("snap %s, threshold %d, format %s"):format(
        tostring(ns.db.snap), ns.db.snapThreshold, tostring(ns.db.format)))

    for _, index in ipairs(ns.Windows.Indices()) do
        local window = ns.Windows.Get(index)
        local left, bottom, width, height = window:GetRect()
        local _, relativeTo = window:GetPoint(1)
        local link = ns.charDb.links[index]

        ns.Print(("window %d: shown %s, locked %s, rect %s,%s %sx%s, anchored to %s, link %s"):format(
            index,
            tostring(window:IsShown()),
            tostring(window:IsLocked()),
            tostring(left and math.floor(left)), tostring(bottom and math.floor(bottom)),
            tostring(width and math.floor(width)), tostring(height and math.floor(height)),
            relativeTo and (relativeTo:GetName() or "unnamed") or "none",
            link and ("to " .. tostring(link.to)) or "none"))
    end
end

local function ReportTainted(label, tbl)
    local found = 0

    for key in pairs(tbl) do
        local ok, secure, taintedBy = pcall(issecurevariable, tbl, key)
        if ok and not secure then
            found = found + 1
            ns.Print(("%s.%s tainted by %s"):format(label, tostring(key), tostring(taintedBy)))
        end
    end

    return found
end

-- Names every field in the meter's windows that addon code has written, so a
-- gesture can be checked right after it instead of waiting for a fight to fail.
function ns.TaintReport()
    local windowDataList = DamageMeter:GetWindowDataList()
    local found = ReportTainted("windowDataList", windowDataList)

    for index, windowData in pairs(windowDataList) do
        found = found + ReportTainted("windowData" .. index, windowData)

        local window = windowData.sessionWindow
        if window then
            found = found + ReportTainted("window" .. index, window)
            found = found + ReportTainted("window" .. index .. ".ScrollBox", window:GetScrollBox())

            if window.onUpdateReasons then
                found = found + ReportTainted("window" .. index .. ".onUpdateReasons", window.onUpdateReasons)
            end
        end
    end

    if found == 0 then
        ns.Print("no tainted fields in the meter's windows")
    end
end

local function HandleSlashCommand(input)
    local command = string.lower(string.trim(input or ""))
    local meter = ns.db.damageMeter and ns.IsAvailable()

    if command == "" then
        ns.OpenSettings()
    elseif command == "cpu" then
        ns.Profiler.Toggle()
    elseif command == "gear" then
        ns.LowLevelGear.Report()
    elseif command == "best" then
        ns.BestGear.Toggle()
    elseif command == "reminders" then
        ns.Reminders.Open()
    elseif command == "group" then
        ns.JoinedGroup.Reopen()
    elseif command == "move" or command == "unlock" then
        ns.PanelMove.Toggle()
    elseif not meter then
        ns.Print("commands: best, cpu, gear, group, move, reminders. The damage meter module is off, its commands are not available")
    elseif command == "probe" then
        ns.Probe()
    elseif command == "diag" then
        ns.Diagnose()
    elseif command == "taint" then
        ns.TaintReport()
    elseif command == "snap" or command == "format" then
        ns.db[command] = not ns.db[command]
        ns.Print(command .. ": " .. tostring(ns.db[command]))
    else
        ns.Print("commands: best, cpu, gear, group, move, reminders, diag, probe, taint, format, snap")
    end
end

-- Binding names and the functions they call keep the old addon's names on
-- purpose: a key is saved against the binding name, and renaming it would
-- unbind every player's keys.
BINDING_NAME_DAMAGEMETERCOMPANION_TOGGLE = "Show or hide the damage meter"
BINDING_NAME_DAMAGEMETERCOMPANION_HIDEALL = "Hide all extra windows"
BINDING_NAME_DAMAGEMETERCOMPANION_RESET = "Reset damage meter data"
_G["BINDING_NAME_CLICK LittleThingsWorldMarkerNext:LeftButton"] = "Next world marker at the cursor"
_G["BINDING_NAME_CLICK LittleThingsWorldMarkerClear:LeftButton"] = "Clear all world markers"

-- The primary window cannot be hidden (CanHideSessionWindow is false for it),
-- so the only way to put the whole meter away is the CVar the settings
-- checkbox uses. The CVar callback runs from Blizzard's registry, not from our
-- stack, which is what keeps this clean.
function DamageMeterCompanion_ToggleMeter()
    local enabled = C_CVar.GetCVarBool("damageMeterEnabled")

    -- SetCVar signals a refusal by returning false rather than by throwing, so
    -- both outcomes need reporting: without the second branch a refused toggle
    -- would be a key that silently does nothing.
    local ok, result = pcall(C_CVar.SetCVar, "damageMeterEnabled", enabled and "0" or "1")

    if not ok then
        ns.Print("cannot toggle the meter right now: " .. tostring(result))
    elseif result == false then
        ns.Print("the game refused to toggle the meter right now")
    end
end

-- Hide only, never show: showing a window from addon code runs Blizzard's
-- setup inside our taint and poisons that window until /reload. Bringing one
-- back is the meter's own gear menu, Show new window - untainted.
function DamageMeterCompanion_HideAll()
    if not ns.IsAvailable() or not ns.Windows then
        return
    end

    for _, index in ipairs(ns.Windows.Indices()) do
        ns.Windows.Hide(index)
    end
end

-- Same call the gear dropdown's Reset makes. Nothing Secret is touched.
function DamageMeterCompanion_ResetData()
    if ns.IsAvailable() then
        C_DamageMeter.ResetAllCombatSessions()
    end
end


local bootstrap = CreateFrame("Frame")
bootstrap:RegisterEvent("PLAYER_LOGIN")
bootstrap:SetScript("OnEvent", function()
    InitializeSavedVariables()
    RegisterSettingsSignpost()

    if ns.db.damageMeter and not ns.IsAvailable() then
        ns.Print("Blizzard Damage Meter not found, the damage meter module was not installed.")
    end

    -- /dmc and /dmt are what the addon answered to under its earlier names,
    -- and muscle memory outlives a name change.
    SLASH_LITTLETHINGS1 = "/littlethings"
    SLASH_LITTLETHINGS2 = "/lt"
    SLASH_LITTLETHINGS3 = "/dmc"
    SLASH_LITTLETHINGS4 = "/dmt"
    SlashCmdList["LITTLETHINGS"] = HandleSlashCommand

    for _, module in ipairs(moduleOrder) do
        if module.Enable and IsEnabled(module) then
            xpcall(module.Enable, function(err) geterrorhandler()(err) end)
        end
    end

    StartSweeps()
end)
