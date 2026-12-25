# BuffRadar — Project Rules

Prompt in force: The Elite Software Master Prompt v1.1 · Annexes: A5 (games, mods
and addons), B (orchestration, adapted — Storytold Tier 2 WoW Lua), C (SEAN annex),
D (no AI features)

Purpose in one line: a click-to-buff list addon for World of Warcraft — it shows
every nearby player who is missing one of your buffs; click a name (or press one
key) to buff them.

Frozen foundation: both editions share the Lua source under `BuffRadar/`.
Their `.toc` files declare load order; do not use `require` or add globals for
module communication. `Forever.lua` identifies the shipping edition, `Data.lua` checks the client
and initializes the addon namespace, and `SavedVariables.lua`
owns the schema and publishes the live DB. The core is split into focused
modules loaded right after `BuffRadar.lua`: `Spellbook.lua` (known buffs,
ranks, blessings, assignments), `Scan.lua` (roster scan, ignore list),
`Casting.lua` (cast decisions, secure click path), `Events.lua` (coalesced
refresh driver) and `Macro.lua` (keybinds, managed macro). `BuffRadar.lua`
owns the shared state tables and publishes the addon-private `X.Core`
interface; each module aliases what it needs at load and publishes its own
entry points there. `Window.lua` owns the fixed secure row pool, cast
bindings, viewport and frame lifecycle. Its TOC-loaded companions own saved
window/panel positions (`WindowPosition.lua`), theme resolution and preview
state (`WindowTheme.lua`), row visuals and tooltips (`WindowRows.lua`), and
coverage summaries (`WindowCoverage.lua`). They take the relevant widgets
from the frame owner; they do not allocate another secure pool or own cast
bindings. `Minimap.lua` owns its frame and caches. `Config.lua` owns the
settings shell and publishes widget helpers on `X.CfgUI` for `Assignments.lua`.
Keep implementation state local and share entry points through the addon table.
`BuffRadarAPI` is a versioned, read-only external interface, not a module bridge.
Every feature is reachable through `/br` as well as through its settings control
where it has one. SavedVariables are versioned (`dbVersion`, currently 34) with
migration smoke fixtures; keep those fixtures in sync with format changes.
Never overwrite a newer schema with an older addon. Bound saved collections
at their writers as well as at load, and preserve over-limit user profiles
and permanent ignores for explicit recovery.

Build: none (interpreted Lua 5.1).
Full gate (all of it, every time, output read): `sh tools/gate.sh` runs the Lua
5.1 compiler, advisory limit estimates, locale and pattern checks, seven
fake-client smoke setups using the two TOCs, two-client coordination, and
packaging regressions.
`sh tools/install-hooks.sh` installs the pre-push gate. Also run real luacheck
1.2.0 on all addon Lua files (0 warnings / 0 errors); `tools/check.ps1` runs the
checks on Windows. Add trial steps for every feature in the setups it applies to.

Budgets: scanning is event-driven plus a throttled ticker; no per-frame
polling. The Lua 5.1 compiler enforces 200 active locals per function or chunk
and 60 upvalues per function. Check headroom with `tools/lualimits.py` when
adding file-scope state; keep state in its owning module rather than moving it
into the shared `X` table to work around the limits.

Coverage floors: every user-visible capability has smoke evidence before it is
called done; in-game behaviour is labelled **Unverified** until SEAN's field test
proves it (evidence labels: Verified / Partially Verified / Unverified).

Special rules for this project:
- Manual Forever release validation: use `docs/FOREVER_RELEASE_CHECKLIST.md`
  and record the exact candidate ZIP digest, Windows parity result and game
  build. An offline pass is not a Forever field pass.
- Secure action buttons: `HookScript` / `WrapScript` only — **never**
  `SetScript("OnClick")` on a secure button.
- **CI runs the gate** (`.github/workflows/ci.yml`) on main pushes and PRs.
  The Windows and POSIX wrappers call `tools/package.py`; CI compares their
  digests. Real luacheck 1.2.0 runs in CI (the `luacheck` job) and locally via
  `tools/check.ps1` on Windows.
- **Publishing:** keep the Retail docs frozen at 1.7.0; only the Forever ZIP
  ships. Verify the release source against the tested tree. `release.yml` runs
  on a `v*` tag matching the Forever TOC: real luacheck 1.2.0 must pass first,
  then the full gate (`tools/gate.sh`) and the packager run, the ZIP and
  `SHA256SUMS.txt` are published, and the downloaded assets are checked against
  the packaged bytes. Do not treat a successful upload as a verified release.
- The German locale stays complete — `tools/localecheck.py` enforces it; new
  user-facing list tags need an `L[...]` entry and a deDE translation.
- Licence is GPLv3 (upstream author Malikor). The SEAN-annex MIT default does
  not override a fork's licence.
- Repo About description and topics are refreshed after every release.
- Public documentation never names or compares other addons.

Known limitations live in each edition's `FEATURES.md` (Verification status) and
`docs/PARITY.md` (Gap column). Decision log: `docs/DECISIONS.md`.
Quality scorecard: `QUALITY.md`.

<!-- toolbox-contract:begin -->
## Toolbox handoff

Use the [shared Toolbox guide](https://github.com/SeanShaffer88/aitools/blob/main/docs/LOCAL-TOOLBOX.md) before planning a build, test, package check, or release check. Use the project's own instructions and pinned tool versions first.

- On a configured Windows workbench, run the local Toolbox status check and use the relevant Headroom preflight before a large job. For GateRunner, preview the project gate, review its commands and checkout, then run the reviewed gate. Without the workbench, use the same repository-native commands and report which Toolbox checks were not run.
- Delegate only named, reviewed checks. Pass the checkout and revision, the files or fixture, the expected result, and the evidence to return. Use Toolbox handoff for supported offline evidence checks. Do not give another worker release, publish, credential, or cleanup authority through a handoff.
- Reuse PublishPilot for release-file verification, PortableProfiles for portable launcher checks, and the project's documented tools for native tests. A helper result is evidence for that check only; it cannot waive any required project or release gate.
<!-- toolbox-contract:end -->
