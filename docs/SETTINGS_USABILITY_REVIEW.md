# Settings Usability Review

Status: source inventory and design proposal only, 2026-11-28. Source line
references identify the pre-rank-editor baseline (`ca27246` / local `b863dc7`);
later panel insertion may move those lines. Reviewed on the
local `test/raid-stress` workstream. This document does not authorize runtime
redesign, new settings, dependency installation, or publication. Complete the
raid harness and rank-cap settings work before producing visual mockups for
review. No addon code changed for this inventory.

## Evidence Boundary

The findings below identify source behavior and layout risks. They do not prove
actual clipping, contrast, controller comfort, accessibility, or compatibility
with a player's installed interface replacement. Native client rendering and
current installed replacement configuration remain **Unverified**.

Older references exist in `editions/forever/screenshots/`, including the
versioned `buffradar-forever-settings-*-v1.15.35.jpg` files and the unversioned
settings/list PNGs. They are historical references, not current screenshots.
The local image viewer rejected the settings PNG as unsupported image data;
this review makes no visual observations from it. Source evidence is current.

Relevant guidance: the global `ui-ux-pro-max/SKILL.md` prioritizes visible focus,
clear labels, feedback near fields, and predictable modal navigation. Its web
pixel/ARIA examples are not native WoW requirements. Preserve the established
native navigation adapter rather than applying web controls literally.

## Six Main Pages

| Page | Existing Scope And Entrances | Proposed Organization / Check |
| --- | --- | --- |
| Window | Appearance, size, compact rows, portraits, title/border, opacity, icon size, spacing, fade, positions, palette preview/priority/save, pill, columns, name finder, Daily Tasks, More Display Options. `BuffRadar/Config.lua:3577`, `:3748`, `:3767`, `:3798`. | Separate Appearance, Layout, Visibility, and Positions. Keep Basic controls visible; advanced row details open a named subpage. Place Skin/Layout separately from Palette. |
| Alerts | New-name and per-event sounds, quiet-in-instances, buff-drop watches, cast counter/reset, keybind and macro setup. `BuffRadar/Config.lua:3819`, `:3851`, `:3883`, `:3897`. | Group Sound, Visual/Controller, and Input shortcuts; distinguish global sound enable from per-event sound choice. Counter/statistics controls should be cross-linked consistently. |
| Buffs | Known-buff toggles, buff order, class blessings, class/role assignments, per-buff rebuff fields and global rebuff threshold. `BuffRadar/Config.lua:3919`, `:3960`, `:3972`, `:3987`, `:4005`. | Keep a clear buff table with Offer, Rebuff, and future Rank Limit columns. Put assignment/raid tools in a distinct section. Rank panel follows its separately approved specification. |
| Behavior | Show/scan pauses, consumables, group-cast threshold, sort, coordination/sync, requests, reminders, optional watches and scan optimizations. `BuffRadar/Config.lua:4031`, `:4062`, `:4106`, `:4220`. | Use Scan Conditions, Casting, Coordination, and Optional Watches; distinguish hiding a window from pausing scans. Show effective mode/dependency explanations beside affected controls. |
| Ignore & Stats | Ignored players, clear list, per-spell statistics/reset, named profile save/load/delete/share/import, activity presets. `BuffRadar/Config.lua:4227`, `:4275`, `:4284`, `:4296`, `:4352`. | Separate Players, Statistics, and Profiles internally; group profile actions with a selected profile. Describe reset scope immediately beside the action. Preserve review before import/profile replacement. |
| Readiness | Forecast, smart/instance priorities, throttle/Lite/Simple/Performance modes, minimap/visual/controller alerts, debuff watches, personal consumable checks, memory/status/support tools. `BuffRadar/Config.lua:3287`, `:3327`, `:3344`, `:3360`, `:3402`, `:3408`. | Group Forecast & Priority, Personal Checks, Encounter Watches, and Diagnostics. Provide a mode summary showing what each mode pauses or hides. Use a supported-buff picker instead of requiring a raw key. |

The six page labels and widths are declared at `BuffRadar/Config.lua:3502`.
The native window is fixed at 600 × 610 (`:34`, `:3451`), with fitting scale
logic at `:389`. Preserve that fitting behavior in all design variants.

## Advanced Panels And Shared Interaction Patterns

