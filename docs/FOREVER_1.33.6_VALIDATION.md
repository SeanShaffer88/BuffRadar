# BuffRadar 1.33.6 validation

## Candidate

- Edition: WoW: Forever, Interface 16001
- Package: `BuffRadar-1.33.6-Forever.zip`
- SHA-256: `2749d99f68eabe7c6382cd610587423d566c86949f14d63dc40f85d50af043cf`
- Size: 2,749,530 bytes
- Source commit: `2292c0059f7c2d0e071ca02362285f1cd83632fc`
- Package verifier: **PASS** — 48 files, 38 TOC entries, 7 bindings; simulated startup passed.
- Windows/POSIX package parity: **PASS** in
  [release PR CI run 51157158763](https://github.com/SeanShaffer88/BuffRadar/actions/runs/51157158763).

## Offline checks

- `sh tools/gate.sh`: **PASS**. The gate covered 4,188 fake-client steps, all
  five locale packs, secure casting and combat lockdown, Simple Mode,
  recovery paths, the 15-button pool and overflow paging.
- Luacheck 1.2.0: **PASS**, 0 warnings and 0 errors across 38 Lua files.
- Locale coverage: **PASS**, 1,877 keys in each of deDE, esES, frFR, ruRU and
  zhCN. This release adds no user-facing strings.
- `git diff --check`: **PASS**.

## In-game checks

**Unverified.** No live-client test was run. Safe casts, combat lockdown,
Simple Mode, recovery and overflow were checked only through offline harnesses.
Party, raid, battleground and post-combat behavior still need a field test.

## Change scope

Maintenance release only. No gameplay behavior or user-facing strings changed.
The release documents module ownership and the fixed 15-button viewport, and
makes existing offline coverage easier to inspect.
