# BuffRadar — Decision Log

Newest last. Each entry: the decision, why, the alternatives considered, and
the consequences. Started 2026-10-25 at the adoption of the Elite Software
Master Prompt; earlier entries are reconstructed from the changelogs and are
dated by when the decision took effect.

## 2026-10-20 — HookScript/WrapScript only on secure buttons
Row click-casting broke in 1.2.0 because a secure action button's `OnClick`
was replaced with `SetScript`. Rule ever since: secure buttons are only ever
hooked or wrapped, never re-scripted. Consequence: any new row interaction
must fit the hook/wrap pattern or be investigated first (see #19 in
`docs/PARITY.md`).

## 2026-10-23 — One source for both editions
Retail and Forever are built from a single `BuffRadar.lua`; the addon picks
its buff set at load from the client it runs on, and editions differ only in
`.toc` + docs. Alternative (two maintained trees) was rejected: every fix had
to be ported by hand and the trees had already drifted once. Consequence:
edition-specific behaviour is always a runtime branch, never a fork.

## 2026-10-24 — Four-doc set per edition
Every edition ships README / FEATURES / DESCRIPTION / CHANGELOG. Consequence:
a release is not done until all eight docs (plus the root README and
`tools/README.md`) agree with the code.

## 2026-10-25 — No CI for addon repos (SEAN)
Checks run locally via the tools/ gate instead. Alternative (GitHub Actions)
was tried for one day and removed at SEAN's direction: CI is not needed for
WoW addons. Consequence: the gate is a manual, full, read-the-output run
before every publish — there is no server-side safety net.

## 2026-10-25 — Publish via one push_files snapshot, then blob-verify
The Contents API passes file content as a single argument and cannot carry
`BuffRadar.lua` (~233 KB), so publishing is one `push_files` snapshot commit
through the GitHub connector, followed by a blob-SHA comparison of every
published file against the local tree. Consequence: local git history is
finer-grained than the remote's; the sync record
(`repo.muse-github-snapshot-sync.json`, kept with the working clone) maps
the two.

## 2026-10-25 — Assignments are per-buff, not per-player
`/br assign FORTITUDE Anna` marks every row whose *first* missing buff is
Fortitude. Alternative (a player owns a person, not a buff) was rejected:
buffs, not people, are what a group runs out of. Consequence: documented in
the changelog so the sink/float behaviour isn't a surprise.

## 2026-10-25 — Consumables are read-only; custom spells stay out of profiles
Consumables (flasks/food/runes) appear only as coverage counts, never as
rows — you cannot cast them on anyone. Custom watched spells are stored per
character and are deliberately not carried by settings export or named
profiles: a profile must never imply a spell another character doesn't know.
Both are documented in the user docs, not just here.

## 2026-10-25 — Identity matching goes through X.SameUser (bug fix)
The 1.7.0 cover-me tests exposed a latent 1.6.0 defect: assignments and
blessing plans carry the holder's name **as typed** (often the bare short
name), while identity checks compared full `Name-Realm` keys — so on the
assignee's own client their assignment sank as "someone else's". Rule now:
all holder/peer identity comparisons go through `X.SameUser` (full match,
or short-name match with no conflicting realm — the ignore list's
longstanding rule). Fixed in 1.7.0 and noted in both changelogs.

## 2026-10-25 — #20 (row tooltips) completed, not rebuilt
Rows already had tooltips (missing buff, cast line, ignore hints); the
listed item's missing half was remaining times for buffs the player HAS.
1.7.0 added exactly that half. Recorded here and in the changelogs so
the item is not later "re-shipped" as new.

