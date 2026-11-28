# Town and city pause: local validation

Candidate: local BuffRadar 1.23.0 work after rank commit `3566cbd`.
SavedVariables schema: 28. City pause remains enabled by default; town pause
is disabled by default. No game client or device was operated.

## Focused execution

From the repository root, using the verified installed Python/Lupa Lua 5.1:

```powershell
& 'C:/Users/Sean Shaffer/AppData/Local/Temp/brlua/Scripts/python.exe' -I work/town-core-focused.py
& 'C:/Users/Sean Shaffer/AppData/Local/Temp/brlua/bin/luacheck.exe' BuffRadar/BuffRadar.lua BuffRadar/Intelligence.lua BuffRadar/Slash.lua BuffRadar/SavedVariables.lua BuffRadar/Profiles.lua BuffRadar/Support.lua BuffRadar/Wizard.lua --no-color --codes
```

The focused runner selects the existing Forever modern-client setup from the
canonical smoke harness. It executes actual addon modules and both new town
regression modules; it does not change product source or replace the queue oracle.
The equivalent inline runner produced `work/town-core-green-final.log`:
508 steps, zero errors, exit 0. Real luacheck reported zero warnings and errors
across the seven changed core modules, exit 0. `git diff --check` passed, exit 0.
Advisory Lua budget: 162/200 main-chunk locals, highest function 31/60 upvalues.

RED evidence: `work/town-core-red.log` records four failures before core changes.
An isolated in-memory removal of the town pause branch failed with exit 1:
independent option/policy checks and pause lifecycle checks detected it in
`work/town-core-mutation-pause.log`. No working-tree source was mutated.
The UI worker independently checked wrong-switch removal and localized controls.

## Verified offline behavior

- All four city/town setting combinations in Razor Hill, Booty Bay, Razor Hill
  Barracks, Orgrimmar, Stormwind and Thunder Bluff; city classification takes precedence.
- Nearby wilderness remains active even while resting. Exact current names are
  required; parent outdoor regions are never inferred to be towns.
- Optional localized area-name lookup, English fallback, instance exclusion,
  missing/throwing/protected/empty context, hostile map namespaces and cyclic
  map parents; an unreadable transition does not retain a previous town.
- Defaults/migration 27 to 28 preserve city choice and rank caps. Canonical
  transactions, one undo entry, profile roundtrip, older profiles leaving the
  town option unchanged, buff-rules grouping and future-schema refusal.
- Coalesced toggle/zone refreshes, paused secure offers and exact parked owned
  macro body; quiet paused state has no continuing deadline scan chain.
- Departure while paused, fresh recipient GUIDs on resume, combat-safe location
  changes, dead-state refusal and fresh wilderness recovery after revival.
- Support exports only bounded location/policy/evidence enums, with no location
  names. Existing strict report field/type/privacy assertions include these
  exact new fields. Why-player diagnostics map the distinct town reason.
- UI integration covers independent controls, undo/refusal state, settings search,
  localized labels, controller navigation, narration and bounded Behavior layout.

## Catalog and field limits

The fixed catalog contains 22 named areas: Booty Bay, Razor Hill, Razor Hill
Barracks, Goldshire, Darkshire, Lakeshire, Sentinel Hill, Kharanos, Thelsamar,
Menethil Harbor, Brill, Dolanaar, Southshore, Tarren Mill, Sen'jin Village,
Camp Taurajo, The Crossroads, Ratchet, Astranaar, Auberdine, Gadgetzan and Everlook.

