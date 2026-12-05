# BuffRadar 1.30.0 — Forever Validation Boundary

Scope: the six row- and tooltip-level conveniences: buff locks (`/br hold` /
`/br unhold`), the show-everyone diagnostic rows (`/br everyone`), consumable
strictness (`/br strict context|always|lenient`), Ctrl+right-click assist on a
row, caster attribution in row tooltips (`tooltipCasters`), and the single-buff
ask (`/br ask <buff>`, Shift-click a buff-strip icon). The slash handler now
explains a settings refusal during combat instead of failing silently.

All six stay strictly advisory: locks and greyed rows change only what the list
says, assist is the game's own `/assist`, and the ask sends nothing without an
explicit confirm.

Forever Interface **16001** and Lua **5.1** remain unchanged. The saved-variables
schema is now **32** (per-player buff locks added; earlier saves load unchanged).
Native gameplay, taint, sound delivery, accessibility and measured in-game
performance are **Unverified**.

## Candidate

- **Artifact:** `BuffRadar-1.30.0-Forever.zip`, 2,708,092 bytes.
- **SHA-256:** `e55e76a6ef3f81550c540ca58d7b6c51b696d980cc8ac8778d8e23378da5b3c5`.
- **Source basis:** main commit `02dd1e931bb443c4c1d12d9452be14fc9aa17fb8`
  (the 1.30.0 feature merge). Runtime, tests and packaged documentation were
  frozen before the checks below. Completing this validation record afterward
  changed no packaged file.

## Offline Evidence

The complete local gate passed with process and runner exit **0**
(`sh tools/gate.sh`, POSIX, with the gate's Python environment and real
luacheck 1.2.0 available). All stdout and stderr were reviewed.

The wrapper completed 4,055 smoke steps across seven fake-client setups
(577–583 steps each), with zero errors. Real Lua 5.1 compilation passed. Real
luacheck 1.2.0 reported zero warnings and zero errors in all 32 Lua files. All
five locales are complete at 1820/1820 strings; 114 saved preferences are
reachable from the settings window (up from 111: buff-lock, show-everyone,
consumable-strictness and caster-attribution controls added). The two-client
coordination suite, 21 relog scenarios, theme preview, Actions, diagnostics and
all three quick raid-stress scheduler setups passed.

The packaged fixture check (`tools/checkpackage.py`) passed on the exact
candidate: 42 payload files, 32 Lua TOC entries and seven bindings; simulated
startup passed. All payload files match the frozen source. The same three CI
checks passed on the merged commit (gate 3m47s, luacheck 15s,
windows-package 22s; run `47505381585` on PR #98).

The trial for consumable strictness verifies combat behavior at the gate
function because lockdown freezes rendering entirely; rendered coverage
behavior is verified out of lockdown, the state in which the line keeps
updating during a fight in the real client.

The local candidate is verified offline. Re-downloaded release-asset checks and
the native game check are separate release gates, not claimed complete by these
local results. Earlier version checks are not proof for this build.

## Regression Scope

- Buff locks persist per player across sessions, respect the stored-map limits,
  and release cleanly with `/br unhold` (all locks or one buff). A held row
  stays advisory: it changes the list only, never a cast.
- Show-everyone rows stay greyed, sink to the end, and are never castable;
  dead, offline and out-of-range reasons name themselves on the tooltip; pooled
  entries never carry the mark into a later scan.
- Strictness changes only what the reminders say: the scan keeps tallying
  consumables in every mode, and the gate is true in raids, combat and pull
  timers for "context", always true for "always", never true for "lenient".
- Assist targets exactly the clicked player through the game's own `/assist`
  and performs no cast, queue or macro write; secure-button rules untouched.
- Caster attribution is read-only on hover, keeps no state, and never blocks
  the scan path when the client refuses the read.
- The ask lists exactly the players missing the chosen buff, needs a confirm
  in a bounded window, and reuses the existing asked-tag and requests-view
  paths. A combat-blocked `/br strict` reports the refusal instead of
  pretending to succeed.
- Click-to-buff targets remain correct and combat still disarms casting.

## Game Check

Use the 1.30.0 section of the
[Forever release checklist](FOREVER_RELEASE_CHECKLIST.md). Record the exact ZIP
digest, client build, tester and result. No native game check is recorded here.
