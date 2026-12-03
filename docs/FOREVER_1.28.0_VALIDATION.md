# BuffRadar 1.28.0 — Forever validation boundary

Scope: two merged feature sets plus a maintenance change.

- **#90:** urgent sort, the plan coverage summary in Review Changes,
  Generate Plan, `/br plan text`, the Alt-right-click "why" tooltip, the
  *buffed you recently* row mark and the first-cast onboarding prompt.
- **#91:** minimal grid polish for a player request. Minimal chrome hides the
  resize corners, width handle and close button. The minimal portrait grid
  sizes itself to its icons. `gridAlign` sets the side it grows from, and
  `maxShown` caps how many players show.
- **#92:** block-scoped helper clusters take `Window.lua`'s main chunk from
  the 200-local ceiling to 187, with no behavior change.

Settings schema 30 adds `maxShown` and `gridAlign`, and Interface 16001 is
unchanged. Evidence is from the offline fake-client gate and the package
checks below. **Nothing here is a live-client result.**

## Candidate

- **Artifact:** `BuffRadar-1.28.0-Forever.zip`, 2,549,924 bytes.
- **SHA-256:** `5f079fe97f9679b3116459f7a9596004e6a6d902544e15e54feaaf537e8f74a2`
- **Built from:** an LF `git archive` export of the release commit, so the
  bytes match what CI packages.
- **Package check:** 42 files, 32 TOC entries, 7 bindings, and simulated
  startup passed.

## Offline evidence

- `sh tools/gate.sh` passed on Windows 11 (Python 3.14, lupa): 3,887 smoke
  steps with 0 errors across the seven fake-client setups, plus coordination,
  relog, theme, Actions, diagnostics, raid-stress and packaging tests.
- Real luacheck 1.2.0 reported 0 warnings and 0 errors in 32 files.
- Pull-request CI passed for #90, #91 and #92: the gate, luacheck and the
  Windows/POSIX package-digest comparison.

## Not verified

Every feature above is **Unverified** in the native client. Use the 1.28.0
section of [`FOREVER_RELEASE_CHECKLIST.md`](FOREVER_RELEASE_CHECKLIST.md),
and record the client build and the ZIP digest above with the results.
