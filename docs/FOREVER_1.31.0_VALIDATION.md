# BuffRadar 1.31.0 — Forever Validation Boundary

Scope: one-click simple look — `/br part all off|on` switches every optional
window part at once, with matching **Simple look** / **Show all window parts**
buttons in the Window settings' "Show on window" section — plus client-profile
coverage: the offline gate's fake client now reports WoW Forever 1.60.1 build
71309 (Interface 16001) and a smoke step asserts that profile is detected as
supported.

Forever Interface **16001** and Lua **5.1** remain unchanged. The saved-variables
schema is still **32** (no format change; the feature reuses existing
preferences).

**Verified in game** on WoW: Forever client 1.60.1 build 71309 by the maintainer,
2026-12-05, against the released `v1.31.0` ZIP below. Taint, sound delivery,
accessibility and measured in-game performance were not separately benchmarked.

## Candidate

- **Artifact:** `BuffRadar-1.31.0-Forever.zip`, 2,715,269 bytes.
- **SHA-256:** `cfb35617c335bb360f84b4781547edc5d2607df9b8145509afb118111e87ff2e`.
- **Source basis:** main commit with the 1.31.0 changelog (this record) — the
  packaged source is the merged PR #99 tree plus the changelog wording.

## Offline Evidence

- `sh tools/gate.sh` passed: luacheck51, lualimits, localecheck
  (deDE/esES/frFR/ruRU/zhCN all OK, 1827/1827 strings), localization
  callsites/flows, settings coverage, patterncheck, smoke with 0 errors across
  all 7 client setups, coordination, offline relog, theme preview, actions
  search, BG/blessing diagnostics, raid stress, packaging regressions.
- `python -I tools/checkpackage.py dist/BuffRadar-1.31.0-Forever.zip .` passed:
  42 files, 32 TOC entries, 7 bindings; simulated startup passed.
- Real luacheck 1.2.0 and the Windows parity digest run in CI.
