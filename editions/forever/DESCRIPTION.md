# BuffRadar

**See everyone who needs your buffs — and buff them in one click.**

For World of Warcraft: Forever · Interface 16001

---

BuffRadar shows one small window with **every nearby player missing one of
your buffs**: their portrait, class-colored name and exactly which buffs they
still need. Click a name to buff them, or press one key to buff the next
person on the list. The whole group at a glance — no hunting through unit
frames, no guessing who you missed.

## Built for raids and groups

- **The whole picture, not one name at a time.** Every missing buff in your
  party or raid is listed at once, sorted the way you want: by role, distance,
  how much they need, or whose buff runs out soonest.
- **Group buffs when they're worth it.** When enough of a group needs the same
  buff, BuffRadar offers the group version; Shift-click a row to cast it.
- **Split the work.** Caster Coordination shares who buffs what with other
  BuffRadar users, so nobody double-buffs. Subgroup duties, Class & Role
  Assignments and a Raid Coverage view show who is covered before the pull.
- **Plan in one click.** Generate Plan builds a buff plan from your raid,
  shows who gains and loses coverage, and `/br plan text` gives you plain
  lines to paste into chat or Discord.
- **Ready-check summary, wipe report and death recap**, all optional.

## Smart about buffs

- **It knows your class.** Arcane Intellect goes to mana users, Thorns to
  melee, Fear Ward to warriors; paladins get sensible blessings per class.
- **Ranks that make sense.** Players already carrying a stronger rank than you
  can cast aren't listed. Cap any buff at a cheaper rank to save mana.
- **Rebuff on your terms.** Set how early each buff is offered again, skip
  spells on cooldown, and pause below a mana level you choose.
- **Honest about what it can see.** It finds players through your group,
  target, mouseover and friendly nameplates, and tells you when it can't see
  someone instead of pretending they're buffed.

## Make it yours

- **Show only what you want.** Switch off any part of the window — title,
  tabs, counter, icons, borders, buttons — down to a bare list of clickable
  names.
- **Rows or a portrait grid**, a minimal look that disappears while nobody
  needs a buff, and a limit on how many players show at once.
- **Themes:** Neon Grid, Void, Stormforged, Quest Scroll, Arcane Sanctum, Fel
  Ember, Frostbound, Alliance and Horde, plus classic color themes, your own
  saved themes, and an Auto theme that follows your UI pack.
- **Nine alert sounds** (or silence), set per kind of alert.
- **Every option in one settings window**, laid out like the game's own
  Options, with search and hover help on every setting.

## Stays out of the way

- Pauses in cities and towns, battlegrounds and on flight paths — your choice.
- Hides itself while everyone is buffed. Buffing your group doesn't change
  your target.
- Combat-safe: the list waits until the fight ends, as the game requires.
- If the alert sound starts playing too often, BuffRadar offers to turn it
  off.
- Keyboard and **controller** friendly, with a Cast next buff key and macro.
- In English, German, French, Spanish, Russian and Simplified Chinese.

## Get started

1. Install BuffRadar and log in. Quick Setup asks what you play and gets you
   ready in three short steps.
2. **Turn on friendly nameplates** (Shift+V, or `/br plates`) so BuffRadar can
   see players outside your group.
3. Click a name to buff them — or bind **Cast next buff**, or type `/br macro`
   and put the macro on an action bar.

`/br` shows or hides the window, `/br config` opens settings, `/br help`
lists every command.

## What's new in 1.29

- **Make it yours:** switch off any part of the window, nine new themes, six
  more alert sounds, and every option now has a control in settings.
- **A tidier cast counter:** just the numbers, with details on hover.
- **1.29.2 fixes:** profiles saved before 1.29 load again, no more blocked
  actions from `/br growup` or the pill during a fight, buttons always come
  back after combat, and Quest Scroll is readable with players listed.

The full history is in the
[changelog](https://github.com/SeanShaffer88/BuffRadar/blob/main/editions/forever/CHANGELOG.md).

## Good to know

- The game freezes click-to-cast changes during combat, so the list updates
  again when the fight ends.
- Addons can't check line of sight, so a buff can still fail around a corner.
- In some PvP matches and boss fights the game hides buff data from addons;
  BuffRadar says so instead of showing a stale list.

## Found a bug?

Type `/br support`, copy the report it shows, and post it in the comments or
as a [GitHub issue](https://github.com/SeanShaffer88/BuffRadar/issues) with a
few words on what happened.

---

BuffRadar is by Malikor, licensed GPLv3. Casting approach and buff coverage
were informed by BuffYou by datdata (MIT).
