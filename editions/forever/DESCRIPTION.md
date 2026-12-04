# BuffRadar

**A click-to-buff list for World of Warcraft: Forever.**

Forever package · Interface 16001

---

Keeping a group buffed shouldn't mean scanning forty unit frames.
BuffRadar shows one small window: every nearby player who is missing
one of *your* buffs, with their portrait, class-colored name and icons
of exactly what they still need. Click a name to buff them — or press
one key (or one macro) to buff the next person on the list. You always
come first.

## What's New In 1.29.2

The Quest Scroll theme is readable with players listed: names sit on dark
leather strips and the cast counter uses dark ink.

## What's New In 1.29.1

Every option now has a control in the settings window, the cast counter is
a tidy "session / all-time" pair you can point at for details, and theme
fonts switch back properly.

## Simple by design, with room to tune

BuffRadar offers optional queue controls:
sort by role, distance, or need; set rebuff thresholds per buff; and keep a
persistent ignore list. The everyday workflow remains one small queue and one
click or keypress. Turn on Simple Mode to hide advanced settings when you don't
need them.

## Why you'll like it

- **One list, no hunting.** Players stay listed until every buff you
  can cast that suits their class is on them, then drop off. The
  list scrolls when more targets are available than fit on your screen.
- **It knows your class.** Arcane Intellect only goes to mana users,
  Thorns to melee, Fear Ward to warriors. Paladins lead with Blessing
  of Kings when they know it, with Might and Wisdom as fallbacks.
  Group versions count as buffed, expiring buffs are re-offered, and
  spells on cooldown are skipped.
- **Group casts, offered.** When enough of your party or raid needs
  the same buff and the group spell is eligible, BuffRadar offers the
  group version. Otherwise it offers the eligible single-target spell.
- **Honest about what it can see.** Addons get no list of nearby
  players, so BuffRadar finds people through your group, your target,
  your mouseover and friendly nameplates. If nameplates are off, it
  tells you so (and warns at login) instead of claiming everyone is
  buffed — `/br debug` shows exactly what it can see.
- **Stays out of the way.** Pauses in major cities, optional
  battleground pause, party/raid-only mode, autohide, a minimap
  button, and a water-droplet alert (mutable, or swapped for a system
  sound or silence) when someone new needs a buff. While nobody needs
  a buff the window hides itself instead of lingering as an empty box.
  Buffing your group doesn't even change your target.
- **Yours to tune.** A WoW-style settings window with category and section navigation (Window / Alerts /
  Buffs / Behavior / Ignore & Stats / Readiness) with hover help on every
  setting, per-buff toggles and rebuff thresholds, a resizable
  window, role ordering, a realm-aware right-click ignore list, cast
  statistics for the session and all-time. German, French, Spanish,
  Russian and Simplified Chinese packs cover settings, help and visible
  status and error messages, kept in step with the English strings by an
  automated completeness check.

## What's New In 1.29.0

Make the window yours: switch off any part of it, down to a bare list of
names you can still click. Nine new themes style the whole window — Neon
Grid, Void, Stormforged, Quest Scroll, Arcane Sanctum, Fel Ember,
Frostbound, Alliance and Horde. Six more alert sounds from the game, and a
one-time offer to turn the sound off when it plays very often. The window's
? now opens Quick Setup.

## What's New In 1.28.0

Sort the list by whose buff runs out soonest, see how a buff plan
changes coverage before you share it, turn the plan into one click
with Generate Plan, and paste it as plain lines with `/br plan text`.
Rows show who buffed you recently, and Alt-right-click explains why a
player is listed. Minimal chrome now hides every control, the portrait
grid sizes itself and grows from the side you choose, and you can cap
how many players show at once.

## What's New In 1.27.1

The settings look got a fix pass: the left-hand list is plain gold
text like the game's own list, the window is taller, sliders are
clear with the value at the right end, and the scroll bar is wider.

## What's New In 1.27.0

The settings window now matches the game's own Options window: dark
panels, gold-brown borders, gold labels, white headings, native
checkboxes, buttons and sliders, and a Close button at the bottom
right. The main window keeps its theme look, and every setting works
exactly as before.

## What's New In 1.26.0

Forever hides buff data from addons during PvP matches and boss fights.
BuffRadar now says so: the first hidden scan prints a one-time chat note,
and an optional on-window checklist (`/br checklist`) names your own
enabled buffs so the paused list is never mistaken for live data. New
optional cast milestones (`/br milestone <n>`), an all-time total in
`/br stats all`, and a confirmed `/br resetsettings` round out the update.

## What's New In 1.25.1

Diagnosing yourself got easier: `/br why me` (or `/br why self`) explains
your own row directly, even when your character name cannot be read. The
full self-diagnostic messages are also restored in all five language
packs.

## What's New In 1.25.0

Go invisible: minimal chrome removes the title, bars, background and
border, and the window hides completely while nobody needs a buff. Or
switch to the portrait grid and click faces instead of rows. Players
carrying a stronger rank of your buff than you can cast no longer show
up as needing it, and buff rules you set on one character (assignments,
blessing preferences) stay on that character's class instead of leaking
to your alts.

## What's New In 1.24.0

Familiar WoW-style settings put six categories and named sections beside a
scrolling list. Find, Actions, keyboard/controller navigation and spoken
setting names help you reach everything. Sections at the bottom now stay
selected when clicked. Solid backgrounds, wrapped labels and complete scale
values make the settings easier to read.

The cleaner buff window previews the next player and spell while retaining
manual themes, custom colors and Auto choices. Simple Mode's blue Cast Next
button stays below that line, hides with the window and restores your saved
full-mode choices when you switch back.

Choose lower buff ranks to save mana, or Highest Known to follow learned ranks.
Known single-target blessings have separate limits; greater/group versions keep
their existing choices. Town and city pauses are independent, with town pause
off by default. Empty queues clear old player selection.

Live mouse checks covered all 31 settings subsections on the same addon code.
Other behavior has offline coverage; this is not a full gameplay/combat field
pass, and the extra live wheel check was incomplete.

## Readiness

Choose your role and activity in Quick Setup, see what needs attention on the
minimap, and review consumables, Healthstones in bags, and gear durability in
Personal readiness. Optional forecasts warn about readable buff expirations.
Watched debuffs show stacks separately from the cast queue. Lite mode pauses
optional checks while keeping the main queue.

## How to use it

1. Move the `BuffRadar` folder into your Forever
   `Interface\AddOns` folder and restart the game.
2. **Turn on friendly nameplates** (Shift+V, or `/br plates`) — that's
   how BuffRadar sees players outside your group.
3. Click a name to buff them, bind *Cast next buff*, or type
   `/br macro` and drop the macro on an action bar.
   `/br config` opens settings; `/br` shows or hides the window.

Good to know: the game freezes click-to-cast changes during combat,
so the list pauses until combat ends; and addons can't check line of
sight in advance.

BuffRadar is by Malikor, GPLv3. Casting approach and buff coverage
were informed by BuffYou by datdata (MIT). Since 1.3.2 the Forever
and Retail editions are built from the same source; **from 1.8.0
BuffRadar is Forever-only** — Retail support ended at 1.7.0.

**Verification:** automated Lua 5.1 fake-client, localization, and package
checks are documented in the repository's [TESTING.md](https://github.com/SeanShaffer88/BuffRadar/blob/main/TESTING.md). They do not emulate
WoW's live secure execution or real client APIs; no live-client result is
claimed for this version. See the [field-test protocol](https://github.com/SeanShaffer88/BuffRadar/blob/main/docs/FIELD_TEST.md) for in-game validation.
