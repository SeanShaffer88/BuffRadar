# Rank Cap Settings and Later Visual Review

Sequence: finish and audit the local raid stress harness first; implement this
small rank-settings slice next; then prepare alternate visual mockups for user
review. All work remains local. No merge, tag, release or automatic application
of a new theme/layout is authorized by this plan.

## Current Boundaries

`BuffRadar.lua` owns discovered spell ranks, supported buff definitions and cast
selection. `/br rank KEY 1-20|max` already writes `rankCap.KEY` through
`X.SetPreference`. `SavedVariables.lua` bounds the map to 256 entries and ranks
1-20. `Preferences.lua` already supports rank-cap leaf updates, nil clearing,
bounded undo and future-schema refusal; `Profiles.lua` already exports/imports
rank caps. `Intelligence.lua` already refreshes the queue after rank-cap changes.
These remain canonical. One necessary admission gap must also be addressed:
the current slash definition check and RankCapFor resolve ordinary BUFF_DEFS /
myBuffs only, while known blessings live separately in blessKnown/blessKeys.
Expose every known blessing family and connect its normal spell to the same cap
policy; displaying a stored but ineffective blessing cap is not acceptable.

The existing Buffs tab has sixteen rows in two columns, each with a checkbox,
196-pixel label and rebuff-time field. Adding another inline dropdown would crowd
both labels and translated text. Add one `Spell Ranks…` launcher to its lower
action area, with existing controls re-anchored only enough to prevent overlap.
Use a separate paged settings subpanel rather than making the main page wider.

## Textual Mockup Before UI Implementation

```text
Buffs
Buffs to Offer                      Rebuff Time
[x] Power Word: Fortitude             [30] seconds
[x] Divine Spirit                    [  ] seconds
...
[Reset Buff Order] [Spell Ranks…] [Blessings by Class]

Spell Ranks                                      [Close]
Choose the highest rank BuffRadar may cast for each buff.
Applies to this account's settings; profiles also save these choices.

Buff                         Highest Rank to Cast
Power Word: Fortitude         [Highest Known                 v]
                             Currently learned: Rank 3
Divine Spirit                [Rank 1                        v]
                             Currently learned: Rank 2

[Previous]               Page 1 of 2                  [Next]
[Use Highest Known for All Buffs]
Changes save immediately. Undo restores your last change.
```

Dropdown choices: `Highest Known`, then each independently observed learned rank
1-20 in ascending order. `Highest Known` clears the cap; it follows future learned
ranks automatically. Explain that a target's level may require a lower rank and
that the existing cast method still governs casting. Avoid claims about exact
mana savings when no reliable client data provides them.

Fixed page size (for example five buff rows) keeps control count bounded. Reserve
space for two-line translated labels/help, page controls and reset button. Long
spell names truncate visually with their full name in tooltips and narration.
Use existing frame scale, panel-position, close and modal navigation conventions.

## Small Private Interfaces

Add one core read-only model entry point, e.g. `X.RankCapSettingsModel()`, returning
fresh bounded plain data: `available`, `reason`, and ordered supported learned
buffs `{key, name, savedCap, learnedRanks, highestKnown, rankEvidenceComplete}`.
Build it from existing `myBuffs`, all `blessKnown` families and rank caches; never scan the
spellbook from a UI getter, return mutable rank-cache references, or infer learned
ranks from an ordinal when rank text is unavailable. Exclude arbitrary custom
buffs and the synthetic `BLESSINGS` aggregate. Use each BLESS_* family key,
including known families not chosen in the per-class myBlessing defaults. Extend
the existing slash admission and canonical spell-name/key resolver narrowly so
these keys set effective caps and CLI/UI remain consistent. Preserve current
greater/group-spell policy: single and greater spell rank numbers are different
scales, so do not silently impose a single-spell cap on the greater version.
Explain that scope in panel help. If greater-rank limits are desired, that needs
a separate explicit design rather than duplicate/ambiguous keys.

Config consumes that model and writes only through
`X.SetPreference('rankCap.' .. key, value, 'ui')` using the actual existing source
argument signature. Whole-map reset uses one transaction through the same
preference layer, producing one undo entry. Reuse the existing validation/results;
no direct DB assignments, duplicate cast algorithm, new schema or external API.
Config owns `X.OpenRankCapSettings()` and its modal/search/navigation setup.
Add `/br rank settings` in the core's existing rank handler to open the same
panel, preserving all existing list/set/max syntax. Do not grow Slash.lua's
near-limit upvalue closure for this path. Keep the edit current if the slash command,
undo, profile load or spellbook refresh changes the underlying model.

All edits validate admission and current state when activated, not only when the
dropdown opens. Honor preference-layer errors and show an existing suitable
localized reason instead of claiming success after refusal.

## Persistence and Edge Cases