## 2026-10-25 — Elite Software Master Prompt adopted (v1.1)
Artefacts created: this log, `QUALITY.md`, `docs/PARITY.md`, `SECURITY.md`,
and the rule sheet in `AGENTS.md`. BuffRadar scores **69/100** at adoption,
with two major waivers recorded in `QUALITY.md` (no numeric performance
budget for this product class; the in-game field test outstanding since
1.3.2 — the owner's own action). Releases below the §17 bar proceed only
under the owner's standing waiver, recorded in `QUALITY.md`. **SEAN
approved both major waivers on 2026-10-25**, and 1.7.0 (batch 2 of the
50-item program) was built and shipped under that approval the same day;
QUALITY.md was re-checked at its close with scores unchanged (the new
code is Unverified in game, so no dimension may honestly move). Annex D does
not apply (no AI features); Annex B applies in its Storytold Tier 2 adapted
form (single integrator, slash-command registry, corpus-scored parity).

## 2026-10-25 — Retail support dropped; Forever-only from 1.8.0 (SEAN)
SEAN directed: "addon is Forever-only i'm dropping retail support."
Consequences: releases from 1.8.0 attach only the Forever zip plus
`SHA256SUMS.txt`; the Retail docs in this repo (everything under
`BuffRadar/` except the shared source files) stay frozen at 1.7.0; past
Retail releases remain available as history. The shared source keeps its
Retail-gated spell tables untouched — removing them was not asked for,
and the smoke corpus keeps exercising both editions' code paths. The
field test is now Forever-only.

## 2026-10-25 — #10 and #15 were duplicates; replaced in-batch (1.8.0)
Implementation study for the 1.8.0 batch found two listed items already
shipped: #10 (missing-buff icons — rows have shown the missing buffs'
icons since the earliest versions) and #15 (opacity slider — the Window
tab's background-opacity slider). Following the #23 → #45 precedent,
each was replaced inside the same batch rather than silently dropped or
re-shipped: #10 → #43 (Discord summary), #15 → #37 (focus watch). Both
are marked † in the Forever changelog and recorded in `docs/PARITY.md`.

