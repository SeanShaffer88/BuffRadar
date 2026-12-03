# Show on Window Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One settings section and one `/br part` command that switch each visible part of the BuffRadar window on or off.

**Architecture:** Five new boolean preferences (schema 31) gate existing widgets inside Window.lua's existing layout paths; one table `X.windowParts` maps part names to preference keys and drives both `/br part` and the settings checkboxes. No new frames, timers or secure-script changes.

**Tech Stack:** Lua 5.1 (WoW: Forever 16001), Python 3.14 + lupa fake-client smoke tests (`tools/smoke51.py`), `sh tools/gate.sh`, luacheck 1.2.0.

**Spec:** `docs/superpowers/specs/2026-12-03-show-on-window-design.md`

## Global Constraints

- `DB_VERSION` 31. Bump the pins in `tools/smoke51.py`, `tools/audit51.lua`, `tools/town_pause51.lua`, `tools/wow_settings51.lua`; `AGENTS.md` says "currently 31".
- New keys, all boolean, default `true`: `showCount`, `showRoleTabs`, `showRowIcons`, `showNextLine`, `showSetupTip`.
- Migration `< 31`: `showRoleTabs = (saved.showStrip ~= false)`.
- Part names, exactly: `title count tabs strip finder border portraits icons next counter tip`. `portraits` maps to `compact` inverted.
- Window.lua: add **no** file-scope locals (main chunk 187/200). Use `X.` fields.
- Preference writes go through `X.SetPreference(key, value)`; keys must be in `ordinaryPreferences`.
- Every user-visible string: `Data.lua` + deDE, frFR, esES, ruRU, zhCN; no literal text inside `Print(...)`. Add `part` to `ROOT_COMMANDS` (and its words to `OPTIONS`) in `tools/localecheck.py`.
- Never `SetScript("OnClick")` on a secure button. Layout writes only when `X.SecureWriteAllowed()`.
- Minimal chrome and Simple mode keep overriding all parts.
- Changelog in plain player English; "Not yet tried in the game"; developer notes under "Behind the scenes".

## Review Focus

- Role filter set to Tank, then tabs hidden: the filter keeps working (`/br filter` changes it, list stays filtered); turning tabs back on shows the highlighted chip.
- Strip off but tabs on (and the reverse): the toggle bar shows with only the chosen half, and rows sit directly under it with no gap.
- "Next buff" line hidden: the window shrinks by 16 px and the cast-next key binding still fires on the armed entry.
- Toggling a part in combat: no protected layout write; it applies when combat ends.
- Grid layout with row icons off then back on: icons reappear in list view (the icon cache is cleared when hidden).

---

### Task 1: Schema 31 preferences

**Files:**
- Modify: `BuffRadar/SavedVariables.lua` (`DB_VERSION`, defaults near `showStrip` line 107, sanitize via `IsBoolean`, `ordinaryPreferences` string line 183, `Migrate` near line 654)
- Modify: `BuffRadar/Profiles.lua` (EXPORT_KEYS and the appearance section next to `showStrip`)
- Modify: `BuffRadar/Support.lua` (snapshot `put("settings.<key>", ...)` for the five keys)
- Modify: schema pins in the four test files, `AGENTS.md`
- Test: `tools/smoke51.py`

**Interfaces:**
- Produces: `db.showCount`, `db.showRoleTabs`, `db.showRowIcons`, `db.showNextLine`, `db.showSetupTip` (booleans, never nil after load).

- [ ] **Step 1: Write the failing tests** in `tools/smoke51.py`:
  - step "show on window: defaults and migration": a fresh DB has all five keys `== true`; a v30 save with `showStrip = false` loads with `showRoleTabs == false`; a v30 save with `showStrip` absent loads with `showRoleTabs == true`; `dbVersion == 31`.
  - extend the corrupt-save fixture: each key set to `"yes"` loads as `true`.
- [ ] **Step 2: Run** `sh tools/gate.sh` — expect the new step and schema pins to FAIL.
- [ ] **Step 3: Implement** the defaults, sanitize, `ordinaryPreferences`, migration line with a `-- v31 adds the Show on window parts` comment, profile/export keys, support snapshot, pins to 31.
- [ ] **Step 4: Run** `sh tools/gate.sh` — expect PASS.
- [ ] **Step 5: Commit** `feat: add Show on window preferences (schema 31)`.

### Task 2: Window behaviour and `/br part`

**Files:**
- Modify: `BuffRadar/Window.lua` — `BarHeight` (line 104), `RefreshStrip`/`BuildToggleBar` chip visibility, `ApplyRowLayout` (`countText`, line 1443), `RenderRowIcons` (line 1698), `PaintQueueLayout` (line 1986), onboarding (line 2286), end-of-file commands after `X.ext.align`.
- Modify: `BuffRadar/Data.lua` + 5 locales, `tools/localecheck.py`
- Test: `tools/smoke51.py`

**Interfaces:**
- Consumes: Task 1 keys.
- Produces:
  - `X.windowParts` — array of `{ name = "count", key = "showCount", invert = false, label = L["Player count"] }` in the spec's order (`title count tabs strip finder border portraits icons next counter tip`).
  - `X.SetWindowPart(name: string, on: boolean) -> boolean` — false for unknown names or a refused `SetPreference`; on success reapplies appearance, row layout, geometry, counter, chips, then `X.Refresh` and `X.RefreshConfig` when present.
  - `X.WindowPartOn(name: string) -> boolean|nil`.
  - `X.ext.part(rest)` — no args: prints each part with on/off; `<name> on|off`: sets it and prints the new state; otherwise prints usage plus the name list.

