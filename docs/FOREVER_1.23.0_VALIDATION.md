# Forever 1.23.0 release preparation

This record covers local preparation of BuffRadar 1.23.0 for WoW: Forever,
Interface 16001. It does not claim publication or an in-game field pass.
**In-game verification for this version: NOT RUN.**

## Source and artifact

The release branch starts at origin/main `423b93b`, including the merged package
inspection changes. Six reviewed local feature commits were cherry-picked:
`b863dc7`, `3566cbd`, `4b60c7f`, `10415d6`, `0bb0b22`, and `cb14e9e`.
Release preparation changes documentation only; addon code and saved settings
formats remain identical to that tested feature tree.

The Windows `build.ps1 --tag v1.23.0` and POSIX
`sh tools/package.sh --tag v1.23.0` entry points both exited 0 and produced:

- `BuffRadar-1.23.0-Forever.zip`
- SHA-256: `70f5ebd3705f6f186d55127c0500bb85965022fd965aee6476cdc65d43621cf6`
- 41 files, 31 Lua entries in the TOC, and 7 bindings.

Every archived file was compared with the corresponding raw Git blob. All
31 Lua files, XML, media, license and TOC also match the installed candidate
ZIP (`0c9d32747d9a6f15fa54b0c07f1aa4e0bdc7e1aa56618571b9df0bf797fec962`)
byte for byte. Only the four shipping Markdown documents changed. The original
candidate ZIP and unrelated working-copy tool edits were preserved.

An intermediate documentation ZIP had SHA-256
`e64efe1ecfccbdef8a868816fdb7016cacf92e23234704b29d6b2f6f28e26c1f`.
It was replaced after independent review narrowed a rank-display claim. The
final ZIP above describes the next player and buff without promising a displayed
rank in every cast mode.

## Offline verification

The real configured toolchain was Python with Lupa 2.8 / Lua 5.1 and luacheck
1.2.0. Both suites exercised all seven mock-client configurations: declared
Retail files, modern and delayed timers, missing templates, both Forever
configurations, and German localization. The smoke totals were 511, 512, 512,
512, 517, 517 and 512 steps, with zero errors. Lua lint reported zero warnings
and zero errors in 31 files.

- Full POSIX gate: exit 0; DevTools run
  `20261128T212952887Z-9a530968c8b34842b104daa5be0bc05d`.
- Full Windows gate: exit 0; DevTools run
  `20261128T213207943Z-ae3ce18ba2cb46c68f962c9298fd70f0`.
- Final archive verification and simulated startup: exit 0; DevTools run
  `20261128T213345568Z-ac6177ded30f431b85e685fdf33610f0` (artifact hash recorded).
- Quick raid stress: all three scheduler profiles passed in both gates.
- Package regression suite: 9 tests, no failures; the symlink case was explicitly
  skipped because this Windows account could not create symbolic links.

The first Windows run passed its runtime checks but rejected the intermediate
ZIP after the reviewed changelog correction. The ZIP was rebuilt and the full
Windows gate was rerun with shipping inputs frozen. Its earlier log is retained
as `20261128T213011902Z-7e97bb8b3e6f489d937cddfb99beb7a3`.
An initial runner setup attempt also recorded an unavailable guessed PowerShell
path; the rerun used the actual installed `pwsh` executable.

Previous detailed feature evidence remains in the raid stress, rank settings,
town/city pause and Flat UI validation records. Simulated clients do not prove
live game taint behavior, real rendering, native input or long-session memory.
The last recorded field pass remains the historical 1.20.2 result in TESTING.md.
