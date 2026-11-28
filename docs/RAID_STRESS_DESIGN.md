# Offline raid stress harness

Design baseline: main `ca27246`, BuffRadar 1.22.0. Authorized scope is local
harness/regression development and the reviewed selection fix below: no unrelated
product changes, dependency installation,
merge, tag, release, game process or device operation.

## Ownership and adapter boundary

Implementer owns `tools/raid_stress51.py` and narrowly necessary backward-compatible
fixture interfaces in `tools/coordination51.py`. Controller owns gate wiring and
user documentation. Architect owns this design; independent auditor checks the
final harness and measured outputs. Preserve concurrent and untracked work.

Use installed `lupa.lua51` and actual shared modules selected by the Forever TOC
through canonical `coordination51.forever_sources`. Assert Lua `_VERSION` is 5.1
and record the TOC Interface/version and source digests. Fail on missing runtime
or source rather than silently skipping profiles or using another Lua version.

Reuse `coordination51.Client` for environment/module loading: add optional pre-load
setup and read-only access to its environment/namespace if required, preserving
all default coordinator behavior. Setup must run before any addon module caches
native APIs. Do not copy or string-replace the large CLIENT factory or duplicate
TOC parsing. Existing `api.advance`/`drainTimers` is unsuitable: it jumps directly
to the final clock and has no chronological ticker simulation. Stress supplies
its own injected scheduler and raid API tables; it does not call that advance.
All ordinary addon events fan out to registered frames, not only the core driver.

Existing smoke budget at `smoke51.py`'s worst-case 40-player step remains intact.
This adds sustained-state/work-count evidence rather than replacing it or claiming
the fake client predicts game CPU, taint, hardware, frame rate or real memory.

### Reviewed Local Selection Fix

The harness found that an empty queue retained `X.selectedGuid`. If that player
later returned, Cast Next could revive the old selection instead of choosing the
first eligible recipient. Casting was correctly disarmed while the queue was
empty; this is not evidence of casting on a different identity.

After an isolated source-copy proof passed all profiles and failure controls,
the controller approved clearing the selection when the completed queue has
zero entries. This one-line local fix and its strict regression are the sole
product exception in this phase. No release or remote Git action is authorized.

## CLI and workload

Standalone entry point: `python -I tools/raid_stress51.py --profile quick`.
Also support explicit `--profile long --hours 8 --seed 1128 --json PATH`, an
explicit scheduler-profile selection, and `--self-test` negative controls.
Validate finite positive bounded duration (at most 48 simulated hours) and seed;
print effective parameters before work. Eight hours means simulated game time,
not eight wall-clock hours. Quick exercises all required cases in each scheduler
profile, targeting at most 15 simulated minutes/profile and a practical CI runtime
measured before gate inclusion. Long runs the same core cycles for eight hours
by default. No sleeps, external services or fake PASS for unrun branches.

Maintain 40 raid identities (player aliases one raid token, never a 41st group
member) plus a bounded 8-16 nameplate token pool. Periodically swap members,
reuse token names for new GUIDs, duplicate a raid GUID on a plate, remove/add
plates, change target/mouseover aliases, and exercise selection and folded view.
Use a specified deterministic PRNG/seed and stable ordering, independent of Lua
table iteration. Mix bounded aura bursts, roster changes, quiet expiry windows,
combat/death intervals, revival, cooldown readiness transitions, and cast attempts.
Every required scenario runs in quick too; randomization supplements coverage.

Auras are keyed by GUID and spell/family and store absolute expiry times.
Reads return the stored expiry, not `now + duration`. Expired records become
absent. Include long (>300-second) coverage, per-buff rebuff overrides, longer
equivalent families, permanent timers and unknown/protected/throwing reads.
Expected coverage and eligibility use independently declared scenario facts,
not addon queue APIs as their own oracle. Quiet boundary tests emit no incidental
UNIT_AURA/cooldown/roster events that could conceal a missed scheduled refresh.

## Chronological fake clock

Implement three explicit profiles before source load:

1. Cancellable NewTimer, After and repeating NewTicker.
2. After plus repeating NewTicker, no NewTimer.
3. After only, neither NewTimer nor NewTicker.

