# DamageMeterCompanion - decisions taken while building it

Written 2026-09-07, at the end of the first build. These are the forks where the plan turned out to be wrong, or where two defensible answers existed and one had to be picked. Each says what was decided and why, so a later change does not undo them by accident.

## Engine facts that shaped the design

**Mixin methods are copied onto a frame when the frame is created.** `Mixin` does `object[k] = v`, so `hooksecurefunc` on a mixin table only reaches frames created after the hook. The `DamageMeter` frame and its session windows exist before `PLAYER_LOGIN`, so every hook that must reach them is installed per instance via `ns.HookInstance`. Getting this wrong yields an addon that loads cleanly and does nothing.

`ns.HookInstance` is keyed by **method name and handler together**. Both halves are load-bearing and each was learned from a bug: keying on the method alone would drop the second of two modules hooking the same method, and keying on the handler alone silently collapsed nine appearance hooks that share one handler into a single hook, so eight of them never installed and our own windows ignored every Edit Mode appearance change.

**For anything the engine invokes as a *script* rather than a method, use `HookScript`.** Whether an XML `method="X"` attribute resolves the function at load or at call time cannot be determined from Blizzard's source, and hooking the mixin method is only correct under late binding. This cost a whole feature once: window snapping wrote no links at all, because the drag hook never fired for any window restored at login.

**Combat session values are Secret to addon code, and the way through is to never look at them.** `C_DamageMeter` is documented `SecretWhenInCombat`, and `canaccesssecrets()` grants access only to untainted code. Blizzard's window re-fetches only on the meter's own events, which arrive in combat, so after a pull its data provider still holds the Secret objects fetched during it - `/dmc probe` out of combat reported every value Secret, and the first formatter, which did its own arithmetic, had never once applied. Comparing a Secret is refused, arithmetic is refused, and the rendered FontString cannot be read back either (`Text` aspect, `RequiresFontStringTextAccess`). The feature was removed on that evidence, then reinstated the same day after the user asked how Details manages: `AbbreviateNumbers`, `string.format` and `FontString:SetText` are all documented `SecretArguments = "AllowedWhenTainted"`. A Secret number goes into the client's own abbreviation routine, a Secret string comes out, and the bar accepts it - no addon code ever reads the amount. The breakpoints are Details' (`Details/functions/util.lua`), known to satisfy `RequiresRestrictedAbbreviationBreakpoints`. The only casualty is the percentage, which needs a division and so is shown only when the values are readable, i.e. out of combat.

**Any `hooksecurefunc` on a function Blizzard calls while rendering the list carries our taint into their Secret comparisons**, whatever the hook body does. Both `InitEntry` (Hover, ContextMenu) and `UpdateValue` (the first Format) produced `attempt to compare field 'sourceDisplayType' (a secret number value, while execution tainted by ...)` in combat, each confirmed in game by disabling one at a time. Nothing hooks the render path any more: Format paints from one shared timer (`ns.OnSweep` / `ns.OnFrame`), so our code is never on Blizzard's stack.

**Setting a frame's size dispatches `OnSizeChanged` re-entrantly.** This is one reason `Snap` matches sizes through anchors and never through `SetWidth`/`SetHeight`.

**`DamageMeterMixin:SetupSessionWindow` re-anchors every secondary window to UIParent on every call**, including when reusing a hidden frame. Any anchor this addon imposes has to be re-applied from a hook on it, which is why both `Snap` and `Presence` hook it.

**The rule, written after a day of learning it one warning at a time.** Addon code may set C-side frame properties on Blizzard's meter frames (points, size, alpha, strata, click registration, script hooks on scripts Blizzard leaves unset) and may paint text through `AllowedWhenTainted` APIs. It may not cause any Blizzard Lua field on a meter frame to be written - not directly and not by calling a Blizzard method that does - because Blizzard's render path reads several of its own fields before rewriting them (`DamageMeterEntry.lua:46,54,103` - `iconAtlasElement`, `iconTexture`, `nameText`; `DamageMeterSessionWindow.lua:610,702` - `localPlayerIndex`, `needsSourceWindowRefresh`; `DamageMeterSourceWindow.lua:292` - `previousSessionWindowCenterX/Y`), and a single tainted write to one of those is permanent until `/reload`: the read taints the execution, the rewrite re-taints the field, and every combat refresh from then on compares Secret values inside our taint and logs a warning per row. Taint propagates by value, not by call: the stacks that proved this had no addon frame on them. The same rule is why Details, EnhanceQoL and EUI render their own frames from `C_DamageMeter` and never write into Blizzard's windows.

