# BuffRadar Visual Concepts

Design record, 2026-11-28. The images are generated concept illustrations,
not in-game screenshots. The user subsequently selected Flat Unit Frame for
local implementation in the main window and settings; see
[the implementation contract](FLAT_UI_IMPLEMENTATION_DESIGN.md). Other skins
and multiple windows remain proposals. Actual controls and content differ from
the illustrative samples. This guide does not authorize extra runtime features.

## Concepts To Compare

![Window concepts](mockups/2026-11-28/window-concepts-v1.png)

| Skin | Direction | Main Tradeoff |
| --- | --- | --- |
| Classic Reference | Familiar game-frame border, warm title and recognizable game controls. | Strong framing occupies more visual space; use as the comparison reference, not a claim to reproduce the current runtime exactly. |
| Flat Unit Frame — Recommended | Thin frame, restrained surfaces, readable selection border and clear recipient/status line. | Needs an explicit focus treatment and enough contrast without relying on accent color alone. Fits the most flexible starting point for replacement-themed palettes. |
| Compact Clean | Reduced ornament, concise rows and lightweight controls. | Compactness must preserve legible names, click targets, status text and controller focus; the image is a visual direction, not measured space savings. |

These options show the same illustrative queue. Choose a direction by comparing
its information hierarchy and clarity; do not assume an exact match to the
player's installed replacement without reference evidence.

## Keep Skin, Layout And Palette Separate

- **Skin** defines frame/surface treatment, borders and text styling.
- **Layout** defines row density, portraits, icon placement, spacing, sections,
  columns and optional information. Secure row semantics remain unchanged.
- **Palette** defines colors. Existing built-in palettes, saved palettes and the
  existing Auto resolver remain canonical. Auto selecting colors is not proof
  that fonts, textures, layout or controls inherit another interface's skin.

A skin should accept Auto or a manually chosen palette without silently changing
layout. A dense layout should be available independently of decorative style.
Start with the existing palette providers; do not introduce competing Auto
selection or another settings store for the same choice.

## Settings Concept And Native Rank Editor

The revised settings concept below proposes shared navigation, aligned labels,
explicit learned-rank context and one limit control per buff. It does not replace
the native settings code.

![Revised settings concept](mockups/2026-11-28/settings-concept-v2.png)

The first concept, `settings-concept-v1.png`, displayed two editable-looking rank
columns, which could suggest two separate settings. That is not the rank model.
The actual local rank editor has one saved-limit choice per buff; Highest Known
clears the cap, and its menu offers only independently observed learned ranks.
It uses five recycled rows per page, paging controls, a full-map reset, Undo,
localization and the existing native keyboard/controller adapter. Learned-rank
information is explanatory, not a second editable limit.

The illustrated settings navigation established the visual direction. The local
Flat implementation now has six sidebar pages and the existing modal subpanels.
The illustration is still not a native screenshot. See the complete
[six-page and advanced-panel inventory](SETTINGS_USABILITY_REVIEW.md) before
changing any page. Apply the same patterns to Window, Alerts, Buffs, Behavior,
Ignore & Stats, Readiness and their nested editors/reports; one polished panel
does not establish that every page is friendly.

Account-scoped rank choices are also included in the existing profile/context
system. A profile load can change them. A numeric cap does not prove that the
rank is learned on every character; preserve unlearned saved limits and explain
them. Reset All clears the whole account map, including other classes; Undo
restores the transaction. Single-buff caps do not change greater/group versions'
separate rank scales. Lower target levels can still require a lower spell rank.

## Practical Acceptance Criteria

The user's eight goals are the design contract below. They are criteria for
review and implementation, not a claim that all are complete.

| Goal | Observable Acceptance Criterion |
| --- | --- |
| Practical | Common buffing work fits the primary view: identify who needs a buff, see the actual next recipient, activate one cast deliberately, and understand why scanning/casting is paused. |
| Versatile | People and buff-grouped views, solo/group contexts and supported class features remain reachable. Unsupported or unknown evidence is explained. Optional views do not require a second scanner. |
| Customizable | Choose Skin, Layout and Palette independently; retain existing Auto and saved themes, density/visibility controls and profile behavior. Preview/Cancel must preserve the saved look until Apply. |
| Reliable | Never imply a cast is armed when it is not. Preserve combat/death guards, current GUID checks, cast-method/rank policy, stale callback refusal and recoverable preference errors. Every new state has focused regression proof. |
| Gameplay-Enhancing | Make the next useful action easier to find without blocking the world view unnecessarily, adding automatic casts, or turning diagnostics into misleading certainty. Compare representative queue and group scenarios. |
| Informative | Show missing/unknown/covered/paused states distinctly. Selected-player text follows the actual bound next-cast entry. Full long names and reasons remain available through tooltips and narration. Scope coverage claims to tracked buffs and readable eligible units. |
| Alert-Driven | Existing event-driven updates and opt-in alert choices remain authoritative. Alerts identify a useful state change, respect quiet/performance/reduced-motion preferences, and do not repeat for every secondary view. |
| Convenient | Search finds settings/actions and opens their correct context; keyboard/controller routes have visible focus and predictable Back/Escape return. Reset/undo/error states are explicit; all locales remain readable at supported scales. |

## Optional Named Views, One Scanner

Multiple windows are a possible follow-on feature, not implemented here. A safe
first slice is **one casting primary window plus bounded read-only secondary
views**, all reading one completed scan generation from the canonical scanner.

Named views could filter an existing snapshot by role, buff family, subgroup or
player search. Each view would own its position, size, filter and optional
visibility preferences. It would not own scan cadence, aura caches, roster data,
cast planning, selection, network coordination or timers. Choose persistence
limits and schema migration only in a separate approved specification.

