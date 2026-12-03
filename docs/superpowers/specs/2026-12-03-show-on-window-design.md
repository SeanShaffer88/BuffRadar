# Show on window — design

Date: 2026-12-03 · Status: approved by SEAN in conversation · Target: 1.29.0

## Why

Players like to make the window their own. SEAN's examples: hide the
All/Tank/Heal/DPS tabs, the player count in the top right, the buff icons
on list rows, the portraits, class-coloured names, or the "Next buff" line.
Several of these already have settings scattered across pages; several have
none. The goal is one place where each visible part of the window can be
switched on or off, "within a reasonable extent".

## Goals

- One settings section, **Window → Show on window**, listing every part of
  the window with a checkbox.
- New switches for the parts that have none today: player count, role tabs,
  buff icons on rows, "Next buff" line, setup tip.
- Existing switches (title, border, compact rows / portraits, buff toggle
  strip, name finder, cast counter) move into the same section.
- Every switch is also reachable through `/br part <name> on|off`;
  `/br part` alone lists every part and its state.
- Choices save with profiles and BR2 exports.

## Non-goals

- Fonts, outlines, grid icon shape/size, border colour, row backgrounds.
  Those are the next release (agreed with SEAN).
- Separate or multiple windows, role columns, raid grouping (dropped by SEAN).
- Changing what any part shows or how casting works.

## Anti-goals

- Nobody's window changes after the update unless they change a setting.
- Hiding a part never removes the feature behind it: `/br filter` still sets
  the role filter with the tabs hidden; the cast-next key still works with the
  "Next buff" line hidden.
- No new frames, timers or per-frame work; no secure-button script changes.

## Approaches considered

1. **One "Show on window" section with a checkbox per part (picked).**
   Cheap, discoverable, reuses the existing settings row layout and the
   `X.SetPreference` undo/guard path.
2. A drag-and-drop "edit mode" on the window itself. Most flexible and most
   fun, but needs new secure-safe hit areas over secure rows, more frames, and
   a large Window.lua change while it sits at 187/200 locals. Rejected for now.
3. Preset "density" levels (Full / Clean / Bare). Easy to pick but not what
   SEAN asked for: players want individual parts. Could be added later on top
   of option 1.

## Design

### Settings (SavedVariables schema 31)

| Part | Key | Default | Notes |
|---|---|---|---|
| Title | `showTitle` | existing | moved |
| Player count | `showCount` | `true` | new |
| Role tabs | `showRoleTabs` | `true` | new; migration copies `showStrip` |
| Buff toggle strip | `showStrip` | existing | moved |
| Name finder | `findBox` | existing | moved |
| Border | `showBorder` | existing | moved |
| Compact rows (no portraits) | `compact` | existing | moved; label unchanged |
| Buff icons on rows | `showRowIcons` | `true` | new |
| "Next buff" line | `showNextLine` | `true` | new |
| Cast counter | `showCounter` | existing | moved from Alerts → Cast Counter |
| Setup tip | `showSetupTip` | `true` | new |

Class-coloured names stay in **More display options…** with the other row
details (the panel is separate from the settings layout; duplicating the
control would risk the two drifting).

- All new keys are booleans, added to `ordinaryPreferences`, the enum/sanitize
  path, `Profiles.lua` export keys and the Support snapshot.
- Migration 30 → 31: `showRoleTabs = (showStrip ~= false)`. Today the role
  tabs only show when the strip does, so this keeps every existing window
  identical. New installs get both on.

### Window behaviour

- **Toggle bar:** shown when `HasAnyBuff()` and (`showStrip` or
  `showRoleTabs`), still hidden by minimal chrome. Strip buttons only show
  with `showStrip`; chips only with `showRoleTabs`.
- **Player count:** `countText` shown only with `showCount`.
- **Row buff icons:** `RenderRowIcons` hides icons (and clears its cache) when
  `showRowIcons` is off, like it does in grid mode.
- **Next buff line:** `PaintQueueLayout` treats `nextShown` as false when
  `showNextLine` is off, so the window shrinks by the line's height.
- **Setup tip:** `onboardShown` also requires `showSetupTip`.
- Simple mode and minimal chrome keep overriding everything, as today.
- Changes apply through the existing refresh paths (`ApplyRowLayout`,
  `QueueRefresh`); layout writes stay out of combat.

