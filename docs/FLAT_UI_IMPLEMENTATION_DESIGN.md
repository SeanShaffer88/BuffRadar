# Flat Unit Frame UI Implementation

Approved visual references, inspected before specification:
`docs/mockups/2026-11-28/window-concepts-v1.png` (middle Flat Unit Frame), and
`docs/mockups/2026-11-28/settings-concept-v2.png` (six-page settings sidebar).
Baseline is local `10415d6`; preserve completed rank, town and stress work.
This task stays local: no merge, tag, release, multiwindow feature or cast-policy
change. The flat structure replaces current chrome directly for new/existing
users. Do not add a skin chooser, persisted skin preference or schema migration.
Existing manual palettes, Auto detection/priority, custom colors and theme preview
remain independent and retain their exact saved semantics.

## Skills and Intake Evidence

Apply frontend-ui-engineering (consistent composable visual primitives),
api-and-interface-design (small explicit interfaces), code-review-and-quality
(correctness/performance/security review), and the existing investigate-first
workflow. Follow native WoW frame/template contracts rather than web/CSS examples.
Read governing AGENTS.md. Toolkit `Repo/DevTools/toolkit.json`, selected README
and Get-ProjectInfo help were read; bounded intake helper completed with exit 0.
Reuse existing verified Lua/toolchain evidence, refreshing it if paths/checks fail.

## File Ownership and Dependencies

Main/style implementer owns new `BuffRadar/UIStyle.lua`, both edition TOCs,
`BuffRadar/Window.lua`, and a dedicated style/main-window regression file.
Settings implementer owns `Config.lua`, narrow style registrations in Wizard,
Support, Views, Supplies, Daily and Workflow, and a dedicated settings regression
file. Assign any further owned panel module explicitly if discovered. Controller
owns common smoke loading, docs/locales unless delegated, test coordination and
final reconciliation. Workers must not edit each other's files; request interface
changes through the controller. No changes in Slash.lua are needed.

Load UIStyle immediately before Window in both TOCs. It depends only on namespace
and ordinary frame APIs at import; palette access is deferred until application.
Window keeps the authoritative palette/preview getters. Config and all subsequent
panels can consume the module without require or globals. Respect measured
Window chunk headroom (192/200 locals before work), Slash upvalues (58/60), and
actual lualimits/compiler checks. Keep visual state in UIStyle, not a collection
of unrelated new X globals or many Window locals.

## Shared Style Contract

Expose one private namespace table `X.UIStyle` with:

* `Register(widget, role, options)` records one addon-owned frame/control and
  applies its role; repeat registration replaces options without growing entries.
* `Apply(widget, role, options)` applies a role immediately without registering
  another observer; suitable for pooled row decoration/state updates.
* `Refresh()` reapplies current palette to registered widgets, without scanning
  units, rebuilding pages or modifying preferences.

Roles are bounded: panel, section, button, check, edit, slider, navigation, close,
and row. Options contain presentation state only (for example selected/disabled,
border visibility, font category); no callbacks implementing product behavior.
Default dimensions and font categories are named module tokens. Palette uses
current `X.ThemeBackground()`/`X.ThemeBorder()` when available, with neutral
load-time defaults. Selection/focus accents follow the active palette, not an
unconditionally cyan color. Keep semantic danger/success/class/raid-marker colors.

Registry is explicit and bounded by owned widgets, using weak keys if useful.
No global CreateFrame hooks, tree-wide template surgery, per-frame polling,
OnUpdate, theme timers, external fonts/media/dependencies, or mutation on import.
Native built-in fonts and existing icons remain. Prefer thin 1-pixel neutral
borders, opaque/near-opaque dark surfaces, white primary text, muted help text,
and restrained palette-colored active/focus accents. Controls retain usable
mouse hitboxes and visible disabled/checked/keyboard-focus states.

Main-window custom background RGB, opacity and border preference remain exact.
Settings surfaces retain an independent near-opaque default, so making the main
window transparent cannot make settings unreadable. Foreground text must remain
readable with bright custom colors, and checkbox labels outside their box use
the containing panel's background rather than the box fill for contrast.

Decoration adds reusable textures/font styling; never replaces OnClick,
PreClick/PostClick, keyboard/narration scripts or secure attributes. Optional
cosmetic HookScript use must preserve existing handlers and be installed once.
Do not assume every client exposes native template regions; methods/regions are
guarded and fallback flat textures remain usable. Explicitly replace owned
factory backdrops that would otherwise cover/reassert styled surfaces.

`X.PanelWidget` delegates recognized ordinary templates to Register after
creation/fallback. Do not blindly style every Frame/anonymous child. Explicit
panel factories and MakeCheck/MakeSlider call Register for roles not inferable
from a template. AssignmentUI.CreatePanel owns one registered panel surface;
remove its conflicting hard-coded background. Register directly created controls
in settings/report factories where needed. Style only BuffRadar-owned widgets;
native color pickers/keybinding/settings/game tooltip windows remain native.

Window's successful out-of-combat ApplyAppearance invokes `UIStyle.Refresh` after
the palette resolves, including preview/cancel and Auto changes. Style must not
call ApplyAppearance back or introduce a refresh loop. Settings do not maintain
their own competing palette cache. Hidden registered dialogs are recolored so
their next display is correct.

## Main Window Structure

Retain one canonical scan, secure row pool, selection, next-cast button and owned
macro. The Flat hierarchy is title/count; existing role/buff filters and optional
find field; distinct dark recipient rows with thin edges; next-recipient status;
footer gear/help/count. The conceptual portrait/name/role/icon hierarchy uses
actual existing entry fields; do not add speculative player levels, spell data,
role inference, cast actions or a second scan to imitate decorative mock text.

