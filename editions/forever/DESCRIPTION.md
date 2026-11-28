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
  sound or silence) when someone new needs a buff. Buffing your group
  doesn't even change your target.
- **Yours to tune.** A flat settings window with left navigation (Window / Alerts /
  Buffs / Behavior / Ignore & Stats / Readiness) with hover help on every
  setting, per-buff toggles and rebuff thresholds, a resizable
  window, role ordering, a realm-aware right-click ignore list, cast
  statistics for the session and all-time. German, French, Spanish,
  Russian and Simplified Chinese packs cover settings, help and visible
  status and error messages.

## What's new in 1.23.1

Clearer settings spacing keeps Find and Actions away from page headings. Solid
settings backgrounds, a shorter minimap label and wider scale controls make
settings easier to read. Your buff window keeps its chosen transparency.

Simple Mode's blue Cast Next button sits below the next-buff line and hides with
the window. Leaving Simple Mode restores your saved title and buff-toggle
choices. Its hover help follows the next player and spell, and the existing
hidden-window Cast Next keybind is preserved.

Checked offline. A live-game recheck of these fixes has not been recorded.

## Added in 1.23.0

A cleaner flat buff window and settings layout keeps all six settings pages
within easy reach. The buff window shows the next player and spell, while your
chosen themes, custom colors and Auto theme choices are kept.

Choose a buff's highest allowed rank in **Buffs → Spell Ranks** when you want
to use a lower rank to save mana. **Highest Known** follows new ranks as you
learn them. Known single-target blessings have their own limits; greater and
group versions keep their existing choices.

**Behavior** has separate town and major-city pauses. Town pause starts off,
and your existing city choice is preserved. Supported towns include Razor Hill
and Booty Bay. A player returning after the queue empties no longer restores an
old selection.

Checked offline. In-game verification for this version has not been recorded.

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