- [ ] **Step 1: Write the failing smoke step** "show on window: each part hides and returns" using the 7-raider setup from the minimal-grid step (`tools/smoke51.py:6729`). Assertions:
  - `slash("part count off")` → `db.showCount == false` and `countText` not shown; `on` restores.
  - `slash("part tabs off")` with `showStrip` true → `BuffRadarChipALL` hidden, `BuffRadarStrip1` still shown; `part strip off` too → the toggle bar is hidden and the first row's top offset equals the header height.
  - `slash("filter tank")` while tabs are off still sets `db.roleFilter == "TANK"`.
  - `slash("part icons off")` → every row's `icons[1]` hidden; `on` → `icons[1]` shown again on a row with a missing buff.
  - `slash("part next off")` → `frame.nextStatus` hidden and frame height 16 lower than with it on.
  - `slash("part tip off")` with `db.wizardSeen = false` → `frame.onboardText` hidden.
  - `slash("part portraits off")` → `db.compact == true`.
  - `slash("part bogus off")` and `slash("part count maybe")` change nothing.
  - In combat (`env.InCombatLockdown = function() return true end`), `part next off` performs no layout write; after combat ends the line is hidden.
- [ ] **Step 2: Run** `sh tools/gate.sh` — expect FAIL.
- [ ] **Step 3: Implement**:
  - `BarHeight`: 18 when `HasAnyBuff()` and not minimal and (`showStrip` or `showRoleTabs`).
  - Strip buttons only with `showStrip` (hide in `RefreshStrip`, reset `stripState` on change); chips `SetShown(db.showRoleTabs)` in `X.RefreshChips`.
  - `countText:SetShown(db.showCount ~= false)` in `ApplyRowLayout`.
  - `RenderRowIcons`: treat `not db.showRowIcons` like grid mode (hide and clear `cMissing`).
  - `PaintQueueLayout`: `nextShown = nextShown and db.showNextLine ~= false` before the minimum-height check.
  - Onboarding: `onboardShown = not Minimal() and not db.wizardSeen and db.showSetupTip ~= false`.
  - Strings: one label per part, "%s: on" / "%s: off" messages, a usage line listing the names, and a heading for the list.
- [ ] **Step 4: Run** `sh tools/gate.sh` and `luacheck` on the changed files — expect PASS, 0/0; `py -3.14 tools/lualimits.py` shows Window.lua still ≤ 187 main-chunk locals.
- [ ] **Step 5: Commit** `feat: switch window parts on and off with /br part`.

### Task 3: Settings section "Show on window"

**Files:**
- Modify: `BuffRadar/Config.lua` (new checks on the `look` page; `RefreshConfig` sync), `BuffRadar/SettingsLayout.lua` (`definitions.look` gains `{"parts","Show on window"}` after `layout`; `fields.parts`), `BuffRadar/Data.lua` + 5 locales.
- Test: `tools/smoke51.py`, `tools/wow_settings51.lua` if it enumerates look sections.

**Interfaces:**
- Consumes: `X.windowParts`, `X.SetWindowPart`, `X.WindowPartOn` from Task 2.
- Produces: `cfg.partChecks[name]` checkbox per new part (`count tabs icons next tip`).

- [ ] **Step 1: Write the failing smoke step** "show on window: settings section": the look page has a `parts` section; it holds `titleCheck borderCheck compactCheck stripCheck findCheck counterCheck` and the five new checks; clicking `cfg.partChecks.count` sets `db.showCount == false`; `slash("part count on")` then `X.RefreshConfig()` shows the box checked; the `alerts/counter` section no longer lists `counterCheck`, and `layout` / `visibility` no longer list the moved checks.
- [ ] **Step 2: Run** `sh tools/gate.sh` — expect FAIL.
- [ ] **Step 3: Implement** the five checks with `MakeCheck` calling `X.SetWindowPart(name, checked)`, tooltips saying the matching `/br part` command, `RefreshConfig` sync, and the `fields` move (`layout` keeps `growCheck twoColCheck minimalCheck gridCheck displayBtn`; `visibility` keeps `pillCheck minimapCheck fadeSlider`; `counter` keeps its reset button via `labelSections`).
- [ ] **Step 4: Run** `sh tools/gate.sh` and luacheck — PASS, 0/0.
- [ ] **Step 5: Commit** `feat: Show on window settings section`.

### Task 4: Player docs and release notes

**Files:**
- Modify: `editions/forever/CHANGELOG.md` (`## Unreleased`), `editions/forever/FEATURES.md`, `editions/forever/README.md`, `docs/FOREVER_RELEASE_CHECKLIST.md` (new "## Show on window" section with manual steps per part), `docs/DECISIONS.md` (dated entry: why a checklist section, not edit mode or presets).

- [ ] **Step 1:** Write the entries (plain English, "Not yet tried in the game", schema note under "Behind the scenes").
- [ ] **Step 2: Run** `sh tools/gate.sh` (packaging and doc checks) — PASS.
- [ ] **Step 3: Commit** `docs: Show on window notes and field checklist`.