| Panel Family | Current Source | Preserve / Improve In Mockups |
| --- | --- | --- |
| Theme Preview, Auto Theme Priority, color picker | `BuffRadar/Config.lua:2985`, `:3076`, `:699` | Preview/Apply/Cancel already separates temporary appearance from saved state; preserve it. Show resolved Auto palette, current priority and restore defaults without silently changing layout. |
| More Display Options | `BuffRadar/Config.lua:4434` | Coverage line parts, row marks, bars, markers, focus, grouping, names and tooltips belong in clear subsections. Return to the originating Window control with navigation focus. |
| Daily Options, Daily Tasks | `BuffRadar/Config.lua:1111`, `:3798`; `BuffRadar/Daily.lua` | Keep optional views, restock, recent changes, and share actions reachable by their user tasks; avoid making Daily Tasks the sole entrance to advanced settings. |
| Blessings By Class | `BuffRadar/Config.lua:935` | Show class, selected blessing and the effective group-plan precedence message; preserve client/class availability boundaries. |
| Assignments and buff picker | `BuffRadar/Config.lua:1181`, `:2856` | Keep class/role context visible while choosing buffs; show inheritance/None explicitly. Retain copy/review workflow and return focus to the source cell. |
| Preview Current Group, role fallback editor, blockers, exception editor, review/undo | `BuffRadar/Config.lua:1586`, `:1648`, `:1835`, `:1895`, `:1369`, `:1553` | Keep player/rule/source visible across nested panels. Standardize Back, Cancel and Apply names with explicit saved/draft state; preserve independent undo and safety rules. |
| Practice, Raid Coverage, Raid Preparation, Subgroup Responsibilities, Caster Coordination | `BuffRadar/Config.lua:1469`, `:2046`, `:2269`, `:2444`, `:2721` | Clearly distinguish sample raid, local observation, session-only draft, and sent/received plans. Keep Read-only, Unavailable and Ready states explicit. Never let a visual redesign imply automatic casts or communication. |
| Why This Buff, search/actions, first-cast/support, profile/import/recovery/share dialogs | `BuffRadar/Config.lua:3187`, `:544`, `:3408`, `:4311`, `:4345`; `BuffRadar/Workflow.lua` | Reuse task titles and breadcrumbs, reason text, consistent close/back, focus restoration, copyable errors and review-before-apply. Source ownership of these dialogs stays in their current modules. |

The modal routing precedence is explicit at `BuffRadar/Config.lua:69`.
The redesign must retain that ownership/order rather than adding independent
keyboard handlers for each skin.

## Priority Improvements For Mockup Review

These are design findings, not claims that rendering tests have failed.

1. **Too many unrelated choices share Window and Readiness.** Window mixes
   Daily Tasks, palette and saved positions (`BuffRadar/Config.lua:3748`,
   `:3791`, `:3798`); Readiness mixes instance keys, three modes, controller
   alerts and support tools (`:3333`, `:3347`, `:3351`, `:3357`, `:3408`).
   Mock up named sections with a stable common heading/action pattern, retaining
   all entrances. Prioritize scan/cast settings over diagnostics.
2. **Disabled settings do not share action-level reason detail.** Action search
   reports `ActionState.reason` at `BuffRadar/Config.lua:553`, but setting search
   appends generic Unavailable at `:559`. Disabled controls are excluded from
   navigation at `:63`; `K.Focus` speaks label/value at `:164`. Add a visible,
   navigable section explanation for combat, wrong class/client, inherited rule,
   and mode restrictions. Preserve disabled controls' inability to activate.
3. **Instance priority requires an internal buff key.** The Readiness field
   asks for a key at `BuffRadar/Config.lua:3333`; its helper tells users to run
   `/br buffs` at `:3342`. Propose a known-buff selector with clear None/current
   instance state, while retaining command parity and validated canonical keys.
4. **Validation feedback is not adjacent to Readiness fields.** The common
   field commit discards the commit return and refreshes/clears focus
   (`BuffRadar/Config.lua:3303`); Save Watch only branches on success (`:3375`).
   Show a field-level accepted/error message and retain rejected input for
   correction. Verify actual setter/chat feedback before implementation; this
   inventory does not claim errors are entirely silent.
5. **Destructive reset scope requires hover or chat discovery.** Reset Counts
   immediately clears session/all-time counts and history at
   `BuffRadar/Config.lua:3889`; Clear Ignore List and Reset Stats immediately
   wipe collections at `:4275`/`:4289`. Their scope explanations are tooltips at
   `:4404`/`:4431`. Proposed mockups put the scope in the page and show a
   confirmation/recovery pattern appropriate to the actual operation. Do not
   imply the existing preference undo covers statistics or ignore collections.