The primary window retains the secure rows and the one canonical next-cast
selection/keybind. A secondary row is visibly read-only; it must not look like a
cast button or silently change global selection. If a later design permits an
explicit 'Show In Primary' action, that action needs current-entry admission and
clear feedback when its filter differs from the primary. Do not introduce it
implicitly through a row highlight.

Safety and cost acceptance for a later implementation:

- Snapshot generation and member GUID identity must remain coherent across views.
  A recycled unit token or departed member cannot retain an invokable action.
  Stale/unknown evidence must retain its source state.
- Combat/death/fault transitions follow the existing suspension lifecycle.
  Secondary views must clear or label stale data consistently, never enable
  protected writes, and never claim a cast can proceed during suspension.
- No duplicate scanners, aura reads, periodic player scans, cast-next buttons,
  hardware alerts, network sends or per-window timers. Filter/render work occurs
  on committed model changes and explicit user filter changes.
- Set an explicit maximum number of views and visible rows before coding.
  Existing primary limits are not blanket authorization to multiply frames.
  Reuse bounded row pools and release view-owned references on close.
- Compare one-window and maximum-view cases with identical raid-stress inputs:
  same scan/aura counts, no secure writes from secondaries, bounded render cost,
  stable frame counts after repeated open/close and no continuing idle work.
  Set measured CPU/memory and update-latency budgets from that baseline; no numeric
  improvement or zero-cost promise is established by these concepts.

Current ownership is a useful starting point: core owns scanning, evidence and
cast selection; Window owns a single primary frame and row viewport. A future
view projection/presenter can consume canonical evidence without copying core
logic. Do not use this proposal to mass-refactor the existing working modules.

## Visual Truth And Missing Examples

- Names, class roles, level 70, icons, counts and Rank 2 are illustrative. They
  are not observations of the current character, known spells or live roster.
- The covered pill says **All Tracked Buffs Covered**, not that every possible
  buff, consumable or unreadable unit has been verified. The actual pill's
  eligibility remains the canonical confirmed-coverage rule.
- '4 need buffs' is a sample count. If a future named view is filtered, distinguish
  its visible matches from the primary queue/group count.
- The illustrated Next badge/line is a design requirement to bind to the actual
  armed recipient. A buff-aggregate row must not be highlighted as though its
  row click necessarily targets the separately selected player.
- The close-on-hover image is a proposed mouse treatment. Keyboard/controller
  users must retain a discoverable Close/Back control and focus behavior; hover
  cannot be its sole entrance. Existing native close behavior is not replaced.
- The combat and dead/ghost examples are conceptual states, not native combat,
  taint or accessibility verification. A hidden view needs an understandable
  status elsewhere without accidentally exposing a protected cast.
- Town and major-city toggles in the settings concept illustrate independent
  policies. They are not proof of location detection or of a town-pause feature
  having shipped; that work has its own specification and verification.

The additional optional-views board illustrates subgroup/report expansion and
the proposed single-casting-window boundary. It is a layout proposal; its sample
counts are not a definition of coverage aggregation, and its filter/search and
independent window chrome are not implemented controls. Close affordances shown
on the board represent a discoverable interaction state, not a replacement for
the primary window's existing close-on-hover behavior.

![Optional views concept](mockups/2026-11-28/views-concept-v2.png)

Buff-aggregate casting rows remain a separate case from read-only subgroup
coverage. Their next-recipient treatment needs this explicit pattern:

```text
Grouped Buff View
Power Word: Fortitude x3      [buff icon]
Divine Spirit x2              [buff icon]
Selected Player: Bren        (actual primary next-cast entry)
Counters / settings footer

Read-Only Report
Title / scope / scan freshness
Observed facts | unavailable evidence / reason
[Copy] [Back]                 (no casting or sending implied)
```

Reports should separate observation from advice and preserve missing-evidence
labels. Settings editors need current-value, draft, validation-error and applied
states; native support/report copy is distinct from any external transmission.

## Review Gates

1. Confirm the preferred visual family and any installed-interface reference.
2. Review the corrected rank-settings concept and shared page/modal patterns.
3. Approve a narrow runtime skin/layout specification before implementation.
4. Keep multiwindow behavior a separate optional specification and review.
5. Prove source regressions and static/localization gates, then validate native
   client rendering, supported scales/locales, mouse/keyboard/controller focus,
   hover, long names, grouped/empty/pill/paused states and actual contrast.

Generated concepts and fake-client tests are not native visual, controller,
combat/taint, accessibility or performance certification.

## Artifact Record

- Window board: `docs/mockups/2026-11-28/window-concepts-v1.png`.
- Corrected settings board: `docs/mockups/2026-11-28/settings-concept-v2.png`.
- Optional views board: `docs/mockups/2026-11-28/views-concept-v2.png`.
- Exact original prompts: `docs/mockups/2026-11-28/prompts.md` and
  `docs/mockups/2026-11-28/views-concept-prompt.txt`.
- Views correction prompt: `docs/mockups/2026-11-28/views-concept-v2-prompt.txt`.
  The selected board places Alia in Group 2 and explicitly labels the conceptual
  combat snapshot paused/last known. Retaining such a secondary snapshot is a
  proposal, not the current runtime's combat visibility behavior.
- Exact correction prompt: `docs/mockups/2026-11-28/settings-concept-v2-prompt.txt`.
- Produced with the built-in image generation tool, editing the v1 settings board.
  The tool exposes no process exit code. Copying the selected output into this
  workspace completed with PowerShell exit code 0.
- Inspected v2: exactly one editable limit per illustrated buff; learned ranks
  are plain text; profile scope and full reset/undo wording are present; all six
  navigation labels, focus example and independent town/city example remain.
  These are image inspections only, not runtime results.
