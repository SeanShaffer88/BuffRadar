# Local Raid Stress Validation

November 28, 2026. Local work based on BuffRadar 1.22.0, main `ca27246`.
No remote branch, PR, merge, tag or release was created.

## Coverage and Results

`tools/raid_stress51.py` loads the actual Forever TOC under Lua 5.1 through
the existing Client loader, with a pre-load chronological timer/raid adapter.
Forty raid members and nameplate aliases undergo seeded identity changes,
absolute aura expiry, quiet rebuff/forecast/retry deadlines, cooldown events,
selection changes, mock cast delivery, combat/death and recovery.

Three timer profiles each completed exactly eight simulated hours and 147
cycles. This is 24 simulated hours, not wall-clock sleeping.

| Timer Profile | Scans | Callbacks | Peak Live / Retained Timers |
| --- | ---: | ---: | ---: |
| NewTimer + NewTicker + After | 4,698 | 25,223 | 3 / 3 |
| After + NewTicker | 4,698 | 25,223 | 3 / 3 |
| After Only | 4,411 | 21,022 | 2 / 2 |

Whole fake-client Lua heap grew about 13.1–13.2 KiB from post-warmup baseline
to the final equivalent settled checkpoint. Timer, fixture and sampled addon
collection bounds passed. These are retained-Lua-heap measurements including
fixture overhead; not allocation rate, process RSS or live-game memory proof.

Two seed-1128 quick runs have identical deterministic projections; seed 1129
changes the workload and selected recipient. Six deliberate faults were caught
in the expected categories: disabled deadline dispatch, stale GUID rejection,
zero-delay callback storm, retained-state growth, forbidden combat writes and
unwanted recurring real scans. Independent quick/control verification exited 0.

The initial scan measurements were rejected because the fixture lacked a numeric
profiling clock. That was corrected and startup scan-counter advancement is now
asserted. All accepted measurements above were rerun with nonzero real counters.
Hashes identify decoded loaded UTF-8 source text, not raw Git/package blobs.

## Product Defect Found Locally

An empty queue retained its previous selected GUID. If that player returned,
the old selection could override the normal first eligible recipient. Casting
was correctly disarmed while empty; no different-identity cast was established.
The local one-line fix clears selection when the completed queue is empty.
Removing it independently reproduces the named selection failure.

This is the only runtime change in the harness phase. Versions, schemas and
published assets remain unchanged. The later rank-settings work is separate.

## Exact Evidence

Files under `C:/Users/Sean Shaffer/Repo/BuffRadar/work/raid-stress/`:

- `quick-final1.json`, `quick-final2.json`, `quick-seed1129.json`
- `long-8h-final.json`
- `auditor-quick-selftest.json`
- `candidate-proof.py`, `candidate-proof.json`, `proposed-empty-selection.patch`
- `regression-source-manifest.json` and the isolated `regression-source/` tree

Focused, long and independent verification commands exited 0. Both complete
regression gates also returned native process and DevTools runner exit 0:

- Windows: `C:/Users/Sean Shaffer/Repo/DevTools/runs/20261128T200827771Z-fbdc4a5cc73c4fb09ea3f5ab958f1966`
- POSIX: `C:/Users/Sean Shaffer/Repo/DevTools/runs/20261128T200827770Z-53347c5c0c4e4b24ac1800640f2702df`

The full gates ran on an isolated byte-for-byte source snapshot to avoid
overwriting the published root ZIP. Independent review checked 44 relevant
runtime/harness/fixture/gate files against the snapshot manifest. Lua compile,
Luacheck, smoke, coordination, relog, themes, Actions, diagnostics and package
checks passed. Windows skipped the symlink fixture due to missing privilege.

Snapshot package build exited 0 at DevTools run
`20261128T200815152Z-85ec7658e8724c0c8e54792e2ffb1b25`. Its local-only ZIP is
`work/raid-stress/regression-source/dist/BuffRadar-1.22.0-Forever.zip`, SHA-256
`15cb17ea471ae72028d878903290b5be83191cceab46e46e2b49abbfb11633e5`.
It is not the published 1.22.0 artifact and is not a new release.

No game process, device, external service or dependency installation was used.
Mocks do not execute secure snippets or native macro targeting and do not
certify taint, native UI, hardware or real raid CPU cost.