**Cut on the evening of 2026-09-07, each a permanent taint source under that rule:** hover-to-open (`ShowSourceWindow` from our stack poisons the source window and its spell-entry pool); the right-click menu (its type and segment entries end in `Refresh`, and what remained duplicated the gear menu); windows beyond Blizzard's three (built entirely from addon code, tainted by construction, unfixable); showing a hidden window from a keybind (`SetupSessionWindow` runs two refreshes inside our taint; the panel's Shown box was put back at the user's request and offers a reload right after, which clears the taint because Blizzard restores the window itself at login); any `Refresh()` of our own. The analysis behind the cut, with every line, is the session's `opus-taint-analysis.md`; the in-game evidence was four distinct warning stacks over one afternoon.

**Size is kept with a reload prompt on the user's decision (2026-09-08); the lock was kept too and removed from the panel on 2026-10-08.** The lock did more than break the gear menu: `isLocked` is read by the window's `OnUpdate` through `CanMoveOrResize` (`DamageMeterSessionWindow.lua:267,904`), which then writes `onUpdateReasons.MouseOver` (`288`) in our taint, and `ClearSessionTimer` walks that table at every combat start (`232`) and fails on the Secret session duration (`930`) - seen in game as `windowData2.locked`, `window2.isLocked` and `window2.onUpdateReasons.MouseOver` from `/lt taint`. The page now only shows the lock state; Blizzard's gear menu sets it. Both go through Blizzard code that writes Lua state: `SetSessionWindowLocked` (`DamageMeter.lua:472-480`) writes `windowData.locked`, `isLocked` and re-runs `InitializeSettingsDropdown` (`DamageMeterSessionWindow.lua:442-467`), whose `SetupMenu` closure is then ours - opening the gear menu in combat hits the same `Menu.lua:999` Secret-rect error the type menu did. Any size we set fires the ScrollBox's `OnSizeChanged` (`ScrollBox.lua:119-129`), whose `Update` (`762-792`) writes the data range and, if more rows fit, acquires them through `AcquireInternal` (`ScrollBoxListView.lua:361-386`) and runs `InitEntry` inside our execution - the per-row warnings. Position is clean: nothing in Blizzard_DamageMeter reacts to a move, and the ScrollBox reacts only to size. A reload clears both, because Blizzard restores locks from saved data and sizes from its frame cache, so `ns.RequestReload` asks once per session after the first size change or show; the user chose no prompt for locks. Linked windows stay user-placed so the cache restores their size. Size matching between snapped windows no longer sets a size at all (2026-10-08): it used to `SetWidth` the neighbour from an `OnSizeChanged` hook, which tainted that neighbour's rows on every hand resize and needed the reload prompt each time. A matched axis is now a second anchor on the far edge (`TOPRIGHT` to `BOTTOMRIGHT` under a window, `BOTTOMLEFT` to `BOTTOMRIGHT` beside one), so the engine sizes the follower and Blizzard's own resize handle drives the chain with none of our code on the stack - the same two-point sizing Blizzard uses for window 1 (`DamageMeter.lua:313-314`). Only the axis the windows were joined across can match this way, and a lock no longer stops a matched window following its target. The other axis (height for stacked windows, width for side-by-side ones) has no anchor to carry it: ticking it copies the target's size once with `SetHeight`/`SetWidth` and offers the reload, by the user's decision - it does not follow later resizes.

