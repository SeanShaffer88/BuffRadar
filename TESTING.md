# Testing and verification

**Current stable release:** BuffRadar 1.33.6 · WoW: Forever · Interface 16001

**Unreleased 1.33.7 R4:** exact package SHA-256
`38fad74f9451c85fc17f650b8011cc11125cf299fdea64a1d0f506fdfcb32aea`
(2,777,153 bytes; 52 files, 42 TOC entries, seven bindings). All 4,265
fake-client steps passed across seven setups; official Luacheck 1.2.0
library reported zero findings on 42 files. **Partially Verified** in
WoW: Forever 1.60.1 build 71619: actual Basic/Full Settings, modal
ownership, six-card review, keyboard Close and Exit Navigation passed.
Original installation and SavedVariables bytes were restored and verified.
Live Apply, casts, combat, group/raid/battleground, actual controller,
TTS and performance remain Unverified; hosted CI and Windows package
parity are pending. See the exact [R4 field record](docs/FOREVER_1.33.7_R4_FIELD_20261225.md).
No certification, tag or publication follows from this scoped pass.

## Released 1.33.6 verification

Candidate `BuffRadar-1.33.6-Forever.zip` SHA-256:
`2749d99f68eabe7c6382cd610587423d566c86949f14d63dc40f85d50af043cf`
(2,749,530 bytes). The offline gate passed with 4,188 fake-client steps;
Luacheck 1.2.0 reported 0 warnings and 0 errors across 38 Lua files.
Package verification simulated startup with 48 files, 38 TOC entries and
7 bindings. Windows/POSIX package parity passed on candidate commit
`2292c0059f7c2d0e071ca02362285f1cd83632fc` in
[PR CI run 51157158763](https://github.com/SeanShaffer88/BuffRadar/actions/runs/51157158763).
Live party, raid, battleground and post-combat casting remain **Unverified**.
The release-time [1.33.6 validation record](docs/FOREVER_1.33.6_VALIDATION.md)
precedes the limited [solo UI observation](docs/FOREVER_1.33.6_SOLO_FIELD_20261225.md).

1.33.3 (grouped blessing complement) passed the offline gate and Windows/POSIX package parity. In-game checks: **PASS (reported)** on WoW: Forever 1.60.1.71427. Tested candidate ZIP SHA-256: `2631bc1f1fe4f268269e8319bb7058887f2b123fc82b49489944e2867b403617`; see the [1.33.3 release checklist](docs/FOREVER_RELEASE_CHECKLIST.md#1333-grouped-blessing-complement).

Releases 1.32.0, 1.33.0, 1.33.1 and 1.33.2 passed the CI gate on `main` and
were published with these digests:

| Release | SHA-256 of `BuffRadar-<version>-Forever.zip` | In game |
| --- | --- | --- |
| 1.33.2 | `1b770459eeb815bac58eacff6da32bc51ab61627dbec85705d6910c1bbe6ce5c` | **Unverified** |
| 1.33.1 | `d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269` | Installed for the 2026-12-11 field pass; its own checks **Unverified** |
| 1.33.0 | `b34d8a3817933971086366d4d38b852ccb50e1513b36ca5ee233ec0923e3e50e` | **Unverified** |
| 1.32.0 | `eb08c2c6ef3268466510e6623651bc21fef9cdc69741ff6396d2b2fbac6458c1` | **Unverified** |

Their game checks are the 1.32.0–1.33.2 sections of
[the release checklist](docs/FOREVER_RELEASE_CHECKLIST.md), which also lists
every section still open.

Earlier record (1.31.0):
Current evidence is recorded in [1.31.0 validation](docs/FOREVER_1.31.0_VALIDATION.md).
Candidate `BuffRadar-1.31.0-Forever.zip`, SHA-256
`cfb35617c335bb360f84b4781547edc5d2607df9b8145509afb118111e87ff2e`. The offline
gate passed with 0 errors across all seven client setups, and real luacheck
reported 0/0. The one-click simple look (`/br part all off|on` and the Show on
window buttons) is **Verified in game** on Forever 1.60.1 build 71309
(2026-12-05, maintainer field test).

Field pass (2026-12-11): the maintainer ran the 1.28.0, 1.29.0, 1.29.1,
1.29.2, 1.29.3 and 1.30.0 checklist sections on Forever 1.60.1 build 71346
with the published `BuffRadar-1.33.1-Forever.zip` (SHA-256
`d910a996ea41d63d547181b05790b8d04023e40252d0ff760a64a7c675464269`); all
passed. Those features are **Verified in game**; the Unverified notes in the
earlier records below are superseded for them.

Earlier record (1.30.0):
Current evidence is recorded in [1.30.0 validation](docs/FOREVER_1.30.0_VALIDATION.md).
Candidate `BuffRadar-1.30.0-Forever.zip`, SHA-256
`e55e76a6ef3f81550c540ca58d7b6c51b696d980cc8ac8778d8e23378da5b3c5`. The offline
gate passed with 4,055 smoke steps and 0 errors, and real luacheck reported 0/0.
Buff locks, show everyone, consumable strictness, assist, caster attribution and
the single-buff ask have not been run in the game: **Unverified** until a
field check. 1.29.2's checklist section (Forever 1.60.1.71139) confirmed the
Quest Scroll readability fix.

Earlier record (1.29.3):
Candidate `BuffRadar-1.29.3-Forever.zip`, SHA-256
`aa0d6de037426e45b916a7a4be1718d7c5f5ca22c43b05fc3cec74075f16debd`. The offline
gate passed with 4,048 smoke steps and 0 errors, and real luacheck reported 0/0.
The five audit fixes have not been run in the game: **Unverified** until a
field check. Recorded in the
[1.29.3 validation record](docs/FOREVER_1.29.3_VALIDATION.md).

Earlier record (1.29.2):
Candidate `BuffRadar-1.29.2-Forever.zip`, SHA-256
`5edd202127f5b3eef661eaab30fe8bfbe63b2f0a73d83c9f7ea338d6f00297bf`. The offline
gate passed with 4,013 smoke steps and 0 errors, and real luacheck reported 0/0.
The Quest Scroll fix has not been run in the game: **Unverified** until a
field check. 1.29.1's game check (Forever 1.60.1.71139) confirmed the
numbers-only counter and tooltip, the theme font fix on row names and the new
settings controls, and found the Quest Scroll readability this release fixes.

Earlier record (1.29.1):
Candidate `BuffRadar-1.29.1-Forever.zip`, SHA-256
`714958fa1091a9bef7cef87f96deb9ff3962470b5c7a92466dbc4d70a2f66764`. The offline
gate passed with 4,013 smoke steps and 0 errors, and real luacheck reported 0/0.
The new settings controls, the numbers-only cast counter and the theme font fix
have not been run in the game: **Unverified** until SEAN's field pass using the
1.29.1 checklist section. 1.29.0's game check (Forever 1.60.1.71139) found the
sticky theme font this release fixes.

Earlier record (1.29.0):
Candidate `BuffRadar-1.29.0-Forever.zip`, SHA-256
`4413da8afd4445abb78c7ab245be271596fa26fddf5554ed96cc859559307862`. The offline
gate passed with 3,929 smoke steps and 0 errors, and real luacheck reported 0/0.
Show on window, the nine themes, the new alert sounds, the busy-sound offer and
the ? opening Quick Setup have not been run in the game: **Unverified** until
SEAN's field pass using the 1.29.0 checklist section.

Earlier record (1.28.0):
Candidate `BuffRadar-1.28.0-Forever.zip`, SHA-256
`5f079fe97f9679b3116459f7a9596004e6a6d902544e15e54feaaf537e8f74a2`. The offline
gate passed with 3,887 smoke steps and 0 errors, and real luacheck reported 0/0.
Urgent sort, the plan tools, the buffed-you mark, onboarding and the minimal
grid polish have not been run in the game: **Unverified** until SEAN's field
pass using the 1.28.0 checklist section.

Earlier record (1.27.1):
The 1.27.1 tree fixes the settings look after SEAN's first in-game
screenshots of 1.27.0: a plain gold sidebar list instead of red
buttons, a taller window, fixed sliders, a wider scroll bar and a
gold-brown swatch border. No setting or behavior changed. The fixed
look has not received an in-game check; it remains **Unverified**.
The prior scoped settings-navigation evidence below applies to that
UI only.

The 1.25.1 tree let `/br why` accept `me` or `self` to diagnose your own row
without a readable character name, and restored the full self-diagnostic
translations in all five language packs. Player selection, aura reading, cast
decisions, rank choices and SavedVariables schema 29 are unchanged. The new
diagnostics have not received an in-game check; their native behavior remains
**Unverified**.
The earlier scoped settings-navigation evidence below applies to that UI only.

**Scoped live check:** after the authorized reload of r3, physical mouse clicks
on all 31 settings subsections across the six categories showed the correct
highlight and a visible heading. No setting toggles, casts or macros were used.
No Lua-error popup was observed; this does not claim an exhaustive error-log
inspection. An extra wheel check was not completed. Broader gameplay, protected
input, combat taint and native performance remain **Unverified**.

The installed client binary's file version was observed as 1.60.1.71139. This is
file metadata, not a captured in-game GetBuildInfo/API profile; Interface 16001
remains the declared static target. No client profile was fabricated.

The [raid stress record](docs/RAID_STRESS_VALIDATION.md) describes simulated
chronological clients, not native raid measurements. Historical release evidence
remains in the versioned validation reports; the earlier broad 1.20.2 field
report is separate from this limited settings check.

## Automated verification

Run the repository gate with Python 3.10 or newer and `lupa==2.8` installed.
Install lupa inside a virtualenv: the gate runs every check with `python3 -I`
(isolated mode), which ignores user site-packages, so a plain `pip install
--user` is not visible to it.

```sh
python3 -m venv .venv
. .venv/bin/activate
python3 -m pip install --only-binary=:all: lupa==2.8
sh tools/gate.sh
```

`tools/check.ps1 -Setup` manages its own environment on Windows.

The gate runs static Lua, limits, localization, locale-flow and pattern checks; fake-client smoke suites; coordination, relog, theme, Actions, diagnostics, and package regression tests. Its fake clients exercise these configurations:

- Retail declared-TOC files without Extras;
- modern timer and UI-template support;
- delayed callbacks without a recurring ticker;
- missing UI templates;
- Forever modern-client and delayed/no-template variants; and
- German localization.

Historical evidence: the v1.21.1 release-prep tree passed the local gate on Windows 11 (Python 3.14, lupa), including 3,285 smoke steps with zero errors across the seven configurations listed above. The Forever ZIP built from an LF export of the release commit passed package verification (40 files, 30 TOC entries, five bindings) with SHA-256 `de178018c4cabc1cfc1e1e9ff76b62ddfa42d25d64084478fe21ceb5846abdfe`. Pull-request CI for the fix ([SeanShaffer88/BuffRadar#77](https://github.com/SeanShaffer88/BuffRadar/pull/77)) passed both the gate and the Windows/POSIX package-digest comparison. Automated checks exercise controlled test clients; they do not independently verify live-client behavior.

Real luacheck 1.2.0 (`tools/check.ps1` on Windows, the CI `luacheck` job on
POSIX) reported 0 warnings and 0 errors in 32 files on the 1.26.0 and 1.25.1
trees. The 9
warnings recorded for 1.21.0 were removed in 1.21.1, including the accidental
global `scanTicksRemaining` that skipped the post-combat cooldown-sweep reset.

### Recording in-game performance

Each `FOREVER_*_VALIDATION.md` should record the `/br perf` output from its
field pass — scan milliseconds, ticker cadence and memory — next to the ZIP
digest. One release's numbers only show "within budget"; the sequence across
validation records turns them into a trend line that catches slow regressions
before players do. Copy the `/br perf` output verbatim rather than summarizing
it. The expected 40-player worst-case capture workflow (form a 40-player raid,
strip buffs, settle, `/br perf`, compare against the ≤2 ms average / ≤8 ms
worst budget) is documented in [docs/PERF_FIELD.md](docs/PERF_FIELD.md).

### Safety and pause coverage in the fake client

The Lua smoke suite includes regressions for combat entry/exit, secure action arming, combat visibility, death/ghost suspension and recovery, stale cast recipients, in-combat aura events, city pauses, flight-path pauses, and delayed event refreshes. The tests verify addon logic against controlled API stubs. A passing fake-client assertion is **not** a live taint or protected-action test.

### Secure row pool and overflow

`Window.lua` creates 15 secure row buttons once. A longer filtered result is a
scrollable viewport, not a larger pool or a truncated scan. In
`tools/smoke51.py`, the scrolling regression asserts the initial `1–15 of 20`
page, a later page, the final clamped page, no sixteenth button, and no scan or
Cast Next queue-head change while paging. It also checks the optional eight-row
cap, a two-column layout, stale-recipient revalidation, folded view, roster
shrink, and scroll refusal during combat lockdown. See
[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the behavior contract and the
distinction between this frame pool and `Scan.lua`'s reusable entry records.

### API coverage in the fake client

Tests exercise the read-only `BuffRadarAPI` status surface, including `GetSummary`, `GetStatus`, `GetUnit`, and `GetDisplay`; unavailable/stale states; independent returned snapshots; change notifications; and status changes across combat. Game API responses in the automated suite are supplied by test doubles. The maintainer reported that the real Forever client's scenarios and diagnostics passed on the build above; no raw diagnostic output was attached.

## Event and timer audit

A source review of `BuffRadar/BuffRadar.lua` and `BuffRadar/Intelligence.lua` found no addon-installed per-frame `OnUpdate` scan. The primary queue refresh is requested by relevant game events, including group/roster changes, zone/world transitions, player movement, `UNIT_AURA`, nameplate add/remove, spellbook changes, cooldown/range events, and cast events. Bursts are coalesced; they do not create a recurring player or aura scan.

There is one deliberate low-frequency `C_Timer.NewTicker` (1.5 seconds). It maintains presentation state and runs a cooldown-readiness sweep over known buff spells. Readiness changes request a coalesced queue refresh. A separate single-deadline scheduler refreshes known rebuff, forecast and retry boundaries even without an unrelated event. It prefers a cancellable timer. With only `After` and no ticker, one bounded callback checks the latest timestamp while a known deadline is pending; it does not scan players until due. No-deadline and suspended states stop this fallback. Other `After` callbacks coalesce events, rebuild the spellbook or recover life state. No new per-frame scan is added.

`/br throttle` is retained as a backward-compatible command name. It adapts the low-frequency cooldown sweep cadence using movement, group size, and latency; it does **not** throttle the primary roster/aura refresh events. This distinction is now reflected in the settings label and help text. The sweep remains a polling fallback rather than claiming every observation is event-only.

## Live-client verification status

**The `PASS (maintainer-reported)` rows below are from the 1.20.2 field pass** (ZIP SHA-256 `403987d4…`); they have not been rerun on 1.22.0. No screenshots or diagnostic logs were attached.

| Live scenario | Status | Evidence |
|---|---|---|
| Candidate ZIP SHA-256, client build, platform, and addon version captured | PASS (reported) | ZIP digest, WoW Forever 1.60.1.71037, Windows 11 x64, BuffRadar 1.20.2; 2026-11-25 |
| Enter combat with a ready cast; confirm action disarms and no blocked/forbidden-action error occurs | PASS (reported) | Maintainer report; no log attached |
| Leave combat; verify action re-arms only after lockdown ends and queue refreshes | PASS (reported) | Maintainer report; no log attached |
| Repeat safety check while dead/ghosted and immediately after resurrection | PASS (reported) | Maintainer report; no log attached |
| City, battleground/arena, flight-path, and group-only pause toggles | PASS (reported) | Maintainer report; no log attached |
| Roster, aura, nameplate, cooldown, and movement-triggered updates; compare `/br throttle` on/off | PASS (reported) | Maintainer report; no log attached |
| Blessing complement against another Paladin's Kings; check class alternate and assignment precedence | PASS (reported) | Maintainer report; no log attached |
| Core client API diagnostics and status bridge (`/br apicheck export`, `/br buffcheck`, `/br status export`, `/br bridge`) | PASS (reported) | Maintainer report; no log attached |
| Rank caps (`/br rank`): capped rank cast from rows, Cast next buff, the bar macro and macro mode; `max` restores the highest rank | NOT RUN | New in 1.21.0 |

For the complete safety, cast, pause, and evidence procedure, follow [`docs/FIELD_TEST.md`](docs/FIELD_TEST.md). Record each result as `PASS`, `FAIL`, or `NOT RUN`; include the exact ZIP digest and redact player names before sharing logs. Do not convert a pending test into a pass based on the offline suite.


## Forever: pet readiness messages in chat

1. On a Hunter or Warlock, start with **Pet readiness reminders in chat**
   selected in **Settings → Alerts**. A missing pet can show a chat reminder.
   On a Hunter, an unhappy pet can also show a reminder.
2. Enter /br petchat off outside combat. Repeat the pet check. Verify that
   the pet reminders do not appear. Open the Personal checklist and verify
   that it still shows your pet status. Verify that /br pets still controls
   the group pet rows.
3. Reload the UI and verify that the reminders are still off. Enter
   /br petchat on and verify that the reminders return. Other readiness
   reminders must not change.

The Lua 5.1 fixture covers these controls and simulated events. The live
Forever check remains open until it runs in the game.
