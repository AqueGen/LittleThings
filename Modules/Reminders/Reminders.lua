-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local addonName, ns = ...

local Rules = ns.RemindersRules
local T = ns.Widgets.THEME

local Reminders = {}
ns.Reminders = Reminders

local KEY = "reminders"
local NAME = "Do not forget"
local OPTIONS = { vault = true, crests = true, rolls = true, others = true }
local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17 }
local WIDTH, ICON, ROW_GAP = 344, 18, 8
local LOGIN_WAIT, REFRESH_DELAY, STAY = 5, 0.3, ns.NoticePanel.STAY
local VAULT_ATLAS = "gficon-chest-evergreen-greatvault-collect"

local notice, events, own
local rows = {}
local pending, waited, vaultKnown, queued = false, false, false, false

local function InitializeDb()
    ns.db.reminderOptions = ns.db.reminderOptions or {}
    ns.ApplyDefaults(ns.db.reminderOptions, OPTIONS)
    ns.db.reminderPanel = ns.db.reminderPanel or {}
    ns.db.reminderCharacters = ns.db.reminderCharacters or {}
end

local function Currency(id)
    return C_CurrencyInfo.GetCurrencyInfo(id) or { name = "?", quantity = 0 }
end

local function CurrencyName(id)
    return Currency(id).name
end

local function Day(time)
    return (date("%d %b", time):gsub("^0", ""))
end

-- Before the first vault event "no reward" can mean that the data is not here yet, so it stays unknown
local function Vault()
    if C_WeeklyRewards.HasAvailableRewards() then return true end
    if vaultKnown then return false end
end

local function SaveOwn()
    local waiting = Vault()
    if waiting == nil then return end
    local unlocked = false
    for _, activity in ipairs(C_WeeklyRewards.GetActivities()) do
        unlocked = unlocked or activity.progress >= activity.threshold
    end
    local now = GetServerTime()
    ns.db.reminderCharacters[own] = { name = UnitName("player"), class = select(2, UnitClass("player")), waiting = waiting,
        unlocked = unlocked, reset = now + C_DateAndTime.GetSecondsUntilWeeklyReset(), seen = now }
end

