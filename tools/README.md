# BuffRadar checks

Automated checks to run before building a release. They don't replace testing
in the game, but they catch the mistakes that are easiest to ship by accident —
including the one where WoW silently refuses to load the whole addon.

## Run them

On Windows, open **PowerShell 7** in the project folder (the one holding
`BuffRadar\` and `build.ps1`). In File Explorer, open that folder and type
`pwsh` into the address bar. Install Python 3.10 or newer first if `py -3 --version`
doesn't find it. Follow the one-time setup below, then run:

```powershell
.\tools\check.ps1
```

If you already have a BuffRadar tools folder, pass it with
`-ToolsDir 'C:\path\to\brlua'`. From a Unix shell with Python 3 and Lupa
available, use `sh tools/gate.sh` to run the same gate used by GitHub CI.

The checker exits nonzero on failure. A compiler failure stops the run before
smoke. Run Luacheck 1.2.0 separately from the POSIX gate.

## Build and verify the ZIP

Use `.\build.ps1` from PowerShell or `sh tools/package.sh` from POSIX. Both
call `tools/package.py`, write a deterministic ZIP and checksum to `dist/`,
and accept `--tag vX.Y.Z` to require an exact TOC match. Build before running
`check.ps1` again to include the current ZIP in its checks, or verify directly
with the Python environment that has Lupa installed:

```sh
python -I tools/checkpackage.py dist/BuffRadar-X.Y.Z-Forever.zip .
```

Replace `X.Y.Z` with the TOC version. The final `.` checks ZIP inventory and
bytes against the current source, including the adjacent `SHA256SUMS.txt`.
CI builds on Windows and POSIX and compares SHA-256 digests. Build twice
before freezing a candidate, and use that exact ZIP for the field checklist.

To run only the two-client Caster Coordination harness with the checker’s
Python environment, use:

```powershell
& 'C:\path\to\brlua\Scripts\python.exe' -I tools/coordination51.py tools/wowstub.lua BuffRadar/BuffRadar.lua
```

Run only the offline relog checks with the same Python environment:

```powershell
& 'C:\path\to\brlua\Scripts\python.exe' -I tools/relog51.py tools/wowstub.lua BuffRadar/BuffRadar.lua
```

This starts separate Lua clients. Only plain saved settings, native macro slots,
bindings, and action-bar references cross the restart boundary. Frames, queues,
timers, and addon closures are recreated. The checks cover graceful logout and
abrupt restart, macro newline handling, changed recipients, bindings, empty
queues, and Auto theme resolution against the new client's loaded addons.

## Offline Raid Stress

The quick raid replay runs in both gates. To run it separately with the existing
Python environment that has Lupa installed:

```powershell
& 'C:\path\to\brlua\Scripts\python.exe' -I tools/raid_stress51.py --profile quick --scheduler all --json work/raid-stress/quick.json
& 'C:\path\to\brlua\Scripts\python.exe' -I tools/raid_stress51.py --profile long --hours 8 --seed 1128 --scheduler all --json work/raid-stress/long.json
& 'C:\path\to\brlua\Scripts\python.exe' -I tools/raid_stress51.py --profile quick --self-test --json work/raid-stress/controls.json
```

Eight hours means simulated time for **each** selected scheduler, not eight
hours of sleeping. Profiles cover cancellable timers with tickers, After with a
ticker, and After alone. Seeded roster/nameplate churn, absolute aura deadlines,
combat/death recovery and real addon cast-intent paths run against the Forever
TOC under Lua 5.1. JSON records the effective workload, source-text hashes,
coverage, work counts, timer peaks, memory samples and bounded failure trace.

Exit 0 means every selected baseline and requested negative control passed its
contract. A negative control passes only when its deliberate fault is caught in
the expected category. Failures return nonzero and retain a JSON report. Same-seed
deterministic projections can be compared; wall time and heap readings are
excluded from that comparison. The gate wrappers use separate JSON paths.

Memory results measure retained **whole fake-client Lua heap**, including fixture
overhead, after garbage collection at equivalent settled checkpoints. They are
not allocation rate, process RSS, addon-only memory, or proof of live-game leak
freedom. The harness does not execute secure snippets or native macro targeting,
and cannot certify game taint, hardware, rendering or live raid CPU performance.

## First time (or if the tools went missing)

```powershell
.\tools\check.ps1 -Setup
```

This creates a private tools folder at `%LOCALAPPDATA%\Temp\brlua` (pass
`-ToolsDir <folder>` to use another place): a Python environment with
[lupa](https://pypi.org/project/lupa/), which bundles real Lua 5.1, and
[luacheck](https://github.com/lunarmodules/luacheck) 1.2.0 from its official
release, checked against a known SHA-256. Nothing else on the machine changes;
deleting that folder removes it all. Windows may clean `Temp` folders now and
then — just run `-Setup` again.

## What each check does

| Check | Catches |
|---|---|
| **luacheck** | Accidental globals, unused or shadowed variables, unreachable code. Settings in `..\.luacheckrc`: reading the game's API is allowed, creating globals is reported unless listed there. Runs locally on Windows through `check.ps1` and on every push and PR in CI's `luacheck` job (luarocks, same 1.2.0). |
| **Lua 5.1 compile** (`luacheck51.py`) | Compiles all shared Lua and locale files in PowerShell and POSIX. A compiler failure stops the gate before the trial run. |
| **Lua 5.1 limits** (`lualimits.py`) | Estimates headroom against Lua 5.1's limits of 200 active locals and 60 upvalues per function. The checker warns from 195 locals or 55 upvalues. The estimates are advisory. |
| **Trial run** (`smoke51.py` + `wowstub.lua`) | Loads each edition in its TOC order. Checks startup and save migrations, cast attributes and event bookkeeping, window layout and controls, profile round trips, slash commands, and scan performance. `audit51.lua` contains isolated hardening regressions. Runs seven setups: both declared TOCs, plus variations for Extras on Retail, timers, UI templates, and German. |
| **Deadline and input regressions** (`audit-deadlines51.lua`, `audit-ui51.lua`, loaded by the trial run) | Advances the clock without aura or cooldown events, checks replacement and suspension of deadline callbacks, and exercises roster focus, post-combat keyboard restoration and selected-recipient feedback. |
| **Rank settings** (`rank_caps51.lua`, `rank_settings51.lua`, loaded by the trial run) | Checks cached rank evidence, effective ordinary/blessing caps, actual cast preparation, settings/search/slash access, page recycling, undo/profile/reset behavior and read-only or suspended states. |
| **Translations** (`localecheck.py`) | Each `Locales\*.lua` against BuffRadar's English text: keys BuffRadar doesn't use (typos, outdated text) and `%d` / `%s` / color codes that differ — both fail the check. Missing German keys fail; untranslated keys in partial locales are reported. |
| **Lua pattern arguments** (`patterncheck.py`) | Every `find` / `match` / `gmatch` / `gsub` pattern must be a string literal, or the call must be a plain find (`:find(x, 1, true)`), so player names, chat and imports can never be read as patterns. One line at a time; a non-literal pattern fails the check. |
| **Packaging regressions** (`test_package.py`) | Rebuilds from independent source trees and checks repeat bytes, version/tag rejection, link and path refusal, source drift, archive metadata, checksums and exact bindings. |
| **Forever package** | If a ZIP for the current version exists in `dist\`, checks its bytes against the current source, TOC metadata, declared Lua load order, and XML bindings in a Forever mock, including `/br selftest` version readback. CI builds and checks the archive on every PR. |
| **Two-client coordination** (`coordination51.py`) | Loads two independent Forever mock clients. Relays their real plan, cast, and session-proof packets. Checks plan acceptance, bidirectional cast sync, and replay rejection across roster and leadership changes. |
| **Town and city pauses** (`town_pause51.lua`, `town_settings51.lua`, through `smoke51.py`) | Independent location policies, exact/localized area names, unknown and instance guards, travel/combat/death resume, preference migration/undo and keyboard/controller settings. Native location boundaries are separate field evidence. |
| **UI readability and mode transitions** (`settings_polish51.lua`, `ui_followup51.lua`, `mode_transitions51.lua`, through `smoke51.py`) | Actual backdrop/fallback opacity, toolbar and wrapped-label spacing, dropdown Text-region padding, footer/action separation, real mock Hide/Show dispatch, hidden native-binding intent and saved full-mode restoration. The font and native-dropdown padding models are explicit fixture assumptions, not native measurements. |
| **Offline relog** (`relog51.py`) | Restarts into a separate Lua runtime using copied durable game data. Checks settings, managed macros, bindings, rebuilt queue targets, and Auto themes without carrying transient addon state across clients. |
| **Theme preview** (`theme_preview51.py`) | Checks transient rendering, Apply and Cancel, Auto candidate resolution, conflicting edits, combat invalidation, and the keyboard-accessible preview panel. |
| **Actions search** (`actions51.py`) | Checks action categories, settings filters, paged results, read-only availability, activation guards, command equivalents, argument forms, keyboard navigation, narration and the optional Actions binding. |
| **Battleground and blessing diagnostics** (`diagnostics51.py`) | Checks pause explanations, exact combat/PvP flags, cached blessing knowledge, selection precedence and complement reasons, unknown API values, report privacy, and isolated reads on success and error. |

`python -I tools/flat_ui_snapshot.py --output work/flat-ui/visuals` exports
source-driven HTML and JSON review scenes. The projection helper accepts
`project(objects, root_id, extra_roots=())`: explicitly include the owned secure
next-button ID when reviewing its UIParent-owned surface, including while the
main window is hidden. This does not reparent the production frame. Font metrics,
native dropdown chrome and geometry remain approximate; the output does not
certify native rendering, input or taint behavior.

## Limits of the fake game client

`wowstub.lua` imitates only the parts of the game BuffRadar uses, closely
enough to exercise the addon's logic and record widget writes. It is not a
renderer or a secure execution environment. A clean run still needs an in-game
test of real casting, controller input, combat lockdown, and visual layout. When you add a feature, add a step for it in `smoke51.py`.

The two-client harness controls message order and duplicates in memory.
Its assertions cover the addon’s handling of those messages. The harness
does not exercise the game’s channel delivery or protected casting.

The regular gate replays old requests and plans together after re-opt-in. It
also replays cast packets and session proofs with the original caster and
target still in the group. It tests a roster change seen only by the receiving
client, delayed and duplicate proofs, a fresh cast arriving before its proof,
and a timed retry with no new application traffic.

Forever caster plans and cast sync require both clients to use scoped protocol
version 3. When a roster and its leadership return to a previous state, the
client broadcasts a challenge. Each sender's proof establishes the sequence
cutoff. A first fresh cast or plan request sent after that proof can sync
without another round trip. If peers remain unverified after three seconds,
the client broadcasts one more challenge with a new nonce. Either proof can
verify a pending peer during the second window. Further proofs leave that
peer's cutoff intact. If both attempts expire, the next packet uses a targeted
challenge and may itself be dropped. BuffRadar only retries the challenge.

Run `python -I tools/package.py --plan-json` to check which files would be
included in the Forever release. The command prints the version, archive name,
and file list without creating a ZIP or changing files. Add `--tag vX.Y.Z` to
check a specific release version.

Run `python -I tools/checkpackage.py PACKAGE.zip --json` for an offline ZIP
report that never executes packaged Lua. Add a trusted source folder and
`--static-only` to compare the ZIP with the source without running it. Supplying
a source folder without `--static-only` also runs a simulated startup, and should
only be done with source you trust. None of these checks runs the actual game.

### Local Settings Layout Candidate

`wow_settings51.lua` runs through the existing `smoke51.py` host. It checks the
six settings pages, original control identities, section links, wheel and slider
scrolling, controller/search focus, clipped pointer access, conditional rows,
translated text wrapping, and failure recovery. Its font and input adapters are
declared offline fixtures; they do not establish native rendering or taint safety.

The shared `BuffRadar/SettingsLayout.lua` module loads before `Config.lua`.
`PreparePage(panel)` records the six owned pages' text regions, and
`Attach(cfg, {register = K.Register, select = selectPage})` arranges their existing
controls without copying preference logic. Its owner exposes `Reflow()`,
`Select(page)`, `Jump(page, section)`, and `Reveal(widget)`. Focus and activation
must honor a failed reveal. The module starts no timers and adds no saved state.
Missing native scroll capabilities leave the original settings layout available.
`Attach` returns `(owner, false)` on success, `(nil, true)` while suspension makes
attachment unsafe, and `(nil, false)` for unsupported native capabilities. Only
the retryable suspension result is retried by the existing safe settings refresh.