**The gear-menu entry was removed on 2026-10-11.** `Menu.ModifyMenu("MENU_DAMAGE_METER_WINDOW_SETTINGS")` was kept behind an `InCombatLockdown` guard since 2026-09-16, and still the meter's gear menu died in combat on 2026-10-07 (`Menu.lua:1945` 12x and `Menu.lua:999` 28x, both "tainted by 'LittleThings'"). The registration itself is the write: `Menu.ModifyMenu` stores our callback in `ModifyMenuRegistry` (`CallbackRegistry.lua:138,150` in `taint.log`), and every open of that tag then runs `TriggerEvent` over a tainted table, guard or no guard. The same pair of errors hit FriendGroups on 2026-10-10 from its own menu hook. Nothing of ours touches the gear menu now; the page opens from the slash command.

**Showing a window from the panel was removed on 2026-10-11.** `Windows.Show` ran `SetupSessionWindow`, `SetSessionWindowLocked` or `CreateWindowData` in our taint and the window then failed `SetSessionDuration` (`DamageMeterSessionWindow.lua:930`) on every combat start until reload (12x on 2026-10-08). The panel still hides a window (clean) and a hidden slot points at the gear menu's Show new window, which does the same thing untainted.

**A layout switch is the third source of geometry, and only position can follow it for free (2026-09-12).** `EDIT_MODE_LAYOUTS_UPDATED` fires for a manual switch in the Edit Mode UI and for a layout a specialization change brings in; `ApplySystemAnchor` then re-anchors and `UpdateSystemSettingFrameWidth/Height` resizes the DamageMeter system frame itself (`EditModeSystemTemplates.lua:350-373,3499-3507`). Window 1 is anchored to that frame (`DamageMeter.lua:312-314`) and follows it; windows 2 and 3 are anchored to `UIParent` (`DamageMeter.lua:318`) and nobody re-anchors them, because `SetupSessionWindow` does not run on a layout change - their position lives in the per-character frame position cache, not in `windowData`, which stores no position at all (`DamageMeter.lua:27-46`). Neither existing size hook sees the switch: a spec-driven one leaves `EditModeManagerFrame:IsEditModeActive()` false (`EditModeManager.lua:193-199`) and sets no `isResizing`. So the layout event re-applies the anchors on the next frame, which is clean and idempotent; a matched chain takes window 1's new size from those anchors without any size being set.

## Product decisions

**The panel does offer numeric size entry**, because that was the point of asking for it. Values are clamped to the window's resize bounds and the panel shows the clamped result rather than silently ignoring the request.

**Window locks are honoured when dragging and when resizing, but not when re-applying an anchor.** Refusing to re-apply an anchor a window already has would silently detach a locked window on every reload, which is worse than honouring the lock too literally.

**Quick type buttons were built and removed.** A strip of one-click type buttons above each window, with a configurable set - Details has them and the type menu does cost two clicks. Built, shipped, and rejected on sight: it looked bad. The window has no room for a strip that is not either eating a bar row or floating above the frame looking bolted on, and a feature whose whole value is convenience does not survive being ugly. Rebuilding it means solving the appearance first, not the behaviour.

**The settings panel does not offer type, segment or an attach control**: the header dropdowns switch type and segment untainted, and attaching is a drag gesture.

**Hover-to-open is gone for good.** Through Blizzard's breakdown it poisons that window's rows until reload (`DamageMeterEntry.lua:54` reads `iconTexture` before writing it), which the user saw as 86 warnings on their own click in the next fight. A breakdown of our own fed from `C_DamageMeter` (commit `7a46e33`) is the only clean form and is kept in history; the user chose to drop the feature. Windows beyond Blizzard's three were confirmed in game the same night: a fresh reload, no action, first fight - 24 warnings from the fourth window alone.

**A right-click on the bars that opens Blizzard's menu was tried and does not exist.** Their dropdowns open in `OnMouseDown` (`MenuTemplates.xml:46,77`); a secure action button can synthesise only a click, which runs `OnClick` and does nothing there, and opening the menu from our code builds it under our taint. The `Menu.ModifyMenu` additions to the header's type menu went the same way: an entry of ours is a tainted value in the description, and the menu layout (`Menu.lua:989-999`) then measures region rects that are Secret in combat under our taint - a hard error on opening the menu in a fight. The one surviving entry, settings in the gear menu, is added only out of combat.

