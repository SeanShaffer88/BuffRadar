# BuffRadar Forever in-game release checklist

Run this against the exact candidate ZIP after CI passes. Record the version, client build, tester, and pass/fail for each check. Do not mark a build field-tested until the applicable checks pass.

## GitHub and CurseForge distribution

Use the same **verified Forever ZIP** on both channels. This is a distribution
check, not an in-game test. Keep the GitHub tag, game-version support and
verification labels consistent; Retail stays frozen. The GitHub tag-triggered
release workflow publishes and verifies GitHub assets only. CurseForge is a
separate, explicitly authorized publishing step.

1. Reconcile the exact release tag, tested source and required gate results.
   Download `BuffRadar-X.Y.Z-Forever.zip` and `SHA256SUMS.txt` from that tag's
   [GitHub release](https://github.com/SeanShaffer88/BuffRadar/releases).
   Verify the downloaded ZIP against the published SHA-256 and byte count
   recorded for the tested package. For example, in a scratch directory:

   ```sh
   sha256sum -c SHA256SUMS.txt
   ```

   On Windows, use `Get-FileHash -Algorithm SHA256` on the exact ZIP and compare
   it with the same checksum. Do not repackage a later checkout or publish a
   ZIP that differs from the tested bytes.
2. Open the existing [CurseForge Files list](https://www.curseforge.com/wow/addons/buffradar/files/all)
   (project ID **1742512**). Search for the exact version and filename, including
   any file currently awaiting review in the author dashboard. If it already
   exists, do not upload again. For a public file, verify its file ID, Release
   type, Forever flavor, supported game version and ZIP SHA-256 by downloading
   that exact file. If a file is pending, wait for its review. Stop on mismatched
   bytes or metadata and reconcile with the maintainer; never silently replace,
   archive, delete or duplicate an existing file.
3. Only if the matching file is absent and publication is authorized, upload
   the exact verified ZIP to the existing project using the supported
   [author dashboard](https://authors.curseforge.com/) or
   [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321).
   Select Release and the supported Forever version(s) from current game metadata
   (1.60.1 for 1.33.6); use the same version and factual release notes, including
   in-game verification limits. Resolve current version IDs before API use;
   never guess them. Keep credentials outside repositories, logs, commands
   shared with other people, and public evidence. A tag alone does not authorize
   a CurseForge upload; do not create or transfer accounts or projects.
4. Record the returned CurseForge file ID. After moderation, verify the public
   file page and download that exact ZIP into a separate scratch directory.
   Compute its SHA-256 and byte count against the original tested package and
   GitHub readback. Record the source commit/tag, GitHub asset ID, both download
   hashes and sizes, CurseForge file ID and URL, release type/flavor/game version,
   date, and gate/field-test status. Do not mark synchronized bytes or publication
   as verified based on a successful upload, matching names or rounded sizes.
   If public access or byte readback is blocked, record the unresolved check;
   retry the readback when available, not the upload.

### Distribution baseline: 1.33.6

- GitHub [v1.33.6](https://github.com/SeanShaffer88/BuffRadar/releases/tag/v1.33.6)
  (December 22, 2026) at commit `bf9b698f15ef25c1a395593c6e7a18e4dc1bdc8b`;
  ZIP asset ID `923860084`, 2,749,530 bytes, SHA-256
  `2749d99f68eabe7c6382cd610587423d566c86949f14d63dc40f85d50af043cf`.
  [Release workflow 51165064715](https://github.com/SeanShaffer88/BuffRadar/actions/runs/51165064715)
  completed successfully, including hosted ZIP/checksum readback.
- CurseForge [file 10534762](https://www.curseforge.com/wow/addons/buffradar/files/10534762):
  public main and latest file, `BuffRadar-1.33.6-Forever.zip`, Release, Forever,
  game version 1.60.1, uploaded December 22, 2026 by Malikor. Public listing
  verified; an independent exact CurseForge ZIP byte-count/SHA-256 readback
  is **Unverified**. Do not re-upload this version merely to verify it.
- Sean Shaffer is credited in the repository; Malikor is the existing
  CurseForge author name. Preserve the legal copyright, GPLv3 license and
  existing account identity. Native-client validation remains **Partially Verified (solo UI only)**
  as recorded in the 1.33.6 section below.

## Open sections

Sections marked **Partially Verified**: unreleased 1.33.7 R4 (solo Settings/Quick Setup only), released 1.33.6 (solo UI only).
Sections marked **Unverified** below:  1.33.2, 1.33.1, 1.33.0, 1.32.0,
1.27.1, 1.27.0, 1.26.0, 1.25.1, 1.24.1, 1.24.0 (partly; see its notes),
1.23.1, 1.16.1, 1.15.37, 1.15.35 and General Release Checks. These record no
result at all: 1.22.0, Controller support, 1.21.0, 1.16.2, 1.16.0, 1.15.34,
1.15.30 and 1.15.17–1.15.29. Run the newest first; a later pass does not
cover an older section's checks unless that section says so. Update this list
whenever a section passes.

## 1.33.7 R4 accessibility and maintainability (unreleased)

**Partially Verified, not release-certified.** Exact package
`38fad74f9451c85fc17f650b8011cc11125cf299fdea64a1d0f506fdfcb32aea`
(2,777,153 bytes), source `34c28c88c7c11cf1e2155c3cc721500f03132a9b`.
Maintainer-controlled solo check, Forever 1.60.1 build 71619,
Interface 16001, December 25, 2026. See the
[exact field record](FOREVER_1.33.7_R4_FIELD_20261225.md).

- **Pass:** Full and Basic Settings, bounded section jump, opaque
  Quick Setup, focused Enter Close to Basic without chat focus, terminal
  Enter Exit Navigation, complete six-card draft, mouse Close, standalone
  slash navigation at step 1 and keyboard Close. Exact original package
  and both SavedVariables hashes matched after normal exit.
- **Offline pass only:** 4,265/4,265 smoke steps and zero Luacheck findings;
  one synthetic Apply; all timer/raid stress fixtures passed.
- **Open:** live Apply, casts, protected input/taint, actual combat/death
  and recovery, recipient identity and scroll, party/raid/coordination,
  battlegrounds, actual controller, TTS, native localized/small layout
  and row-state cues, 40-player performance; hosted CI and Windows/POSIX
  package parity. Run applicable general checks below; no exclusion
  follows from historical verification. Current public distribution remains
  1.33.6; do not publish 1.33.7 from a solo UI pass.

## 1.33.6 Maintenance patch

Candidate `BuffRadar-1.33.6-Forever.zip`, SHA-256
`2749d99f68eabe7c6382cd610587423d566c86949f14d63dc40f85d50af043cf`
(2,749,530 bytes). The offline gate passed with 4,188 fake-client steps;
Luacheck 1.2.0 reported 0 warnings and 0 errors across 38 Lua files.
Package verification passed. Windows/POSIX package parity passed on candidate
commit `2292c0059f7c2d0e071ca02362285f1cd83632fc` in
[release PR CI run 51157158763](https://github.com/SeanShaffer88/BuffRadar/actions/runs/51157158763).

**In-game: Partially Verified (solo UI only).** The original release-time
record had no live-client check; the later
[solo observation](FOREVER_1.33.6_SOLO_FIELD_20261225.md) is separate.
This release changes no gameplay behavior. Existing open game checks remain open.

## 1.33.4 Pet readiness chat

**In-game: PASS (reported for the test ZIP).** Sean reported that the
pet chat test version passed on December 16, 2026. The test ZIP SHA-256 is
`dd296ec41c8b3c4b9f55e60294852bfac67ae242830d842f0dce619aad670776`.
The client build and individual test results were not supplied with the
report. The 1.33.4 candidate uses the same Lua and bindings. The TOC
version and changelog differ. This is not an in-game test of the final
ZIP or of unrelated checks.

## 1.33.3 Grouped blessing complement

Candidate `BuffRadar-1.33.3-Forever.zip`, SHA-256 `2631bc1f1fe4f268269e8319bb7058887f2b123fc82b49489944e2867b403617`. Windows/POSIX package parity: **PASS** in [CI run 272](https://github.com/SeanShaffer88/BuffRadar/actions/runs/49665724566).

**In-game: PASS (reported)** — WoW: Forever 1.60.1.71427; maintainer report, with no separate scenario log attached.

- Grouped blessing complement for a recipient covered by another Paladin's preferred blessing: an eligible alternative was offered. **PASS (reported).**

## 1.33.2 Maintenance patch

Use `BuffRadar-1.33.2-Forever.zip`, SHA-256
`1b770459eeb815bac58eacff6da32bc51ab61627dbec85705d6910c1bbe6ce5c` (the
published `v1.33.2` asset). **Unverified** in the native client.

- Secure cast path first: in a party and in a raid, click a listed name and
  press the Cast Next key; each casts on the right player. After combat ends,
  the list catches up and casting works again.
- Quick Setup with settings saved by a newer BuffRadar (or any save it
  refuses): it shows the reason, keeps your choices open and changes nothing.
  It never reports success when nothing was saved.
- `/br simple on` with `/br pill` on and everyone buffed: the window stays
  visible (the pill does not replace it). `/br simple off`: the pill works
  again in Full Mode. `/br hide` then `/br show` in each mode: the window
  hides and returns, and the settings show the same state.
- First-run banner: its tooltip says Quick Setup and clicking it opens Quick
  Setup.
- With friendly nameplates off, `/br plates` works in Simple Mode; other
  advanced commands stay hidden there. Nameplates never change by themselves
  or during combat.
- On a German, French, Spanish, Russian or Simplified Chinese client: the
  per-buff rebuff tooltip, coverage notes, copied cast statistics, Discord
  summary, wipe report and `/br apicheck` show translated text with no raw
  keys or broken `%` codes.

## 1.33.1 Shadow Protection on by default

Use `BuffRadar-1.33.1-Forever.zip`, SHA-256
`d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269` (the
published `v1.33.1` asset). **Unverified** in the native client.

- On a priest with fresh settings: players missing Shadow Protection are
  listed everywhere, outside instances too.
- On a priest whose settings predate 1.33.1 (Shadow Protection off or limited
  to instances): after upgrading it is on and listed everywhere.
- `/br context SHADOW_PROT instance` restores the instance-only limit; it
  survives `/reload`.

## 1.33.0 Custom buffs by ID

Use `BuffRadar-1.33.0-Forever.zip`, SHA-256
`b34d8a3817933971086366d4d38b852ccb50e1513b36ca5ee233ec0923e3e50e` (the
published `v1.33.0` asset). **Unverified** in the native client.

- Settings → Buffs → **Custom watched spells**: type a known buff's spell ID
  and press Enter (and separately **Add custom buff**); it joins the list
  below and players missing it are listed. **Remove** takes it off.
- `/br custom add <spell ID>`, `/br custom list`, `/br custom remove <spell
  ID>` match the settings row.
- `/br custom add <spell ID> self` (or **Self only** before adding) with a
  tracking spell such as Find Herbs: only your own row appears, even with
  "Buff myself first" off. Die and release: your row returns and clicking it
  casts the spell on you. Other players never get a row for it.

## 1.32.0 Simple Mode and modular internals

Use `BuffRadar-1.32.0-Forever.zip`, SHA-256
`eb08c2c6ef3268466510e6623651bc21fef9cdc69741ff6396d2b2fbac6458c1` (the
published `v1.32.0` asset). **Unverified** in the native client.

- `/br simple on`: the window is a plain list of names with one **Cast Next**
  button, and settings show only the essentials. Click-casting and Cast Next
  work. `/br simple off` restores every window part and setting as before.
- The module reorganization: log in, `/reload`, join and leave a group, and
  enter combat with BuffRadar open; no Lua errors appear and the list, the
  settings and the minimap button behave as in 1.31.0.
- In a 40-player raid, follow [PERF_FIELD.md](PERF_FIELD.md) and paste the
  `/br perf` lines into the validation record: average scan at most 2 ms,
  worst at most 8 ms.

## 1.31.0 One-click simple look

Use `BuffRadar-1.31.0-Forever.zip`, SHA-256
`cfb35617c335bb360f84b4781547edc5d2607df9b8145509afb118111e87ff2e` (the
published `v1.31.0` asset matches this digest). **Verified in the native
client:** field-tested by the maintainer on 2026-12-05 on WoW: Forever client
1.60.1 build 71309 (Interface 16001) — `/br part all off|on` and the Show on
window **Simple look** / **Show all window parts** buttons behaved as
documented. Recorded in the
[1.31.0 validation record](FOREVER_1.31.0_VALIDATION.md).

## 1.30.0 Row and Tooltip Conveniences

Use `BuffRadar-1.30.0-Forever.zip` and the exact digest recorded in the
[1.30.0 validation record](FOREVER_1.30.0_VALIDATION.md).
**Verified in the native client:** field-tested by the maintainer on 2026-12-11 on WoW: Forever client 1.60.1 build 71346 (Interface 16001) with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256 `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`; the installed copy matched all 48 packaged files); every check in this section passed.

- `/br hold <name> <BUFF>` on a player who already has the buff: their row
  stays listed as missing it and the tooltip explains the hold. `/br unhold
  <name>` releases every lock on them; `/br unhold <name> <BUFF>` releases
  one. `/br hold` alone lists all locks. Log out and back in: locks persist.
- `/br everyone` with a dead, offline or out-of-range group member: greyed,
  not-castable rows at the bottom of the list, reason on the tooltip. Toggling
  `/br everyone` off removes them; normal rows are unaffected.
- `/br strict` (default "context"): flask, food and weapon reminders are quiet
  during dungeon trash and idle time and appear in a raid, in combat and
  during a pull timer. `/br strict lenient` silences them everywhere;
  `/br strict always` restores the old always-on nag. Trying to switch modes
  during combat prints a refusal message instead of doing nothing.
- Ctrl+right-click a row: the game targets that player (same as `/assist`)
  and nothing is cast or queued. Works quietly when the target is gone.
- Behavior tab, "caster attribution" on: hovering a tracked buff you hold
  names its caster in the tooltip; off by default.
- `/br ask <buff>` (or Shift-click its icon on the buff strip): the ask lists
  exactly the players missing that buff and sends nothing until you confirm;
  asked rows carry the "asked" tag and replies land in the requests view.
- Confirm click-to-buff targets remain correct and combat still disarms
  casting with the new controls enabled.

## 1.29.3 Audit Fixes

Use `BuffRadar-1.29.3-Forever.zip` and the exact digest recorded in the
[1.29.3 validation record](FOREVER_1.29.3_VALIDATION.md).
**Verified in the native client:** field-tested by the maintainer on 2026-12-11 on WoW: Forever client 1.60.1 build 71346 (Interface 16001) with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256 `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`; the installed copy matched all 48 packaged files); every check in this section passed.

- Set `/br groupcast 30`, open settings and confirm the value stays 30. The
  threshold slider allows 2–40. Open several settings pages and confirm saved
  opacity and idle fade do not change. Real slider edits and Undo still work.
- With a supported low-charge buff, enable Lite Mode: its optional charge
  warnings stop. Turn Lite Mode off: ordinary charge warnings work again.
- Check shared assignments with another participating caster. Existing duties
  can still be changed and cleared. If a plan exceeds the assignment limit,
  BuffRadar refuses it without partially changing duties or sending that plan.
  Confirm that changing the leader or leaving the group clears stale duties.
- When a settings change is refused, confirm that profile, preset and personal
  consumable controls explain the refusal and do not print a success message.
  Use only a copied test save for newer-version protection checks.
- Enter a dungeon or raid unbuffed, leave while dead, revive outside and return:
  the next safe entry still gives its usual reminder. Repeat with a combat or
  Lite Mode exit. Entering while paused stays quiet; repeated zone updates do
  not repeat the same visit's reminder.
- Confirm click-to-buff targets remain correct and combat still disarms casting.

## 1.29.2 Quest Scroll readability

Candidate and offline verification are recorded in
[1.29.2 validation](FOREVER_1.29.2_VALIDATION.md). Candidate:
`BuffRadar-1.29.2-Forever.zip`, SHA-256 `5edd202127f5b3eef661eaab30fe8bfbe63b2f0a73d83c9f7ea338d6f00297bf`.
**Verified in the native client:** field-tested by the maintainer on 2026-12-11 on WoW: Forever client 1.60.1 build 71346 (Interface 16001) with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256 `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`; the installed copy matched all 48 packaged files); every check in this section passed.

- `/br theme scroll` with players listed: names readable on dark strips,
  with class colors on and off; the cast counter numbers are dark.
  `/br theme midnight`: the counter numbers are white again.
- Load a profile saved with 1.28 or earlier (`/br profile load <name>`): it
  loads without "damaged".
- In combat: `/br growup` is refused; clicking the pill does nothing and no
  blocked-action error appears (`/console scriptErrors 1`).
- Die in a fight, release or get revived: clicking a row still buffs.
- `/br mana 33`, open settings: the mana value stays 33.

## 1.29.1 Every option in settings, cast counter, theme font fix

Candidate and offline verification are recorded in
[1.29.1 validation](FOREVER_1.29.1_VALIDATION.md). Candidate:
`BuffRadar-1.29.1-Forever.zip`, SHA-256 `714958fa1091a9bef7cef87f96deb9ff3962470b5c7a92466dbc4d70a2f66764`.
**Verified in the native client:** field-tested by the maintainer on 2026-12-11 on WoW: Forever client 1.60.1 build 71346 (Interface 16001) with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256 `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`; the installed copy matched all 48 packaged files); every check in this section passed.

- Settings → Window → Window Layout: Lock the window, Text size, Shift-snap,
  Remember scale per specialization, Symbols for row tags, Reduce motion.
  Visibility: Hide the window when nobody needs a buff, Role filter.
  Behavior → Casting & Order: Cast method, Clicks cast on, mana pause slider,
  Skip PvP-flagged players. Scan Options: Range watch, List players the
  game can't place. Buffs → Self & Order: Buff / Offer pair. Each changes
  the same setting as its `/br` command.
- The cast counter shows "session / all-time" at the right of the bottom
  bar; pointing at it explains both numbers. The next-buff preview still
  appears when pointing at the rest of the bar.
- `/br theme fel`, then `/br theme midnight`: the title returns to the
  normal font without a reload. `/br theme scroll`: normal font, and the
  Tank / Heal / DPS tabs are readable.

## 1.29.0 Show on window, themes and alert sounds

Candidate and offline verification are recorded in
[1.29.0 validation](FOREVER_1.29.0_VALIDATION.md). Candidate:
`BuffRadar-1.29.0-Forever.zip`, SHA-256 `4413da8afd4445abb78c7ab245be271596fa26fddf5554ed96cc859559307862`.
**Verified in the native client:** field-tested by the maintainer on 2026-12-11 on WoW: Forever client 1.60.1 build 71346 (Interface 16001) with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256 `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`; the installed copy matched all 48 packaged files); every check in this section passed.

- `/br part` lists fourteen parts, each on. Turn each one off in turn
  (`/br part <name> off`) and check that only that part disappears and the
  window closes up around it; turn it back on.
- With every part off, background opacity 0, duration bars and raid markers
  off, the window shows only names. Click a name: the buff casts.
- Role tabs off, then `/br filter tank` in a group: the list still filters.
- The same switches in Settings → Window → Show on window agree with
  `/br part`, and survive `/reload`.
- `/br theme neon`, `void`, `stormforged`, `scroll`, `arcane`, `fel`,
  `frost`, `alliance`, `horde`: each paints the title, tabs, rows and names;
  Stormforged and Alliance show the gold dialog border, Quest Scroll and
  Horde the dialog border, Arcane Sanctum and Frostbound the tooltip border;
  Neon Grid, Quest Scroll and Fel Ember change the font. `/br theme midnight`
  brings the original look back exactly. Check Quest Scroll stays readable
  with class colors on.
- Click the window's **?**: Quick Setup opens. `/br nearby` still opens the
  nearby-player check.
- Settings → Alerts → Sound: click through all nine choices and listen to
  each. `/br alertsound ping`, `/br soundfor drop alarm` work.
- Let the alert sound play six times within two minutes (busy city, list
  changing): the offer appears once. **Turn sound off** silences alerts and
  says how to undo it; **Keep it** stops the question. During a fight it waits
  until the fight ends.

## 1.28.0 Urgent sort, plan tools and minimal grid polish

Candidate and offline verification are recorded in
[1.28.0 validation](FOREVER_1.28.0_VALIDATION.md). Candidate:
`BuffRadar-1.28.0-Forever.zip`, SHA-256 `5f079fe97f9679b3116459f7a9596004e6a6d902544e15e54feaaf537e8f74a2`.
**Verified in the native client:** field-tested by the maintainer on 2026-12-11 on WoW: Forever client 1.60.1 build 71346 (Interface 16001) with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256 `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`; the installed copy matched all 48 packaged files); every check in this section passed.

- `/br sort urgent`: with several players listed, the one whose buff runs
  out soonest is at the top; players with no readable timer come after.
- Class & Role Assignments: change a rule and open Review Changes. The
  preview ends with how many members gain and lose coverage.
- Raid Coverage: **Generate Plan** joins coordination, asks for reports and
  opens the review. Nothing is cast or published until you confirm.
- `/br plan text` shows the plan as plain `Buff: holder` lines to copy.
- Alt-right-click a row: a tooltip explains why that player is listed.
- Have someone buff you, then check their row shows *buffed you recently*.
- On a character that has never cast through BuffRadar, the window shows
  "New to BuffRadar? Click for Quick Setup." until your first cast.

### Minimal grid polish

- Turn on minimal chrome (`/br minimal on`) with the window unlocked. Point
  at the window and check no resize corner, width handle or close button
  appears.
- Turn on the grid (`/br layout grid`). With one, three and many players
  needing a buff, check the window is only as wide as its icons and grows
  as players are added.
- Try `/br align left`, `center` and `right`: the grid should grow from that
  side, and a short last row should line up the same way. Reload and check
  the window comes back in the same place.
- Set `/br max 3` with more players listed: only three show, and scrolling
  reaches the rest. `/br max 0` shows them all again.

## 1.27.1 Settings Visual Fixes

Candidate and offline verification are recorded in
[1.27.1 validation](FOREVER_1.27.1_VALIDATION.md). Candidate:
`BuffRadar-1.27.1-Forever.zip`, SHA-256
`ce6d5fed270a44befb68710528ea29a9fd9165d902ee1823620c046c6ebe3545`.
The fixed look is **Unverified** in the native client.

- Open Settings: the left list must be plain gold words on the dark
  background — no red buttons. The page you are on sits on a bright
  gold bar with dark words. Click pages and scroll inside a page:
  the section you reach must take the gold bar too.
- Confirm the window is taller and more settings fit without
  scrolling.
- Check the sliders: a clear dark track with a gold-brown edge, a
  full-size gold knob on the track, and the number at the right end
  of the bar.
- Check the right-hand scroll bar: wider, with a tall gold thumb
  that is easy to grab.
- Check the background color box: gold-brown border, and the box
  shows your current background color.
- Confirm the main BuffRadar window still shows your chosen theme,
  and search plus keyboard navigation still work.
- Record client build, language, exact ZIP digest and observed results.

## 1.27.0 Native Settings Look

Candidate and offline verification are recorded in
[1.27.0 validation](FOREVER_1.27.0_VALIDATION.md). Candidate:
`BuffRadar-1.27.0-Forever.zip`, SHA-256
`ae2caff8259c7ff115fca4be65af548799ffc8186beaf61f7aeb8fad14b7decd`.
The new look is **Unverified** in the native client.

- Open Settings and compare it side by side with the game's Options
  window: dark panels, gold-brown border, gold title at the top
  center, gold page names on the left with the current page on a gold
  highlight, large white section headings, gold row labels, real gold
  checkbox checks, native buttons, dropdowns and sliders.
- Click every page and section; confirm the gold highlight follows,
  the list scrolls, and the scroll thumb is gold-brown.
- Open the panels Settings opens (display options, blessings,
  assignments, spell ranks, theme preview): confirm they use the same
  look, and that the theme preview sample still shows the previewed
  theme's color.
- Confirm the main BuffRadar window still shows your chosen theme.
- Confirm the bottom-right Close button and the X button both close
  Settings, and search plus keyboard navigation still work.
- Record client build, language, exact ZIP digest and observed results.

## 1.26.0 Restricted-Data Clarity, Milestones, All-Time Totals, Reset

Candidate and offline verification are recorded in
[1.26.0 validation](FOREVER_1.26.0_VALIDATION.md). Candidate:
`BuffRadar-1.26.0-Forever.zip`, SHA-256
`7afd9653445a40818f4cb187faabd985f3306633a035087a93252ceb9bf031b3`.
The new behavior is **Unverified** in the native client.

- Trigger a hidden-data scan (enter a battleground or boss fight with
  buff data hidden). Confirm the one-time chat note appears exactly once,
  the title shows (data hidden), and reloading does not repeat the note
  in the same session.
- With `/br checklist on` (default), confirm the checklist line names
  your enabled buffs while data is hidden and disappears when data is
  readable again. Confirm `/br checklist off` hides it and the setting
  survives a reload.
- `/br milestone 3`: cast three buffs and confirm one self-only note.
  Confirm `/br milestone off` disables it and the note is not visible to
  other players.
- `/br stats all`: confirm the first line reports the all-time total and
  spell count, matching `/br counts`.
- `/br resetsettings`: confirm it demands `confirm`; run
  `/br resetsettings confirm` and verify preferences return to shipped
  defaults while profiles, ignores, cast counts and history survive.
  Repeat from the Settings → Data two-click button.
- Record client build, language, exact ZIP digest and observed results.

## 1.25.1 Self Diagnostics Without A Readable Name

Candidate and offline verification are recorded in
[1.25.1 validation](FOREVER_1.25.1_VALIDATION.md). Candidate:
`BuffRadar-1.25.1-Forever.zip`, SHA-256
`2cf80d5458c84ee29c7fc9f4c1429aca172ff5f2d9f082b3fb09fda61cbd7ccb`.
The new diagnostics are **Unverified** in the native client.

- Run `/br why me` and `/br why self`. Confirm each explains your own row
  the same way `/br why <your exact name>` does.
- Repeat in each game language (German, French, Spanish, Russian,
  Simplified Chinese) and confirm the full self-diagnostic text appears
  translated, with no missing-message fallbacks.
- Compare the list and armed cast target before and after the diagnostic;
  the diagnostic must stay read-only.
- Record client build, language, exact ZIP digest and observed results.

## 1.24.1 Self-Tracking Explanations

Candidate and fresh offline verification are recorded in
[1.24.1 validation](FOREVER_1.24.1_VALIDATION.md). The new explanation is
**Unverified** in the native client; no new gameplay or combat pass is claimed.

- With **Buff myself first** off, use `/br why <your exact name>`. Confirm it
  explains that shared self-buff tracking is off and gives the existing
  **Buffs → Self & Order** setting and `/br self` command.
- With no missing enabled self-only buffs, confirm it describes only those
  buffs instead of claiming that every buff is present. With a self-only buff
  missing, confirm its actual missing-buff explanation remains.
- Check unreadable aura/cooldown explanations and permanent/session ignores.
  Compare the list and armed cast target before and after the diagnostic.
- Record client build, language, exact ZIP digest and observed results. The
  underlying player-reported self omission and stronger-buff case remain
  unconfirmed; this patch does not claim either was corrected.

## 1.24.0 Settings Sections And Sidebar Selection

Prepared candidate: `BuffRadar-1.24.0-Forever.zip`, SHA-256
`cbed08c544d85e440b30fc69c08f2c6a443ad2e2aa2cc403674e3bb5c0c98dd5`.
Local Windows and POSIX tagged packages match exactly, exit 0. Full gate results
are recorded in [1.24.0 validation](FOREVER_1.24.0_VALIDATION.md).

**Partially Verified:** the same 32 Lua files, Bindings.xml and media were
installed as r3 (version metadata 1.23.1) and checked after the authorized reload
on 2026-11-28. The maintainer physically clicked all 31 settings subsections
across the six categories; each showed its selected highlight and matching
heading. No setting toggles, casts or macros were used. No Lua-error popup was
observed; no exhaustive error-log check is claimed. The extra live mouse-wheel
check was **Incomplete**, not passed.

The installed client binary file version was 1.60.1.71139. This is file metadata,
not a captured in-game GetBuildInfo/API profile. The exact 1.24.0 ZIP has not
received a separate complete in-game field pass; its code is byte-identical to
that r3 check, with only version metadata and documentation changed.

Still Unverified in the native client: the extra wheel check, keyboard/controller
editing and narration, first opening Settings during combat, protected casts,
combat taint, native performance and broader gameplay. The earlier manual
scenarios below remain applicable; this limited check does not mark them passed.

## 1.23.1 Settings And Mode Transitions

These live checks remain Unverified for 1.23.1 until performed against its exact ZIP:

- Open all six settings pages in your game language. Check Find/Actions, wrapped
  labels, Readiness controls, solid panel backgrounds and both custom scale values.
- With a short list, turn Simple Mode on. Hide/show the window through its normal
  controls. No floating blue button or tooltip may remain; verify the existing
  hidden-window Cast Next keybind still targets the intended player safely.
- Leave Simple Mode with title and buff toggles each enabled and disabled. Check
  header/strip/rows, finder, counter and locked click-through behavior. Repeat after
  combat and death; Simple Mode must not restore its extra controls prematurely.
- Recheck the earlier compact-footer, minimap/Idle Fade and scale-label reports.
  Record the build, language, exact ZIP digest and each observed result.

## 1.22.0 Deadline and Keyboard Fixes

These live scenarios are not covered by an offline pass:

- In a quiet group, let a known timed buff cross its forecast and rebuff
  thresholds without changing targets or casting. Confirm the forecast and
  queue update. Repeat solo, with a per-buff threshold and a long-duration
  equivalent buff. Enter combat or die before the deadline: no cast may arm
  until the normal safe recovery.
- Open Coverage Matrix with a short roster. Tab and Shift-Tab must skip empty
  rows. Remove the focused player and press Enter: it must act on a current,
  visible control. Try paging while focused too.
- Open Self Buff Status, enter and leave combat, then use Tab and Escape.
  Repeat after death and resurrection; the strip must regain keyboard access.
- In By Buff view, select another player with the controller or `/br select`.
  Confirm the selected-player line follows the next cast and clears when the
  player leaves. Repeat with the normal preview and counter off, title hidden,
  and a narrow window. Aggregate row clicks must keep their existing targets.

## Controller support

- Bind **Select next player** and **Select previous player** to two D-pad
  directions. With three or more players listed, press them and check that the
  highlight moves and wraps, and that **Cast next buff** and the action-bar
  macro buff the highlighted player. Enter combat and check the selection
  can't change. Check the highlight returns to the top when that player leaves.
- Switch between keyboard and controller and check the settings key lines and
  the targeted row's tooltip show the device you're using.
- With a controller in use, open settings and drive it with the D-pad and face
  buttons; check the help line names your controller's buttons.
- Turn on **Controller rumble alert** (`/br rumble on`) and check a new player
  appearing gives a short rumble and light flash, and none in combat. Record
  the controller model; the rumble type name is not documented by the game.

## 1.21.0 Rank caps

- On a character with two or more ranks of a buff, run
  `/br rank <BUFF_KEY> 1` (keys from `/br buffs`). Buff a player and check the
  cast used Rank 1 in the combat log or tooltip, from a list row, the Cast next
  buff key and the action-bar macro.
- Run `/br mode macro` and repeat; it must still cast Rank 1.
- Run `/br rank <BUFF_KEY> max` and check the highest rank is cast again.

## 1.16.2 Macro after relog

- Put the BuffRadar macro on an action bar, log out fully, and log back in.
  Without remaking it, check that pressing it buffs the next player in the
  list, including a nearby player shown only by nameplate, not just you.
- Open the macro editor and check that the text follows the next player as
  the list changes. A macro you edited by hand must stay as you wrote it.

## 1.16.0 Audit Follow-up

Use the [1.16.0 verification matrix](FOREVER_1.16.0_VALIDATION.md) to identify
and check the ZIP. Run its field scenarios plus the applicable readiness and
general checks below. Use a backed-up
SavedVariables file and disposable test settings for downgrade and cap checks.
An offline pass does not verify rendering, protected actions, or delivery.

## 1.16.1 Rapid macro retries

Result: **Unverified in game**. Use the exact 1.16.1 Forever ZIP.

- Enable `/br clicks`. Cast through the managed action-bar macro, then retry
  the same target and spell quickly enough for Forever to report `SENT` after
  the click. A successful cast should update the counter and history once.
- Repeat with a different target before the first cast is correlated. The
  ambiguous cast must not be credited to the wrong player.
- Press again while the spell is not ready. Confirm the game may show its
  cooldown message and BuffRadar keeps the target queued until a cast succeeds.

## 1.15.37 Readiness

Result: **Unverified in game**. Use the 1.15.37 Forever ZIP.

- Open Quick Setup with `/br wizard` and Shift-right-click on the minimap.
  Select Raid and Tank. Go Back or close without applying; reopen and finish.
  Only Apply should change settings, and buff toggles and bindings must survive.
- Set a forecast lead longer than the rebuff window. Watch a readable timed
  buff with no cast offer. Start, replace and cancel a native pull countdown
  while coverage is still active; test a longer equivalent aura and a local
  timer. No forecast should create a cast or persist into combat as current.
- Enable smart priority with assigned tank/healer roles. Try a real wipe and an
  instance rule in two different zones. Confirm priorities respect assignments,
  range, spell knowledge and cooldowns and that off restores manual behavior.
- Watch a known player/focus debuff. Test stacks, focus replacement, scoped
  encounters, unreadable combat auras, death, and Lite mode. Check that the
  separate strip never interrupts Cast Next Buff.
- Open `/br readiness` solo and in a group. Move a Healthstone in or out of
  bags; try damaged equipment, a temporary coating and a configured consumable
  aura. Confirm event updates, unknown labels, and the existing group and
  reagent tabs. Enable Lite and turn it back off without losing settings.
- Verify minimap symbols, a pulse with sound muted, and suppression with Reduced
  Motion. Verify Readiness keyboard navigation and German labels. Copy Feedback;
  it must not open a browser or submit data by itself.
- Read status from an integration after a scan, entering combat, and changing
  a nameplate token's target. Record `/br perf` and `/br stats memory` at rest
  and moving in a raid; an aura event must still refresh promptly.

## 1.15.35 Nearby casting, controller input, blessings, and nameplates

Result: **Unverified in game**. Run against the candidate ZIP, not a loose copy.

- **Save and window compatibility:** Upgrade with an existing `BuffRadarDB`, a
  saved profile, and per-character positions. Reload and check that the profile,
  window position, minimap button, and settings persist. `/br reset` and
  `/br resetpos` should reset only the current window position. On leaving
  combat, check that deferred scale and theme changes apply, the border flash
  returns to the normal colour, and the rows and both cast bindings rearm.
- **Existing and new macros:** Upgrade with the old BuffRadar-generated macro
  already on a bar; it should update in place. Try both key-down and key-up
  settings. With your own buff missing and an ungrouped player on the list,
  the macro should buff you once and then the other player, including a
  player with a surname. Test `/br macro` on a fresh install too.
- **Target safety:** Test with a friendly target selected, and again with no
  target. After buffing a nearby player your previous target state should
  return. If the exact player has left, the cast must not land on the old
  target or yourself. Try a party member, combat, death, and a loading
  screen. The macro must never cast during combat. Inspect `/br history` and
  the counter after successful and failed attempts.
- **Controller:** On the standard gamepad, bind **Cast next buff** via
  `/br gamepad` and press it without pointing to a row. Repeat using the
  managed action-bar macro. Check one cast per press and that toggling the
  game's key-down setting doesn't break the native binding.
- **Blessings:** On a Paladin who knows Kings and a class-appropriate
  alternate, test on a nearby player outside your group who has another
  Paladin's Kings (then Greater Kings). With the option off, no alternate
  should appear. With it on, cast the alternate and check that the queue
  does not cycle to a third blessing. Repeat using your own Kings, then with
  a group plan or explicit World assignment; the opt-in must not override them.
- **Nameplates:** Note your game settings before using `/br plates` and
  `/br plates names`. Make sure the friendly health bar disappears but the
  nearby player remains discoverable. Turn plates off, then target or mouse
  over the same player; these sources should still work. Change settings
  again, reload, and use **Restore Nameplates** or `/br plates restore` to
  confirm the recorded values (including Always Show, if changed) return.
  Check that enemy and personal nameplate preferences stay untouched.

## 1.15.34 File split (Slices E, F and G) and row hover highlight

Code moved into `Coordination.lua`, `Wizard.lua` and `Window.lua`; nothing should look or
behave differently. Check that both files load (no Lua error at login, and
`/br selftest` runs) and then:

- **Coordination.lua:** with a second BuffRadar user in the group and cast
  sync on, buff a player and check that their row clears on the other
  client. Whisper yourself "buff" from a listed player and check that the row
  is marked and the alert sound plays once. Join a group with buffs missing
  and check the join digest line. Open Caster Coordination and request reports.
- **Wizard.lua:** run `/br wizard` through all three pages. Save, apply and
  delete a theme. Run `/br why <name>` on a nearby player and open the
  Nearby Player panel with **?**. Check `/br history`, `/br stats` and an
  export dialog. With alerts on, check that the window border flashes.
- **Window.lua (secure cast path, test this first):** with `/br clicks` on,
  buff from a row click, the Cast Next Buff key and Shift-click / the group
  key. Check each cast lands on the displayed player and the counter moves
  once. Enter and leave combat: rows and both buttons disarm and rebind.
  Toggle a buff on the strip, use a role chip, let the window idle-fade,
  drag the scale grips and edges, and close the window with its button (it
  stays hidden until reopened). Run `/reload` and check the window returns
  where it was.
- **Row hover highlight:** move the mouse over names in the list. Each row
  should light with a faint wash in the theme's border colour (no yellow
  glow), and only while the mouse is on it. Switch theme, including Auto
  with a UI suite loaded, and check the wash follows. With click-through
  on and the window locked, rows should not highlight.

## 1.15.33 Input hardening

Result: **passed** — SEAN, reported 2026-11-16 (client build not recorded).

- Run `/br ignore |cffff0000Red|r` and check that it is refused. Run
  `/br ignore` with a plain name and check that it is added.
- Import an ignore-list string over 16 KiB and check that it is refused with
  nothing added. Import a normal `BRI1;` string and check that it works.
- In a 5-player group and a raid, check that the list still fills and
  updates as normal while you buff, including pets and the tooltip.
- With friendly nameplates on, stand near an ungrouped player who already
  has one of your buffs and run `/br why <name>`. The buff must read as
  present or unverified, never as missing (a restricted aura read must not
  pass as a definitive "absent").

## 1.15.32 Shadowguard watch

Result: **passed** — SEAN, reported 2026-11-16 (client build not recorded).

- On a priest who knows Shadowguard, run `/br buffs` and check that
  `SHADOWGUARD` is listed and on. Let Shadowguard expire and verify you are
  listed as missing it; cast it and verify the row clears.
- Run `/br toggle SHADOWGUARD` and check that the buff stops being watched.
- On a priest who does not know Shadowguard, check that it is not listed.

## 1.15.31 Cast Queue and Wipe Reports

Result: **passed** — SEAN, reported 2026-11-16 (all releases through
1.15.31 pass in game; client build not recorded).

- With both cast-next keybinds configured, test each while replacing a party
  member. Verify the next press after the list refreshes targets the
  displayed player. Try the same with cast-on-key-down and cast-on-key-up.
- Use the name finder to hide a player who needs a buff, then clear it.
  Verify the empty state leaves the buff status undetermined and the
  all-buffed pill stays hidden while known needs remain.
- Enable wipe reports and test a qualifying fight, then `/br wipe show`.
  Verify one automatic recap and a successful manual reprint. A fight
  shorter than eight seconds should generate no automatic recap.

## 1.15.30 Nearby Player Diagnostics

- Turn off friendly nameplates and target a friendly player. Open the panel
  with **?** while a buff row is visible. Check that it reports nameplates
  off, displays the last scan count, and explains the current target.
- Select **Enable Friendly Nameplates**, then confirm the panel reports the
  new setting. Verify that the count reflects the next scan, or select
  **Refresh** to reread the result.
- Switch between a friendly player, an enemy, and no target. Confirm the
  previous target's explanation clears. With the title hidden and the buff
  window narrow, check that the launcher and cast counter remain usable.
- Open with `/br nearby` while the buff window is hidden. Enter combat or die
  with diagnostics open and verify that it closes.

## 1.15.29 Assignment Navigation and Outdoor Thorns

- Open **Settings → Buffs → Class & Role Assignments**. Check that it opens
  the grid and that **Preview Current Group** still opens the preview.
- Edit a cell and close it with **Done**, the top-right close button, and
  Escape outside keyboard-navigation mode. Confirm the grid remains open
  and keeps the saved selections. Cancel a draft opened from a blocker and
  confirm it returns to the blocker list with the original rule.
- On a Druid with Thorns, enable **Thorns: Any Class Outdoors** on the
  Buffs tab. Confirm a nearby Mage who lacks Thorns can be offered it, first
  ungrouped and then in your party. Enter a dungeon with the setting still
  enabled and confirm the default class rules apply. Outside again, set an
  explicit **None** assignment for the Mage and confirm it takes precedence.

## 1.15.28 Raid Preparation

- Open Raid Preparation from Raid Coverage and with `/br prep`. Expand and
  collapse a player, then use the Back button to return to Raid Coverage.
  With keyboard navigation enabled, check that narration reads the row status
  and expanded details.
- Expand a player, then add or remove another member or move someone to a
  different raid subgroup. The checklist should stay open and keep the
  same player's details expanded. Remove the expanded member and check
  that the old details disappear.
- In a group that needs a learned group buff, view Reagents with insufficient
  stock, then replenish stock and use Refresh Preparation. Check that the
  carried count and shortfall update. Try `/br prep personal` and check the
  optional personal reminders. Enter combat or leave the group while the
  checklist is open to verify it closes.

## 1.15.27 Subgroup Responsibilities

- Open the panel with `/br subgroup panel` and from Raid Coverage. Select
  Fortitude and one subgroup. Check the roster preview, then cancel or close
  and confirm `/br subgroup` still shows the previous rule.
- Apply a selection in a raid with someone needing the buff in a selected
  subgroup. Check the displayed fallback reason when the group cast could
  reach an unselected subgroup. Repeat with **All** and **None**.
- Move a member between groups, then confirm the preview follows that player.
  Check that an edit made through the slash command appears in the panel.
- Enter combat and leave the raid with the panel open. Verify the draft
  closes and the applied rule clears on raid exit or UI reload.

## 1.15.26 Caster Coordination Panel

- In a group with cast sync on, open Caster Coordination from Class & Role
  Assignments, then verify `/br coordinate panel` opens the same view.
- Have a leader and caster opt in. Request reports, review a draft, and
  publish it. Verify the caster sees the sender and duties before accepting.
  Check that acknowledgement appears separately from actual buff coverage.
- Replace a group member with a draft or inbox open. Repeat with an unchanged
  roster while the current leader promotes someone else and keeps assistant
  permissions. Confirm the old plan disappears and its controls cannot act.
- Check keyboard navigation and narration in the panel. Enter combat with
  the panel open and verify the panel closes.

## 1.15.24 Review Blocker Edits

- From a blocker, edit an All Roles cell affecting multiple members with
  different roles. Change multiple buff selections in that cell, then
  verify Review Changes lists the affected players and their gained or
  lost buff offers.
- Change a member's role or replace a roster member before Apply. Confirm
  BuffRadar shows the updated impact and requires review again. If the
  original cast target leaves or its rule no longer offers the spell,
  confirm the stale edit is discarded.
- Cancel a draft, then apply an edit and compare the refreshed blocker list
  with the next-cast tooltip. Repeat for a local blessing exception and
  confirm the review works with mouse and keyboard.

## 1.15.23 Edit Blocker Rules

- Open a blocked cast in `/br buffassign preview` and choose **Edit Rule**.
  Verify a role-specific rule opens its cell and an inherited All Roles
  rule opens All Roles. After an edit, confirm the refreshed list and
  next-cast tooltip agree about the remaining blockers.
- Edit or clear a local Paladin blessing exception. Check that unavailable
  roster information and another Paladin's shared duty have no edit action.
- Try the shortcut with keyboard navigation, change the roster while the
  editor is open, and enter combat. Confirm stale actions cannot change
  a replacement player's rule and casting remains disarmed in combat.

## 1.15.22 Group-Cast Blocker Lists

- With reagents available, configure two group members to exclude the same
  group spell. Use `/br buffassign preview` to read both players and their
  rules, then hover the main window footer and confirm the count is two.
- Remove one conflict, then the other. Confirm the count drops and the
  group cast returns after the final conflict clears.
- Repeat with a class-wide Greater Blessing and individual exceptions.
  Verify the same player counts once. When roster details are unavailable,
  verify the UI distinguishes known blockers from incomplete information.

## 1.15.21 Group-Cast Explanations

- With a group buff and its reagent available, make one group member's
  assignment exclude the spell. Run `/br buffassign preview` and hover
  the main window footer. Confirm both identify the blocking player and
  rule, and the prepared cast stays single-target. Change the rule and
  verify the group option returns.
- Repeat with a Paladin's individual blessing exception and a class-wide
  Greater Blessing. Check the explanation identifies the exception.
- If roster data is unavailable, check the explanation describes the
  uncertainty without naming a player the client could not identify.

## 1.15.20 Group Preview Refresh

- Open the group preview on page two or later in a raid. Change an assigned
  role and have someone leave and rejoin if possible. Confirm rows update
  without clicking Refresh Preview and the page stays in bounds.
- Open the role editor and change another member's role. Confirm it still
  refers to the selected player. Have the selected player leave and
  confirm the editor closes instead of pointing to their replacement.
- With two Paladins, verify class-plan ownership, individual exceptions,
  and group-cast fallback. Enter combat during a roster change and
  confirm the preview closes and the cast inputs remain disarmed.

## 1.15.19 Session Role Overrides

- Open `/br buffassign preview` with an unassigned group member. Set Tank,
  Heal, or DPS from their row and compare the effective rule, cast queue,
  and `/br why <name>`. Clear it and verify fallback to World or All Roles.
- Have Forever report a role for that member. Confirm the game role takes
  precedence and that the preview explains the change.
- Have a member leave and another take their roster slot. Confirm the new
  member gets no override and the first member returns without one. Reload
  the UI and confirm any remaining overrides clear.
- Check mouse and keyboard controls. With group reagents available, change
  an override to a role whose rule excludes the spell and verify the
  group action falls back safely. Check Paladin class plans and individual
  exceptions, then confirm combat closes the panel and disarms casting.

## 1.15.18 Assignment Preview

- With a party or raid, open `/br buffassign preview`. Compare each row's
  resolved assignment with `/br why <name>`. Include a known group role,
  an unavailable role, an All fallback, an explicit None and a default.
- With two paladins, compare the preview after setting a class assignment,
  then a normal blessing exception. Check a missing reagent and a group
  cast blocked by another member's rule.
- Change a role, buff or roster member and refresh the preview. Check the
  full roster using keyboard navigation and mouse paging. Confirm the
  preview closes during combat and leaves the cast queue intact.

## 1.15.17 Assignment Table

- Upgrade from 1.15.16. Confirm the table is off and the same eligible players
  and buffs appear. Open Buffs → Class & Role Assignments and enable it.
- Choose different targeted buffs for All, World, and a group role in the
  same class. Verify a known role uses its cell, World handles a nearby
  stranger or unavailable role, and an unset cell uses All before falling
  back to the standard rules. Change a live group role between fights.
- Verify None skips managed targeted buffs and Default restores inheritance.
  Test a Paladin blessing exception and a synced class plan in the same group.
  As a Mage, confirm the picker prevents selecting both magic variants.
- With reagents in bags, make one potential recipient ineligible for the
  group buff. Confirm the row, Shift-click, and group keybind do not broaden
  the cast to override the table. Repeat after entering and leaving combat.
- Save a named profile, reload, and switch settings before restoring it.
  Check search, Tab, activation, narration and Escape on the table and picker,
  including smaller settings scales and German labels if available.

## General Release Checks

- **Empty list:** verify that confirmed coverage, no eligible cast target,
  disabled friendly nameplates and unreadable range or auras are distinct
  states. Unknown coverage must not be reported as fully buffed.
- **Eligibility:** confirm a player appears only when a known buff benefits them and they are in spell range, alive, and out of combat. Toggle include-self and verify the character can buff itself.
- **Cast attribution:** outside combat, use `/br clicks` to turn on diagnostics.
  Start with a buff that appears in the list and note the cast counter. Click its
  row, wait for the global cooldown, then use the Cast Next Buff keybind on
  another eligible target. Cast the same spell from the action bar after the
  cooldown. The counter and cast history should advance once for each BuffRadar
  cast and stay unchanged for the action-bar cast. If available, also test
  self-buffing, the group buff keybind, and Shift-clicking a row for a group buff.
  Capture all `BuffRadar:` diagnostic lines from the click through completion
  or failure using chat screenshots. Include the client build and indicate which
  action produced each sequence. Run `/br clicks` again to stop tracing.
- **Failure recovery:** test line of sight, range and an invalid target while
  tracing. Verify that a failed cast never advances the counter and that an
  unrelated error never skips the target. For line of sight, look for
  `SENT` and `FAILED` with the same spell ID and cast GUID, then the
  line-of-sight message in the same frame. Check that this sequence advances
  the queue. Retry during the global cooldown and confirm the cooldown error
  leaves the target in the queue.
- **Combat:** enter combat with buffs missing. Confirm no protected cast starts; after combat, verify the list resumes and catches up.
- **Death and resurrection:** die in and out of combat. Check that BuffRadar's window, pill, minimap button, and open settings close, and that its cast bindings stay disarmed. Reload while dead and test release to ghost form, combat ending while dead, resurrection after releasing, and resurrection without releasing. Confirm the normal window and minimap preferences resume after resurrection and combat, including a window you hid manually before death. The game's AddOns and minimap-compartment entries can stay listed, but their BuffRadar controls should not open the addon while dead.
- **Hover close:** with the title on and off, hover the list, then move onto and off the close button. Confirm it stays under the cursor, remains reachable near the screen edge, and leaves no header gap with the title off. Confirm locked click-through and the existing show/hide binding still work.
- **Scrollable rows:** test with more than 15 entries, then with a short
  viewport or higher UI scale so fewer rows fit. Scroll to the bottom and
  back. Confirm the footer's row span updates and a click buffs the player
  shown on that row. Verify the Cast Next Buff key still uses the first eligible
  player in the full list. Test wheel input while holding a mouse button over a
  row and after combat begins. Confirm the secure rows disarm in combat and
  rebind correctly afterward. Repeat with two columns, a name filter, and a
  list that shrinks below 15 entries.
- **Settings and safety:** switch settings tabs and confirm search closes; check for overlapping controls and ADDON_ACTION_BLOCKED errors.
- **Settings search:** use `/br config find` to focus Find. Search the active tab,
  close with Escape, and confirm the query clears and control contrast returns.
- **Settings keyboard navigation:** run `/br config navigate`. Move forward and
  back with Tab and Shift+Tab, activate tabs and controls with the displayed
  activation key, and use the arrow keys where the footer indicates. Include
  a checkbox, a slider, a dropdown, a native text field, and a secondary settings
  panel. Confirm focus stays visible and skips hidden or disabled controls.
- **Settings narration:** run `/br config narrate` and listen for the focus label
  and current value. Check rapid navigation and text-field editing, then confirm
  Escape, closing settings, and starting combat return control to the game.
- **Scan performance:** enable fast aura updates with `/br fastaura on`. Add
  and remove a watched buff, then change target or leave the group. Verify the
  list reflects the new unit and its buffs. Run `/br perf` out of combat and
  record scan counts and timings while solo and in a raid, if available.
  Record preparation, import and combat-debuff samples separately. Compare
  the raid scan average and worst case with the 2 ms / 8 ms field targets;
  don't infer these from fake-client timings.
- **Pull timers:** with buffs missing and pull flash enabled, start a group
  countdown and cancel it. Replace a countdown while it is still active:
  unrelated or ambiguous cancellations must not remove the replacement, which
  still has its own expiry. Use `/br apicheck` to record which payloads the
  client emits. Do not assume a boss-mod map field is a unique timer ID.
- **Ready check and wipe:** confirm missing buffs are reported for a group member
  beyond cast range. Check that unreadable aura data is marked unverified and
  a ready check leaves the visible cast target unchanged. In a raid, confirm
  the wipe report counts the player once.

## 1.15.16 field checks

- **Nearby-player diagnostics:** With friendly nameplates on, use
  `/br why <name>` for an ungrouped player without targeting them. Turn
  nameplates off and repeat with the same player under the mouse. Move the
  mouse away and verify the message offers a way to diagnose discovery.
- **Group reagents:** With group casting enabled and enough unbuffed members
  in range, spend the last reagent. Confirm the next action updates to a
  single-target cast. Try the row, Shift-click, and Cast Next Group Buff with
  empty bags, then restock and confirm the group action is available again.
  Verify the pre-pull estimate distinguishes bags from needed casts.
- **Recipient rank and identity:** Test a low-level party member and then an
  ungrouped low-level player. Check the next-cast preview, cast once with
  `/br clicks` on and confirm the recipient receives the displayed rank. Verify
  the original target is preserved. Repeat after scrolling, a roster change,
  and combat. Turn tracing off with `/br clicks`.
- **Blessing exception:** With two Paladin buff recipients of the same class,
  give one a different normal blessing. Confirm a group cast does not replace
  that exception, the other player still follows the class choice, and a
  departed player does not carry the session exception back on rejoin.
- **Ready-check detail:** Enable the ready-check view and have group members
  answer Ready, decline, and leave one response pending. Include missing and
  soon-expiring buffs. Check the retained results after completion, then leave
  the group and verify the results clear. Confirm the cast queue stays usable.
