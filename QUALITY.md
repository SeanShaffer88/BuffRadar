# BuffRadar — Quality Scorecard

Scored under the Elite Software Master Prompt v1.1 (§17), from evidence only.
Updated: 2026-10-25, at the adoption of the prompt and the close of 1.6.0.
Re-checked at the close of 1.7.0 (same day): **scores unchanged** — the new
code is Unverified in game like everything since 1.3.2, so no dimension may
honestly move yet; what grew is the evidence base (corpus 174→184 steps,
185 German) and the shipped share of the enhancement program (10→20 of 50).
Re-checked again at the close of 1.8.0 (same day): **scores unchanged** for
the same reason; the evidence base grew to 247 steps (238 German), the
program stands at 40 of 50, and the product is Forever-only from 1.8.0.
Re-checked at the close of 1.9.0 (same day): **scores unchanged** for the
same reason; the evidence base grew to 241 steps (242 German), and the
50-item program is **complete** — 44 shipped, 3 duplicates resolved,
3 parked under investigation with their reasons recorded.
Re-checked at the close of 1.10.0 (same day): **scores unchanged** for
the same reason; the evidence base grew to 245 steps (246 German), and
a SEAN-requested 10-item customization batch shipped (saved themes,
row spacing + icon size, coverage part toggles, per-kind alert sounds,
tooltip detail levels, row color marks, group-by-buff view, buff
priority order, window strata + click-through, name formats).
Re-checked at the close of 1.13.0 (2026-11-11): **scores unchanged** —
the evidence picture changed, the score does not move on one field run.
1.12.0 was verified in game by SEAN on Forever 1.60.1.70862, which
retires the "Unverified since 1.3.2" basis for the core through 1.12.0;
the 1.13.0 additions (apicheck export, ignore-list export/import,
`/br summary`, CI + packaging) are Unverified in game, and the
multi-user coordination behaviour still has no second-user field
evidence. The 1.12.0 GitHub Release originally shipped with no assets;
assets were backfilled and 1.13.0 was published through the tag
workflow on 2026-11-11 (see docs/DECISIONS.md).
Re-checked at the close of 1.14.0 (2026-11-11): **scores unchanged** —
the release adds three off-by-default options (fast aura, modifier
clicks, pull-timer flash), the Data.lua split, and the release
pipeline repair; all of it is Unverified in game, and the two
un-parked items (#8, #19) stay Unverified until SEAN's field pass.
The trial-run corpus grew with steps for each new behaviour.
Re-checked at the close of 1.15.0 (2026-11-11): **scores unchanged** —
the release builds #33 (the last parked item), the coverage-line pull
countdown, custom group-cast pairs, a group-cast keybind, and finishes
the file split (Config.lua, Slash.lua); all of it is Unverified in
game. The trial-run corpus grew with steps for each new behaviour.
Re-checked at the close of 1.15.1 (2026-11-11): **scores unchanged** —
a layout-only fix release driven by SEAN's first 1.15.0 captures (the
first in-game evidence for the settings window since 1.12.0); the main
window and list are now field-verified at 1.15.0, and 1.15.1's own
layout is Unverified until his re-check.
Re-checked on 2026-11-16 after SEAN reported that every release through
1.15.31 passed in game: the UX field-test waiver is **closed**. UX moves
2→4 and Correctness 4→5, as this scorecard set out; **total 69→74**.
Multi-user coordination is covered by that report. 1.15.32
(Shadowguard watch) and 1.15.33 (input hardening) passed their checklist
steps in game later the same day (SEAN); no score changes. 1.15.34 (file
split Slices E–G, subtle row hover highlight) is Unverified in game.
Re-scored the same day against the current tree (1.15.32): stale rows that
still described the single-file layout, the parked items and the 1.10.0
corpus were brought up to date. Feature completeness 3→4 (program done,
nothing parked), Performance 3→4 (budget defined and gate-enforced; the
performance waiver is **closed**), Diagnostics 3→4 (the diagnostics pass
shipped). Maintainability stays 3: the main file is back near 9,700 lines.
**Total 74→78.**
Re-checked at the close of 1.27.0 (2026-12-02): **scores unchanged** — the
settings-window reskin is a presentation change inside the existing
`UIStyle` module, scoped to the settings root so the main window's themed
look is untouched; it is Unverified in game, so no dimension may honestly
move yet. The evidence base grew by the native-settings-skin smoke step.
Re-checked at the close of 1.27.1 (2026-12-03): **scores unchanged** — the
visual fix pass (plain sidebar list, taller shell, slider and scrollbar
fixes, swatch border) is again presentation-only inside `UIStyle`,
`SettingsLayout` and one shell constant; SEAN's 1.27.0 screenshots are
field evidence for what was wrong, and the fixed look is Unverified in
game until his next pass, so no dimension moves. The skin smoke step
grew to cover each fix.
Re-checked at the close of 1.32.0 (2026-12-06): **scores unchanged** — the
release is the modularization pass plus docs and the release-workflow luacheck
job, all Unverified in game, so no dimension may honestly move.
Re-scored after the modularization pass: Maintainability 3→4 and
Modularity 3→4 on gate evidence (the core split into
Spellbook/Scan/Casting/Events/Macro and Config/Assignments leaves no file
over ~3,300 lines, with shared scan/cast state owned by the core and
published on `X.Core`); **recorded total 78→81 at the time**. The split is Unverified in game,
so no other dimension moves. The 40-player `/br perf` field workflow is now
documented in `docs/PERF_FIELD.md`.
Rechecked against unreleased 1.33.7 R4 (2026-12-25): **scores unchanged**.
The four window companion modules reduce Window.lua from 3,331 to
2,364 lines; the largest runtime module is Config.lua (2,968 lines).
The exact local gate passed 4,265 steps; official Luacheck 1.2.0
reported zero findings on 42 files. Actual [solo Settings/Quick Setup
field checks](docs/FOREVER_1.33.7_R4_FIELD_20261225.md) passed, with
the preserved original installation and SavedVariables bytes verified.
This scoped evidence does not qualify protected casts, groups, combat,
controller, speech or 40-player performance.

