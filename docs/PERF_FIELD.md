# Field performance capture (`/br perf`)

The offline gate enforces the performance budget in a fake client
(`tools/raid_stress51.py`: worst-case scan reads ≤8 auras per player, linear
from 20 to 40 players, ~0.7 ms for a 40-player scan). The in-game numbers come
from field passes. This is the expected workflow for capturing them.

## Budget (from `docs/DECISIONS.md`, 2026-11-16)

- Worst-case scan (every player missing every buff): average **≤2 ms**, worst
  **≤8 ms**, in a 40-player raid.
- Scans are event-driven and coalesced to one per 0.1 s, ticked every 0.4 s;
  no per-frame polling. Rows are pooled (15 max, overflow counted).

## Workflow for a 40-player worst case

1. Build the exact candidate ZIP (`sh tools/package.sh` or `./build.ps1`) and
   install that ZIP, not a loose source copy (see
   [FOREVER_RELEASE_CHECKLIST.md](FOREVER_RELEASE_CHECKLIST.md)).
2. Form a 40-player raid on Forever. Strip every watched buff from everyone
   (fresh logins before any buffs, or dispel) so the scan hits the worst case:
   every player missing every buff.
3. Let the addon settle for ~10 s so event-driven scans and the UI sweep run
   repeatedly, then run `/br perf` and copy the output **verbatim** into the
   release's `FOREVER_*_VALIDATION.md` next to the ZIP digest:
   - `Perf: scan · N samples · CPU average … ms · last … ms · worst … ms`
   - `Perf: UNIT_AURA payloads … · skipped by fast aura …`
   - `Perf: addon memory … KB` and the pace line (UI sweep cadence, latency).
4. Repeat once during combat if the checklist calls for it; note combat
   separately — the list freezes in combat and catches up on
   `PLAYER_REGEN_ENABLED`.
5. Compare against the budget above and against the previous release's record
   (the sequence of validation files is the trend line — one release only shows
   "within budget"). If the 40-player average is above 2 ms or the worst above
   8 ms, the release does not ship until the regression is explained or fixed.

## What the numbers mean

- `scan` covers one full roster scan (aura reads included). `prepare`,
  `import`, `debuff`, `combatDebuff` are separate buckets so optional systems
  can be charged to themselves, not to the core list.
- `skipped by fast aura` counts incremental `UNIT_AURA` payloads the fast-aura
  filter resolved without a full refresh; ANY doubt falls back to a full scan.
- Simple Mode and Performance Mode never change scan results; they hide
  surfaces and pause diagnostics, so their `/br perf` numbers should match the
  full mode's for the same roster.

Local only: nothing is sent anywhere; paste the chat output into the
validation record by hand.