Keep existing compact/pill, title hidden, portraits, two-column, scrolling,
filter/bar visibility, counters, row marks, duration bars, fonts/scales, resize,
clickthrough, combat, dead/ghost and covered states. A normal row can use slightly
more internal spacing if FitRows/height/viewport are updated consistently;
compact sizing retains its existing purpose. At minimum width, truncate names
before icons; never overlap click targets or remove required state reasons.

Selected/next row uses a restrained edge/outline or existing wash, preserving
class colors and the explicit next indicator where supported. The footer's
next-recipient text comes from the actual secure next-button entry and bound
spell/rank, not an aggregate grouped display entry or stale selected GUID. Keep
folded selection text accurate, including next preview off and counters hidden.
Reuse existing status data and tooltips; do not claim a cast exists when disarmed.

The close button remains hover/focus discoverable under the existing contract;
do not turn it into a permanent missing-title gap or cover count/help text. Keep
keyboard close and current clickthrough behavior. Styling the close control
does not create a secure keyboard action or alter the close authorization guard.

```text
BuffRadar                              4 Need Buffs
[All] [Tank] [Healer] [DPS]    [existing buff filters]
--------------------------------------------------
[portrait] Alia        (Tank)       [offered buff]
[portrait] Bren        (Healer)     [offered buff]  <- selected
--------------------------------------------------
Next: Bren - Fortitude (Rank 2)
[Settings]                            Casts: 12 / 48
```

This textual outline expresses hierarchy, not an addition of controls absent
from the approved existing feature set. Caption names/stats are fixture data.

## Settings Shell and Every Owned Dialog

Replace native ButtonFrame/bottom-tab chrome with one flat owned frame and six
left-navigation buttons retaining stable keys: look, alerts, buffs, behavior,
data, readiness. Keep `cfg.tabBtns`, `cfg.panels` and their original page identities
so search/K/navigation tests and entry points continue to work. Use the current
content width (approximately 600 units), add approximately 176 sidebar units and
outer padding instead of compressing all existing page coordinates. Update
CONFIG_WIDTH, content anchors, fit-to-screen scale and bounds together; content
height stays sufficient for current controls. No new scrolling architecture is
required merely for shell replacement.

Move page buttons into the sidebar and preserve K's tab role/order/selection.
Remove native bottom-tab depth/clamp assumptions rather than retaining hidden
phantom space. Use a small title/search/actions strip, clear current section,
content panel and existing footer navigation/status. Sidebar labels wrap when
needed in long translations. Simple Mode still exposes its intended common
controls, hides advanced pages/search consistently, and retains Show All Settings.

Preserve existing search and Actions models, results paging, context-free modal
openers, edit focus, Enter/Escape commit/cancel, F1 narration, controller D-pad,
modal priority and return-to-owner routes. An inline subpanel need not be reparented
into the page to match the concept: current overlay/modal semantics can remain,
with consistent flat chrome and explicit Back/Close. Do not duplicate an editable
saved-rank field; the rank panel remains one limit selector plus learned evidence.

Coverage checklist: all six main pages; Spell Ranks; Blessings by Class; assignment
picker/preview/role editor/blockers/exception editor; raid coverage/preparation;
subgroups; caster coordination; practice; Daily options/tasks; Auto Theme Priority;
Theme Preview; Why-player actions; Actions/search; import/export/profile reports;
first-cast/support diagnostics; Supplies; self strip/coverage matrix; workflow
notices and quick setup. Inventory actual factories and record any intentionally
native exception, rather than claiming completion from one screenshot. Restyle
factories/controls consistently; do not redesign their business behavior.

```text
[Find Settings And Actions]              Buffs / Spell Ranks
-----------------------------------------------------------
Window          | Spell Ranks
Alerts          | Buff                  Highest Rank To Cast
Buffs           | Fortitude             [Rank 2          v]
Behavior        |                       Learned: Rank 1, 2, 3
Ignore & Stats  | Divine Spirit          [Highest Known   v]
Readiness       | [Use Highest Known For All] [Undo]
                | [Back To Buffs]
```

## Combat, Persistence and Verification Gates

Main/secure frame geometry, parenting, protected attributes and related layout
never change in combat. ApplyAppearance retains its pending flag and existing
post-combat replay. UIStyle defers affected main row/panel restyles during combat
and applies once safely; it never makes a partial protected mutation then hopes
pcall will recover. Ordinary dialogs follow their existing combat/death hide or
disable policy. New cosmetic pending state is local and bounded; no repeated
callbacks/timers are needed. Palette changes still use existing preference/preview
transactions and future-schema guards; no data migration or profile-format change.

Focused tests first prove style roles, idempotent registration/pool reuse, template
fallbacks, palette refresh/preview cancel, Auto/manual independence, no preference
mutation from styling, six sidebar routes/search/modal back, long translated
labels, Simple Mode, keyboard/controller/narration, and rank/town UI preservation.
Exercise main width extremes, small screen/config scale, compact/pill/title-off,
two columns, scrolling, selected/grouped entries, covered/combat/dead/paused state,
hover close and clickthrough. Assert real selected recipient/spell status and
no added aura reads/scans/timers from style refresh. Check secure writes and
deferred restyling around combat, including a palette preview active at combat edge.

Generate current implementation visuals for main and all six pages plus a
representative rank modal, translated page and combat/empty state before final
review; label fake-client renders as mocks. Existing approved concepts establish
direction, not proof of finished rendering. Record remaining live-client taint,
input/accessibility and actual screen-fit checks as Unverified.

Run full gate, real luacheck 1.2.0, locale/callsite checks, Lua limits and quick
raid stress after integrated changes. Verify new module packaging and TOC parity.
Independent auditor must inspect final integrated diffs and actual check outputs.
Finish with exact local artifacts/exit codes and limits; do not merge or publish.
