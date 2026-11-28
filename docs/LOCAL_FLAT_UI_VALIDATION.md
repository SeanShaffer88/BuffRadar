# Local Flat Unit Frame Validation

November 28, 2026. Local BuffRadar 1.23.0 candidate, based on `10415d6`.
No merge, tag, release or remote push is part of this task. Rank settings,
town/city pauses and the raid-stress harness remain included.

## Scope

Flat structural styling replaces the existing main window and settings chrome.
Manual palettes, custom RGB/opacity, Auto priority and theme-preview persistence
keep their canonical owner in Window.lua. No new skin preference or schema is
introduced. Six settings pages use left navigation with the original content
width; owned dialog factories consume the shared UIStyle module. Host-owned
color pickers, keybinding windows and game tooltips retain native styling.

Main protected geometry and visual updates follow existing combat/death guards.
Style refresh does not start scans, timers, communication or background work.
Small-screen layout may hide the separate next-recipient line when it cannot fit;
the existing footer/tooltip route retains the actual cast-plan detail.

## Evidence Boundaries

The offline suites execute actual addon Lua 5.1 with mock host APIs. The visual
exporter captures source-issued frame/text/color/anchor setters and projects them
into self-contained HTML with placeholder icons and approximate fonts/geometry.
It is labeled **MOCK HOST PROJECTION — NOT NATIVE WOW RENDERING**. These projections
are review aids, not native screenshots or accessibility certification.

Native Forever rendering, secure snippets, live taint, input comfort, actual
screen fit and live raid CPU behavior remain Unverified. No game process is
operated for this task.

## Work Preservation

Concurrent packaging-plan/inspection edits in tools/package.py,
tools/checkpackage.py, tools/test_package.py and tools/README.md are outside
this UI feature. They are preserved and excluded
from the UI commits. The full gates still exercise the current tool files.
The preceding candidate and checksum were retained under work/flat-ui/baseline/.

## Completed Verification

Final focused checks, integrated gates, artifact identity and independent review
are recorded below after the implementation is frozen.

### Full Gates

All commands used the existing verified Python 3.14/Lupa 2.8 Lua 5.1 toolchain
and PowerShell 7. No dependency was installed.

| Check | Result | Exact DevTools Run |
| --- | --- | --- |
| Local ZIP build | Process/runner exit 0 | `20261128T205834897Z-76742d06c7964d9f96b9fbf2836a4d05` |
| Windows full gate | Process/runner exit 0 | `20261128T210425538Z-00ab794db616484793f1bd028604a324` |
| POSIX wrapper on Windows | Process/runner exit 0 | `20261128T210425538Z-318a677ce155430c847683598ca5fa8a` |
| Eight-hour replay, all three timer adapters plus controls | Process/runner exit 0 | `20261128T205853620Z-8461032f4c004c22a8df21ec8ea1d396` |
| Final visual export | Process/runner exit 0 | `20261128T210649510Z-ef34cbea028d43f4a5164ac16017e1c3` |

The gates report 3593 smoke steps across seven configurations, zero errors.
All 31 addon Lua files compiled; real luacheck reported zero warnings/errors.
All five translation files remain complete at 1584/1584 keys. Coordination,
21 relog scenarios, theme preview/cancel/Auto, Actions, diagnostics, localization,
quick raid stress and package regressions passed. Nine packaging tests completed;
the Windows symlink case was skipped because privilege was unavailable
(WinError 1314), without changing privileges.

Window remains at an advisory 192/200 chunk locals and 28/60 function upvalues;
UIStyle uses 18/200 and 9/60. The existing Slash handler's 58/60 estimate remains
advisory. Actual Lua compilation determines acceptance.

The first full run exposed a new test's assumption that the optional Forever
footer-preview widget existed in legacy fixtures. The test-only correction
retains shared status/height assertions in every configuration, with only the
optional widget interaction conditional. Targeted legacy/Forever runs passed
28/34 steps respectively, then both complete gates were rerun successfully.
The runtime/package bytes did not change for that correction.

