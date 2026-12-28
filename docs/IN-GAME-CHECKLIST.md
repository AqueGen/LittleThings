# DamageMeterCompanion - in-game checklist

Everything the headless build cannot verify. Rewritten 2026-09-07 evening after the taint cut (see DECISIONS.md); windows beyond Blizzard's three and the addon's own right-click menu are gone because those features are; hover is gone.

Setup: `/reload`, hit a target dummy so the meter has data, keep BugSack open. **The bar for every section is the same: BugSack stays empty, in combat and out.**

## 1. It loads at all

- [ ] No Lua error on login.
- [ ] `/dmc` opens the settings window; the meter's own gear menu has no LittleThings entry, and opening it in combat logs nothing in BugSack.
- [ ] `/dmc probe` and `/dmc diag` print without error.

## 2. Numbers

- [ ] In combat the bars read `56.72M` or `56.72M (40.6K)` depending on the Edit Mode Numbers setting, steady, no flicker back to `56716 K`.
- [ ] Complete mode in combat shows Blizzard's own text with the percentage (`3267 K (40,639) 18%`); out of combat, once Blizzard has refreshed with plain rows, it reads `3.27M (40.6K) 18%`. Minimal and Compact read in our abbreviation in combat too.
- [ ] The spell breakdown (opened with Blizzard's own click) reads the full form.
- [ ] Turning Readable numbers off puts Blizzard's text back within a moment; on again re-formats.
- [ ] A full pull with the breakdown open and closed, then leave combat: **no `attempt to compare` warnings**.

## 3. Snapping and size matching

- [ ] Dragging window 2 so its top edge nears the bottom of window 1 shows the green bars, and on release it sits flush and matches window 1's width.
- [ ] Moving window 1 in Edit Mode carries window 2 with it.
- [ ] Resizing window 1 in Edit Mode resizes window 2's width to match.
- [ ] Dragging window 2 well away breaks the link.
- [ ] Snapping window 3 to the right of window 2 matches heights instead of widths.
- [ ] Chain: 3 under 2, 2 under 1. Resizing window 1 resizes both.
- [ ] Lock window 2, resize window 1: window 2 still follows the width (a matched axis is an anchor; the lock only stops dragging and the handle).
- [ ] Detach window 2, `/reload`: it comes back where it was.
- [ ] Hide a snapped window, show it again from the gear menu: it comes back attached.
- [ ] Dropping a window near a screen edge with no window near lands it flush; the bars show on the window's and the screen's edge.
- [ ] Gap of 6 on a linked window separates the pair by six pixels and survives a reload.
- [ ] `/reload` keeps every link and size.
- [ ] **With a matched link in place, `/reload`, touch nothing, fight**: no reload popup at login and BugSack stays empty. This is the case that used to taint every session.
- [ ] **Resizing window 1 or 2 by its handle while a neighbour matches it shows no reload popup, and the next fight leaves BugSack empty** - the matched size comes from anchors, not from our code.
- [ ] A matched window's own handle: only the free axis resizes (width is held by the anchors when matched by width). Detaching it keeps a sensible size - note any jump to an old width.
- [ ] Unticking match width on the page frees the width; ticking it again snaps it back to the target's width.
- [ ] Window 2 stacked on window 1, tick match height: window 2 takes window 1's height at once and the reload popup appears. After the reload the height is still the same and the next fight leaves BugSack empty.
- [ ] Type a size for a window that was never dragged, reload: the size is still there.

## 3a. Following an Edit Mode layout switch

Needs two Edit Mode layouts whose damage meter sits in a different place, and whose Frame Width differs. Assign the second layout to a second specialization.

- [ ] Switch layout by hand in the Edit Mode UI: window 1 moves with the layout and windows 2 and 3 stay attached to it.
- [ ] Same switch with differing Frame Width: the matched windows take window 1's new width, with no reload popup.
- [ ] Switch specialization so the layout changes with the Edit Mode UI closed: the chain follows, both position and matched width.
- [ ] Switch back and forth between layouts with different widths, then fight: no reload popup and BugSack stays empty.
- [ ] `/reload` on a character whose layouts have different widths, touch nothing, fight: **no reload popup at login** and BugSack stays empty. Login must never push a size.

## 4. Transparency and layer

- [ ] Mouse away: roughly 40 percent of the Edit Mode transparency. Mouse over: the Edit Mode value.
- [ ] Cursor moving from the bars into an open breakdown keeps both at full alpha; leaving dims them within about a fifth of a second.
- [ ] A window shown from the gear menu picks up the idle transparency and the layer immediately.
- [ ] Changing Transparency in Edit Mode still works and both states move with it.
- [ ] The Draw layer dropdown moves the meter above other frames, breakdown still in front of the bars.

## 5. Key bindings

- [ ] Three bindings under DamageMeterCompanion: toggle the meter, hide all extra windows, reset data.
- [ ] The toggle hides and shows the whole meter out of combat; in combat it works or prints a message, never throws.
- [ ] Hide all hides windows 2 and 3; they come back through the gear menu's Show new window.
- [ ] Reset clears the meter like the gear menu's Reset.

## 6. Settings pages

- [ ] Fresh profile: Damage meter, Group leader icons, Raid marker panel, Character panel and Performance are off, Group finder and Journal loot are on, each module's switch on its page with its description. A profile adopted from Damage Meter Companion keeps the damage meter on; a profile with any group finder tool on has Group finder on.
- [ ] Switch Journal loot on: its options appear on its page at once. Switch it off: the options stay with their values, grey and locked, and the menu entry greys.
- [ ] Switch Group finder on: its page shows Sort Mythic+ applicants, Applicant filter panel, Group keystones and Warcraft Logs link, all ticked, each with its options under it. Untick one: its options go grey and the feature stops (the filter panel hides, the menu entry goes). Group finder off: every tool stops at once, all rows are grey and the tools keep their own ticks for next time.
- [ ] The Damage meter page has readable numbers, snapping, snap distance, idle transparency and the draw layer in words, then the three windows, and at the bottom a Blizzard section with Enable Damage Meter that mirrors Gameplay Enhancements both ways. Auto reset has no switch here, one line says where the game keeps it; the value set in the game stays.
- [ ] The Damage meter page lists the three windows. Switch the module on and answer Later to the reload: the rows stay grey and a line says "Works after /reload."; the meter does not change. A hidden slot says "hidden" and points at the gear menu's Show new window; there is no way to show a window from the page. Window 1's size boxes route through Edit Mode; a size Edit Mode refuses prints a message.
- [ ] Typing an out-of-range width comes back clamped. A locked window's boxes are greyed.
- [ ] The page shows "locked" next to a window locked from its gear menu and nothing once it is unlocked there; `/lt taint` after either stays clean.
- [ ] **Lock window 2 from the panel, reload, fight, open window 2's gear menu in combat**: it opens, BugSack stays empty. (Without the reload the gear menu errors in combat - known, accepted.)
- [ ] **Type a size for window 2, reload, fight**: BugSack stays empty.
- [ ] Hide on a row hides the window; the row stays.
- [ ] Snapping two windows and reopening the page shows the link, gap and match flags; Detach drops it.
- [ ] **After typing a size for window 1, open Edit Mode and press Save**: no "Interface action failed because of an addon".

## Settings window

- [ ] `/lt` opens the window; `/lt` again while open keeps it open on the same page. Esc and the X close it. Game > Options > AddOns > LittleThings shows a short page with Open LittleThings, which closes the game's options and opens the window. The damage meter gear menu's LittleThings settings opens the Damage meter page.
- [ ] The menu shows Party and raid (Group finder, Raid marker panel, Party calls, Ask before leaving, Frames and chat), Combat (Save indicator, Battle res guard, Damage meter), Character and loot (Character panel, Equipment set slots, Journal loot, Better or worse gear, Do not forget, Gear in bags), System (Performance). A heading does nothing on a click. Frames and chat holds the switches of Group leader icons, Party frames when solo and Group chat on Enter; it is grey only when all three are off. Switched-off modules are grey but open their page, which shows every setting grey and locked.
- [ ] Drag by the title moves the window, the corner grip resizes it, it never goes below 790x560 and never changes size by itself; the grip stays under the cursor. Position and size are the same after /reload.
- [ ] Every page's controls do what the old Blizzard pages did: damage meter behaviour, layer, Blizzard's switch, the window rows; both character panel bars; journal loot icons and loot spec buttons; group finder sections with their own switches; Memory, Graphics and Addons buttons. Values changed elsewhere (filter panel, /lt format) show on the page when it is opened again.
- [ ] Changing Mythic+ sort by, Sort Mythic+ applicants or Damage meter offers a reload, as before.
- [ ] Enter combat with the window open: module switches, the Blizzard meter switch, Graphics buttons, Collect garbage and the size / match controls of the meter windows go grey; everything else still works; after combat they come back. Open the window in combat with /lt: it opens.
- [ ] Open a drop-down near the bottom edge of the screen: the list opens above it. Escape closes the list and not the window. Entering combat closes an open list. A list next to a scrolled page closes when the page scrolls.
- [ ] Better or worse gear at the default window size: every stat row ends inside its box, with the x button in full. Drag the window to 1043 wide: the preview is above the settings; at 1044 it is beside them.
- [ ] Party calls, Gear in bags, Group finder and Battle res guard have a preview, beside the settings in a wide window and above them in a narrow one. It takes no click. With the module off it is dimmed and a line says so. The Party calls preview follows every option on the page; in Gear in bags and Group finder the picture of a tool that is off is dimmed.
- [ ] Better or worse gear, another specialization's tab, change one row, /reload: the change is there, the other tabs are as before.
- [ ] No new BugSack errors from any of the above, including opening each page once.
- [ ] Performance page, Show addon CPU: the addon CPU window opens in front of the settings window; clicking either brings it forward.
- [ ] A reload prompt or the Graphics confirmation shows in front of the window; if the window is clicked while one is open the popup can end up behind it - known, the popup stays until answered.

## 7. Journal loot

- [ ] Switch on Journal loot, open the Adventure Guide on a current dungeon boss, Loot tab: rows show your class's spec icons, and an item every spec of your class gets shows one class icon. No reload needed.
- [ ] Pick another class in the journal's class filter: the icons follow that class. Clear the filter: back to yours.
- [ ] Scroll the list and switch bosses, difficulty and the slot filter: icons stay on the right rows, none linger on header rows.
- [ ] All classes on: trinkets and rings fold into role icons or the everyone icon, armor into class icons plus loose specs.
- [ ] Default position "Bottom right corner": the icons form one column in the row's bottom right corner, as in EQoL. Dungeon rows put them on the boss line and the armor text never moves. Raid boss rows (no boss line): one icon fits right of the armor text, two or more push the armor text left at its own height. Nothing is covered. With the module off or on the name line the armor text is back in Blizzard's place.
- [ ] "Name line, right edge" puts the icons right of the item name, clear of a transmog addon's corner mark. Switching between the two is live, and so is the size slider.
- [ ] A profile saved with a position that no longer exists opens on the slot line.
- [ ] Switch off: icons disappear at once. BugSack stays empty throughout, and the journal's own class filter is unchanged after every step.
- [ ] Loot tab of a boss: a row of 40-pixel loot specialization icons, one per spec and no 'current specialization' icon, sits at the bottom right, below the list, not covering the journal's frame or another addon. The current loot spec is framed; with the loot spec following the current spec, the current spec is framed. The size slider resizes the row at once. Click another: it is framed at once and chat shows the game's loot spec message. The Overview and Abilities tabs do not show the row.
- [ ] Change spec or loot spec on the character panel with the journal open: the row follows. Untick Loot specialization buttons: the row goes at once; switch Journal loot off: it goes too.
- [ ] Character panel module on: both its bars still switch spec and loot spec as before, with 40-pixel icons on a profile that never set a size. Each bar's Icon size slider resizes only that bar at once, the title stays centred under the icons, and a drag still saves the position.

## 8. Applicant keys

- [ ] Switch on Applicant keys and progress, list a Mythic+ key: the key numbers appear without a reload.
- [ ] Sort Mythic+ applicants on, Mythic+ sort by Rating: bright applicants come first, highest rating on top, dimmed ones below them. Pick Item level on the Group finder page: a reload prompt appears and the order changes only after the reload. Untick the switch: same prompt, Blizzard's order after the reload. A raid listing keeps Blizzard's order.
- [ ] Only missing roles on, a healer slot open: healers rise to the top. Someone joins as healer: healers drop down and the next missing role rises, without touching anything.
- [ ] Mythic+ listing, sorted, with applicants arriving and people being invited and leaving: count the "secret" errors from LFGList.lua 1699 / 1760 in BugSack per key, and check invite and decline still work and the header (Auto Accept, Browse Groups, Remove Listing) still looks right.
- [ ] Listed, with applicants waiting, someone joins or leaves the group, in and out of an instance: BugSack has no errors from LFGList.lua (no "secret" at 1760 or 1699), invite and decline work.
- [ ] Switch off: the key numbers and the column label go away at the next list update.

## 9. Applicant filter

- [ ] Switch on Applicant filter, list a Mythic+ key, open the applicants: the panel sits right of the finder with a solid background and shows Classes, Roles, Minimum item level, Group utility and Reset; it is gone on the search list and when the finder closes. Drag it by its background: it stays where dropped, the page's horizontal and vertical offsets show the new values, and the spot is kept after /reload. Filter panel side Left and the offsets move it at once.
- [ ] List a raid: the panel drops Group utility. Over the column, a Normal / Heroic / Mythic legend in green / blue / purple replaces Best / Here.
- [ ] Listed, zone into the dungeon (or a raid leader into the raid), applicants arrive and cancel, someone joins: BugSack stays empty; the list is Blizzard's, rows are not dimmed and the panel says Filter paused until you leave the instance.
- [ ] Class icons show counts, including dimmed applicants; need, exclude and clear work as the tooltip says.
- [ ] Minimum item level 300: applicants below are dimmed and stay in place; "Dimmed: N" matches. Empty the box: back to normal. Type 0: nothing is dimmed.
- [ ] Roles: tank toggled off dims tank-only applicants; a tank/damage flex stays bright, and Only missing roles unticks itself.
- [ ] Only missing roles on, group of tank, healer and two damage: only the damage toggle is lit, damage applicants are bright, the rest dimmed. Someone leaves or swaps spec: the toggles follow at once.
- [ ] Brings Bloodlust with no Bloodlust class in the group: shamans, mages, hunters and evokers stay bright, everyone else is dimmed. Once a Bloodlust class joins, nothing is dimmed. Both boxes: applications bringing either Bloodlust or battle res stay bright, the rest are dimmed; once one of them is in the group, only the other one is asked for.
- [ ] An invited applicant is never dimmed, whatever the filters say.
- [ ] Rows show two small numbers right of the rating, under a "Best / Here" label: best key anywhere on top in blue, this dungeon below in green, each dimmed when not timed, label colours matching, clear of the invite buttons; nothing on cancelled rows.
- [ ] List a raid with Raider.IO installed: each row shows two small progress lines (kills/bosses, no letter) just left of the Invite button and clear of it, this raid only (older raids never show): its best difficulty on top, the listed difficulty below, coloured N green / H blue / M purple; empty for players Raider.IO does not know. Without Raider.IO: no error, no text.
- [ ] An applicant cancels, times out or is declined: the row leaves the list at once. Remove closed applications off: the row stays with its X, as Blizzard shows it.
- [ ] List section: no sort menu. Show keys and progress and Remove closed applications match the Group finder page and act without a reload.
- [ ] Reset clears everything. Invite and decline from a filtered list work, BugSack stays empty.
- [ ] Reload keeps every setting; another character starts clean; a character that had class picks from the old bar keeps them. Values saved for the removed options (minimum rating, keys) have no effect.
- [ ] Switch off: the panel disappears and the list is Blizzard's again at once.

## 10. Group keystones

- [ ] In a party whose members run DBM or BigWigs, open Premade Groups > Dungeons > Create: Group keystones lists everyone's key, yours first. Clicking a row does nothing. A member leaving drops their key; no keys at all hides the list; another category hides it.
- [ ] Pick a dungeon, a difficulty and a playstyle by hand and press List Group: it lists, BugSack has no ADDON_ACTION_BLOCKED and no LFGList.lua error for LittleThings.
- [ ] Switch off on the Group finder page: the list is gone at once; on again: it is back without a reload.

## 11. Performance

- [ ] Switch on Performance: its page shows a Graphics section (Optimize graphics, Restore graphics) and a Memory section (Smoother garbage collection and Clean up in the open world ticked, Collect garbage) and an Addons section (Show addon CPU). Every label in the confirmation window reads like the game's own graphics menu (Fair, Disabled, a 1-10 number for view distance), none is a bare number or blank.
- [ ] Raise shadows and view distance in the game's graphics menu, press Optimize: the window lists only what differs, as before > after. Cancel changes nothing. Apply: the game's graphics menu shows the new values, no error.
- [ ] Press Optimize again: chat says the settings are already optimized, no window.
- [ ] Press Restore: the window lists the values from before the first Optimize. Apply puts them back. Restore again: chat says nothing to restore.
- [ ] Open the window in combat: the Graphics buttons are greyed, and if one is pressed anyway chat says it cannot be done in combat, nothing changes.
- [ ] With SmartGarbageCollector disabled: `/run local p = collectgarbage("setpause", 100) collectgarbage("setpause", p) print(p)` prints 110 while Smoother garbage collection is on. Untick it and run the line again: it prints the game's own value. Tick it again, switch Performance off, run it: the game's own value.
- [ ] In a city, out of combat, with Clean up in the open world on: `/run C_Timer.NewTicker(5, function() print(floor(collectgarbage("count") / 1024)) end)` shows Lua memory dropping every 40 seconds without a visible hitch. In a dungeon or in combat it only climbs. Untick it: no more drops in the city. `/reload` stops the printing.
- [ ] Collect garbage out of combat: chat prints Lua memory before > after, the freed amount and five addons with sizes. In combat: chat refuses, no stall.
- [ ] Show addon CPU opens the Addon performance window: every loaded addon in a row, columns lined up under their headers, Average highlighted and sorted highest first. Now changes every second, Memory does not until Refresh memory. Clicking Addon sorts by name, clicking Hitches puts red rows on top. Drag moves it, Esc and the X close it, the button again toggles it.
- [ ] In combat, `/lt cpu` opens and closes the window, no error, no "Interface action failed". `/lt` with no argument still opens the settings window.
- [ ] A few hours of play with SmartGarbageCollector removed, then Show addon CPU: no addon has more frames over 50 ms than before the switch, and the game does not feel less even.

## 12. Group leader icons

- [ ] Switch on Group leader icons in a party using Blizzard's party frames: the leader's frame gets a whole crown in its top left corner, inside the frame, at once, no reload. It is not cut off by the frame above, whichever member leads. Nobody else gets an icon.
- [ ] Promote someone else: the crown moves to them. Leave and rejoin: it is on the right member again.
- [ ] In a raid, make someone an assistant: they get the assistant icon; the leader keeps the crown. Demote them: the icon goes.
- [ ] Switch raid frames between "Keep groups together" and separate frames: icons stay on the right people. Nameplates and arena frames never get one, and walking past enemies with nameplates on, in the open world and in a dungeon, leaves BugSack empty (nameplate frames are forbidden objects the module must not touch).
- [ ] Enter combat in a raid instance: icons stay put, BugSack stays empty, no "Interface action failed".
- [ ] The crown does not cover the role icon or the name enough to hurt reading them.
- [ ] Switch off: every icon disappears at once.

## 13. Sign-up roles

- [ ] Premade Groups > Dungeons: tank, healer and damage icons sit at the top of the search panel, clear of the category name and of PGF's checkbox; roles your class cannot play are missing. The lit icons match the Dungeon Finder's role checkboxes.
- [ ] Click a role: it lights or dims at once, and the Dungeon Finder's checkbox for it follows. Tick a role in the Dungeon Finder: the icon follows. The leader flag is unchanged.
- [ ] Sign up to a group: Blizzard's dialog opens with the roles the icons show. With PGF's skip-dialog on, the application goes out with those roles (the group's applicant list shows them).
- [ ] Click a role in combat: either it works, or chat says the role icons were turned off and the switch is off. BugSack has no "Interface action failed" either way.
- [ ] Switch off: the icons go at once.

## 14. Key Scout

- [ ] Fresh install or a profile that never had it: Group finder page shows Key Scout unticked; no Compare applicants button on a Mythic+ listing and no Summary page entry in player menus.
- [ ] Tick it: the button appears on a Mythic+ listing at once, and right-clicking a player shows Summary page under LittleThings. No Set address button anywhere.
- [ ] Press Compare applicants: the popup holds a full https://aquegen-hub.vercel.app/scout/compare?... link; pasted into the browser it starts checking the first batch (with a saved WCL key), and Open link from clipboard on an open compare page loads it too.

## 15. Raid marker panel

Switch on Raid marker panel (Party and raid). It is off by default. Its page has a Visibility group (Show when solo, In a party, only as leader, In a raid, also without lead or assist, Hide in combat; all off by default) and Scale, Vertical layout, Fade until mouse-over, Opacity when faded, Pull timer left/right seconds and Reset position, and a World marker order group (1st..8th). The panel also shows while this page is open, so it can be placed solo.

- [ ] No Lua error on login with the module on and off; switching it on and off live works.
- [ ] Solo: open the Raid marker panel page - the panel appears; drag it, close the window - it hides and keeps the new spot after /reload.
- [ ] Solo, settings page open at the default position: the panel shows above the settings window.
- [ ] Solo with the window closed: Show when solo on - the panel shows; off - it hides.
- [ ] Party member without lead: In a party, only as leader on - the panel hides; off - it shows. As party leader it shows either way.
- [ ] Raid member without lead or assist: In a raid, also without lead or assist on - the panel shows; off - it hides.
- [ ] **Hide in combat on: pull a mob - the panel hides at once and returns after combat, no `ADDON_ACTION_BLOCKED`.**
- [ ] Hide in combat off: the panel stays during combat.
- [ ] Party leader: all 8 target markers set (left click) and clear (right click) on the target, Clear all removes markers from every unit, world markers place and clear one by one, the last Clear all button clears every world marker.
- [ ] Party member without lead: panel shown, the Ready, Pull and Role labels turn grey and their tooltips say why; the buttons are not disabled, a click does nothing.
- [ ] Raid as a plain member: panel hidden. Given assistant out of combat: it shows. Given assistant in combat: it shows after combat, and there is no `ADDON_ACTION_BLOCKED`.
- [ ] **In combat and inside an active key: target and world markers still work; the Ready, Pull and Role labels turn grey and their tooltips say why (the buttons are not disabled).**
- [ ] Pull: left click starts 10 s, right click 5 s; a click during the countdown cancels; another client with DBM shows the pull bar and cancels it too.
- [ ] After a countdown started by someone else during chat lockdown finishes on its own, the next Pull click starts a pull instead of cancelling.
- [ ] After a key ends out of combat, Ready and Pull become usable without a reload.
- [ ] The target highlight follows the target: a marked target lights its marker, a new target moves or clears it.
- [ ] A placed world marker shows a gold ring; the dots stay bright.
- [ ] World marker dots and the next-marker ring are round.
- [ ] The panel and every button have a thin border; the group buttons form a block right of both rows: Ready and Pull on top, Role across the bottom.
- [ ] Ready check with one decline: the button goes red. With one player silent until the end: red. All ready: green. It resets after 5 s.
- [ ] "Ready 20/20" in a 20-player raid fits the button.
- [ ] Dragging: the panel can only be grabbed by its padding and gaps, because the secure buttons take the mouse. Note whether that is comfortable. It drags only in Move panels mode or after its lock icon is clicked; the position survives /reload; Reset position brings it back.
- [ ] **Start dragging the panel, pull a mob, release (Hide in combat off): no `ADDON_ACTION_BLOCKED`; the outline stops at the release point; the panel jumps there when combat ends; it survives /reload; click-targeting and right-drag camera work during the pull.**
- [ ] Hide in combat on: start dragging, pull a mob - the outline disappears at the pull, the panel keeps the spot where the outline was, no `ADDON_ACTION_BLOCKED`.
- [ ] `/dump LittleThingsRaidMarkers:IsProtected()` in a group - note the result.
- [ ] Scale and Vertical change the panel at once out of combat and are greyed in combat.
- [ ] Key bindings (under LittleThings): Next world marker at the cursor follows the World marker order (1..8 by default) and wraps, and works in combat; Clear all world markers removes everything and the next press of the first key places the 1st slot again.
- [ ] Horizontal layout: the Place button sits between the world dots and the world clear icon, both rows end at the same edge, and "Place" fits its button.
- [ ] Placement mode: left click on Place - the label turns gold with "1/N", the button gets a gold border and the next world dot a white ring.
- [ ] With the mode on, every left click on the ground places the next marker of the World marker order at the cursor: with the default order four clicks place 1, 2, 3, 4 (not 1, 3, 5, 7); after the last one it wraps to the first and the mode stays on.
- [ ] Right click on Place ends the mode; so does Esc, and Esc does not open the game menu while the mode is on. A second left click on Place also ends it.
- [ ] **The mode turns on, places markers and turns off in combat, with no `ADDON_ACTION_BLOCKED`.**
- [ ] After the mode ends, left click targets and left-drag turns the camera again.
- [ ] The mode ends when the panel hides by the visibility rule (for example leaving the group) and when the module is switched off, after combat if that happens in combat. After /reload the mode is off and left click targets.
- [ ] **Hide in combat on, placement mode on, pull: the mode ends at once, left click targets again during the fight, no `ADDON_ACTION_BLOCKED`.**
- [ ] Placement mode: the panel's world clear icon removes all ground markers and the next click places the first marker of the order.
- [ ] Placement mode without lead/assist: the button is grey and does not turn on.
- [ ] Healer mana on, party with a healer: the bar follows the healer's mana in and out of combat and inside a key, no Lua errors.
- [ ] No healer / raid / solo: no bar.
- [ ] Healer mana: a healer role icon sits left of the bar; with mana text on, the healer's name shows in class colour before the numbers.
- [ ] Mana bar text Percent/Value/Both shows the healer's mana in that form in and out of combat and in a key; None shows only the bar.
- [ ] Dead and offline count shows "1 down" when a member dies or disconnects and disappears when they are back.
- [ ] World marker order: set a few slots to None - the mode and the key skip them; set all to None - Place turns grey, its tooltip says "World marker order is empty" and a click does nothing. A duplicate slot places the same marker again.
- [ ] Vertical layout: one column, each target marker next to the world marker of the same symbol (star next to the yellow star, and so on); Clear all and the world clear icon under the pairs, then Place, Ready, Pull and Role across the column; "Clear all" fits its button.
- [ ] **The key binding works on an unparented hidden button, and `/wm [@cursor]N` set from the combat snippet places the marker under the cursor.**
- [ ] **`/console taintLog 1`, a full key: no LittleThings entries in `Logs/taint.log`.**
- [ ] MRT's own Marks Bar is switched off by the owner (`/rt mb` toggle) so the two panels do not overlap.

## 16. Battle res guard

Switch on Battle res guard (Combat). It is off by default. Its page has an Ask before release as group with Tank, Healer and Damage dealer, all on by default.

- [ ] In a key with a battle res charge left and a druid, death knight, warlock or paladin alive, die: the Release button gets a gold frame. A click on it opens the window above the death popup with "Battle res available: N" and "Can res: Name"; Blizzard's popup does not release.
- [ ] Release anyway releases and the window and frame go. Wait for res closes the window, you stay dead, and the frame stays on Release.
- [ ] Get battle ressed while the window is open: the window and frame go with the death popup.
- [ ] Out of combat, dead, a second character starts a resurrection on you: the window opens by itself with "You are being resurrected" and "Do not release", and the Release button gets the gold frame. The cast is cancelled: both go. A second cast: the window opens again.
- [ ] Wait for res during the cast closes the window; a click on Release opens it again. The cast ends: Blizzard's accept window shows and ours is gone. Decline: plain Release, no window until the next cast. Accept: nothing of ours stays on the screen.
- [ ] The same with the switch for your current role off: no window, no frame.
- [ ] Switch off the role of your current spec, die: plain Release, no frame.
- [ ] No battle res class alive in the group (or the only one offline), die: plain Release, no frame. The caster dies while you are dead: the frame goes within a moment.
- [ ] Open world or a dungeon outside a key, die with nobody resurrecting you: plain Release, no frame.
- [ ] On a raid boss while the encounter suppresses release: no frame while Release is greyed.
- [ ] Dead in a key, run `/run local c=C_Spell.GetSpellCharges(20484) print(c and c.currentCharges, c and issecretvalue(c.currentCharges))` and note whether the count is secret; the window's number matches the game's charge count.
- [ ] Switch the module off while dead: the frame and window go at once and Release works.
- [ ] **`/console taintLog 1`, die and release through the window and through Blizzard's own button: no LittleThings entries in `Logs/taint.log`, BugSack empty.**

## 17. New in LittleThings

- [ ] The title row counts down from 30 and the window closes at zero; the count stands still under the mouse, and starts from 30 again after a loading screen.
- [ ] With an existing account DB, `/run LittleThingsDB.battleResGuard = nil` then `/reload`: a couple of seconds after login the New in LittleThings panel shows in the middle of the screen with one Battle res guard row: title, description and an Enable box.
- [ ] Tick Enable: the settings window's Battle res guard page shows the switch on and the menu entry is no longer grey, no reload prompt.
- [ ] `/run LittleThingsDB.damageMeter = nil` then `/reload`: tick Enable on the Damage meter row - the reload prompt names Damage meter.
- [ ] `/run LittleThingsDB.groupFinder = false LittleThingsDB.signUpRoles = nil` then `/reload`: the row reads Group finder: Sign-up role icons. Tick Enable: Group finder is on too. Untick it: only Sign-up role icons goes off, Group finder stays on.
- [ ] Open settings closes the panel and opens the module's page (the parent's page for a child row). Close, Esc, then `/reload` again: no panel.
- [ ] Clear a switch as above, `/reload` while in combat: no panel until combat ends, then it shows. Enter combat with the panel open: Enable greys and comes back after combat.
- [ ] Delete `WTF/Account/<account>/SavedVariables/LittleThings.lua` with the game closed (fresh install), log in: no panel.
- [ ] BugSack stays empty throughout.

## 18. Low level gear

Character and loot has one Gear in bags entry (no separate Low level gear and Warband gear entries); its page holds both switches under Bag marks, with the Baganator notes in their tooltips. Switch on Low level gear there. It is off by default.

- [ ] Switch Gear in bags off: both marks go at once, the menu entry dims; on again: they come back.

- [ ] `/lt gear`: the first line lists every worn slot as level/trackStringID; each bag gear line ends in `-> true` exactly where the rules below say so.
- [ ] A soulbound Champion piece while wearing Hero in that slot: the tooltip shows "LittleThings: low level gear (Champion N, worn Hero M)" in grey. A Hero piece below the worn Hero level (Poison-Proof Stompers, Hero 5/6 318 against worn Hero 6/6 321): not marked.
- [ ] A Hero piece while wearing Champion in that slot: not marked.
- [ ] An item with an appearance you have not collected: no line, no marker.
- [ ] A tier set piece, a trinket, a weapon, an off-hand or shield, a Bind on Equip piece, a Warbound until equipped piece: none of them marked.
- [ ] A ring is compared with the worse of the two worn rings (lower track, then lower level). Take one ring off: no ring is marked.
- [ ] A neck and a ring (no appearance) still get marked when below the worn one.
- [ ] A soulbound Myth-track piece (the Silken Voodoo Drape, Myth 1/6 at 318) is never marked, even below a worn Myth piece.
- [ ] Equip a different item in a slot: markers and tooltip lines for that slot update without reopening the bags.
- [ ] Disable Baganator, `/reload`: Blizzard's bags (separate and combined) show a small red cross in the top right of marked items; Blizzard's own junk coin at a merchant is unchanged. Switch the module off: the crosses go at once.
- [ ] With Baganator: marked items show "Low" in the bottom left corner, under the equipment set mark; the item level still shows in the top left. Grey items keep Baganator's own junk coin. Icon Corners on the Icons tab of Baganator's settings lists "LittleThings: low level gear" in the bottom left corner. Equip a different item: "Low" updates without reopening the bags. Switch the module off: every "Low" goes.
- [ ] Hover items in the bank, in chat links and in the Adventure Guide: no line.
- [ ] **`/console taintLog 1`, use and equip items from Blizzard's bags in combat: no LittleThings entries in `Logs/taint.log`, BugSack empty.**

### Warband gear

Switch on Warband gear on the Gear in bags page. It is off by default.

- [ ] With Baganator: a Warbound until equipped armor piece or weapon (Pyrewalker's Doublet) shows "WB" in the bottom left corner. Soulbound gear, Bind on Equip gear and non-gear warbound items (reagents, consumables) show nothing. Icon Corners lists "LittleThings: warband gear".
- [ ] Low level gear on too: no item shows both "Low" and "WB". Switch Warband gear off: every "WB" goes, "Low" stays.
- [ ] Disable Baganator, `/reload`: Blizzard's bags show the warband icon in the top right of the same items; Low level gear still shows its red cross. Switch Warband gear off: the icons go at once.
- [ ] Equip a marked item: it binds and leaves the bag; nothing errors.

## 19. Save indicator

Switch on Save indicator (Combat). It is off by default. Its page has Save row (Time left, Damage reduction, Scale, Horizontal offset, Vertical offset, Test, Centre horizontally, Reset position, Fade until mouse-over, Opacity when faded) and Tracked saves.

- [ ] Solo, Sentinel: an icon below the centre of the screen with seconds inside and `-30%` under it; the number falls by 2 per stack in combat and turns orange at `-18%`.
- [ ] Ardent Defender or Guardian of Ancient Kings: its own icon with `-30%` / `-50%`, stronger saves left of weaker ones, Sentinel left of a fixed 30% save.
- [ ] Two externals of the same strength on you at once (two 40% saves): both icons show, nothing overlaps.
- [ ] Blessing of Protection shows `phys`, Spellwarding `magic`, Life Cocoon `shield`, in blue, right of the percentage saves; Power Word: Barrier shows `-20%`.
- [ ] The page's Tracked saves box shows Your class and Externals from other classes as a three-column grid with icons; untick one, /reload: it no longer shows in the row.
- [ ] One, two and three saves at once: the row stays centred on its X/Y point.
- [ ] Settings page open: a gold outlined sample (Sentinel -24%, Pain Suppression -40%) shows; it does not drag until Move panels is on or its lock icon is clicked; drag it then, close the page: the row sits there, also after /reload. Scale resizes, Reset position puts it back.
- [ ] Untick Time left or Damage reduction, /reload: the seconds or the reduction are gone.
- [ ] Raid: the row shows. Battleground or arena: nothing; back out, it returns.
- [ ] **`/console taintLog 1`, a full key: no LittleThings entries in `Logs/taint.log`, BugSack empty.**

## 20. Party frames when solo

Switch on Party frames when solo (Party and raid). It is off by default. Needs Use Raid-Style Party Frames in Edit Mode.

- [ ] Solo: your own party frame shows. Join a group: Blizzard's frames as usual. Leave: your frame stays.
- [ ] Leave a group in combat: the frame comes back after combat, no `ADDON_ACTION_BLOCKED`.
- [ ] Switch off: the solo frame hides at once. Old-style party frames: nothing changes.
- [ ] **After a fight with the frame up solo, BugSack empty, `Logs/taint.log` has no LittleThings entries.**

## 21. Group chat on Enter

Switch on Group chat on Enter (Party and raid). It is off by default.

- [ ] Solo: Enter opens Say. Party: Party. Raid: Raid. Dungeon Finder or Raid Finder group: Instance.
- [ ] Send one message with /g, press Enter again: the box is back on Party.
- [ ] Premade party queued into a battleground or Dungeon Finder: send /p, press Enter: the box stays on Party; send /i, press Enter: it stays on Instance. After /g, Enter opens Instance.
- [ ] R after a whisper: the box opens on the whisper. A whisper tab keeps its whisper.
- [ ] Switch off: Enter remembers the last channel again, as Blizzard does.
- [ ] **`/console taintLog 1`. In a key, during a boss pull and in a raid encounter, Enter and send a party or raid message: it arrives, no `ADDON_ACTION_BLOCKED`, BugSack empty, `Logs/taint.log` has no LittleThings entries.**

## 22. Party calls

Switch on Party calls (Party and raid). It is off by default.

- [ ] Solo and in a raid: no panel. Party: the panel shows with the calls for your role. Open its settings page: every enabled call shows, above the window.
- [ ] Show when solo on (Panel group, off by default): solo, the panel shows the calls for your role, combat state and zone, all greyed; clicking one sends nothing; the fold strip and the padlock work. Join a party: the buttons turn normal and send. In a raid: no panel either way.
- [ ] Icons: no question marks on the eight built-in calls.
- [ ] **In a running Mythic+ key, click Lust out of combat and in combat: the line arrives in party chat with the red cross in front, no `ADDON_ACTION_BLOCKED`, BugSack empty. If it is blocked, note where and switch Click action to Put in chat.**
- [ ] After a click every button greys for 3 s and the clicked one for 5 s; clicks on a grey button send nothing.
- [ ] Swap spec tank > healer: Save me goes, OOM comes. Skip shows only out of combat in a running key; Wipe only in combat.
- [ ] Put in chat: a click opens the chat line on Party with the call typed in; Enter sends it.
- [ ] Editor: pick a call in the list, change its label, message, icon (spell id and a texture path), mark, roles, When and Where: the panel follows at once. Reset to default restores a built-in call. Add call adds a row (no button until it has a message); Delete call removes it; the arrows move the selected call in the list and on the panel.
- [ ] Appearance: background opacity and border, edge margin, icon size, button gap, button labels and label size. Button direction Right/Left/Down/Up with Buttons per row and Next row goes: the panel wraps that way and its starting corner stays put when buttons show or hide; drag, reload, the panel is where it was left.
- [ ] With the settings page open the preview panel never covers the window.
- [ ] A Cyrillic message at the length limit arrives without a broken last letter.
- [ ] Dungeon Finder group: does a call reach the group?

## 23. Panel docking, merge, collapse, mouse-over

Switch on the Raid marker panel (Show when solo) and Party calls; join a party so both show. `/console taintLog 1` before the first fight.

- [ ] **First: in combat, with Fade until mouse-over on for the raid marker panel, move the mouse on and off it: it fades and comes back, no `ADDON_ACTION_BLOCKED`. If blocked, note it: the raid panel then fades out of combat only.**
- [ ] Drag feel, all three panels (raid marker panel, Party calls, Save indicator sample): a gold ghost rectangle follows the cursor smoothly, the panel itself stays put until release, then jumps to the ghost spot; no jitter. Near a dockable edge (and when dragged over another panel) the ghost jumps to the docking spot while you drag and a thin gold line shows in the gap, only along the part of the edges that face each other; moving away removes the line. Wiggle the mouse around the snap distance: the ghost stays snapped, no flicker, and lets go only after you pull about 24 px away. Along the edge the ghost lines up with the target's left edge, right edge or centre and holds that until you move about 24 px off it. Release where the line shows: it docks there. Release the mouse outside the game window or over another frame: the drag still ends. Drag Party calls away from the raid marker panel: it undocks. Pull a target dummy mid-drag: the drag ends where the ghost was.
- [ ] Drag Party calls next to each edge of the raid marker panel: it snaps within 16 px with a 6 px gap and stays docked. Drag the raid marker panel: Party calls moves with it. Drop the raid marker panel near another panel's edge: it snaps on release. Screen edges do not snap; the panel stays on screen anyway.
- [ ] No page has Lock position. Out of Move panels mode a fresh panel does not drag. Drag starts in combat: nothing moves.
- [ ] **Move panels (the gold "Move the panels" button in the settings window title bar, left of the X, or `/lt move`, `/lt unlock`); the panel pages have no such button and the window stays open; the title button reads "Done" while the mode is on (also after Esc or the bar's Done it reads "Move the panels" again), is greyed out with "Out of combat only." on hover in combat and does nothing then, and is hidden while the raid marker panel, Party calls and Save indicator are all off: solo and out of a dungeon, all three panels show with sample content, each with a thin gold outline and its name above it; a bar at the top centre reads "Moving LittleThings panels" with Reset positions and Done. Drag each panel; Party calls still docks to the raid marker panel. Faded panels show at full opacity. Done, Esc, `/lt move` again or pulling a target dummy (mid-drag too) ends the mode: panels hide again by their own rules, positions kept, no `ADDON_ACTION_BLOCKED`. In combat `/lt move` prints "LittleThings: Move panels is available out of combat only."**
- [ ] Move panels with Party calls docked Below, then Above, then Right of the raid marker panel: one thin gold line marks each shared edge (the outlines leave out the touching sides, so no double border); each panel's name sits outside the seam (Party calls docked Below shows its name under itself, never in the gap). Undock: the line goes.
- [ ] Reset positions in the bar: every panel goes back to its default place, Party calls undocked.
- [ ] Lock icon: hover the raid marker panel or Party calls out of combat: a bare 20 px padlock (no box, no border, a dark drop shadow) shows centred on the top of its 18 px fold strip, sticking out a little past the corner, easy to see on any background; it is light grey while locked, the icon itself turns bright gold on hover, gold while unlocked; with Party calls docked Above or Left of it (and on Party calls docked Below the raid panel) the padlock shrinks to fit inside the strip and never covers the neighbour's buttons; the "-"/"+" glyph sits below it and does not move when the padlock hides; hover the Save indicator sample row: the 20 px padlock is outside its top-right corner (below it at the screen top). The padlock is visible in both states. Click: gold, the outline shows, the panel drags. Click again, Esc or /reload: locked. Pull a target dummy while hovering: the lock never shows in combat.
- [ ] Lock never over a button: Party calls docked Above, then Below the raid marker panel, merge off and on, and the group moved to the screen top: the padlock never covers Lust or any other button. Merged: hovering Party calls shows the padlock on the raid panel's strip, and unlocking drags the whole group.
- [ ] Mouselook: hold right mouse over each panel and turn the camera, out of and in combat, with the padlock showing and without: the camera turns, no stutter, nothing sticks.
- [ ] Esc: in Move panels mode Esc ends the mode; with one panel unlocked Esc locks it. Press Esc once more: the game menu opens. `/console taintLog 1`, then check Logs/taint.log: no ToggleGameMenu line blaming LittleThings.
- [ ] Save indicator Fade until mouse-over with Opacity when faded 0 and 3 or more saves up at once (for example Sentinel, Pain Suppression and a personal): the row vanishes until the mouse is over any icon, including the icons past the second; opacity 0.5 keeps it half visible.
- [ ] Change the raid marker panel's Scale and Vertical, and Reset position: the docked Party calls follows.
- [ ] Merge with docked panels on (raid marker panel page): one background and border around both, no gap; the raid panel draws no own background. Merge off: both backgrounds back, gap 6. Tick and untick Merge on the Party calls page while it is docked: same result, and both pages show the same state. Undock Party calls: its Merge checkbox greys out with "Dock this panel to another one first." Drop Party calls about 10 px under the raid marker panel: it docks (its page shows Undock). Drop it right on top of the raid marker panel (over the world-marker row, over the left part, over the right part): it moves out to the nearest edge and docks there, never staying on top.
- [ ] Fold handle: an 18 px strip inside the left edge of the raid marker panel and of Party calls, as tall as the panel, with a thin divider on its right and "-" (expanded) or "+" (folded); the glyph turns gold on hover. Party calls' strip shows its glyph too, also in Move panels mode. No button sits under the strip; markers and icons start right of it. The handle is always visible; with Fade until mouse-over and opacity 0 the panel vanishes but the handle stays faintly visible (0.35) and clickable.
- [ ] Dock Party calls below, above and right of the raid marker panel, merge off: each panel keeps its own handle and folds only itself; Role, Pull and the mana bar click through to their buttons. Merge on: Party calls shows no handle and no strip; the raid handle folds and unfolds both panels together, in and out of combat. Merge on with Hide in combat: at the pull Party calls keeps its layout (no handle, no strip, icons do not shift) and its fold state; it gets its own handle only while the raid marker panel is hidden out of combat. Right-click on the raid handle does nothing.
- [ ] Fold the raid marker panel (horizontal and vertical): the handle and the panel's top-left corner stay put, the border shrinks right and down to handle + target row + Clear all, at once. Fold Party calls: handle + icons, no labels; it keeps its anchored corner (top-left unless Button direction left/up).
- [ ] Merge on, then make the raid marker panel hide (leave the party with Show when solo off): Party calls draws its own background and its own scale; join again: merged again.
- [ ] Party calls docked: `/reload` in combat (target dummy): Party calls shows at its last docked spot for the whole fight and docks again after combat.
- [ ] Party calls docked: drag the raid marker panel, then hide it: Party calls stays where it was last docked, not where it was first docked.
- [ ] **Collapse the raid marker panel out of combat and in combat (target dummy): world markers, Place, Ready/Pull/Role, healer mana and dead count hide, the panel shrinks to the target row, the target markers do not move (also right after Reset position and after a reload of an old save), Party calls docked below or right follows. Expand: all back. No `ADDON_ACTION_BLOCKED`, BugSack empty.**
- [ ] Vertical layout: collapse keeps the target column and Clear all only.
- [ ] Collapse while merged, in and out of combat: the merged background follows the new size; if it lags in combat it is right after combat.
- [ ] Collapse Party calls in and out of combat: labels hide and show.
- [ ] Placement mode on, then collapse: placement mode ends.
- [ ] Fade until mouse-over with Opacity when faded 0 on both: both vanish; hovering either shows the whole group; clicking a faded target marker still sets it.
- [ ] Hide in combat on the raid marker panel with Party calls docked and merged: in combat the raid panel and the merged background hide, Party calls stays where it was docked; after combat the merged background is back.
- [ ] Reload: dock, merge, collapse, mouse-over and opacity are all as left.
- [ ] **After all of the above, `Logs/taint.log` has no LittleThings entries.**

## 24. Better or worse gear

Switch on Better or worse gear (Character and loot). It is off by default. Set the order to Haste until 22, Critical Strike, Mastery, Haste, Versatility.

- [ ] New in LittleThings shows the module with five sample icons and an Enable switch; the menu entry stands between Journal loot and Gear in bags.
- [ ] A gear vendor: every piece for your spec shows a percent on its icon, page 2 too, with 10 and with 20 items per page (EnhanceQoL). Armor of another type and other specs' gear show nothing. The Buyback tab shows no marks, and back on the first tab they return.
- [ ] The percent on the icon and in the tooltip match; the stats gained and lost match Blizzard's comparison tooltip.
- [ ] Haste below 22% on the character sheet: a Haste item rates higher than the same item with Mastery. Haste above 22%: lower. The line under the order names the place Haste counts at.
- [ ] The gold note about simulating first stands at the top of Stat order.
- [ ] Add a stat past six places; move, tie, remove and change stats: the place numbers and the grey worths follow. Type 1800 into until: the unit turns into rating. Type a worth, then empty it: the grey number is back.
- [ ] Class Codex on: Ready order lists its orders for the current specialization, picking one fills the rows. Off: the row is gone.
- [ ] Paste a guide's line and a Pawn string into Import or share, press Enter: the rows fill, a Pawn string also fills worth. Text without a stat: a red line, the order stays. Click the field, Ctrl+C: the whole order is copied, long text starts at its beginning.
- [ ] Undo after an import, a ready order and Start over brings the previous order back.
- [ ] Change the order, a percent or a slider with the vendor open: the marks change at once.
- [ ] Equip a piece: marks update without reopening the bags. Change specialization: the page shows the other order and the marks change.
- [ ] Stat order has one tab per specialization with its icon, and the page opens on the one you play. Set another order on another tab: the marks do not change. Switch to that specialization: the page jumps to its tab and the marks change.
- [ ] Type a number into until, do not press Enter, click another tab: the number is saved on the first tab and not on the second.
- [ ] Two rings: compared with the weaker one. A two-hander while wearing a one-hander and an off-hand: against both. A one-hander while wearing a two-hander: no mark.
- [ ] A better non-set piece that breaks a 2 or 4 piece bonus: amber with "!", the tooltip says "Takes off a set piece."
- [ ] Gear of a lower item level with better stats for your order: a white "?", never green, and the tooltip names the item level difference and says to simulate. With "Worse and equal gear too" off that mark is hidden.
- [ ] Gear of a higher item level: green, a plain "+" when its stats alone are worse, and the tooltip says both. The same item level with an effect on one side: the tooltip names the piece with the effect.
- [ ] A specialization with no saved order: Class Codex's first order fills the rows when that addon is on; without it the page and the tooltip call the order a guess until you change it.
- [ ] Trinkets: no mark until Trinkets is on. A piece with an Equip or Use effect: the tooltip says which piece has a special effect that stats cannot rate.
- [ ] Baganator: the mark stands in the bottom right corner; Icon Corners lists "LittleThings: better or worse gear". Disable Baganator, `/reload`: Blizzard's bags show it in the corner set on the page.
- [ ] Baganator with 100+ items, first opening after `/reload`: every wearable cloth piece, ring, neck and cloak has a mark, not only the first rows. Hover one of them: the tooltip has the "LittleThings:" line.
- [ ] A big difference (+24%!) stays inside the icon at every text size.
- [ ] Switch the module off: every mark goes at once, vendor and bags.
- [ ] **`/console taintLog 1`, buy an item, use and equip items from Blizzard's bags in combat: no LittleThings entries in `Logs/taint.log`, BugSack empty.**

## 25. Equipment set slots

Switch on Equipment set slots (Character and loot). It is off by default.

- [ ] Equipment Manager tab, New Set: every slot has a tick in its corner, the shirt and the tabard are dark with the red sign, and a bar "All" with a tick and a red sign stands above the weapons. Each mark has a tooltip that follows its state. Closing the window without a set removes them.
- [ ] Ignore all slots, include two trinkets, name the set, Okay: select the new set, only the trinkets are bright. `/reload`: the same.
- [ ] "Start with every slot ignored" on: a new set opens with every slot dark.
- [ ] Select an existing set: the marks match its slots. Change one, loot or move an item in the bags, press Save: the change stays after another set was selected.
- [ ] Blizzard's own slot menu (Alt over a slot) still ignores a slot, and the mark follows; Blizzard's big sign is back after the tab closes.
- [ ] The other sets keep their gear and their slots after a new set was made.
- [ ] **`/console taintLog 1`, change slots, then swap a weapon from the character panel in combat: no LittleThings entries in `Logs/taint.log`, BugSack empty.**

## 26. Best gear from what you have

Better or worse gear is on. Open the list with `/lt best`.

- [ ] A piece of a higher item level in the bags stands under Swap with the worn piece beside it; after you equip it the row leaves the list.
- [ ] "In total" matches the stat changes on the character sheet after the swaps, without gems and enchants.
- [ ] Open the bank: pieces from the character bank and the Warband bank join the list with their place. Close the bank: they stay, with "Bank as of" and the time.
- [ ] With the list closed, take a piece out of the bank and put another one in, close the bank, then `/lt best`: the first is in the bags, the second in the bank.
- [ ] Trinkets stand only under Check with a simulation.
- [ ] With an active 4 piece bonus, a non-set piece of a higher item level that would break it stands under Check with a simulation.
- [ ] Two rings of the same name are never offered together, and a third embellished piece is not offered.
- [ ] In combat the window says it waits; after combat the list comes back.
- [ ] A fresh login with full bags: "Loading your items..." turns into the list by itself.

## 27. Ask before leaving

Switch on Ask before leaving (Party and raid). It is off by default.

- [ ] In a running key, right-click your own player frame, Leave Party: the window says the key is still running. Stay and Esc keep you in, Leave takes you out. The same from your own frame in the party frames.
- [ ] In the dungeon before the key starts, and after it is completed (also after `/reload`): you leave at once.
- [ ] In a running key, die and stand outside the dungeon: note whether it asks.
- [ ] Inside a raid with bosses left: Leave Party in the menu and on the raid manager says the raid is not finished. Note whether it asks before the first boss.
- [ ] After the last boss of the raid, and in a raid group outside the instance: you leave at once.
- [ ] In a delve, a normal dungeon, the open world and Raid Finder: you leave as without the addon.
- [ ] With AutoSay on: Stay sends no goodbye, Leave sends one.
- [ ] With the window open, get removed from the group or finish the key: the window closes.
- [ ] Switch the module off: both controls leave at once, no reload.
- [ ] **In combat, and after a Stay: a target marker and Set Focus from the same menu still work, no `ADDON_ACTION_BLOCKED`, BugSack empty.**

## 28. Do not forget

Switch on Do not forget (Character and loot). It is off by default.

- [ ] Log out and in with something waiting: the panel opens about 5 seconds after the loading screen, once. A second login shows it again; a `/reload` and a loading screen do not.
- [ ] The title row counts down from 30 and the panel closes at zero. With the mouse over the panel, or in Move panels, the count stands still. Opened with `/lt reminders`, the panel has no count and stays.
- [ ] Note when `WEEKLY_REWARDS_UPDATE` comes after a login (`/etrace`). If it never comes, a character without a waiting reward is not saved for the others.
- [ ] Log in inside a dungeon, and in combat: nothing opens there, it opens once after you leave.
- [ ] The vault line stands while a reward waits. Take the reward with the panel up: the line goes away.
- [ ] The crest line: the number of pieces and the crests match the upgrade vendor for each track, a finished piece (6/6) is not counted. Upgrade a piece with the panel up: the numbers follow.
- [ ] The bonus roll line matches the currency tab.
- [ ] Log in to a second character with the module on: the first one stands in its list if its vault waits, with the right day. Two characters with one name on two realms are two lines.
- [ ] The four icons (vault chest, crest, bonus roll, class) are drawn.
- [ ] Move the panels: the panel shows samples also when nothing waits, moves, keeps its place after `/reload`, and Reset positions puts it at the top centre. Enter combat with it open: it closes.
- [ ] The X closes it. Opening the Great Vault, or a portal to another zone, leaves it open. `/lt reminders` in combat prints one line and opens nothing.

## 29. Group you joined

Switch on Group you joined (Group finder, Other tools). It is off by default.

- [ ] Join a Mythic+ group from a real listing: one card and one chat line, with the dungeon, the title as it was written, and the role you were taken for.
- [ ] The portal button lies exactly over the picture and casts the right portal. Its tooltip is the spell's. With the portal on cooldown the time stands on the icon.
- [ ] A dungeon whose portal you have not learned: "Portal not learned", no button.
- [ ] Apply as a party member while your leader signs the group up: the card opens for you too, once, and stays. If not, note the order of `GROUP_JOINED`, `GROUP_LEFT` and `LFG_LIST_JOINED_GROUP` in `/etrace`.
- [ ] Accept an invitation while you still stand in the last dungeon: the card comes there, or at the latest after you leave it.
- [ ] Accept an invitation in combat: the card comes after the fight.
- [ ] Enter combat with the card up: the button goes away, the card says "Portal available after combat"; after the fight the button is back. X in combat closes the card.
- [ ] **Leave the group in combat and watch the first second after the fight: no portal button appears anywhere.**
- [ ] The title row counts down from 30 and the card closes at zero with its button. With the mouse over the card or its button the count stands still. Opened with `/lt group`, the card has no count and stays.
- [ ] Use the portal, from the card or from the spellbook: the card closes when the cast ends, before you enter the dungeon.
- [ ] Enter the dungeon: the card closes. `/lt group` shows it again; after leaving the group it says "No group to show."
- [ ] Join a raid, a delve and a PvP listing: nothing opens.
- [ ] Move the panels: the card shows a sample, moves with its button when it is really open, keeps its place after `/reload`.
- [ ] With Keystone Polaris on: both windows may come, and the settings page says so.
- [ ] No `ADDON_ACTION_BLOCKED`, BugSack empty.