**These were considered and left out of scope**, each because Blizzard already covers it or because it is analysis rather than control: per-window scale, auto-switch to current segment, reset window position, skins and colours, display bookmarks, report-to-chat, scroll bindings, and the update interval.

## Where the code deliberately differs from Blizzard's

## Known limitations

Nothing here has been verified in a running game client - see `IN-GAME-CHECKLIST.md`. Only pure logic is unit-tested; frame-bound behaviour has no automated coverage.

Hiding one of Blizzard's windows 2 and 3 is the only clean direction. Showing and sizing run Blizzard's code inside our taint and are followed by a reload prompt; locking is left to Blizzard's gear menu.

## The rename

The addon was built as DamageMeterTweaks and renamed to DamageMeterCompanion before its first release. The old name was already taken on CurseForge by another author's addon, and - the deciding argument - the two would have shared an AddOns folder name, so a player with both installed would have had one overwrite the other.

The old saved variables are still declared in the TOC and adopted once at login by `AdoptOldSavedVariables`, because a SavedVariable that is not declared is never loaded. Both declarations and that function come out once a release has shipped under the new name. `/dmt` survives as a second slash alias for the same reason.

## Minor issues left open on purpose

- Three `hooksecurefunc` remain, all on the `DamageMeter` manager: `SetupSessionWindow` (Snap, Presence) and `OnWindowAlphaChanged` (Presence). They are post-hooks, so Blizzard's body - including the refresh SetupSessionWindow triggers - completes untainted before ours runs, and ours call only C-side setters.

- `Snap.SetLink` does not check that `link.to` names a real window index. A bogus number is persisted and then inert; a non-number is now refused by `Windows.Get`'s type guard rather than throwing during login.
- A size edit in progress is cleared if the window is hidden mid-typing. Nothing was committed, so it is UX only.
- The breakdown stays dim if it is pinned, the cursor leaves the whole meter, and then re-enters the breakdown directly from outside. Hooking `DamageMeterSourceWindowMixin:OnEnter` would close it.

## Group finder applicants (2026-10-02)

**The applicant list is read, never written.** On 12.x any addon write into the viewer's data taints it: sorting or filtering the `applicants` table inside a `LFGListUtil_SortApplicants` post-hook, or calling `LFGListApplicationViewer_UpdateResultList` / `UpdateResults` from addon code. The next `GROUP_ROSTER_UPDATE` then reads the tainted `self.applicants` and `button.numMembers`, and `LFGListApplicationViewer_UpdateInfo` dies on secret values at `LFGList.lua:1760` (the own listing name is a protected `|K...|k` string, so its width is secret) and `:1699` (`censored` is secret during chat messaging lockdown). Seen 213 times in one raid evening, 2026-10-01. There is no taint-free way to reorder that list, so sorting and the filter's move down / hide modes were removed; keys, raid progress and dimming stay, because they only add our own font strings and call `SetAlpha` on Blizzard's rows. To make Blizzard redraw, call `C_LFGList.RefreshApplicants()`, which is what its own refresh button does. Rewriting the game's own listing title is blocked the same way (`ADDON_ACTION_BLOCKED` on `SetEntryTitle`), so the plain title option is gone too.

**Sorting is back, paused under restrictions (2026-10-02, later).** The secret values that kill `LFGListApplicationViewer_UpdateInfo` only exist while an addon restriction is active, and EnhanceQoL sorts the same table in the same hook while skipping it under any `C_RestrictedActions` restriction. So Sort applicants returns as its own switch (`applicantOrder`): it reorders through `ApplicantOrder` inside the `LFGListUtil_SortApplicants` post-hook, never calls Blizzard's update functions, does nothing while `Data.Restricted()` is true, and on `ADDON_RESTRICTION_STATE_CHANGED` (fired before a restriction turns on and after it turns off) calls `C_LFGList.RefreshApplicants()` so Blizzard rebuilds the list in its own order. Applicants who pass the filter panel sort first. Not yet proven in a raid: if the 1699 / 1760 errors come back, switch Sort applicants off and remove it again.

