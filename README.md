# LittleThings

Small touches on the default UI: the bits that were missing. Nothing is replaced and nothing is heavy. Settings live in the addon's own window (/lt): a menu on the left with every module, grouped, and the module's switch and options on the right. Group finder and Journal loot start on, the rest start off; a module that is off shows greyed in the menu and only its switch on its page. The window opens in combat too, with the switches and the options that change the game's own settings locked until combat ends. Off means the game runs exactly as Blizzard shipped it, and a module that is off costs nothing. After an update that adds modules, a New in LittleThings panel shows once at login, out of combat, with each new module's description and an Enable box; a fresh install skips it.

Retail only, patch 12.1. No libraries, no dependencies.

Formerly DamageMeterCompanion. Everything it did is the Damage meter module, settings and key bindings carry over, and `/dmc` still opens the settings window.

## Modules

### Damage meter

A companion for Blizzard's built-in Damage Meter. It computes nothing itself - every number you see is still Blizzard's - and it never touches the meter's data or its windows' content. What it adds is layout and readability.

**Readable numbers.** `56716 K` becomes `56.72M`, in combat too. The abbreviation is the client's own routine, which accepts the Secret values an addon may not read and hands back a string the bar may show - the same chain Details paints with. Each of Blizzard's three Numbers modes keeps its own layout - the same format strings and rounding as without the addon. The percentage in Complete is the one part that needs arithmetic, which the client refuses on Secret values by every route, so in combat a Complete row is left as Blizzard paints it (percentage present, their abbreviation) and takes our abbreviation again once the values are readable.

**Window snapping.** Drag a window near another and a green bar shows which edges will meet. Release and they attach: the pair moves together, and the axis you joined on matches size. Windows chain, a gap between them is configurable, and a window dropped near a screen edge lands flush with it.

**A window page.** Lists Blizzard's three windows with their exact size in pixels, what is attached to what, the gap, and which windows are locked (the lock itself is in the meter's gear menu). Window 1's size is routed through Edit Mode, which is the only thing allowed to set it.

**Transparency and layer.** The meter dims when the mouse is away and comes back when it is over it, as a fraction of the Edit Mode transparency you already set. The frame layer is a dropdown, for when another addon covers the meter.

**One place for the meter's settings.** The game's own Enable switch is mirrored at the bottom of the page, marked as Blizzard's. Auto reset stays where the game has it: Options, Gameplay Enhancements, and from 12.2 the gear menu of a meter window. The page opens with `/lt` or `/dmc`; the meter's gear menu is left exactly as Blizzard built it.

**Key bindings** to show or hide the meter, hide every extra window, and reset the data.

