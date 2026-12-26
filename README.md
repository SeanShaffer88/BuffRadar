<p align="center"><img src="BuffRadar/Media/logo.png" alt="BuffRadar logo" width="160"></p>

<h1 align="center">BuffRadar</h1>

<p align="center"><strong>See who needs your buffs. Cast with a click, key or controller.</strong></p>
<p align="center">Smart buffing, assignments and raid readiness for WoW: Forever.</p>

<div align="center">

[English](README.md) · [Español](docs/i18n/README.es.md) · [Français](docs/i18n/README.fr.md) · [Deutsch](docs/i18n/README.de.md) · [Italiano](docs/i18n/README.it.md) · [Português (Brasil)](docs/i18n/README.pt-BR.md) · [Polski](docs/i18n/README.pl.md) · [日本語](docs/i18n/README.ja.md) · [简体中文](docs/i18n/README.zh-Hans.md)

[![Release](https://img.shields.io/github/v/release/SeanShaffer88/BuffRadar?label=release)](https://github.com/SeanShaffer88/BuffRadar/releases/latest) · [![CI](https://github.com/SeanShaffer88/BuffRadar/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/SeanShaffer88/BuffRadar/actions/workflows/ci.yml) · [![WoW Forever](https://img.shields.io/badge/WoW-Forever-blue)](editions/forever/README.md) · [![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

[Download 1.33.6 ZIP](https://github.com/SeanShaffer88/BuffRadar/releases/download/v1.33.6/BuffRadar-1.33.6-Forever.zip) · [SHA-256 checksums](https://github.com/SeanShaffer88/BuffRadar/releases/download/v1.33.6/SHA256SUMS.txt) · [Release notes](https://github.com/SeanShaffer88/BuffRadar/releases/tag/v1.33.6) · [Forever Player Guide](editions/forever/README.md) · [Changelog](editions/forever/CHANGELOG.md) · [CurseForge](https://www.curseforge.com/wow/addons/buffradar)

</div>

> **Current release: 1.33.6 — WoW: Forever.** This maintenance patch adds no gameplay changes. Offline checks passed; live party, raid, battleground and post-combat casting remain **Unverified**. See the [release checklist](docs/FOREVER_RELEASE_CHECKLIST.md) and [feature verification status](editions/forever/FEATURES.md). Retail support ended with 1.7.0.

Localized quick guides are machine-assisted and await native-language review. The English guide remains the detailed reference.

**On this page:** [Start here](#start-here) · [Guide](#help-and-reference) · [Volunteer testing](#volunteer-testers-wanted) · [1.33.7 screenshots](#1337-preview-screenshots)

## Volunteer testers wanted

Play WoW: Forever in a party or raid? We need volunteers to test group
coordination with everyone on the same BuffRadar version, including leadership
handoffs, shared assignments, safe casting before combat, blocked casting
during combat and recovery afterward. Each buff must require one deliberate
click, key or controller input; the addon must never cast automatically.

**Opt-in 1.33.7 beta:** [Download the verified beta on CurseForge](https://www.curseforge.com/wow/addons/buffradar/files/10609585)
(choose the download for this Beta file, not the stable release). No account is
required for that download. The [GitHub Actions test artifact](https://github.com/SeanShaffer88/BuffRadar/actions/runs/51808515554/artifacts/17856918328)
is a fallback; it requires GitHub sign-in and expires January 24, 2027.
The stable release remains 1.33.6, and live party/raid behavior still needs
field verification.

1. Exit the game and back up your current BuffRadar addon folder and
   SavedVariables/settings before testing.
2. Download `BuffRadar-1.33.7-Forever.zip` from the beta file page. If using
   the GitHub artifact, extract the outer ZIP first and use the inner
   `BuffRadar-1.33.7-Forever.zip`. Both routes were verified to deliver the
   same ZIP on December 26, 2026; its expected SHA-256 is
   `38fad74f9451c85fc17f650b8011cc11125cf299fdea64a1d0f506fdfcb32aea`.
   Verify the digest, then extract that ZIP into `_forever_/Interface/AddOns`
   after moving the backed-up old BuffRadar folder out of AddOns; do not mix
   versions.
3. Confirm the addon version is 1.33.7. Everyone participating in a coordinated
   test should use this same test build. Exit the game and restore the backed-up
   addon and settings if you need to revert.

Please [report your results on GitHub](https://github.com/SeanShaffer88/BuffRadar/issues/new/choose)
with the addon version, game client build, class/role, scenario, expected and
observed behavior. Screenshots or logs are helpful after removing character
names and other personal details. Both passes and failures are welcome.

## Start here

Download the add-on ZIP. The guide below links to installation and explains which functions depend on your class, group, or combat state.

[Downloads](https://github.com/SeanShaffer88/BuffRadar/releases)

**First use:** Open the add-on after signing in. Select a player who needs a buff, then use the on-screen control to cast it.

## Getting Started

1. Install BuffRadar for WoW: Forever and open it with `/br`.
2. Enable friendly nameplates with `/br plates` to help detect players outside your group. `/br nearby` opens discovery controls and explanations; `/br plates restore` restores recorded nameplate changes.
3. Open `/br config` or `/br wizard` to choose what you want to track.
4. Click a player, bind Cast Next Buff through `/br key` or `/br gamepad`, or create the action-bar macro with `/br macro`.
5. Use `/br coverage`, `/br prep` and `/br readiness` when preparing a group.

## 1.33.7 preview screenshots

These are actual, sanitized in-game captures from the **unreleased 1.33.7
candidate**. The stable download above is still **1.33.6**. The preview shows
visual states only; it does not establish party/raid coordination or live
casting verification. Names in the nearby-player list were replaced with
neutral labels. Older images are preserved in the
[Forever player guide](editions/forever/README.md#screenshots).

**Main window** — three nearby-player rows with portraits, buff icons and
neutral names.

![1.33.7 preview main window with three anonymized nearby players, role tabs, buff icons and footer cast count.](docs/screenshots/1.33.7-preview/01-main-window-preview.png)

<details>
<summary>Preview: full settings, Simple Mode and Quick Setup</summary>

**Full settings**

![Dark full settings panel showing the Theme and Color and Size and Spacing sections, with a Keyboard Navigation button.](docs/screenshots/1.33.7-preview/02-full-settings-preview.png)

**Simple Mode**

![Simple Mode settings showing title and compact-row toggles, visibility options, Quick Setup and keyboard navigation.](docs/screenshots/1.33.7-preview/03-basic-settings-preview.png)

**Quick Setup: activity selection**

![Quick Setup step one offers solo play, dungeons or Mythic Plus, raids and keyboard navigation.](docs/screenshots/1.33.7-preview/04-quick-setup-step1-preview.png)

**Quick Setup: review (suggestions not applied)**

![Quick Setup final review showing suggested Solo play and DPS settings, with Back, Keyboard Navigation and Apply buttons.](docs/screenshots/1.33.7-preview/05-quick-setup-review-preview.png)

</details>

## Help and reference

<details>
<summary>Usage and troubleshooting</summary>

<p align="center"><img src="BuffRadar/Media/logo.png" alt="BuffRadar logo" width="160"></p>

# BuffRadar — Smart Buffing, Assignments & Raid Readiness

[![CI](https://github.com/SeanShaffer88/BuffRadar/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/SeanShaffer88/BuffRadar/actions/workflows/ci.yml)

**See who needs your buffs, choose who gets what, and get your group ready to play. Built for WoW: Forever.**

BuffRadar gives you a list of players who need buffs you can cast. See their names, portraits and missing-buff icons, then click a row, press your Cast Next Buff key, or use the BuffRadar action-bar macro. The next-player preview tells you who will receive the cast and which spell you will use.

Use it for a few buffs while leveling, organize several casters in a raid, or turn on Simple Mode for a smaller window and fewer controls.

## Buffing Without Hunting Through Unit Frames

- Track your own buffs, party and raid members, friendly targets, mouseover players and players found through friendly nameplates.
- Put yourself first by default, or change your self-buff preferences.
- Choose a player with the mouse, keyboard or controller. Keep a selected recipient for Cast Next Buff, or pin someone to the top of the list.
- Sort by name, distance, missing-buff count, soonest-to-expire buff, or role and leadership where that information is available. Recently resurrected players can move ahead in the queue.
- Scroll long lists, search for a player by name, or switch to a view that groups missing buffs by spell.
- Recognize supported group-buff versions and offer eligible group casts when enough group members need the same buff. Adjust the minimum number yourself.
- Set the order of your buffs and when to offer them again, with a shared rebuff time or separate times for individual spells.
- Set a maximum spell rank to save mana, or use Highest Known to follow newly learned ranks. Supported cast modes also consider the recipient's level when the game supplies the needed information.
- Buff group members without changing your target. For nearby players outside your group, BuffRadar attempts to return to your previous target after the cast.

## Buffs for Your Class

BuffRadar uses the spells your character knows and offers class-appropriate defaults that you can customize.

- **Druids:** Mark of the Wild, Gift of the Wild and Thorns, including an optional Any Class Outdoors choice for Thorns.
- **Priests:** Fortitude and its group version, Divine Spirit, Shadow Protection, Fear Ward, Inner Fire and Shadowguard where learned.
- **Mages:** Arcane Intellect and Arcane Brilliance, armor buffs, Dampen Magic and Amplify Magic.
- **Paladins:** Kings, Might, Wisdom, Salvation, Light and Sanctuary, with supported Greater versions and aura reminders.
- **Shamans:** Water Shield, Lightning Shield, Earth Shield and Water Breathing.
- **Warlocks:** Armor buffs, Unending Breath and Detect Invisibility.
- **Hunters:** Optional aspect reminders.

Turn individual buffs on or off, limit situational buffs to appropriate activities, and add custom watches for buff spells you know. Supported pet buffs can appear on their own rows.

## Choose Who Gets Which Buffs

Use **Class & Role Assignments** to choose buffs by class, role and outdoor use. Keep the defaults, choose a custom set, or select None to exclude a category. For example, you can skip buffing other priests while retaining your own self-buff checks.

Preview the current group to see which rule applies to each player. When the game does not provide a role, you can add a temporary role choice for assignment purposes.

Paladins can choose blessings by class and set exceptions for individual group members. When another Paladin gave a player your preferred blessing, **Complement Nearby Blessings** can suggest a different blessing you know. It works in or out of your group. Group blessing plans and explicit class and role rules come first. See the [Forever Player Guide](editions/forever/README.md).

If a group cast conflicts with someone's assignment, inspect the blocking players and their rules. Open the exact rule with Edit Rule, then use Review Changes to see who would gain or lose a buff offer before applying the draft. Copy assignment cells or rows when several classes need similar rules. Practice Mode lets you try the blocker-editing workflow with sample players.

## Coordinate With Other BuffRadar Users

- Share cast activity so group members can see that someone is already being buffed and reduce duplicate casts.
- Split buffing work between participating users, assign responsibility for buffs, and plan blessings together.
- Use **Caster Coordination** to request learned-buff reports, review proposed duties, and publish a plan as a leader or assistant. Other casters can accept or decline it; you can see their responses.
- Set **Subgroup Responsibilities** for each buff, with a roster preview and explanations when a single-target cast is needed instead.
- Hand off supported duties when another participating caster dies or goes AFK.
- Mark listed players who ask for buffs in supported chat messages, and show a summary when you join a group.
- Ask for one buff at a time with `/br ask <buff>`: it whispers exactly the players missing it, and you confirm before anything sends.
- Hold a player on the list with `/br hold <name> <BUFF>` until `/br unhold` releases them — useful for buffs that must be recast, like a Fear Ward after fear.

Coordination requires participating BuffRadar users and the appropriate sync settings. Coordination plans clear when the roster or leadership changes. Subgroup choices last for the current raid session and clear on leaving or reloading.

## Check Raid Coverage and Preparation

**Raid Coverage** shows confirmed, missing and unknown buff readings by subgroup. Select a buff to see who still needs it or whose status cannot be confirmed.

The **Coverage Matrix** gives you a player-by-buff grid. **Self Buff Status** provides a separate view of your own tracked buffs. Both help you inspect coverage without casting.

Open **Raid Preparation** for an expandable group checklist covering missing and expiring buffs, food, flasks and unavailable readings. Its Reagents tab compares your bags with estimated group-buff requirements and highlights shortfalls. The checklist updates as the roster changes, with a refresh control for another check of buffs and bags.

You can also:

- Review ready-check responses and buff status, with optional group summaries when your permissions allow them.
- Check personal readiness, including carried Healthstones, gear durability and a chosen consumable buff.
- Review death recaps and optional post-wipe reports to help with rebuffing.
- Use optional reagent restocking: set target quantities and spending limits, review a merchant quote, then confirm one purchase at a time. Restocking starts disabled and requires your approval for purchases.

## Watch More Than the Main Buff List

Optional watches include your focus target, group pets, world buffs, temporary melee-weapon coatings, your aura or aspect, and healers who are drinking.

Track chosen debuffs on yourself or your focus, with icons, stack counts and optional encounter-specific rules. Keep these reminders separate from the buffing list.

Forecast warnings can show readable buffs approaching expiry and take supported pull countdowns into account. Smart Priority can move eligible defensive or mana buffs forward for roles or wipe recovery. You can also choose an instance-specific priority buff.

## Alerts You Can Tune

Choose separate sounds for new players needing buffs, buff drops and buff requests. Use the included water-droplet sound, the game's warning sound, or silence. Mute alerts with a binding, suppress sounds in instances, or use visual reminders instead.

Optional alerts include expiring group buffs, a watched buff falling off, a player entering range, missing buffs when entering an instance, and supported pull timers. On supported controllers, you can enable a short rumble and light alert. Visual effects include reduced-motion choices.

## Make the Window Fit Your UI

Choose a built-in palette, save your own colors, or enable **Auto Theme** to choose a matching color palette for a supported UI addon you have loaded. Set the detection priority when several match, and see which one Auto selected. Preview a theme before applying it.

Adjust the window's size, scale, width, background opacity, border, title, text, portraits, row spacing and icon sizes. Choose name and realm formatting, tooltip detail, duration bars, row-color markers and raid-target icons.

Use compact rows, an optional two-column layout, or upward growth. Hide selected parts of the coverage line, fade the window while the mouse is away, collapse it to a small all-buffed indicator, or hide it when appropriate. While nobody needs a buff the window hides itself instead of lingering as an empty box. Lock its position, enable click-through while locked, and save character-specific positions. Remember Settings and Ready Check window positions, or reset a window that has moved offscreen. The main-window close button appears on mouseover. Every optional window part has its own switch (`/br part <name> on|off`); `/br part all off` hides them all at once and leaves the bare, clickable list of names, and `/br part all on` brings them back.

Simple Mode gives basic buffing its own Cast Next button and hides advanced controls while retaining your saved choices. Lite Mode and Performance Mode let you reduce optional work without discarding your preferences.

## Settings, Profiles and Everyday Shortcuts

The WoW-style settings window has six categories, named sections, a scrolling list and search. Find settings by name or command, or use **Actions** to open preparation, assignment, profile and troubleshooting tools. Unavailable actions explain what is preventing their use.

Keyboard navigation, controller navigation and spoken setting names are available. Quick Setup helps you choose an activity and role; First Cast Guide helps you check discovery and cast readiness. Daily Tasks provides shortcuts to common jobs.

Save named profiles, use Solo, Dungeon or Raid presets, and choose profiles for different activities. Share settings or buff plans, preview imports, and apply selected settings sections when you do not want the whole profile. Sharing can leave personal player lists out. Review recent preference changes, undo supported edits, or restore a previous local preference snapshot.

Keep permanent or session-only ignores. Review session and all-time cast counts, totals by spell, recent cast history, coverage uptime and records of players seen missing buffs. Copy statistics or a group-status summary for your own records or sharing.

English, German, French, Spanish, Russian and Simplified Chinese interface text is included, and an automated check confirms every language pack covers the full English string set.

## Useful Things to Know

- **You control each cast.** BuffRadar requires a click, key or controller input to cast a buff. Buffing pauses during combat and while you are dead.
- **Nearby discovery depends on the game.** Friendly nameplates help find ungrouped players; your group, target and mouseover also contribute. BuffRadar cannot see every player in the surrounding area.
- **Choose where it pauses.** Towns and major cities have separate settings. Other options cover battlegrounds and arenas, flight paths, low mana, and party-or-raid-only use. PvP eligibility also affects which players can appear.
- **Unknown means unknown.** When the game withholds buff or range information, BuffRadar explains the limitation. Estimated range is an optional, labeled choice. The addon cannot guarantee line of sight before a cast.
- **See the whole group.** `/br everyone` adds greyed, not-castable rows for dead, offline and out-of-range players, with the reason on the tooltip. Ctrl+right-click a row assists that player; row tooltips can name who cast a buff you still hold.
- **Troubleshooting is built in.** `/br why <name>` explains why a player is or is not listed, including applicable rules and disabled shared self-buff checks; `/br why me` diagnoses your own row without relying on your readable character name. `/br support` opens a local report that leaves out player names, macro contents and cast history. You choose whether to share it.

[Source Code, Player Guide and Bug Reports](https://github.com/SeanShaffer88/BuffRadar)

Created by **Sean Shaffer (CurseForge: [Malikor](https://www.curseforge.com/members/malikor))**. Released under **GPLv3**.

## Player Guides

Find supported buffs, settings, and commands in the
[Forever Player Guide](editions/forever/README.md). Review release details in
the [Changelog](editions/forever/CHANGELOG.md).

BuffRadar has targeted Forever since 1.8.0. The last Retail release was
1.7.0. See the [Retail Guide](BuffRadar/README.md) and
[Support Decision](docs/DECISIONS.md#2026-10-25--retail-support-dropped-forever-only-from-180-sean).

## Source and Contributions

The [Forever TOC](editions/forever/BuffRadar.toc) and the historical
[Retail TOC](BuffRadar/BuffRadar.toc) load a shared Lua 5.1 implementation:

- [Data](BuffRadar/Data.lua) checks the client using the shipping TOC marker.
  [SavedVariables](BuffRadar/SavedVariables.lua) validates and migrates
  `BuffRadarDB` on a detached copy; [Profiles](BuffRadar/Profiles.lua)
  handles settings and plan imports and exports.
- [Core](BuffRadar/BuffRadar.lua) owns shared state and publishes the
  addon-private `X.Core` interface; [Spellbook](BuffRadar/Spellbook.lua) owns
  known buffs, ranks, blessings and assignments, [Scan](BuffRadar/Scan.lua)
  owns the roster scan and ignore list, [Casting](BuffRadar/Casting.lua) owns
  cast decisions and the secure click path, [Events](BuffRadar/Events.lua)
  owns the coalesced refresh driver, and [Macro](BuffRadar/Macro.lua) owns
  keybinds and the managed cast macro.
  [Intelligence](BuffRadar/Intelligence.lua) owns adaptive cooldown-sweep cadence,
  forecasts and contextual priority. [Status](BuffRadar/Status.lua) publishes copies;
  [Debuffs](BuffRadar/Debuffs.lua) and [Readiness](BuffRadar/Readiness.lua)
  own optional aura and inventory checks.
  [Coordination](BuffRadar/Coordination.lua) handles group messages and plans.
- [Window](BuffRadar/Window.lua) owns the main window and secure buttons.
  [Minimap](BuffRadar/Minimap.lua) owns the minimap and addon menu.
  [Config](BuffRadar/Config.lua) owns the settings window shell and widgets,
  [Assignments](BuffRadar/Assignments.lua) the assignment/coverage/prep/coordination
  panels, [Wizard](BuffRadar/Wizard.lua) setup, and
  [Slash](BuffRadar/Slash.lua) commands.

- [Report a bug or request a feature](https://github.com/SeanShaffer88/BuffRadar/issues/new/choose).
  Use the [security policy](SECURITY.md) for private reports.
- [Contributing](CONTRIBUTING.md) and [local checks](tools/README.md).
- [Architecture and module contracts](docs/ARCHITECTURE.md), including the secure
  row pool and overflow behavior.
- Translators: the [language packs](BuffRadar/Locales) are machine-assisted;
  native review is welcome — see [Contributing](CONTRIBUTING.md).

## Repository Layout

| Path | What it is |
|---|---|
| `BuffRadar/` | Shared addon source, translations, art, bindings, and historical Retail files |
| `editions/forever/` | The Forever edition's `.toc`, README and changelog |
| `build.ps1`, `tools/package.sh` | PowerShell 7 and POSIX entry points to the same deterministic Forever packager |
| `tools/` | Automated checks — see [tools/README.md](tools/README.md) |
| `.luacheckrc` | luacheck settings used by the checks |
| `AGENTS.md` | Project rule sheet (prompt in force, frozen foundation, gate) |
| `QUALITY.md` | Quality scorecard, scored from evidence |
| `docs/` | Architecture, capability matrix, decision log, status API, and roadmap |
| `SECURITY.md` | How to report a security problem, privately |

## Making a Release

Run `sh tools/gate.sh` on POSIX (Python 3.10+ with Lupa) and Luacheck 1.2.0
on `BuffRadar/`, or use `tools/check.ps1` in PowerShell 7 (`-Setup` once).
Build with `sh tools/package.sh` or `./build.ps1`. Both write the Forever ZIP
and `SHA256SUMS.txt` to `dist/`. With the gate's Python environment active, run:

```sh
python -I tools/checkpackage.py dist/BuffRadar-X.Y.Z-Forever.zip .
```

Replace `X.Y.Z` with the TOC version. In CI the Windows and POSIX digests
must match. Test the exact ZIP in Forever with the
[release checklist](docs/FOREVER_RELEASE_CHECKLIST.md), not a loose source
copy. Record the digest, game build and results. See the
[audit ledger](docs/AUDIT_1.15.38.md) for offline coverage and limits.
After a tagged release, verify the hosted ZIP against its published checksum
and the tested artifact. Then follow the [GitHub and CurseForge distribution
checklist](docs/FOREVER_RELEASE_CHECKLIST.md#github-and-curseforge-distribution)
to publish the same verified ZIP without creating duplicate files.

## License

Copyright © 2026 Sean Shaffer. BuffRadar is free software under the GNU General Public
License, version 3 or (at your option) any later version — see [LICENSE](LICENSE).

</details>