**Sorting is Mythic+ only and set at login (2026-10-09).** The guard did not hold: 287x `LFGList.lua:1760 ... tainted by 'LittleThings'` while listing a Heroic raid. The write into `applicants` happens while nothing is restricted, `UpdateResults` builds the row buttons from those tainted slots (`button.numMembers`), and the next `GROUP_ROSTER_UPDATE` reads them and compares the secret width of the `|K...|k` listing name. A reload does not prevent it, because every list rebuild sorts again; EnhanceQoL's `lfgSortByRio` sorts the same way and logs the same errors. A rank badge that left Blizzard's order alone was tried and rejected: the user wants the list itself reordered. So sorting stays, accepting the errors, but only in Mythic+ listings, where the roster changes a few times per key instead of all evening. The switch is not live and the sort key is read once in `Enable`, so both change only after a reload; the filter panel no longer carries a sort menu. If the errors in Mythic+ turn out to matter, the next step is an addon-drawn list.

**The group creation helpers are gone (2026-10-11).** Default playstyle called `LFGListEntryCreation_OnPlayStyleSelectedInternal`, and the Mythic+ pick and the keystone click called `LFGListEntryCreation_Select`, all from our stack. On 12.x that leaves the entry creation frame tainted, and Blizzard's own listing path then blocks (`ADDON_ACTION_BLOCKED SetEntryTitle()`, 2026-10-04) or dies on a secret (`LFGList.lua:1760` through `LFGListEntryCreation_ListGroup`, 469x on 2026-10-09). The module already switched itself off after the first block, so it was dead code with a settings page. Nothing public does it cleanly either: PremadeGroupsQOL and PersistPlaystyle write the same fields and get the same blocks. The keystone list stays as a read-only list under its own switch, Group keystones.

**Settings moved to an own window (2026-10-09).** The Blizzard Settings pages could not open in combat, hid a module's page while it was off (kept in step by rewriting `ns.category:GetSubcategories()`, which has no public remove call), and each module carried its own copy of the proxy and slider helpers. The window (`UI/Window.lua`) has a side menu built from `ns.MODULES` by `UI/MenuModel.lua`, and modules fill their pages through `UI/Widgets.lua` (`page:Group(title)`, then `Check`, `Slider`, `Dropdown`, `Button`, `Note`), laid out by `UI/WidgetRules.lua`. Pages are built lazily, so option tables fill their own defaults in their accessors instead of in `Pages`. Module switches and controls that change CVars or run Blizzard code are locked in combat, because no module was ever switched mid-fight under the old panel. Blizzard Settings keeps one signpost page with an Open button.

## Better or worse gear (2026-12-26)

**The order comes from the player, no per-spec table ships.** Guide orders change with every tuning pass, so a shipped table would go stale and the percent would be wrong without a sign of it. The first order is Class Codex's first guide for the specialization, when that addon is installed. Without it the first order is the player's own ratings, highest first, and the page and the tooltip call it a guess: a player far above a haste goal wears a lot of haste, so that order rates more haste as better (a 318 ring showed +13% on 2026-12-26 and about -9% with "Haste until 22%").

**The tabs choose what the page shows, never what counts.** Marks, tooltips and the best gear list use the order of the specialization being played. The page goes back to it on every opening and on a change of specialization, so an order is not edited for the wrong one by accident. The line about how far a goal is reached is hidden on the other tabs, because the character's stats belong to the played one.

**A stat may stand twice.** "Haste until 22%, later Haste again" is how guides write a goal. Rating below the goal counts at the first place, rating above it at the stat's next place, or at the last place's worth when there is none, so an item that crosses the goal is split.

**Ready orders are read from Class Codex or pasted, never shipped.** Class Codex (MIT) keeps the data in a global table and updates it; this addon only reads it at runtime and shows nothing when it is missing or changed shape. A goal up to 100 is a percent and above 100 a rating, because its orders carry both ("to 22%", "until 1800 rating").

**The page tells the player to simulate first**, in gold above the order. Raidbots calls stat weights outdated and recommends direct simulations (support article "Beware of Stat Weights"), so neither an order nor a Pawn string is presented as the answer.