Scores are 0–5 per dimension (3 = meets the bar with evidence); the weighted
total uses the §17 weights. A release under this regime requires: total ≥85,
no dimension below 3, and no Fail. **The current weighted total is 81.8 / 100**
(sum of weight × score / 5; weights total 100). This corrects the arithmetic
of the existing rows, not their scores or evidence. Historical recorded totals
above are retained.

| Dimension (weight) | Score | Verdict | Evidence |
|---|---|---|---|
| Correctness (14) | 5 | Pass | Full gate green (Lua 5.1 compile, luacheck 0/0, locale, trial run × 7 fake-client setups, 0 errors) and every release through 1.15.31 passed in game (SEAN, 2026-11-16). |
| Security & privacy (12) | 4 | Pass | Risk Tier 0: no network, no credentials, no data leaves the client; SavedVariables are local settings/stats only. Addon comms ride the game's group channel on one prefix; assignment/blessing-plan messages are trust-gated (leader/assistant; paladin for blessings). `SECURITY.md` present. |
| Robustness (11) | 4 | Pass | SavedVariables v2→v24 migration and detached nested validation are smoke-tested, including future/over-limit preservation and explicit recovery; handlers are pcall-wrapped so one bad event can't kill the addon. |
| Feature completeness (9) | 4 | Pass | Core purpose complete. The approved 50-item program is **complete** with **nothing parked**: 44 shipped by 1.9.0, three duplicates replaced in-batch (#23, #10, #15), and the three parked items built later (#8 and #19 in 1.14.0, #33 in 1.15.0). Three further suggestion lists are done except one platform limit recorded in `docs/SUGGESTIONS.md` (#13: the game does not let addons auto-cast, so out-of-range players get a notice instead). Not 5: that limit. |
| Performance (8) | 4 | Pass (waiver closed 2026-11-16) | Budget defined 2026-11-16 (`docs/DECISIONS.md`) and enforced by the trial run on every push: a worst-case scan (every player missing every buff) reads ≤8 auras per player, grows linearly from 20 to 40 players, and averages <5 ms in the fake client (measured: ~5.75 reads per player, ~0.7 ms for 40 players). Scans are event-driven, coalesced to one per 0.1 s and ticked every 0.4 s; rows are pooled. The core split moved scan/cast code without touching the scan path. Not 5: the in-game target (`/br perf` average ≤2 ms, worst ≤8 ms in a 40-player raid) has no field numbers yet; the capture workflow is now documented in [docs/PERF_FIELD.md](docs/PERF_FIELD.md). |
| Maintainability (7) | 4 | Pass | The original core split plus R4's WindowPosition/WindowTheme/WindowRows/WindowCoverage leaves Config.lua largest at 2,968 lines; Window.lua is 2,364 and Assignments.lua 2,721. Every runtime file compiles with Lua 5.1 local/upvalue headroom (tools/lualimits.py). Not 5: Settings and assignment UI remain substantial modules; further separation needs a real cohesion/behavior benefit. |
| Modularity (6) | 4 | Pass | Both TOCs load the same addon-private modules. SavedVariables owns DB load and migration; the core owns shared state (`seen`, `pending`, `macro`, `bookState`, `scanCtl`) and publishes it plus each module's entry points on the narrow `X.Core` interface; `X.CfgUI` carries the settings widgets to `Assignments.lua`. Window and Minimap own their frames; R4 delegates row visuals, coverage, placement and theme to focused companions without creating another secure pool. Remaining shared tables are owned, published references rather than shared-by-convention. Not 5: substantial remaining settings/assignment UI coupling and limited native exercise of the current boundaries. |
| UX & accessibility (6) | 4 | Pass (waiver closed 2026-11-16) | The UI is complete in code and smoke, and SEAN's in-game field test passed for every release through 1.15.31 on Forever (reported 2026-11-16). R4 solo field checks verify actual Settings visibility, wizard ownership and keyboard Close/Exit Navigation. Offline tests cover essential row cues and enlarged/localized layout. Not 5: current native row cues, speech, controller, contrast and group/combat UI remain unverified. |
| Scalability (5) | 3 | Pass | Host caps group size (40); scan cost is linear in roster size and throttled; the row pool is capped at 15 with overflow counted on the coverage line. 10x/100x testing is not applicable to a host-capped addon; the cap behaviour is smoke-tested. |
| Idiomatic quality (5) | 4 | Pass | luacheck 1.2.0 at strict settings: 0 warnings / 0 errors; project checkers (compile, limits, locale) green; consistent style across the file. |
| Test & corpus evidence (5) | 4 | Pass | Unreleased R4: 4,265 steps across seven fake-client setups, all coordination/raid stress/relog and ten packaging regressions; see [exact field record](docs/FOREVER_1.33.7_R4_FIELD_20261225.md). Current hosted CI and Windows/POSIX parity remain pending, and broader live checks remain open. The corpus only grows. Line-coverage percentage is not measurable for this stack, so the corpus fraction is the recorded evidence. |
| Self-documentation (4) | 4 | Pass | Section banners and why-comments throughout; the [architecture guide](docs/ARCHITECTURE.md) records ownership, private interfaces, secure flow, the 15-button viewport contract and test evidence. `AGENTS.md` keeps project rules; the root README links the module map, versioned [status API](docs/STATUS_API.md) and [roadmap](docs/ROADMAP.md). |
| Documentation (4) | 4 | Pass | Four-doc set per edition (README / FEATURES / DESCRIPTION / CHANGELOG) plus `tools/README.md`, in-game help covering every command, `SECURITY.md`, and `## TL;DR` openings on all three READMEs (added at adoption). Checked against the code at every release. |
| Diagnostics & supportability (4) | 4 | Pass | `/br selftest` (versioned paste-able block), `/br debug`, `/br apicheck [export]` (client API probe), `/br buffcheck` (spell table vs live client), `/br perf` (separate CPU timing buckets and total addon memory), `/br why <name>` (the deciding listing check) and the Nearby Player Diagnostics panel. Local only; nothing is sent anywhere. Not 5: no stable error IDs — the game's error frame carries those. |

**Total: 81.8 / 100.** No dimension is Fail and none is below 3. Both major
waivers SEAN approved on 2026-10-25 are closed: the UX field test
(passed through 1.15.31) and the performance budget (defined and
gate-enforced, 2026-11-16). The modularization pass moved Maintainability
3→4 and Modularity 3→4 on gate evidence: `BuffRadar.lua` and `Config.lua`
are split into focused modules with owned, published shared state (no file
over 2,968 lines in R4). The ≥85 release bar is not met. Prior release
approvals are historical and do not waive current gates; release requires
applicable evidence or a specific approved exclusion. The honest path upward is real work:
in-game `/br perf` numbers from a 40-player raid (performance 4→5, ≈+1.6,
workflow in [docs/PERF_FIELD.md](docs/PERF_FIELD.md)) and Scalability, the only
remaining 3-scored dimension, earning a 4 (+1.0). Self-documentation already
scores 4. Even these two improvements would raise the total only to 84.4;
reaching 85 still requires further evidence. No score changes are claimed here.