IDs and canonical names were reviewed against the primary upstream
[AzerothCore AreaTable reference](https://github.com/azerothcore/wiki/blob/master/docs/cn/areatable.md),
which describes 3.3.5a data, and the
[original AreaTable description](https://github.com/flowy/cmangosdb/wiki/AreaTable.dbc).
Razor Hill is area 362, Booty Bay area 35, and Razor Hill Barracks area 2337.
These are AreaTable IDs for optional name resolution, never UiMap IDs. Existing
city UiMap sets remain separate and retain their previous behavior, now guarded.

This is a bounded catalog, not universal settlement detection. The reviewed
reference establishes the named Razor Hill Barracks interior; it does not
establish a distinct Booty Bay inn interior. Exact Booty Bay zone/subzone names
can match, but other inn names/boundaries remain unverified. Optional API
availability, localized lookup contents and actual boundaries on Forever
Interface 16001 require a real-client field check. Mock controller/navigation,
secure hooks and macros do not prove game execution, taint safety or accessibility.

## Final integration

The controller records full gates, eight-hour stress results, independent review
and final artifact identity below. Work remains local; no publishing is implied.

### Combined Candidate Checks

- Build: process/runner exit 0, DevTools run
  `20261128T203538131Z-7f8eaad6acf249d09fb7c462a3d48e42`.
- Windows full gate: process/runner exit 0, run
  `20261128T203549990Z-f787aab2c24b44afb63b29ef322b67b7`.
- POSIX wrapper on Windows: process/runner exit 0, run
  `20261128T203549972Z-252fbf4a4ae246849c9c9931e92577e2`.
- Seven smoke configurations: 3530 steps, zero errors. Real luacheck: all
  30 files, zero warnings/errors. All five translations: 1584/1584 keys.
  The compiler passed all loaded Lua files. Limit estimates remain advisory;
  the existing Slash handler is estimated at 58/60 upvalues.
- Two-client coordination, 21 relog scenarios, theme preview, Actions,
  diagnostics, localization, quick raid stress and packaging regressions passed.
- Packaging's symlink fixture was skipped on Windows because privilege was
  unavailable (WinError 1314); no privilege changes were attempted.
- Expanded `Test-WowAddon.ps1 -InterfaceVersion 16001`: valid, version 1.23.0,
  30 load entries, no findings. Evidence: `work/rank-local/final-toc-check.json`.
  The static helper does not establish runtime API compatibility.
- `tools/checkpackage.py`: exit 0, all 40 files, 30 TOC entries and 7 bindings.

### Final Stress Replay

Run `20261128T203549981Z-6d86bf418972451c906de9d23d92eb69` exited 0 at both
process and runner levels. `work/rank-local/final-stress-long-8h.json` records
eight simulated hours in each of native, After+Ticker and After-only modes:

| Timer Adapter | Roster Cycles | Scans | Peak Live / Retained Timers | Warm Heap Growth |
| --- | ---: | ---: | ---: | ---: |
| Native | 147 | 4698 | 3 / 3 | 13.08 KiB |
| After + Ticker | 147 | 4698 | 3 / 3 | 13.14 KiB |
| After Only | 147 | 4411 | 2 / 2 | 13.18 KiB |

Heap values include the entire mock Lua client after collection; these are not
addon-only allocations, process RSS or real raid CPU measurements. Six deliberate
faults were caught: deadline, GUID, callback storm, retained growth, combat write
and recurring quiet scans. The replay executes actual addon Lua with host mocks;
native secure snippets, combat taint and actual Forever location boundaries are
Unverified. No in-game test was requested or performed.

### Local Artifact

`dist/BuffRadar-1.23.0-Forever.zip`, 2,365,890 bytes.
SHA-256: `4fc4f0db00ca2963008f16ddcb471c35c73dbd8f4ef5523174741f0a7e8b497b`.
Repeat packaging and both gates produced the same digest. This supersedes the
rank-only intermediate artifact recorded in LOCAL_RANK_SETTINGS_VALIDATION.md.

Alternate skins, the reorganized settings shell and multiple persistent windows
remain reviewed design proposals. Their selected boards and exact prompts are
under `docs/mockups/2026-11-28/`; see UI_DESIGN_CONCEPTS.md. They are not included
as implemented runtime features in this candidate.

Independent final audit approved the source, all completed gate evidence,
source-digest parity, all 40 packaged file bytes and the selected visual boards.
No merges, tags, remote pushes or releases were performed.