6. **Preset/cycle actions hide available choices.** Sound cycles three options
   at `BuffRadar/Config.lua:3829`, Sort cycles four at `:4092`, and row marks
   cycle six at `:4492`. Propose a visible choice menu showing current value;
   controller left/right may retain cycling with value narration.
7. **Translation width needs a systematic gate.** Fallback tab widths are
   fixed (`BuffRadar/Config.lua:3502`), ordinary checkbox labels start unbounded
   (`:493`), optional wrapping caps at 250 (`:511`), buff labels deliberately
   disable wrapping (`:3935`), and buttons use fixed width/22 height (`:654`).
   Produce German/French/Russian and CJK mockup states; test actual rendered
   long text at supported scales. Do not shrink text automatically to conceal
   overflow. Include tooltip/full-name alternatives where truncation is chosen.
8. **Simple Mode needs a clear path back to hidden capabilities.** It closes
   search and redirects to Window (`BuffRadar/Config.lua:865`). The existing
   Show All Settings button (`:876`) is the correct recovery entrance. Preserve
   it visibly in each skin and show a short explanation of the current mode.
9. **Settings chrome and palette are not one consistent visual layer.** Main
   settings uses native ButtonFrameTemplate or a fallback
   (`BuffRadar/Config.lua:3442`); More Display Options has dialog textures and
   a theme-derived border (`:4443`), search has fixed dark/blue styling (`:4614`).
   Mockups should specify shared panel, subsection, focus and validation tokens
   across all six pages and nested panels, without replacing native behavior.

## Proposed Visual Families For Later Mockups

Palette already contains four general palettes, ten replacement-oriented
palettes, and Auto: `BuffRadar/Data.lua:1904` through `:1934`. Auto's installed
addon priority mapping starts at `:1934`. This is existing color matching,
not evidence of a frame-skin integration. Keep that single canonical Auto
resolver; do not add a second auto-detection system.

Treat **Skin**, **Layout**, and **Palette** as different concepts:

- Skin selects borders, surfaces, typography treatment and section chrome.
- Layout controls density, portrait/icon placement, spacing and information
  hierarchy, while retaining secure-row hit targets and selected-recipient text.
- Palette supplies background/border/accent values, including existing Auto and
  saved colors. A skin may use Auto without changing the player's layout.

Prepare three comparable visual families after the current prerequisite work:

| Family | Main Window | Six Settings Pages And Modals |
| --- | --- | --- |
| Classic Reference | Current familiar header/portrait/list hierarchy, recognizable game controls, visible selection and fixed footer. | Native-style frame and controls; improved sections, consistent modal headers and readable helper text. Establishes a before/after reference. |
| Flat Unit Frame | Flat dark surfaces, thin borders, class/role accent, squared icons and restrained header. | Same underlying settings behavior with flat section headers and strong focus/selection outlines; no ornamental gradients. Palette Auto remains independent. |
| Compact Clean | Portrait-light, compact rows, concise header and clear recipient/status strip, expandable detail. | Dense but readable aligned settings rows, named groups and optional advanced disclosure; persistent search and mode recovery. Density must not reduce keyboard/controller focus clarity. |

Use identical sample data, selection, missing/unknown/paused states, palette,
scale and viewport when comparing families. Include a long selected name,
people/buff grouping, no targets, pill state, hidden title/counter, and a busy
raid view. Settings samples should include Window, Buffs with the approved rank
panel, dense Readiness, a long translated Behavior page, profile review and a
nested assignment modal. Cover the remaining pages with the same shared tokens
and full six-page checks; do not approve only a polished main window.

## Acceptance Before Any Runtime Redesign

1. User reviews representative mockups; select a visual family and scope.
2. Verify the installed interface replacement and supported client configuration
   before claiming a match. Historical palette names are not integration proof.
3. Approve source-owned tokens/adapters; preserve secure casting, combat/death,
   cancel/undo and communication boundaries. No new library is implied.
4. Test all six pages plus nested panels with mouse, keyboard, controller and
   optional narration. Check focus order/return, disabled reasons, Enter/Escape,
   draft/committed state, validation and recovery.
5. Render supported locale/scale/viewport combinations in the actual client;
   retain current static/fake-client checks and label actual native evidence
   separately. Do not call a design proposal or static smoke an accessibility pass.
