# LittleThings - look and layout rules

The settings window is an Operate surface: a player opens it, finds one option, changes it and leaves. The look is dark, flat and quiet, and gold is kept for titles and the current choice. Everything below describes the UI as it is; change this file when a correction changes the look.

## Source of truth

Colors, borders and spacing come from the LibVelvet-1.0 copy in `Libs/` (`Tokens.lua`): `bg` and `panel` for surfaces, `border` and `control` for edges, `title` and `gold` for headings, `text` and `muted` for copy. A module never hardcodes a settings-window color. Gap is 8, padding 12, borders are 1 px flat.

## Settings page

- A menu on the left, one page per module, menu entries grouped as in `ns.MODULES`. A heading is text and never a button; modules without settings of their own share the last entry of their group, "Frames and chat". The switch at the top of a page is called "Enable", the box carries the module's name; tools that share a page keep their own names. A module that is off is grey in the menu, and its page shows every setting with its saved value, grey and locked. Only the switch itself, the specialization tabs and the choice of a list row stay live.
- Locked means that nothing is written. Every control asks `Group:Locked` before a write, an action or a reload prompt. Opening a page never changes a saved value: a page that needs repaired data reads it through `ns.PageTable`.
- A page is built only from `UI/Widgets.lua` groups: Check, Dropdown (LibVelvet), Slider, Input, Button, Note. A new control is added there, not inside a module.
- One group per question the player has ("Where it shows", "How it counts"). The option used most stands first.
- Labels start at the left edge, controls at 170, control width 220. A row with several fields (`GearCompareRows`) keeps its first control at 170 and stays under 554 px, the room in the narrowest window. A value the addon works out itself stands in the empty field in `muted`.
- Settings kept once per specialization stand under a `Tabs` row (LibVelvet segments, icon and name, 548 px wide like the rows below, "(now)" on the one in use), with a note under it that says whose settings are shown.
- A warning the player must read before using a page stands first in its group in `gold`.
- Text widths come from the page host, never from a box: a box has no size while the window is being resized. The key fact stands in a visible hint line in `muted`, always under the name and never beside the control. The tooltip only adds detail.
- Copy is short and plain: what the player sees, no internal terms.

## Preview

- A module that draws something on screen has a preview pane: on the right in a wide window, on top in a narrow one (the window goes down to 790x560). Its content fits a 356 px wide stage without scaling.
- The preview uses the module's real drawing code, never a copy of it. It is a still picture: no scripts, no events, no clicks, in no live table. With the module off it is dimmed and a line below says so; a tool that is off on a shared page is dimmed alone.
- Two samples on one page go through `ns.PairPreview`: side by side on top, one under the other at the side. The caption stays on one line, 46 characters at most. When the thing is too tall for the band on top, the preview shows the part that matters near full size and not the whole thing tiny.
- `columnMin` is the widest fixed row of the page plus 36; `tests/previews_spec.lua` checks it.
- New in LittleThings shows the same sample when the module has one (`Sample`).

## Marks on item icons

- `NumberFontNormal` with its outline, 13 px by default, inside the icon; text that is too wide shrinks to fit.
- Color never stands alone: green goes with +, red with -, grey with =, amber with !.
- Bags already carry item level, bind and set marks, so each new mark takes a corner that is free and the player can move it.

## Panels on screen

Locked by default, moved only in Move panels mode, top centre as the first position.