Represent callbacks with due time and stable insertion sequence. Advance to the
earliest due item or next scenario event, set GetTime to that timestamp, execute,
and continue until the requested endpoint. Reschedule tickers from their previous
due time (no drift); cancellation prevents subsequent executions. Never execute
future callbacks at a jumped final clock, flush all timers immediately, or silently
drop pending callbacks to pass a bound. Same-time ordering is documented and
stable; retain a bounded failure trace. Report early/stale-callback injections
separately from natural scheduler execution and prove they cannot scan or arm
an obsolete recipient. Keep timer queue bookkeeping compact, including tombstones.

Provisional hard safeguards, adjustable only with a documented specific reason:
at most 256 callback executions at one fake timestamp, 4096 within one simulated
second, 128 pending live callback/ticker items, and an overall limit derived from
declared workload cycles plus expected maintenance ticks. Exceeding a limit fails
with phase/time/counters; it is not resolved by truncation. Exclude cancelled items
from live counts but measure retained queue entries separately. Assert no growth
trend in identical settled windows and no continued scan chain once a deadline
has passed. Count scans from real `X.timings.scan.n`, aura reads at API adapters,
secure writes at the frame boundary, callbacks, scheduled/cancelled/pending items,
and faults. Quiet-covered windows must have no recurring full aura scans after
initial cooldown readiness settles, except declared real deadline boundaries.

## Cast and lifecycle safety

Exercise actual addon registration/PreClick/PostClick intent and cast event paths,
using declared native adapter contracts. Before dispatch, independently compare
the bound GUID, actual token GUID, recipient and known eligible spell/rank against
the scenario's expected action. Reuse a token between render and click and assert
disarming or refusal; selection and next-cast cannot transfer an old intent to
the new player. Include duplicate GUID deduplication and selected-player departure.

Combat/death phases assert no new cast/secure arming or protected attribute rewrite
from timer/event work; distinguish ordinary observation from allowed cleanup and
mock native guard behavior. Resume must rebuild against current identities. Capture
exactly which secure write methods are instrumented. The wowstub does not execute
secure snippets: do not treat hooks that merely return as proof of game execution.

For the owned flattened bar macro, assert parked state/body and identity-changing
event invalidation. Never claim the harness simulates the game's /targetexact
resolution or executes a secure macro. Clearly mark those field-only limits.
Assert unsolicited scans/timers cannot increment attributable cast-success serials.

## Memory and reproducibility evidence

At repeated identical quiescent checkpoints, restore the same roster cardinality,
expire transient scenario data and drain only currently due work; future ticker
and deadline items remain present. Bound/clear harness-owned trace, messages and
scenario arrays rather than retaining all eight hours. Collect garbage twice and
record Lua heap KB plus cardinalities of known addon/scheduler collections.
Separate startup warmup from at least four comparable plateau samples. Initial
provisional acceptance: final settled Lua heap no more than 256 KiB or 10% above
the first post-warmup checkpoint (whichever allows more), and no monotonic
per-cycle retained-state growth in bounded collections. Explain baseline variance
and inspect violations; do not raise limits solely to conceal a failing run.
This is whole fake-client retained heap, including fixture overhead. It is not
allocation rate, per-feature addon memory, process RSS or in-game leak proof.

Write versioned result JSON even on failure: seed/profile, simulated duration,
runtime/source identities, scenario coverage, event/scan/read/write/timer counts,
queue peaks, plateau samples, invariant results and bounded failure trace. Include
actual wall-clock duration as descriptive evidence only. Derive a deterministic
digest from ordered scenario outcomes/counters, excluding time measurements,
heap samples, absolute paths and stack addresses. Two same-seed quick runs must
have matching deterministic projections; a different seed must alter the workload.

## Assertion canaries and acceptance

Before final verification, prove meaningful failures using isolated, explicitly
named negative controls: disable deadline dispatch (quiet threshold assertion),
bypass stale-recipient rejection (GUID safety assertion), inject a self-requeueing
zero-delay callback (storm assertion), and retain a known bounded-per-cycle block
(heap/cardinality growth assertion). Run against in-memory source copies or a
temporary copy; never edit the working product tree. Each canary must fail with
the expected invariant category, not merely any exception. Baseline must pass.
No weakened oracle or forced manual refresh may conceal a genuine product defect.

Acceptance sequence: focused harness self-tests and red controls; quick all-profile
run twice; one seeded eight-hour all-profile long run; independent artifact review;
full existing offline gate after fixture interfaces/gate wiring change. Record
commands, exit codes and exact output paths. Stop and report any real product bug
for a separately authorized source fix. Finish local only and preserve field-only
limits in user-facing results.