### Focused Regression Evidence

`work/flat-window-green-final.log` records 517/0 in the focused Forever run.
`work/flat-window-mutation-actual-paint.log` records an intentional exit 1 after
disabling real surface paint while leaving metadata present. The host-facing
paint and existing palette checks caught it. UI selected-navigation mutation
likewise failed as intended (`work/flat-settings-mutation.txt`).

Checks cover actual native/fallback WHITE8X8 surface and 1-unit edge calls,
font selection, usable 22-by-22 fallback Close, checked markers, palette-driven
selection contrast and non-color selection marker, unchanged secure cast
attributes, no scan/aura/timer/cast work from style refresh, exact main custom
RGB/opacity/border, independently opaque settings, preview/swatch ownership,
combat deferral, pooled rows and small-screen next-status recovery. Settings
checks cover all six routes, search, keyboard/controller/narration, Simple Mode,
modal return, rank controls, locale labels and bounded repeat opening.

Explicit factory registrations cover Config and its nested panels, Daily,
Workflow, Wizard, Support, Views, Supplies, Extras and Recaps. Detailed local
inventory: `work/flat-ui/settings-factory-coverage.md`.

### Long Replay

Each adapter completed 28,800 simulated seconds and 147 roster cycles. Native
and After+Ticker recorded 4698 scans; After-only recorded 4411. Peak live/retained
timers were 3/3, 3/3 and 2/2. Warm whole-Lua-client heap growth after collection
was 13.08, 13.08 and 13.12 KiB respectively. These values include the fixture;
they are not addon-only memory, RSS or native CPU measurements.

All six deliberate faults were caught: aura deadline, GUID safety, callback
storm, retained growth, protected combat write and unwanted quiet scans.
Evidence: `work/flat-ui/final-stress.json`. Loaded source-text hashes match the
current runtime; package verification separately checks raw file bytes.

### Visual Review Artifacts

`work/flat-ui/visuals/index.html` and `snapshot.json` contain 11 actual-source
mock projections: main, six settings pages, Spell Ranks, German Behavior, combat
and empty. The fixture explicitly defines a coherent 1100-by-900 viewport.
Draw-layer/sublevel ordering and primitive text capture avoid misleading opaque
overlays or table-valued text. No runtime positions are changed by the exporter.

Selected PNGs are `main-window.png`, `settings-window.png`, `settings-alerts.png`,
`settings-buffs.png`, `settings-behavior.png`, `settings-profiles.png`,
`settings-readiness.png`, `settings-ranks.png`, `settings-behavior-deDE.png`,
`main-combat.png`, and `main-empty.png` in that directory. All Chrome capture
process/runner exits were 0; `capture-runs.json` identifies the initial batch.
The final empty PNG supersedes its batch entry, run
`20261128T210650072Z-9f66d53f09224b4c852788b90f361c77`, also exit 0.
The empty fixture asserts zero real queue entries and nil next-cast entry.

Old `scene-01.png`, `settings-look.png` and `main-layer-order.png` are intermediate
captures, not selected final evidence. Native secure state-driver snippets are
not executed by this host; frozen combat rows do not establish castability.
Clipping, line breaks, media, fonts and native accessibility remain unverified.

### Final Local Package

`dist/BuffRadar-1.23.0-Forever.zip`, 2,374,512 bytes, 41 files, 31 TOC entries,
seven bindings. SHA-256:
`0c9d32747d9a6f15fa54b0c07f1aa4e0bdc7e1aa56618571b9df0bf797fec962`.
Both gate wrappers reproduce this digest. The package checker confirms source
parity and simulated startup; `work/flat-ui/package-check.json` records both.
Expanded Test-WowAddon with Interface 16001 is valid with zero findings
(`work/flat-ui/toc-check.json`); its static result does not establish live APIs.

Independent final review approved the frozen runtime, test correction, completed
gates, source identities, all 41 package bytes and all 11 selected projections.
No remaining offline blocker was found. No merge, tag, remote push or release
was performed.