Caps retain the existing account-wide-by-buff key scope, including the existing
profile/character-context behavior; no new per-character store is introduced.
Highest Known is nil, not zero or twenty. A numeric cap stays fixed when a higher
rank is learned. Stored caps not currently learned (another class, imported
profile, a different spellbook) remain intact. If a visible buff has such a cap,
display `Saved Limit: Rank N` without falsely marking it learned; offer Highest
Known and actual learned choices. Do not silently clamp or erase it on opening.
Reset All explicitly clears the account's complete rank-cap map, including caps
for other classes, and says so in its tooltip; bounded undo restores the map.

Incomplete rank evidence shows an explanatory status. Highest Known remains a
safe selectable default/reset; do not invent additional rank choices. A known
single-rank buff may show Highest Known and that rank; zero supported buffs shows
an empty-state message. Forever alone exposes the launcher; Retail retains its
existing unsupported message through the slash entry point.

Combat/death block opening or committing edits using existing native/session
guards. Combat transition closes or disables the modal consistently with current
settings behavior; stale dropdown callbacks revalidate before writing. Future
SavedVariables schemas stay read-only, including reset. Opening or refreshing
the panel must never mutate preferences or arm a new secure action by itself.

## Navigation, Search and Localization

Register the launcher, dropdowns, pager, reset and Close with the existing K
navigation model. Narration includes buff name, saved limit and observed highest
rank; normal keyboard and controller adjustment/select/back use existing
contracts. Disabled/hidden/page-recycled controls cannot retain old buff actions.
Escape returns to the owning settings context without losing the active tab.
Search for rank, spell rank, cap, highest, cheaper and `/br rank` opens/focuses
this panel; add buff-specific search labels without an unbounded search registry.
Simple Mode retains its current hidden-advanced-settings contract and provides
the existing Show All Settings path; do not silently change mode on panel refresh.

All user-visible labels/help/errors require L entries and translations in deDE,
esES, frFR, ruRU and zhCN. Preserve spell names supplied by the client. Check
format placeholders, translated length and German completeness. Use familiar
words in help and Proper Case in navigation titles/section headings.

## Ownership and Verification

After controller approval and harness completion, implementer owns the narrow
core getter/slash entry, Config subpanel, locale strings and focused smoke tests.
Controller owns user-facing notes and mockup artifact delivery. An independent
auditor verifies final changes and completed evidence. Preserve concurrent work;
do not restructure unrelated portions of the already-large Config module.

Focused tests must cover opening through settings/search/slash; numeric cap and
Highest Known affecting actual offered spell rank; a lower-level recipient;
single/incomplete/unlearned saved ranks; all known blessing families including
Might/Wisdom when Kings owns the class default; spellbook refresh; page recycling;
profile roundtrip/load, undo and full reset; Retail refusal; combat/death/future
schema refusal; translated labels; keyboard/controller/narration reachability.
Record the text mockup before code, then render a visual mockup of the actual
rank panel before reporting its design complete. Run Lua 5.1 smoke/full gate,
real luacheck, locale checks and the newly completed quick raid stress profile.
UI mocks are not in-game evidence; live controller/client results stay Unverified.

## Existing Theme Inventory for the Later Mockup Phase

`Data.lua:1903-1944` defines four base palettes (Midnight, Crimson, Forest,
Parchment), ten UI palettes (ElvUI, EllesmereUI, AnoUI+, Wick's UI, Ultimate
Forever UI, ForeverForge UI, DaylightUI, MeredanUI, NazgrelUI, Reforged UI), Auto,
plus existing custom/saved theme support in Window. Auto checks fully loaded addon
IDs in editable priority order and falls back to Midnight. Theme preview stages
colors with apply/cancel protection. This is palette matching, not automatic
inheritance of another addon's fonts, spacing, frame skins or layout.

Use the existing provider inventory to choose representative flat, restrained
fantasy and compact visual families; do not assume a particular addon is Sean's
installed UI. Claim an exact visual match only when supported by reference
evidence. Keep layout/skin separate from automatic color-palette selection.
Prepare side-by-side mockups covering
normal people rows, selected recipient, grouped rows, compact/pill state and
combat/empty states. Keep current layout as the reference option. User reviews
those artifacts before any alternate runtime design is implemented.

Later settings mockups must inventory every current page: Window, Alerts, Buffs,
Behavior, Ignore & Stats, Readiness, plus their subpanels. Priorities: consistent
section hierarchy and descriptive labels; persistent search and undo context;
separate common actions from advanced rules; visible state/reason for disabled
actions; aligned field/value/help placement; remove slash-only discoverability
where an existing action should have a control; readable localized text; stable
keyboard/controller focus; restrained progressive disclosure. Inventory each
page's empty/error/combat states and illustrate reusable page, editor and report
patterns that address them. No broad settings redesign is part of
the rank implementation slice and no alternate layout is applied automatically.

Subpanel checklist for that later review: Blessings by Class; Class & Role
Assignments; assignment picker, preview, role editor, blocker list and exception
editor; Raid Coverage; Raid Preparation and personal preparation; Subgroup
Responsibilities; Caster Coordination tabs; Practice; Daily Options; Auto Theme
Priority; Theme Preview; Why-player action; Actions and settings search; and the
new Spell Ranks panel. Also inventory external linked task/report windows before
claiming every settings flow reviewed. The six main tabs are not the full surface.