local function Read()
    local pieces, held = {}, {}
    for _, slot in ipairs(SLOTS) do
        local link = GetInventoryItemLink("player", slot)
        local info = link and C_Item.GetItemUpgradeInfo(link)
        if info then
            pieces[#pieces + 1] = { track = info.trackStringID, current = info.currentLevel, max = info.maxLevel }
        end
    end
    for _, currency in pairs(Rules.CREST) do held[currency] = Currency(currency).quantity end
    return Rules.Lines({
        options = ns.db.reminderOptions,
        vault = Vault(),
        crests = Rules.Crests(pieces, held),
        rolls = Currency(Rules.BONUS_ROLL).quantity,
        others = Rules.Others(ns.db.reminderCharacters, own, GetServerTime()),
        currencyName = CurrencyName,
        date = Day,
    })
end

local function Samples()
    local now = GetServerTime()
    return Rules.Lines({
        options = ns.db.reminderOptions,
        vault = true,
        crests = { { currency = Rules.CREST[974], pieces = 2, crests = 266 } },
        rolls = 3,
        others = { { name = "Thrall", class = "SHAMAN", state = "waiting", seen = now - 3 * 86400 } },
        currencyName = CurrencyName,
        date = Day,
    })
end

local function BuildRow(host)
    local row = CreateFrame("Frame", nil, host)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("TOPLEFT")
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetPoint("TOPLEFT", ICON + 8, -3)
    row.text:SetJustifyH("LEFT")
    row.text:SetTextColor(unpack(T.text))
    return row
end

local function PaintIcon(icon, line)
    icon:SetTexCoord(0, 1, 0, 1)
    if line.currency then
        icon:SetTexture(Currency(line.currency).iconFileID)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        icon:SetAtlas(line.class and GetClassAtlas(line.class) or VAULT_ATLAS)
    end
end

local function Fill(host, pool, lines)
    local width, y = host:GetWidth(), 0
    for i, line in ipairs(lines) do
        local row = pool[i] or BuildRow(host)
        pool[i] = row
        PaintIcon(row.icon, line)
        row.text:SetWidth(width - ICON - 8)
        row.text:SetText(line.text)
        local height = math.max(ICON, row.text:GetStringHeight() + 3)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetSize(width, height)
        row:Show()
        y = y + height + ROW_GAP
    end
    for i = #lines + 1, #pool do pool[i]:Hide() end
    return math.max(y - ROW_GAP, 0)
end

local function Paint(lines)
    notice:SetBodyHeight(Fill(notice.body, rows, lines))
end

local function Refresh()
    queued = false
    if not notice:IsOpen() then return end
    local lines = Read()
    if #lines > 0 then Paint(lines) else notice:Close() end
end

local function OpenAfterLogin()
    if not (pending and waited) or not ns.IsOn(KEY) or InCombatLockdown() or IsInInstance() then return end
    pending = Vault() == nil
    local lines = Read()
    if #lines == 0 then return end
    pending = false
    Paint(lines)
    notice:Open(STAY)
end

local handlers = {}

function handlers.PLAYER_ENTERING_WORLD(isInitialLogin)
    if isInitialLogin then
        pending = true
        return
    end
    SaveOwn()
    if IsInInstance() then notice:Close() end
end

function handlers.LOADING_SCREEN_DISABLED()
    if not pending then return end
    if waited then return OpenAfterLogin() end
    C_Timer.After(LOGIN_WAIT, function()
        waited = true
        if ns.IsOn(KEY) then SaveOwn() end
        OpenAfterLogin()
    end)
end

function handlers.WEEKLY_REWARDS_UPDATE()
    vaultKnown = true
    SaveOwn()
    Refresh()
    OpenAfterLogin()
end

function handlers.CURRENCY_DISPLAY_UPDATE()
    if queued or not notice:IsOpen() then return end
    queued = true
    C_Timer.After(REFRESH_DELAY, Refresh)
end

handlers.PLAYER_EQUIPMENT_CHANGED = handlers.CURRENCY_DISPLAY_UPDATE

function handlers.PLAYER_REGEN_DISABLED()
    notice:Close()
end

handlers.PLAYER_REGEN_ENABLED = OpenAfterLogin

function Reminders.Open()
    if not ns.IsOn(KEY) then
        ns.Print("Turn on " .. NAME .. " in /lt first.")
        return
    end
    if InCombatLockdown() then
        ns.Print("Reminders open out of combat only.")
        return
    end
    local lines = Read()
    if #lines == 0 then
        notice:Close()
        ns.Print("Nothing is waiting.")
        return
    end
    pending = false
    Paint(lines)
    notice:Open()
end

function Reminders.Enable()
    if events then return end
    InitializeDb()
    own = Rules.Key(UnitName("player"), GetRealmName())
    Rules.Prune(ns.db.reminderCharacters, GetServerTime())
    notice = ns.NoticePanel.New({ id = KEY, name = NAME, width = WIDTH, place = function() return ns.db.reminderPanel end,
        sample = function() Paint(Samples()) end })
    events = CreateFrame("Frame")
    for event in pairs(handlers) do events:RegisterEvent(event) end
    events:SetScript("OnEvent", function(_, event, ...)
        if ns.IsOn(KEY) then handlers[event](...) end
    end)
    SaveOwn()
end

function Reminders.OnSwitch(enabled)
    if enabled then
        Reminders.Enable()
    elseif notice then
        notice:Close()
    end
end

function Reminders.Pages(page)
    InitializeDb()
    local group = page:Group("What to remind about")
    for _, option in ipairs({
        { "vault", "Great Vault", "A reward waits in the Great Vault" },
        { "crests", "Crests", "You have crests, and worn gear that can still be upgraded" },
        { "rolls", "Bonus rolls", "You have bonus rolls left" },
        { "others", "Other characters", "Another character you logged in to with this on has a vault reward" },
    }) do
        local key = option[1]
        group:Check({ label = option[2], hint = option[3], tooltip = option[3] .. ".", default = true,
            get = function() return ns.db.reminderOptions[key] end,
            set = function(value)
                ns.db.reminderOptions[key] = value
                if notice then Refresh() end
                Reminders.Preview.Refresh()
            end })
    end
    group = page:Group("When it opens")
    group:Note("Once after you log in, out of combat and outside instances, and only when something waits.")
    group:Note("It closes by itself after " .. STAY .. " seconds. The countdown pauses while your mouse is over it.")
    group:Button({ label = "Show reminders", combatLocked = true, hint = "Opens the panel now, as /lt reminders does, and it stays until you close it",
        tooltip = "Opens the panel now, if something waits.", onClick = Reminders.Open })
end

local function Panel(parent)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    local body, close, countdown = ns.NoticePanel.Skin(frame, NAME, WIDTH)
    close:EnableMouse(false)
    countdown:SetText(ns.NoticePanel.CountdownText(STAY))
    local pool = {}
    function frame:Paint()
        self:SetHeight(ns.NoticePanel.Height(Fill(body, pool, Samples())))
    end
    return frame
end

function Reminders.Sample(parent)
    InitializeDb()
    local frame = Panel(parent)
    frame:Paint()
    return frame
end

local Preview = { columnMin = 478 }
Reminders.Preview = Preview

local pane, sample

function Preview.Attach(target)
    pane = target
    pane:SetCaption("Preview: with everything waiting")
end

function Preview.Refresh()
    if not pane or not pane:IsVisible() then return end
    sample = sample or Panel(pane.stage)
    sample:Paint()
    pane:SetOff(not ns.IsOn(KEY) and "Do not forget is off. Turn it on to use it in game." or nil)
    pane:Fit(sample, sample:GetWidth(), sample:GetHeight())
end

Reminders.key = KEY
ns.RegisterModule("Reminders", Reminders)