### Commands

`/br part` lists parts and on/off states. `/br part <name> on|off` sets one.
Names: `title count tabs strip finder border portraits icons next counter tip`
(`portraits off` = compact rows on). Registered through `X.ext.part` so
`HandleSlash` gains no upvalues. Unknown names print the list.

### Localization and tests

- Every new label, tooltip and message in `Data.lua` plus deDE, frFR, esES,
  ruRU and zhCN; `part` added to `tools/localecheck.py`.
- Smoke step per new switch: default on, off hides the element, on restores
  it, settings control and `/br part` agree. Corrupt-save fixture checks each
  new key falls back to `true`. Migration fixture checks `showRoleTabs`
  follows `showStrip`.
- Schema pins bumped to 31 in the four test files.

## Left to the builder

Exact section placement and tooltip wording, the order of rows within the
section, and whether `RefreshChips` or `ApplyRowLayout` owns chip visibility.

## Addendum (same release): two player requests from SEAN

### The window's "?" opens Quick Setup

The footer "?" opened "Why Is Someone Missing?" (nearby diagnostics). It now
opens Quick Setup, the window the "New to BuffRadar?" tip opens; its tooltip
says "Quick Setup". Nearby diagnostics stay on `/br nearby` and Actions.
`frame.helpButton` is exposed for tests. Forever only (Retail has no "?").

### Offer to turn off a busy alert sound

- `PlayAlert(kind, live)` counts only sounds that actually play for a live
  event (new name, buff request, buff drop, buff fell off, back in range).
  Tests and previews (`Test`, `/br sound` previews) never count.
- When six live sounds play within 120 seconds, BuffRadar offers once:
  a small panel "BuffRadar has played its alert sound 6 times in the last
  2 minutes. Turn the alert sound off?" with **Turn sound off** and **Keep it**.
  - Turn sound off: `playSound = false` through `X.SetPreference`, and a chat
    line saying `/br sound on` brings it back.
  - Keep it: never offer again (`soundOffer = false`).
  - Closing the panel without choosing: not again this session.
- Never during combat: the offer waits for the end of combat.
- Setting `soundOffer` (boolean, default true, schema 31) under Alerts →
  New Name Alert ("Offer to turn off the alert sound when it plays often")
  and `/br soundoffer on|off`.
- Timestamps live in a bounded ring of 6; no timers or OnUpdate.

### More alert sounds

The choices were droplet, the game's raid warning (`system`) and none. Six
built-in game sounds join them; no new audio files ship:

| Value | Name shown | SOUNDKIT key (numeric fallback) |
|---|---|---|
| `ready` | Ready check | `READY_CHECK` (8960) |
| `whisper` | Whisper | `TELL_MESSAGE` (3081) |
| `ping` | Map ping | `MAP_PING` (3175) |
| `alarm` | Alarm clock | `ALARM_CLOCK_WARNING_3` (12889) |
| `toast` | Friend online | `UI_BNET_TOAST` (18019) |
| `invite` | Group invite | `IG_PLAYER_INVITE` (880) |

- One table maps value → name and sound; the main sound button, the
  per-alert buttons, `/br alertsound`, `/br soundfor`, profile import
  validation and the SavedVariables enum all read it.
- A sound that fails to play (missing key, refused ID) falls back to the
  droplet, so an alert is never silent by accident.
- Buttons and commands show the localized name ("Sound: Map ping").
- Existing saves keep their choice; the order cycles droplet → the six game
  sounds → raid warning → none.

### Down to bare names (SEAN, follow-up)

SEAN wants every part hideable, down to "just a list of player names". Three
more parts close the remaining gaps (schema 31, boolean, default true):

| Part name | Key | Hides |
|---|---|---|
| `buttons` | `showButtons` | the settings gear and the "?" (settings stay on `/br config`, the minimap button and Actions) |
| `marks` | `showRowTags` | row marks (asked for a buff, buffed you recently, tag symbols) |
| `rowboxes` | `showRowBoxes` | the box and border behind each row |

With title, count, tabs, strip, finder, border, portraits, icons, next,
counter, tip, buttons, marks and row boxes all off, plus background opacity 0
(existing slider) and duration bars / raid markers off (existing options),
the window is the bare list of names. Minimal chrome stays as the one-click
shortcut for most of this.