What it deliberately does not do, and why: on 12.x the meter's data is Secret to addons in combat, and anything an addon writes into Blizzard's meter windows taints them: their own refresh then logs a warning per row, in combat, until you reload. So this module never opens Blizzard's own breakdown (click it - that is Blizzard's own, untainted handler), does not switch a window's type or segment (the header dropdowns do, untainted), does not create windows beyond Blizzard's three, and does not show a hidden window (the gear menu's Show new window does). Each of those was built, seen to taint the meter, and removed. The reasoning with line references is in `docs/DECISIONS.md`.

Two things on the window page do go through Blizzard's code and taint it the same way: typing a size and showing a hidden slot. They stay because a reload clears them completely - Blizzard restores the size and the window itself at login - and either one offers that reload, once per session. Dragging, snapping, the gap and size matching are anchors only and never need it.

No parsing, no storage, no analysis, no skins, no report-to-chat. Blizzard's meter is the meter. If you want a meter of your own, use Details.

### Character panel

Off by default. Two bars of icons next to the character panel: your specializations, and the loot specialization (its first icon follows the current spec). One click switches, the active one is framed, the rest are dimmed. Each bar is placed on its own: drag it to wherever it stays out of whatever other addons draw on the panel, and the settings page shows the same position as a corner and a horizontal and vertical offset, plus where the bar's title sits (above, below or left of the icons) and the icon size, 40 pixels by default like the Adventure Guide's loot spec row.

### Group finder

One switch at the top of the Group finder page, on by default. While on, each of the tools below has its own switch on that page (all on except Key Scout and Group you joined) and its options, in two sections: Applicants, and Other tools (group keystones, sign-up roles, the group you joined, the Warcraft Logs link in player menus, Key Scout).

**Warcraft Logs link.** Right-click a player - in a unit frame, chat, the guild roster or the group finder - and copy their Warcraft Logs page, opened on the Mythic+ season rather than the raid tab. Off leaves every menu exactly as Blizzard built it. `/wcl name-realm` works either way.

**Key Scout.** Off by default. Links to the Key Scout summary site (aquegen-hub.vercel.app/scout), which shows a character's Mythic+ and raid logs and ranks applicants. While your group is listed for a Mythic+ dungeon, a Compare applicants button copies one link with every applicant and your group in it; paste it into the browser and the site starts checking them, or press Open link from clipboard on a page that is already open. Player menus get a Summary page entry under LittleThings. The site reads Warcraft Logs with your own API key, which you save on the site once.

**Applicant keys and progress.** When your group is listed for a Mythic+ dungeon, each row shows two small numbers right of the rating, as the column label says: the applicant's best key anywhere on top in blue and their best key in the listed dungeon below in green, dimmed to grey-blue or grey when not timed. In raid listings, with Raider.IO installed, the same column shows raid progress from its public API instead, both for the listed raid only: its best difficulty with kills on top, the listed difficulty below (for example 9/9 over 6/9, right up against the wide Invite button raids get), coloured by difficulty: green Normal, blue Heroic, purple Mythic, with that legend over the column in place of Best / Here. Raider.IO has no LFR progress, so LFR has no colour. Without Raider.IO, or for a player it has no data on, the column stays empty; PvP and other listings are left alone. The switch takes effect the next time the list updates, with no reload.

**Sort Mythic+ applicants.** While your group is listed for a Mythic+ dungeon, applicants who pass the filter panel come first, then the rest. Within each part they are ordered by rating, item level or rating in the listed dungeon, as chosen on the page; a group applying together counts as the player who sent the application. Raids and other listings keep Blizzard's order, and so does every listing during combat, boss encounters, an active key or chat lockdown. The switch and the order are set on the settings page only and take effect after /reload. Reordering the list taints Blizzard's applicant viewer, so it can log "secret" errors from LFGList.lua when someone joins or leaves your group; turn the switch off if that bothers you.

**Applicant filter.** While your group is listed, a panel sits beside the group finder, on the side the settings page sets; drag it where you want it and the page's horizontal and vertical offsets take the new spot, for fine-tuning by the pixel: class icons with how many applicants of each class there are (click once to need a class, again to exclude it, again or right-click to clear), role toggles, a minimum item level, and, in 5-player listings, Only missing roles (on by default: the role toggles follow the roles your group still needs on every roster change, and an application passes only if each member can take a different open slot, 1 tank, 1 healer, 3 damage; clicking a role toggle turns it off and the roles are yours again) and Brings Bloodlust / Brings battle res, which, while your group lacks it, fail applications that bring none of what is missing (with both ticked, bringing either one is enough). Applicants who fail are dimmed, and in a Mythic+ listing with Sort Mythic+ applicants on they go below the rest; an invited applicant is never dimmed. A group applying together passes the item level only if every member does. Keys and raid progress are read off each row rather than filtered. Under List the panel also carries Show keys and progress and Remove closed applications: the same settings as on the Group finder page, applied at once. Reset puts the filter back to its defaults and leaves those alone. Cancelled, timed out and declined applications leave the list at once (a setting on the page, on by default). Everything is saved per character.

**Group keystones.** A list beside the group creation screen shows the keystones your group shares through LibKeystone (DBM, BigWigs, EllesmereUI and others carry it), yours first. It only shows: the game lets only its own code fill in a listing, and every addon that picked the dungeon or the playstyle for you got the listing blocked on 12.x (this one included, until 2026-10-11), so the dungeon, the difficulty and the title stay yours to pick.

**Sign-up role icons.** Small tank, healer and damage icons at the top of the premade group search show the roles you sign up with, and one click switches a role. These are the Dungeon Finder roles: Blizzard's sign-up dialog starts from them, and addons that sign up in one click or skip the dialog use them as they are, so a role left over from another spec shows here before you apply. Roles your class cannot play are not shown.

**Group you joined.** Off by default. When you join a Mythic+ group from the group finder, a small card shows the dungeon, the group's title and your role, with a button that casts the dungeon's portal if you have learned it. One line in chat says the same, and only you see it. The card opens out of combat and closes by itself after 30 seconds with a countdown, which pauses while your mouse is over it. It also closes when you use the portal, enter the dungeon or leave the group. `/lt group` shows it again until you leave the group or reload the UI, and then it has no time limit. The game does not let an addon change the portal button in combat, so it hides there. The list of portals belongs to the current season; for a dungeon that is not in it the card comes without a button. Move the panels lets you place the card.

### Equipment set slots

Off by default. Blizzard's Equipment Manager opens a small menu on every slot you want a set to leave alone. This module puts a mark on every slot instead, a tick or the ignore sign, and one click switches it. Ignored slots go dark, so the slots of the set stand out. Two buttons above the weapons include or ignore all slots. All of it shows while you name a new set or have a set selected. An option starts every new set with all slots ignored, so you pick only what the set should change. A new set keeps the slots you picked. For an existing set press Blizzard's Save, which also saves the gear you wear in the slots of the set.

### Journal loot

On by default. Every loot row in the Adventure Guide gets small icons for the specializations the item drops for: your class, or the class picked in the journal's filter. When every spec of the class gets it, one class icon stands in for them. With All classes on it shows every class, folded the same way into a class icon, a role icon (tank, healer, damage) or a single icon when everyone gets the item. By default the icons stand in one column in each row's bottom right corner, on the boss line where the row has one, and the armor type moves left only where they would cover it. They can sit on the name line instead, right of the item name. Size is 12 to 24 pixels. Below a boss's loot list sits a row of loot specialization icons, 40 pixels by default, so the loot spec can be set right after looking at what drops. When the loot spec follows the current spec, the current spec's icon is framed. A checkbox on the page hides the row, and a slider sizes it.

### Better or worse gear

Off by default. A percent on every piece of gear a vendor sells and in your bags, without hovering: green is better than what you wear in that slot, red is worse, a grey = is about the same, amber with a ! is better but takes off a set piece, and a white ? means only a simulation can tell. The item tooltip gets the same verdict in words with every stat you gain and lose, and that line works with any bag addon.

It counts your main stat and your own order of secondary stats, as class guides write it: up to 30 places, each with a stat and, if you want, a percent or a rating it counts until. Haste until 22%, Critical Strike, Mastery, Haste, Versatility means Haste comes first below 22% on your character sheet and fourth above it, and an item that crosses the 22% is counted partly each way. Two stats can be tied, and a place can carry its own worth against your main stat. Every specialization has its own order; it starts from the first Class Codex order for that specialization when that addon is installed, and otherwise from the stats you have most of. That second start is only a guess, and the page and the tooltip say so. The tabs above the order show every specialization of your class, so you can set them all without switching; the page opens on the one you play, and the marks always follow that one.

An order can be imported. Paste a guide's line such as Haste to 22% > Crit = Mastery > Versatility, or a Pawn string, which brings its weights along; the same field gives your order as text to share. With the addon Class Codex installed, the page also lists its guide orders for the chosen specialization. Undo brings the replaced order back.

An order is common advice, not an answer for your character. Simulate first: only a simulation, such as Raidbots Top Gear or SimulationCraft, shows what is better for you.

The percent compares the stats of two items. It is not damage or healing: by default a point of the first stat is worth 90% of a point of main stat and the last one half of the first, both adjustable. Item level decides first. Gear of a higher item level is always shown as better, with a plain + when its stats alone do not say so. Gear of a lower one is never shown as better: when its stats say so, it gets a ?. At equal item level an "Equip:" or "Use:" effect on one side also gives a ? when it could change the result. The tooltip says what the stats alone give, how the item levels compare and which piece has the effect. Item effects and gems are not counted, so trinkets get no mark until you switch them on. Rings are compared with the weaker of the two you wear, or with the one of the same or lower item level when there is one, a two-hander with both hands, and a one-hander gets no mark while you wear a two-hander. Armor of another type and gear for another specialization get no mark. In combat the game can hide your stats; the last readable ones are used until combat ends.

**Best gear from what you have.** The button Show the list on the module's page, or `/lt best`, looks at what you wear, your bags and your bank as one set and lists the pieces to change. A higher item level always goes first and a lower one is never offered; at the same level your stat order decides, and a goal such as Haste until 22% is counted once for the whole set. An active set bonus, the weapon layout and limits such as "equip at most 2" are kept. Pieces that stats cannot settle stand in their own list, Check with a simulation: trinkets, a stronger weapon of another layout, pieces that take off or complete a set bonus, and effects at the same item level. The bank is read while it is open and the list remembers it until you log out. The list changes nothing by itself.

Marks show at the vendor, in Blizzard's bags and in Baganator, where it is a corner widget, "LittleThings: better or worse gear", that you can move or turn off under Icon Corners on the Icons tab of Baganator's settings. The page sets where they show, the corner, the text size, percent or only plus and minus, and whether worse gear is marked at all.

### Do not forget

Off by default. A small panel once after you log in, only when something waits:

- a reward in the Great Vault;
- crests you hold for worn gear below its top rank, per upgrade track;
- bonus rolls you have not used;
- a vault on another character. Only characters you logged in to with the module on are known, so the line says when each was last seen. A character that unlocked a slot counts as "probably waiting" after the weekly reset. Characters not seen for 28 days leave the list.

Each line has its own switch. The panel never opens by itself in combat, in an instance or after a `/reload`; if you log in there, it opens once you are out. It closes by itself after 30 seconds and shows a countdown, which pauses while your mouse is over the panel. It also closes in combat and when you enter an instance. `/lt reminders` opens it by hand, and then it stays until you close it. Move the panels lets you place it. Crests and bonus rolls belong to the current season.

### Gear in bags

One page for the two bag marks below, each with its own switch. The page switch is on by default and turns both off at once.

#### Low level gear

Off by default. Marks gear in your bags that cannot outgrow what you wear in the same slot (for rings, the worse of your two rings): an item on a lower upgrade track (Adventurer, Veteran, Champion, Hero) than the worn piece. An item on the same track is never marked, whatever its level, because upgrading takes it to the worn level and its stats may be better. Never marked: Myth-track items, items or worn pieces with no known upgrade track (crafted gear, Explorer, a track from a new season), uncollected appearances, tier set pieces, trinkets, weapons, off-hands and shields, items not yet bound (Bind on Equip, Warbound until equipped), grey items, and anything for a slot you have nothing in. Under any bag addon, the item tooltip gets a line such as "LittleThings: low level gear (Champion 298, worn Hero 321)". `/lt gear` prints what the module sees for every piece of gear in your bags. Blizzard's own bags show a small red cross on the item. Baganator shows "Low" in the bottom left corner of the item icon, under its equipment set mark; the item level stays where it was and grey items keep Baganator's own junk coin. It is a corner widget, "LittleThings: low level gear", that you can move or turn off under Icon Corners on the Icons tab of Baganator's settings. Markers follow what you equip and what appearances you collect.

#### Warband gear

Off by default. Marks armor and weapons in your bags that are Warbound until equipped, so they can go to another character through the warband bank before they bind. Low level gear never marks these items, so the two markers never share an item. Blizzard's own bags show the small warband icon in the top right of the item. Baganator shows "WB" in the bottom left corner of the item icon; it is a corner widget, "LittleThings: warband gear", that you can move or turn off under Icon Corners on the Icons tab of Baganator's settings.

### Group leader icons

Off by default. Blizzard's party and raid frames show nobody's rank, so this puts a crown on the group leader and an assistant icon on raid assistants, in the top left corner inside their frame. It follows leader and assistant changes as they happen. Frames from other addons are left alone.

### Save indicator

Off by default. A small row of icons below the centre of the screen for every save on you that cuts damage taken by 20% or more: your own and the externals cast on you, strongest first, with the seconds left inside the icon and the reduction under it. Sentinel's reduction falls with its stacks and turns orange under 20%. Blessing of Protection and Blessing of Spellwarding show as `phys` and `magic`, Life Cocoon as `shield`, after the saves that cut all damage. The page lists your class's saves and the externals other classes cast on you, in a compact grid, each with its own switch. Works everywhere except battlegrounds and arenas. Drag the row while the settings page is open, or set X and Y.

### Party frames when solo

Off by default. Keeps Blizzard's party frame up while you are not in a group, with your own frame in it. Needs Use Raid-Style Party Frames in Edit Mode. If you leave a group mid-fight, the frame comes back after combat.

### Group chat on Enter

Off by default. Enter opens chat in your group's channel every time, even if your last message went to guild or a channel: instance chat (/i) in a Dungeon Finder, Raid Finder or battleground group, raid in a raid, party in a party, say when you are alone. With your own party inside a finder or battleground group, party, raid or instance chat stays on the one you used last. Whispers and replies (R) are left as they are, and typing a command such as /g still switches that message.

### Ask before leaving

Off by default. A wrong click on Leave Party does nothing while a run is going: it asks "The key is still running. Leave the group?" from the start of a Mythic+ key until it is completed, and "The raid is not finished. Leave the raid?" while you are inside a raid with bosses left. Before the start, after the end and in every other group you leave at once. It works on Leave Party in your own player menu and on Blizzard's raid manager; leave buttons of other addons and Raid Finder groups are not changed.

### Raid marker panel

Off by default. A small movable panel, shown to everyone in a party and in a raid to the leader and assistants, and also while its settings page is open so it can be placed solo: the eight target markers (left click sets, right click clears), the eight world markers, a Clear all for each row, and Ready check, Pull countdown (left click 10 s, right click 5 s, click again to cancel; both lengths are settings) and Role check buttons. The Ready check button shows how many are ready, turns red at the first decline and green when everyone is ready. Target and world markers keep working in combat and in a key; the group buttons grey out with the reason in their tooltip where the game refuses them. The Place button turns on a placement mode: every left click on the ground places the next world marker, wrapping after the last, until a right click on the button or Esc ends it. Two key bindings place the next world marker at the cursor and clear them all. The mode and the key follow the same World marker order on the page: eight slots, 1 to 8 by default, and None skips a slot. Two tank helpers, off by default and only in a party: a thin bar with the party healer's mana under the group buttons, and a red count of dead or offline members next to them. Scale, a vertical layout (one column, each target marker next to the world marker of the same symbol) and position lock are on the page. Visibility options, all off by default: Show when solo, In a party, only as leader, In a raid, also without lead or assist, and Hide in combat (the game hides the panel itself, so it is safe in combat). Only the game's own secure actions are used, no macros are created, and Blizzard's raid frames are never touched.

### Battle res guard

Off by default. When you die in Mythic+ or on a raid boss while battle res charges are left and someone alive in the group can cast one (druid, death knight, warlock or paladin), Blizzard's Release button gets a gold frame and a click on it opens a small window first: how many battle res charges are left and who can res you, with Release anyway and Wait for res. When the game hides the charge count, the window shows it as the game reports it and still asks. Anything else - no charges, nobody able to res, the switch for your current role off - leaves Release exactly as Blizzard built it. While somebody is resurrecting you, a battle res or a normal one, the window opens by itself with "You are being resurrected" and "Do not release". Wait for res closes it until the next cast, and it goes when the cast stops. The page has a switch per role (Tank, Healer, Damage dealer), all on by default. The release timer still runs out on its own; nothing can stop it. Blizzard's death popup is only read, never changed.

### Performance

Off by default. The page has Graphics, Memory and Addons sections.

**Graphics.** **Optimize graphics** lowers the options that cost the most frames and matter least in a fight: shadows to Fair, ambient occlusion, depth and compute effects and outlines off, liquid detail, spell density, view distance, environment detail and ground clutter to their lowest, one set of settings for raids too. Textures stay High, particles stay Ultra and projected textures stay on, so spell effects and ground markers remain readable. Before anything changes, a window lists every setting it will touch, as it is now and as it will be, and nothing happens until you press Apply. **Restore graphics** puts back what you had before the first Optimize, with the same window first. The game keeps graphics settings itself, so they stay after the module or the addon is switched off. Neither button works in combat.

**Memory.** **Smoother garbage collection**, on by default, starts a collection after the Lua heap grows by 10% rather than by the game's default, so memory is freed in many small steps instead of one pass that shows as a hitch. Off, or the module off, puts the game's own values back at once. **Clean up in the open world**, on by default, frees thrown-away memory every 40 seconds in small steps spread over up to two seconds, only outside instances, never in combat or on a loading screen. **Collect garbage** frees everything now and prints the Lua memory before and after and the five addons holding the most. It is a diagnostic, not a speed-up: it stalls the game for a moment and gains no frames, and it refuses to run in combat.

**Addons.** **Show addon CPU**, or `/lt cpu` (also in combat), opens a table of every loaded addon with the game's own profiler figures: time per frame over the last second and since login, the slowest single frame, the average on the last boss, how many frames took over 50 ms (the hitches, by name; those rows are red) and memory. Click a column to sort by it. Times update every second while the table is open; memory updates when it opens and on Refresh memory, because measuring it is itself expensive.

## Commands

- `/lt` (or `/littlethings`, `/dmc`) - the settings window
- `/lt format`, `/lt snap` - toggle one damage meter feature
- `/lt best` - the pieces to change, from your bags and bank
- `/lt reminders` - what waits for you, out of combat
- `/lt group` - the Mythic+ group you joined and its portal, out of combat
- `/lt cpu` - the addon performance table, also in combat
- `/lt diag` - what the addon sees, per meter window; useful when reporting a bug
- `/lt probe` - what the API says about Secret values right now
- `/wcl` - Warcraft Logs link for a name, or the target

## Development

`busted tests` runs the pure-logic suite - number composition, snap geometry, the drop preview and the transparency rules. Everything frame-bound is verified in game against `docs/IN-GAME-CHECKLIST.md`.

A module is one file (or one folder) under `Modules/`. It registers itself with `ns.RegisterModule(name, module)` and names its switch in `module.key` (a module with no key is always enabled and reads its switch itself); a switch is a row in `ns.MODULES` in `Core.lua`. A row without a `parent` is a menu entry in the settings window with its own page, built the first time it is opened; the module adds its options to it from `Pages` through `page:Group(title)` and the controls in `UI/Widgets.lua`. A row with a `parent` is a switch in its own section on its parent's page, and it is on only while its parent is: modules read `ns.IsOn(key)`, never `ns.db[key]`.