**Item level decides before stats (owner's rule, 2026-12-26).** The percent counts stats by the player's order and leaves effects out, so a 321 neck showed +8% against a worn 341 neck with an effect. A higher item level is now always better, even against an effect. A lower one is never better: when its stats say so, the mark is a white ? and the tooltip says to simulate. At equal item level an "Equip:" or "Use:" effect on one side gives the ? when it stands against the stats. The effect is named in the tooltip and not turned into stats, because the game gives an addon no proc rate.

**The 90% and 50% worths are an assumption, not simulation data.** They are chosen so the main stat leads and the order still decides between items of one level. Both are sliders for that reason, and the page says the percent is not damage.

**Its own page, not a third mark under Gear in bags**, because it covers vendors and tooltips too.

## Best gear from what you have (2026-12-26)

**The addon picks alone, by the owner's rules.** Total item level first, no slot below what is worn there, then the stat order over the whole set. A set is scored at once because several haste pieces would otherwise each count as reaching the same goal.

**An active set bonus is a hard limit and trinkets are never swapped.** Stats rate neither. What is left out for that reason stands under "Check with a simulation", so the player sees it.

**Same layout for weapons.** A two-hander against two one-handers is often a talent choice, and the four stats do not hold weapon damage. A stronger weapon of another layout stands under "Check with a simulation".

**No percent per row.** In a set the worth of one piece depends on the others. Swaps of the same item level that together change less than the "Same if within" setting are taken back before the list is shown, so the list is always the set that was scored.

**All combinations up to 20,000, then one slot at a time.** A piece leaves the search only when another one for the same slot can stand for it in every set: higher item level, or the same level and no worse stats, without a limit or a needed set bonus in the way. The worn gear is always an option, so one piece over a limit cannot empty the list. On 200 random small cases the result was the same as without this step. On a character with full bags the whole list took about 50 ms.

**A worn effect is never traded for stats of the same item level.** The stats cannot say what is lost, so the other piece stands under "Check with a simulation". Two pieces with an effect each are compared by stats, with a note.

**The bank is read on every bag update while it is open.** Reading it only when the list is shown left pieces "in bank" that the player had already taken out.

## Equipment set slots (2026-12-26)

**The new set is saved a second time to keep its slots.** `GearManagerPopupFrameMixin:OkayButton_OnClick` hides the window first, its `OnHide` calls `PaperDollFrame_ClearIgnoredSlots`, and only then the set is created (`PaperDollFrame.lua:2460,2494,2521`). The module remembers the choice, finds the new set by its name, compares its slots and saves it again only when they differ. By name, because the order of `GetEquipmentSetIDs` is not documented and a wrong guess would overwrite another set.

**An unsaved change of a selected set is put back after every `PaperDollEquipmentManagerPane_Update`.** That function runs on each bag update and reads the saved slots of the selected set again (`PaperDollFrame.lua:2594,2720`), so a change was gone before Save was confirmed. The change is dropped on Save, when another set is selected and when the tab closes.

**Blizzard's `ignored` flag on the slot buttons is not written.** The choice lives in `C_EquipmentSet`, and it is shown with our own mark and dark layer; Blizzard's big sign only gets alpha 0 meanwhile, because Blizzard shows it again on every slot update. Writing the flag from here would taint a field that Blizzard's slot menu reads. The cost: that menu can offer "ignore" on a slot that is ignored already.

## Ask before leaving (2026-12-26)

**The question sits on Blizzard's two controls, not on `C_PartyInfo.LeaveParty`.** Other addons hook that function to notice a leave (AutoSay and RaiderIO do). With a replacement they would see a leave the player then cancels, or miss a real one, and an addon with its own question would ask twice. The controls are the entry in `MENU_UNIT_SELF` (`UnitPopupMenus.lua:26`) and `CompactRaidFrameManagerLeavePartyButton`, which the gamepad menu also clicks (`Blizzard_CompactRaidFrameManager.lua:434`).

**It asks only while a run is going.** The owner leaves freely before a key starts and after it ends, and a question there is noise. A key counts from `C_ChallengeMode.IsChallengeModeActive()` until `CHALLENGE_MODE_COMPLETED`; the event is needed because the dungeon can still look like a key after the end. A raid counts while the player is inside and `GetInstanceLockTimeRemaining` does not report every boss as killed. When it reports no bosses at all, the module asks: a needless question costs less than a lost raid spot.

## Do not forget (2026-12-26)

**An unknown vault stays unknown.** Before the first `WEEKLY_REWARDS_UPDATE` a "no" from `HasAvailableRewards` can mean that the data is not here yet. A "yes" counts at once, a "no" only after the event, so no snapshot is overwritten by a guess.

**The panel always waits 5 seconds after the loading screen is gone.** `PLAYER_ENTERING_WORLD` comes earlier: on a live login the panel opened behind the loading screen and lost 10 of its 30 seconds. The picture can stay a few seconds after `LOADING_SCREEN_DISABLED` too, and no event tells when it is gone, so the 5 seconds count from this one. Vault, currency and item data are late by different amounts, and one wait covers all three.

**It closes by itself 30 seconds after a login, with the count in the title row.** The owner asked for a visible timer. The count waits while the mouse is over the panel, so nobody loses it while reading. A panel opened by hand has no timer: the player asked for it.

**No price per rank.** The game gives the price only at the upgrade vendor, so the line names pieces and crests and does not say how many ranks they buy.

**The track and currency ids are a season table** in `Modules/Reminders/RemindersRules.lua`. Update it with each new season; an unknown track gives no line.

**Every window that opens by itself closes by itself (2026-12-29).** The owner asked for it after the reminder: the group card and New in LittleThings have the same 30 seconds, count and pause under the mouse. New in LittleThings starts its count again after a loading screen. A window or question you opened yourself has no limit, and the battle res box goes away with the death window it belongs to.

**`UI/NoticePanel.lua` is shared** by small panels that open by themselves. A panel registered with its switch key takes part in Move panels before it was ever shown. It is not in `UISpecialFrames`, so Esc does not close it: Blizzard hides every frame of that list on each loading screen and when a centre window such as the Great Vault opens (`UIParentPanelManager.lua:1172`), and the reminder would be gone before it was read.

## Group you joined (2026-12-26)

**The portal button is not on the card.** A button that casts is protected, and protection spreads to its parent and to every frame it is anchored to. A card that holds it could not be closed in combat. The button sits in its own frame on `UIParent` with the card's size, place and screen clamping, so both land on the same spot without an anchor between them. The card draws a still picture under it.

**A state driver hides the button in combat and outside a group.** Everything else on it (spell, place, taking it away) runs out of combat only. After a fight `PLAYER_REGEN_ENABLED` removes the driver of a closed card before the driver's next update (`SecureStateDriver.lua` acts in `OnUpdate`), so an old portal does not come back.

**Being in a group is not the join.** With friends you are already in a party when the application is accepted. The card waits for `GROUP_JOINED` or `LFG_LIST_JOINED_GROUP` within 60 seconds of the accepted invitation. An earlier join counts only up to 2 seconds before it, because the order of the events is not documented; a longer window took the friend's party itself for the join.

**Leaving the old party does not close the card.** When a whole party moves to a new group, `GROUP_LEFT` for the old one can come after the join. Both events name the party, so a `GROUP_LEFT` for the party you came with is ignored.

**An unreadable listing is read again.** `GetSearchResultInfo` is hidden while the game restricts chat data, which can be the case in the dungeon you have just finished. The invitation is kept and read on the next group or zone event.

**The portal closes the card.** It lands in front of the dungeon, so the instance check alone left the card up until the player walked in. `UNIT_SPELLCAST_SUCCEEDED` for the player with the portal's spell closes it, from the card or from the spellbook. The spell id can be protected; then the card waits for its time limit.

**The group's title is protected text.** It is shown and joined into the chat line, never compared, measured or cut. The card has fixed line heights for that reason, and a long title is cut by the font string itself.

**The portals are a season table** in `Modules/JoinedGroup/JoinedGroupRules.lua` (instance map to spell). Update it with each new season; a dungeon without a row gives a card without a button.