## 2026-10-25 — Final batch shipped as 1.9.0; the 50-item program is complete
SEAN directed "Build the final 4 as 1.9.0". Shipped: #13 two-column
layout (the list splits into two columns past 8 rows and the window
widens per column), #38 death recap (dying prints who was missing
what; `/br death show` reprints), #44 post-wipe report (a fight of
8+ seconds ending with 3+ dead — or 2 in a small party — prints the
rebuff list and, as leader/assistant, posts a one-line summary),
#50 setup wizard (three pages: preset, theme, your buffs; a first-run
hint points new users at it, and the dbVersion 11 migration marks
existing users as already seen). With this batch the program stands
at 44 of 50 shipped and 3 duplicates resolved; the last 3 items
(#8 pull-timer flash, #19 modifier clicks, #33 newly-unbuffed sound)
stay parked under investigation for the reasons in `docs/PARITY.md`
— they need in-game evidence or a sharper definition, not guesses.
Building further is closed off; the outstanding action is SEAN's
Forever field test (everything since 1.3.2 is Unverified in game).

## 2026-11-08 — All 20 suggestions applied as 1.12.0
SEAN: "Apply all suggestions". Notes: (a) the main file stays one chunk
at the 200-local limit, so the state table `X` moved to the top and the
new feature code went into `Extras.lua`, loaded second through the shared
addon namespace; a full split of the 8k-line file is NOT done because Lua
locals cannot cross files and the existing code shares ~190 of them
(recorded in docs/SUGGESTIONS.md). (b) The weapon-enchant replacement API
for Forever could not be named from evidence (the lookup was not
approved), so `/br apicheck` now lists candidates and `GetWeaponEnchantInfo`
stays. (c) "Auto-queue out-of-range casts" became Range watch: the game
forbids addons casting for you. (d) Talent-aware buff set was already
true (only spells in the spellbook are offered; talent and spell changes
rescan) and is covered by `/br apicheck`/`buffcheck`.

## 2026-11-08 — Scale grips replace the width grip (1.11.0)
SEAN asked for drag-to-resize anchors in the bottom corners that scale
the window and everything in it. Both bottom corners now scale; the old
width-only grip is gone and width moved to `/br width`. Scale math is
cursor distance from the fixed bottom corner over the unscaled window
width, clamped 0.5-2. Helpers live on `X` (the file-scope local budget
is 194/200; two extra locals broke compile and the trial step caught a
second bug, a scoped `RANGES` reference). Compatibility with build
1.60.1.70862 is a code audit only — Unverified in game.

## 2026-10-25 — Customization batch shipped as 1.10.0
SEAN asked for 5 enhancements and 5 additions that give players more
customization, then directed "Build all 10 as 1.10.0". Shipped:
saved themes, row spacing + icon size sliders, coverage-line part
toggles, a sound per alert kind, tooltip detail levels (enhancements);
row color marks, group-by-buff view, buff priority order, window
strata + click-through, name formats (additions). Two build notes
worth keeping: the shared registry table `X` is declared partway
through the main file, so code above it must never reference it — a
stored cross-reference table for the full tooltip died on exactly
that and was replaced by an on-hover scan; and the settings
"fire every control" trial step flips toggle-style controls for the
rest of a test run, so the group-by-buff switch is a checkbox, not a
cycle button. The batch also fixed a real Window-tab layout overlap
found while adding the new controls (the two-column and
duration-bars checkboxes, and the wizard button and range-words
checkbox, overlapped). Everything remains Unverified in game;
SEAN's Forever field test is still the outstanding action.

## 2026-11-08 — 1.13.0 after in-game verification

SEAN verified 1.12.0 in game and cut the release. Most of the second
suggestion list already existed (presets, consumables, range cues,
per-alert sounds), so only the gaps were built: apicheck export, ignore
list export/import, `/br summary`, packaging and CI. Real luacheck 1.2.0
in CI was skipped at SEAN's request; the in-repo static checks stay the
gate. `dbVersion` stays 13 (no new saved keys).

## 2026-11-11 — Release pipeline repaired; docs synced to 1.13.0

SEAN directed "do all of them" on the five improvement briefs drafted
2026-11-11 (release pipeline, unit-scoped refresh, modifier clicks,
pull-timer flash, file split) — BuffRadar resumed for this scope only.
Findings while repairing Brief 1: the 1.12.0 GitHub Release had no
assets, 1.11.0 and 1.13.0 had no release or tag, and the stray
`1.12.0` tag (no `v` prefix) could never fire `release.yml`, which
requires `v*` tags equal to the Forever .toc version. Fixes: the
release workflow now verifies its own assets landed; QUALITY.md,
docs/PARITY.md and the Forever FEATURES.md were synced from their
stale 1.10.0 state to the verified record (1.12.0 verified in game on
1.60.1.70862; 1.13.0 Unverified); AGENTS.md's "no CI" line was
corrected (CI exists since 1.13.0; real luacheck stays local per
SEAN's 2026-11-08 call). Tag rule going forward: `v<version>` only.

## 2026-11-11 — 1.14.0: Briefs 2–4 built (default off); file split Slice A only

Scope set by SEAN the same day: Brief 1, then Slice A of the file
split, then Briefs 2, 3, 4 — nothing else built; file-split Slices B
(settings) and C (slash) were NOT built and stay as briefs.
- Brief 2 (fast aura): the brief's per-unit entry cache was trimmed to
  a relevance skip — CollectEntries' global passes (tallies, single-
  target holders, drop checks) make per-unit caching a rewrite of the
  scan core, while the payload itself proves most incremental updates
  touch no watched buff. Any doubt falls back to today's full refresh.
  The probe ships unconditionally so Forever's real payload shapes are
  evidence before the default can change.
- Brief 3 (#19): mapping A chosen (Shift+left-click = group version),
  attributes only, no script-handler changes; combat snippets and
  every clear path clear the shift family alongside the plain one.
  The prototype gate became the 1.14.0 field pass because the option
  is off by default and plain casting is untouched.
- Brief 4 (#8): display = border flash + a chat countdown line. The
  brief's coverage-line countdown was dropped: the coverage line is
  rebuilt by every refresh, so a ticking countdown there needs a
  main-side hook — noted as a follow-up if the field pass wants it.
  Sources are counted by a probe before the feature trusts them;
  boss-mod comms require X.SenderTrusted.
- dbVersion 14 for the three new options (all default off), with the
  migration ladder and smoke fixtures updated in the same change, per
  the rule that adding a setting is a format change.
- Settings window: the Behavior tab gained two rows (fast aura,
  pull flash) and the right column one (modifier clicks); the tab's
  lower rows shifted down — the in-game settings pass for 1.14.0 must
  confirm nothing clips at the tab's bottom edge.

## 2026-11-11 — 1.15.0: all seven suggestions built

- Scope: SEAN approved all seven suggestions the day 1.14.0 shipped —
  file split Slices B+C, coverage-line countdown, #33 un-parked,
  `/br why`, custom group pairs, group-cast keybind, workflow upkeep.
- #33's definition (from its own investigation note): the re-entry
  case — a watched group buff up at a fight's start and gone at the
  first scan after it. Detection rides Consider's existing expiry
  snapshots; the scan cannot run in combat, so the alert fires at
  combat end, which is also when rebuffing becomes possible. Its own
  "fall" alert kind and `fallSound` option, off by default.
- Coverage countdown reads the pull state Extras already keeps; the
  refresh ticker keeps it current. Closes Brief 4's recorded follow-up.
- `/br why` runs the scan's own checks in order (ignore, session
  ignore, validity, missing, listed, finder, range) and reports the
  deciding one, then refreshes to rebuild the tallies its probe scan
  touched.
- Custom pairs (`db.customGroup`, capped, per-character like custom
  spells — deliberately not in profile exports) are consulted after
  the built-in group map, so a built-in pair always wins.
- The group keybind mirrors the cast-setup branches rather than
  touching the field-proven next-buff binding path; with no group
  version it arms the plain cast, so the key is never dead. The 60-
  upvalue ceiling on Refresh and the 200-local ceiling on the main
  chunk were both hit during this batch: group-button state lives on
  X, and the split files declare their own locals.
- File split complete: Config.lua (settings) and Slash.lua (slash
  commands) moved verbatim; main keeps thin delegating locals and two
  bridge tables (X.cfgAPI, X.slashAPI) for the locals they consume;
  Slash re-reads reassigned main state through getState() at command
  entry. BuffRadar.lua: 8,455 lines at 1.14.0 -> about 6,000.
- Workflows: checkout v5 / setup-python v6 — the first majors on the
  Node 24 runtime runners are moving to.
- dbVersion 15 (fallSound, customGroup), migration + fixtures in the
  same change. All of 1.15.0 is Unverified in game.

## 2026-11-11 — 1.15.1: settings layout fixes from the field pass

- SEAN's first 1.15.0 captures: the main window and list render
  correctly in game; the settings Window tab did not — three proven
  collisions (idle-fade vs the width hint, the long minimap label vs
  Grow-up, combat-hide vs the Layer button), bottom rows spilling
  below the frame, and the Display options panel drawing over the
  tab (its backdrop does not hide the tab on this client).
- Fixes: settings window 470 -> 540 tall; the tab's lower half
  re-spaced row by row; four fine-display checks (bars, markers,
  range words, focus line) moved into the Display panel as "Row
  extras" (same fields/callbacks; the panel grew to fit); opening
  the panel now hides the tab panels and closing it (or clicking a
  tab) restores the current tab via SelectTab/cfg.curTab — no
  reliance on backdrop opacity. No db change (dbVersion stays 15).
- 1.15.1 is Unverified in game until SEAN's re-check captures.

## 2026-11-16 — Field test complete through 1.15.31 (SEAN)

- SEAN reported: "I have tested all previous versions, all pass". Every
  release through 1.15.31 is now Verified in game on Forever; the client
  build of each run was not recorded.
- QUALITY.md: the UX field-test waiver (approved 2026-10-25) is closed;
  UX 2->4 and Correctness 4->5, total 69->74. The Performance-budget
  waiver stays open.
- The Shadowguard watch ships in 1.15.32 and is Unverified until the
  next field pass.

## 2026-11-16 — Performance budget defined; scorecard re-scored (SEAN: "do all 4")

- Budget (closes the 2026-10-25 performance waiver). Offline, enforced by
  the trial-run step "performance budget: worst-case 40-player scan": with
  every player missing every buff, a scan reads at most 8 auras per
  player, 40 players cost at most 2.2x the reads of 20, and a 40-player
  scan averages under 5 ms in the fake client. Measured at 1.15.32:
  ~5.75 reads per player (Forever), ~0.7 ms per 40-player scan.
- In-game target: `/br perf` average ≤2 ms and worst ≤8 ms in a 40-player
  raid. Unverified — SEAN asked to skip in-game tests for now.
- Real luacheck 1.2.0 (official release, pinned SHA-256 matched) run via
  `tools/check.ps1`: 0 warnings / 0 errors on 1.15.32.
- QUALITY.md re-scored 74 -> 78 (completeness, performance, diagnostics
  3 -> 4); maintainability stays 3 because `BuffRadar.lua` has grown back
  to ~9,700 lines.

## 2026-11-16 — Subtle row hover highlight (SEAN)

- Rows already highlighted on hover, with the game's quest-title glow: a
  bright yellow wash that ignored the theme. It is now a flat texture
  (`Interface\Buttons\WHITE8X8`, ADD blend) tinted with the theme's border
  colour at 15% (`X.ROW_HOVER_ALPHA`). `X.TintRowHover` sets it when a row
  is built; `ApplyAppearance` re-tints every row when the theme changes.
- Not a setting: a styling change with no on/off case, so no `dbVersion`
  bump and no `/br` command. The engine shows the highlight only while the
  mouse is over the row, so no OnEnter/OnLeave scripts were added to the
  secure buttons.
- Forever 1.60.1.70755 Texture API (wow-addon-api): `SetVertexColor` and
  `SetBlendMode` are not protected; both run only out of combat here
  (row build, and `ApplyAppearance` defers in combat).
- Trial step added; the stub's buttons now keep their highlight texture.
  Unverified in game.

## 2026-11-16 — File split Slice G (SEAN: "complete next milestone, hold releases")

- Slice G was the milestone QUALITY.md named. The window builder
  (`BuildUI`), toggle strip, filter chips, idle fade, Cast Next / group
  buttons with their secure bindings, and the scale / edge drag helpers
  moved verbatim into `Window.lua` (about 830 lines), loaded after
  `Wizard.lua`.
- `BuildUI` assigns 11 window handles the main file reads everywhere
  (frame, title, the text lines, nextBtn, grip, built). Window.lua keeps
  its own copies and hands them to the main file through
  `X.winAPI.setUI` (`PublishUI()`) right before `CreateRow` and the other
  main-file calls, again once the cast buttons exist, and once `built`
  is true. The close button writes `sessionShow` through
  `setSessionShow`.
- Main-file call sites now go through `X.BuildUI`, `X.ClearNext`,
  `X.BindCached` and `X.ApplyNextRegistration`; `/br` state reads the
  next-button flags through `X.NextBindState()`. The stray load-time
  `X.BindCached = BindCached` line in the main file moved with it.
- `BuffRadar.lua`: 8,017 -> 7,215 lines; main chunk 176 -> 165 locals;
  `Refresh` 50 -> 49 upvalues. New trial step: after `X.BuildUI()` the
  main file sees `built`, the frame, the grip and the same next-button
  flags (mutation-checked: dropping the hand-off fails it and 271 other
  steps).
- Releases held at SEAN's request: no version bump, tag or release. The
  checklist's "Next release" section covers Slices E-G in game, secure
  cast path first.

## 2026-11-16 — File split Slices E and F (SEAN: "E + F")

- Slice E: cast sync, caster coordination, chat buff requests, per-buff
  context checks and the join digest moved verbatim into
  `Coordination.lua` (about 1,140 lines). Slice F: the setup wizard,
  saved themes, alert flash, range and fall checks, `/br why` and the
  Nearby Player explanations, history / stats / Discord text and the
  export dialog moved into `Wizard.lua` (about 630 lines). Both load
  straight after `BuffRadar.lua`.
- Bridges follow Slices B–D: `X.coordAPI` and `X.wizAPI` carry stable
  values; the list length and "any buff known" flag the main file
  reassigns go through accessors; the window comes from `X.GetFrame()`.
  The settings table reaches both files through `X.dbSinks`, which the
  main file calls (`X.ShareDB`) the moment `db` is set.
- The only non-verbatim edits: those accessor reads, one
  `local frame = X.GetFrame()` in `X.Flash`, and the sound throttle
  `lastSoundAt` moving from a main-file local to `X.lastSoundAt` because
  both files write it. `X.farNow`/`X.farPrev` stay initialised in the
  main file, since the scan writes them.
- Kept in the main file on purpose: `X.ApplyClickThrough` and
  `X.ApplyRowLayout` (window layout on secure rows), and Slice G (toggle
  strip, next/group buttons, `BuildUI`), which needs its own field pass.
- `BuffRadar.lua`: 9,741 -> 8,017 lines; main chunk 182 -> 176 locals;
  `Refresh` 51 -> 50 upvalues. The trial run gained two load steps and a
  step proving both files read the live settings table (mutation-checked:
  breaking the hand-off fails it).
- Unverified in game until the next field pass. No settings or saved
  data change, so `dbVersion` stays 20.

## 2026-11-16 — Field test passed for 1.15.32 and 1.15.33 (SEAN)

- SEAN reported "all steps passed" for the 1.15.33 and 1.15.32 checklist
  sections: ignore-name refusal, the 16 KiB import cap, group and raid
  scans, and the Shadowguard watch. Both are now Verified in game on
  Forever; the client build was not recorded.
- An API audit against the `wow-addon-api` server (Forever 1.60.1.70755,
  source commit 17ed2c3e) found BuffRadar's handling of `UnitExists`,
  `UnitGUID`, `UnitClass`, `UnitName` and the `C_UnitAuras` reads matches
  their secret-value and aura-access metadata. Its one open question
  (could a restricted aura read pass as a definitive "absent"?) became a
  checklist step, and it passed: an ungrouped player's existing buff
  never showed as missing.

## 2026-11-16 — Risk matrix and robustness pass

- SEAN asked for an exhaustive use-case / risk / test matrix, defensive
  implementation and tests. The matrix is `docs/RISK_MATRIX.md`: 51 rows
  over users, environments, inputs, failure modes and abuse cases, each
  with its mitigation, evidence and status.
- Method: a seeded fuzz step mutates every untrusted input (imports, plan
  and ignore strings, addon messages, whispers, slash arguments), corrupts
  SavedVariables and makes game APIs raise or return garbage. Field-level
  mutations plus a depth floor keep it reaching the accepting import
  paths; accepted imports must round-trip.
- Fixed: DecodeAssignment on non-strings; uncapped ignore import; `|`
  markup in ignore names; control characters in plan holders; raw
  UnitExists / UnitGUID / UnitClass / UnitName calls that could abort a
  whole scan (now X.UnitPresent / X.UnitGUIDOf / X.UnitClassToken /
  X.UnitNameOf). Each fix fails its regression test when reverted.
- Added `tools/patterncheck.py` to the gate. gate.sh now probes that the
  interpreter runs, so the Windows Store python3 stub no longer stops it.
- Unverified in game.

## 2026-11-17 — Separate queue, UI, and SavedVariables ownership

- Both TOCs load data before settings, then the core and feature modules. WoW's
  addon table carries the private interfaces; there is no runtime module loader.
- `SavedVariables.lua` validates and migrates `BuffRadarDB` to v21 before sharing
  it with the modules. The defensive login fallback still sanitizes without
  migrating. Import validation does not replace the live table.
- The core chooses what to cast. `Window.lua` owns frames, the viewport, secure
  attributes and their cache, and post-combat appearance. A scan invalidates the
  viewport before reusing queue entries. `Minimap.lua` owns both minimap and
  compartment click dispatch. Existing frame and binding names are retained.
- The smoke harness follows both manifests and checks load order, replaced saves,
  secure driver refusal, and position-only resets. The Forever field test is
  still required on the candidate ZIP.

## 2026-11-18 — Readiness signals do not drive secure actions

Forecasts use the last confirmed coverage of an aura family, adjusted for a
real pre-pull countdown or a user-entered deadline. They do not guess at
upcoming encounter mechanics. Optional debuff checks listen for player/focus
changes without scanning the cast queue in combat. The public API returns
copies of the last completed scan, with no targets while the scan is paused.
Readiness checks use only exposed local data; a carried Healthstone is not
evidence about a placed Soulwell. These policies and the new UI still need
Forever field verification.

## 2026-11-18 — Review before applying or sharing; preserve incompatible saves

The 1.15.38 audit follow-up separates parsing, local review, and application.
Legacy clipboard settings and named profiles don't send messages. Plan
sharing is a separate action scoped to a readable group and current authority;
never assume that a successful send means a recipient received it. The
newer-schema and deliberate-overflow save paths keep the original rather than
rewriting it from an older or trimmed copy. Only explicit overflow recovery
can remove preserved entries. See [the audit ledger](AUDIT_1.15.38.md).

## 2026-11-18 — One deterministic Forever release package

The PowerShell and POSIX launchers use the same Python manifest, with fixed
ordering and ZIP metadata. CI compares their checksums; offline repeatability
alone is not proof of Windows parity. The release workflow requires the
Forever TOC version to match the tag, verifies the packaged addon and stable
binding names, and re-downloads the published files without overwriting an
existing release. Track field results by ZIP SHA-256 so changed bytes don't
inherit earlier verification.

## 2026-12-01 — Player feedback batch: minimal chrome, portrait grid, stronger ranks, per-class rules (1.25.0)

- Three forum reports drove this batch. (1) A "hide everything" window
  request became two settings, not one mode: `minimalChrome` (no title,
  strip, bottom bars, background or border; window hidden while the list
  is empty, like auto-hide) and `layoutMode = "grid"` (the same secure
  row buttons rendered as wrapping square portrait buttons; list stays
  the default). Grid reuses the row pool and its HookScript click path —
  no new secure buttons, no SetScript on secure buttons.
- (2) Rank-aware coverage: aura reads now also return the aura's spell
  ID, and `X.StrongerAura` compares it with the caster's rank records.
  An existing rank above the highest castable rank (rank cap included),
  or any unlearned rank of a known spell (ranks are learned in ascending
  order; the completed-spellbook guard keeps this conservative), counts
  as covered at any remaining duration, because a weaker cast cannot
  replace it. This supersedes the 1.24.1 validation note that no safe
  strength comparison was established — the comparison is by spell ID
  against the player's own rank table, never by name or duration.
  The related "exclude other priests" ask needs no new toggle: class
  assignments already cover it, and the rank fix removes the main reason
  low-level priests saw stronger priests' holders at all.
- (3) Class-target rules (`buffAssignments`, `blessingPreferences`) were
  account-wide, so a rule set on one character leaked to every other
  class. dbVersion 29 scopes them per caster class: `rulesClass` names
  the class owning the live maps, `classRules` archives the others, and
  Load swaps on class change. Migration behaviour: the first class to
  log in after the update keeps the existing rules untouched (they were
  most likely set on that kind of character is unknowable, so nothing is
  discarded); each other class starts clean and builds its own archive.
  Named profiles still apply rules explicitly when loaded. Everything
  else in the save stays account-wide, as before.
- All three behaviours are smoke-covered in one new trial step and are
  Unverified in game.

## 2026-12-03 — Real luacheck 1.2.0 runs in CI

The second suggestions list (2026-11-08) recorded "real luacheck in CI:
skipped for now", leaving the canonical linter to `tools/check.ps1` on
Windows while CI ran only the in-house compile check. That gap is closed: a
`luacheck` CI job installs luacheck 1.2.0 for Lua 5.1 and fails the build on
any warning, using the existing `.luacheckrc`. Alternatives: keep it
Windows-only (rejected — releases were shipping without any luacheck run when
no Windows machine was at hand, as the 1.25.1 validation record shows), and
rely on `luacheck51.py` (rejected — it is a compile-and-limits check, not the
linter). Consequence: 0 warnings / 0 errors is enforced server-side on every
push and PR; `tools/check.ps1` remains the local Windows path. The 1.25.1
tree passes: 0 warnings / 0 errors in 32 files.

## 2026-12-03 — BuffRadar.lua stays whole; new code goes into new files

The original 8.1k-line single file was sliced three times (settings →
`Config.lua`, commands → `Slash.lua`, new features → `Extras.lua` and the
follow-up slices). A full split of the remaining ~6,100-line core is rejected
for now: Lua locals cannot cross file boundaries, and the main chunk still
shares 162 of its 200 locals (`tools/lualimits.py` on the 1.25.1 tree), so
another slice means re-plumbing shared scan/cast state through the addon
table — regression risk with no user-visible gain. The earlier slices worked
because they were cohesive (all settings, all commands). Consequence: new
features land in their own files; `BuffRadar.lua` grows only by necessity;
revisit if a similarly cohesive slice emerges, or if the locals budget
approaches the limit again — it peaked at 194/200 before the first split.

## 2026-12-02 — Settings window wears the game's native look; the main window keeps its theme

SEAN asked for the settings window to match the native WoW: Forever
Options window (dark blue-black panels, gold-brown borders, gold labels,
white headings, native checkboxes, buttons and sliders). The flat
`UIStyle` theme was the reason settings looked nothing like the game:
it stripped native button textures and replaced the checkbox check
with a white square. Decision: `UIStyle` gains a settings-scoped
native mode — widgets inside the settings root (`SetNativeRoot(cfg)`)
keep their native textures and paint with the native palette, gold
row labels, white titles and a gold highlight on the selected page or
section, while every other widget keeps the flat themed paint.
Alternatives: restyle everything (rejected — the main window's theme
choice is the user's, and SEAN's request named the settings window),
and hand-paint ornate frame textures (rejected — no verified texture
paths beyond the ones the codebase already uses; the native template
chrome plus the palette carries the look). The theme preview's sample
swatch opts out (`native=false`) because its color is data, not
chrome. Consequence: settings look native from 1.27.0; the main
window is unchanged; the look is Unverified in game until seen in the
native client.

## 2026-12-03 — Native sidebar is a list, not buttons; settings shell grows (1.27.1)

SEAN's in-game screenshots of 1.27.0 showed the native mode kept the
`UIPanelButtonTemplate` fill on navigation widgets, so the sidebar
rendered as a stack of red buttons and the selected section showed
only a pale border; sliders rendered as a thin line with a tiny
unsized thumb and the value underneath; the scroll thumb was a tiny
gold square; the color swatch kept its white border. Decision: in
native mode, navigation widgets drop their template fill entirely
(normal/pushed/disabled textures cleared, hover highlight kept) so
the `UIStyle` backdrop is the row — dark when idle, a brighter gold
fill with near-black text when selected, including after
scroll-driven selection changes. Native sliders get a gold-brown
track edge and a sized thumb (16×16; a tall 14×36 bar on the vertical
scrollbar, which widens to 16), and layout values move to the right
end of the slider's line. The settings shell grows 610 → 700 tall
(the existing fit-scale clamp already shrinks it on small screens)
and the layout viewport grows by the same 90. The swatch border
takes the native gold-brown. No texture paths were invented: every
change reuses the backdrop, the cleared template, and the thumb
texture the code already set. Consequence: the sidebar reads like
the native Options list; the fixed look is Unverified in game until
SEAN's next screenshot pass.

## 2026-12-03 — 1.28.0: roadmap PR merged, minimal grid polish, local headroom

SEAN asked Claude to decide the open release questions. Decisions:
#91 (minimal grid polish for a player request) merged after CI. #90's
features (urgent sort, plan coverage, Generate Plan, plan text, row Why,
buffed-you tag, onboarding) were not in main despite its "1.27.0" title,
so it was kept: main was merged into it (string tables unioned, notes
moved under Unreleased), it was retitled, marked ready and merged after
CI. The unpushed local branch `feat/rank-cap-settings` (flat-styling
experiments) was pushed to GitHub as a backup and left out of the
release. #92 block-scoped two Window.lua helper clusters, taking the main
chunk from the 200-local ceiling to 187. Settings schema 30. Everything
new is Unverified in game until SEAN's field pass.

## 2026-12-03 — Show on window, ? button and alert sounds (unreleased)

SEAN asked for customization "within a reasonable extent", down to just the
list of names. Separate role windows and role columns were considered and
dropped (SEAN: too big; roles are rarely set in Forever raids). Picked: one
"Show on window" section with a switch per part plus `/br part`, over a
drag-to-edit mode (needs new hit areas over secure rows; Window.lua is near
its local limit) and over density presets (players asked for individual
parts). The role tabs got their own switch; migration 31 copies the strip's
state so no window changes. The ? now opens Quick Setup (player request).
Alert sounds: six built-in game sounds by SOUNDKIT name with numeric
fallback, no new audio files; a refused sound falls back to the droplet. A
busy-sound offer asks once after six live sounds in 120 seconds, never in
combat. All Unverified in game.

Themes: SEAN picked all six concepts (Neon Grid, Void, Stormforged, Quest
Scroll, Arcane Sanctum, Fel Ember) plus Claude's Frostbound, Alliance and
Horde. Theme entries gained optional title/accent/muted/row/rowEdge/text
colors, a font (the game's Arial Narrow, Morpheus, Skurri) and an edge (the
game's tooltip, dialog or gold dialog border); no media files ship. Themes
without the fields, and saved themes, keep the flat two-color look. The
existing dark Parchment keeps its id; the light one is Quest Scroll.

## 2026-12-07 — Custom buffs by ID: self-only watches (unreleased)

A CurseForge player could not find how to add custom buffs by ID and wanted
gathering trackings back after a death. The slash command has existed since
1.6.0 but was reachable only through `/br help`, and customs were always
"everyone" watches, so a solo tracking nagged on every group row (or never
checked the own row with Buff myself first off). Picked: a **Custom watched
spells** row on the Buffs settings (type ID, Enter or Add, a Self only
checkbox, Remove, live list) plus an optional `[self]` suffix on
`/br custom add`. Self-only rides the existing `buff.self` paths
(`who="you"`), so Missing() checks the own row regardless of includeSelf and
never the group's; range-based auto-detection of "personal" buffs was
rejected because the Classic API cannot read other units' tracking auras
reliably. The flag lives in a new saved key `customSelfSpells` (ID -> true,
sanitized like customSpells, dbVersion 33) instead of table entries in
`customSpells`, which would have churned the support-scrub fixtures and the
`/br status` count. Shared add/remove/status live in Spellbook.lua so the
slash command and the settings buttons cannot drift; both routes have smoke
steps. Unverified in game.

## 2026-12-07 — Shadow Protection on by default (1.33.1)

A player reported that Shadow Protection never showed up (GitHub issue
#102). It was the only priest buff shipped off by default, and the v10
migration had also seeded an instance-only context limit for upgraders,
so even priests who turned it on only saw it inside instances. The spell
entry itself was correct; the two defaults stacked into "never shows".
Picked: SHADOW_PROT now ships on=true with no context limit, and
dbVersion 34 clears the seeded "instance" value on upgrade (a hand-set
limit from before the upgrade cannot be told apart from the seed and is
cleared with it; /br context can set it again). Unverified in game.

## 2026-12-11 — Field pass of the 1.28.0–1.30.0 checklist sections
The maintainer ran the 1.28.0, 1.29.0, 1.29.1, 1.29.2, 1.29.3 and 1.30.0
checklist sections on Forever 1.60.1 build 71346 with the published 1.33.1
ZIP (the installed copy matched all 48 packaged files); all passed. Decision:
record them as Verified against the 1.33.1 ZIP rather than each section's
original candidate, since a later build carries the same features. Older
sections (1.27.1 and earlier) and 1.32.0–1.33.x, which have no checklist
section yet, stay Unverified.
