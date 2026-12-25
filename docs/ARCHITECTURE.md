# BuffRadar architecture

BuffRadar is a Lua 5.1 addon. The shipped Forever edition and the historical
Retail test edition load the same implementation; each edition's `.toc` is the
runtime module loader and defines the client marker and file order.

## Ownership and module boundaries

Each file receives the addon name and a private namespace from WoW's TOC loader.
`Data.lua` creates `ns.X`; modules publish shared entry points through `X` or
the narrower `X.Core` / `X.CfgUI` tables. Keep implementation state local to
its owner. Do not add `require`, a second module loader, or globals as a module
bridge. `BuffRadarAPI` is a separate, versioned, read-only interface for other
addons.

| Owner | Contract |
|---|---|
| `Locales/*.lua`, `Forever.lua`, `Data.lua` | Register only the active language pack; identify the shipped client; create the private namespace, English fallback catalog, shared data and defaults. |
| `SavedVariables.lua`, `Recovery.lua`, `Updates.lua` | Validate and migrate a detached save before publishing it; preserve future/over-limit data; expose explicit, bounded preference recovery and update notices. |
| `BuffRadar.lua` | Own shared process-local state and the `X.Core` interface used by later modules. |
| `Spellbook.lua` | Read spell knowledge and determine buff eligibility, ranks, missing auras, blessings and cooldown state. |
| `Scan.lua` | Gather supported unit sources, filter and deduplicate them, produce the canonical roster/coverage snapshot, and reuse scan-entry records. |
| `Casting.lua` | Turn the snapshot into validated cast plans and secure-button bindings; it never casts through an ordinary Lua call. |
| `Events.lua` | Coalesce game events into refreshes, schedule bounded presentation/readiness work, and publish refresh entry points. |
| `Macro.lua`, `Coordination.lua` | Own keybind/macro helpers and opt-in group synchronization/plans, respectively. |
| `Window.lua` | Own the main frame, fixed secure row pool, cast bindings, viewport, and layout/interaction lifecycle. |
| `WindowPosition.lua` | Own saved main-window anchors and remembered auxiliary panel positions; accept the main frame from its owner. |
| `WindowTheme.lua` | Own saved/custom/automatic theme resolution and preview identity; the main window supplies its appearance-refresh callback. |
| `WindowRows.lua` | Paint row content, tags, icons, tint and tooltip details; never bind or clear a cast. |
| `WindowCoverage.lua` | Build the coverage line from the scan snapshot and update its existing label; no scanning or frame allocation. |
| `Minimap.lua` | Own the minimap frame and presentation caches. |
| `Config.lua`, `Assignments.lua`, `Wizard.lua`, `Workflow.lua` | Own the settings shell, assignment/coverage subpanels, setup flow and larger review/recovery dialogs. Panels use `X.CfgUI`; the shell does not absorb their feature logic. |
| Other feature modules | Own focused capabilities such as preferences, status snapshots, readiness, profiles, diagnostics, supplies, recaps and slash commands. Add new work to its existing owner rather than enlarging a neighboring module by convenience. |

The TOCs are authoritative for exact load order. In particular, locale packs and
`Forever.lua` load before `Data.lua`; the private core is initialized before
modules that capture its entry points; the four window companions load after
`UIStyle.lua` and before `Window.lua`; and `Config.lua` loads before
`Assignments.lua`.

## Refresh, presentation and casting

`Events.lua` coalesces roster, aura, spellbook and related events. `Spellbook.lua`
and `Scan.lua` build the current eligible roster snapshot. `Casting.lua` checks
that snapshot against spell knowledge, recipient identity, range, combat and
other blockers. `Window.lua` presents the result and arms only the existing
secure buttons. Scrolling changes the window viewport, not the scan or the
Cast Next queue head.

Secure buttons are created and positioned before combat. When combat lockdown
begins, protected cast attributes are cleared by their secure state drivers;
Lua code does not reposition, rebind, show or hide protected frames during
lockdown. A later successful refresh after combat revalidates recipients before
arming actions again. Preserve this boundary: use `HookScript` / `WrapScript` on
secure buttons, and never replace their secure click handler with `SetScript`.

## The 15-button row pool and overflow

`Window.lua` pre-creates exactly 15 secure row buttons (`MAX_ROWS`). This is a
hard frame/action-button cap, not a limit on scan results. The scan can retain a
larger eligible roster (up to the game's 40-player group cap); `visibleLimit`
also respects the current viewport, layout, and optional `maxShown` preference.
Grid and two-column layouts rearrange those same buttons; they do not allocate
more.

When the filtered view has more entries than fit, the overflow line reports the
visible interval and total, for example `Rows 1–15 of 20`. Mouse-wheel input
advances `rowOffset` through the cached snapshot, rebinds the same buttons and
clamps at both ends. It performs no new aura scan. The Cast Next and group-cast
buttons remain bound to the canonical queue head while the visible rows page.
Before a recycled row can cast, its recipient identity and current eligibility
are checked again; stale bindings are cleared. Combat lockdown blocks viewport
scrolling and disarms the visible actions; the normal post-combat refresh
rebuilds them.

The list is not silently truncated at 15: the last page reaches the final
eligible entry and reports the final interval. A shorter viewport or a
`maxShown` value below 15 produces a smaller page and the same overflow
behavior. Buff view is a separate folded presentation in which each row
represents a spell and a concrete eligible recipient.

The scan has a distinct `entryPool` in `Scan.lua`. It reuses Lua entry tables
between scans to avoid per-refresh garbage; it is not the secure frame pool in
`Window.lua`.

## Saved data and client compatibility

`SavedVariables.lua` clones and validates input before publishing live
settings. Schema migrations run on the detached copy. A future schema or
deliberate over-limit save is preserved rather than overwritten by a normalized
older copy; recovery requires an explicit user action.

The Forever package verifies interface 16001. A newer interface in the same
1.x client line can run as unverified and prints one localized warning; do not
remove that notice merely to silence it. Older interfaces and other client
lines remain unsupported. API feature detection is separate from the TOC
interface marker.

## Evidence boundaries

`sh tools/gate.sh` runs static checks, locale checks, seven fake-client smoke
setups, coordination/relog/diagnostic suites, raid-stress replay and packaging
regressions. The focused scrolling regression in `tools/smoke51.py` exercises
the 15-button cap, overflow pages, secure recipient identity, queue-head
stability, combat lockdown and layout changes. `tools/audit51.lua`,
`tools/mode_transitions51.lua` and `tools/five-core51.lua` cover client-version
gating, secure action transitions, Simple Mode, and save/recovery boundaries.

Fake clients verify addon logic against controlled API stubs. They do not
verify native taint behavior, protected actions, live rendering, or casts in
WoW: Forever; those remain **Unverified** until the matching field checklist
records them.
