# BuffRadar 1.29.3 — Forever Validation Boundary

Scope: the five repository-audit fixes: bounded shared assignments, settings
refreshes that preserve saved values, Lite Mode charge-watch pauses, honest
settings refusal messages, and instance-entry reminders after unsafe exits.
The group-buff threshold control now matches the accepted 2–40 range.

Forever Interface **16001**, Lua **5.1**, and settings schema **31** remain
unchanged. Native gameplay, taint, sound delivery, accessibility and measured
in-game performance are **Unverified**.

## Candidate

- **Artifact:** `BuffRadar-1.29.3-Forever.zip`, 2,650,189 bytes.
- **SHA-256:** `aa0d6de037426e45b916a7a4be1718d7c5f5ca22c43b05fc3cec74075f16debd`.
- **Source basis:** main commit `1974af9c9ff99c974be2c029c3634cab67331d82`,
  with the 1.29.3 fixes in the commit containing this record. Runtime, tests and
  packaged documentation were frozen before the checks below. Completing this
  validation record afterward changed no packaged file.

## Offline Evidence

Both complete local commands passed with process and runner exit **0**:

- Windows `tools/check.ps1`: run
  `20261204T195659817Z-64809801c4424f16a99dbe9cec02c34f`.
- POSIX `sh tools/gate.sh`: run
  `20261204T195659783Z-c9814e3e02154e2bb3a0fb1b6ca23c42`.

All stdout and stderr from both runs were reviewed. Each wrapper completed
4,048 smoke steps across seven fake-client setups, with zero errors. Real Lua
5.1 compilation passed. Real luacheck 1.2.0 reported zero warnings and zero
errors in all 32 Lua files. All five locales are complete at 1777/1777 strings;
111 saved preferences are reachable from settings. The two-client coordination
suite, 21 relog scenarios, theme preview, Actions, diagnostics and all three
quick raid-stress scheduler setups passed.

Permanent audit regressions were RED before implementation and GREEN afterward.
Seven in-memory negative controls deliberately restored the bugs; every control
failed as expected. They never changed the frozen files on disk.

Each packaging suite passed eight fixtures and skipped one symlink fixture
because Windows returned WinError 1314 (required privilege unavailable). The
existing 58/60 upvalue estimate remains advisory; actual compilation passed.

The ZIP has 42 payload files, 32 Lua TOC entries and seven bindings; simulated
startup passed. All 42 payloads match the frozen source and extracted package.
DevTools Test-WowAddon checked the actual extracted shipping TOC: Interface
16001, version 1.29.3, 32 entries, zero findings, command exit 0. That static
helper does not itself perform Lua syntax, API or runtime execution checks;
those limits remain distinct from the compiler and fake-client evidence above.
Independent review covered source, actual native-style callback arguments,
authority cleanup, capacity reservations, complete logs and package identity.

The local candidate is verified offline. GitHub PR/merged-commit CI and
re-downloaded release-asset checks are separate release gates, not claimed
complete by these local results. Earlier version checks are not proof for
this build.

## Regression Scope

- Assignment capacity, updates and removals at capacity, safe restoration of
  prior assignments, and complete refusal of an oversized imported plan.
- Saved and imported opacity/fade values, the 2–40 group threshold, real slider
  input, and nested or failed settings refreshes.
- No optional charge reads or warnings in Lite Mode, with normal watches
  restored when Lite Mode is turned off.
- Refused profile, preset and consumable changes, including settings saved by
  a newer version; ordinary successful and unchanged operations still work.
- Leaving an instance while dead, in combat or using Lite Mode, then safely
  returning; repeated events and unknown context must not create extra alerts.

## Game Check

Use the 1.29.3 section of the
[Forever release checklist](FOREVER_RELEASE_CHECKLIST.md). Record the exact ZIP
digest, client build, tester and result. No native game check is recorded here.
