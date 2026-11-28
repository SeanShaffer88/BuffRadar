# Town and Major-City Pause Settings

Local-only design, 2026-11-28. Implementation requires controller approval of
this specification and ownership handoff. Preserve concurrent rank/UI work.
Multiwindow discussion below is a proposal only; it does not authorize code.

## Existing Behavior and Scope

`BuffRadar.lua:199-238` classifies major cities from explicit classic/modern
UI-map IDs, a bounded parent walk and English real-zone-name fallbacks.
`PauseReason` uses `pauseInCities`; Config exposes its checkbox, `/br cities`
toggles it, and Support emits the city policy. Zone-change events already request
a coalesced refresh. The current city default is true; preserve it and existing
CLI behavior. Add independent `pauseInTowns=false` so this feature is opt-in and
does not silently pause existing users in new places.

Major cities include the existing supported capitals, specifically Orgrimmar,
Stormwind and Thunder Bluff. Smaller settlements include the requested Razor
Hill and Booty Bay. A city wins classification over a contained district/inn;
turning town pause on must not also turn city pause on. No settings operation
logs out, disables the addon or edits the game. Pause uses the existing queue
disarm, parked macro and scan-suspension lifecycle.

## Detection Contract

Introduce one private location read model `{kind, evidence, mapID, zone, subzone}`
with kinds `city`, `town`, `other`, `unknown`, `instance`. Keep its names as
diagnostic display only; Support exports bounded enum/evidence codes, not location
free text. Preserve `core.InMajorCity()` compatibility by wrapping/classifying
through the canonical location logic instead of creating contradictory policies.

Town detection requires an explicit bounded settlement catalog and readable,
exact current-location evidence. There is no established generic Forever API
that reliably classifies all towns. `IsResting()` is not a town detector: inns
and camps can grant rest, and town outdoor areas may not. Friendly/contested/
sanctuary PvP flags likewise do not define settlements. Do not pause all Durotar
or Stranglethorn because their maps contain Razor Hill or Booty Bay.

For each supported settlement, keep a reviewed canonical area identifier and
fallback name with provenance. Resolve localized names using the installed
client's callable `C_Map.GetAreaInfo` or legacy `GetAreaInfo` when available;
match exact readable `GetSubZoneText` / minimap-area text, with a real-zone match
only when that zone itself is the settlement. These APIs and area identifiers
must be verified for the actual Forever profile before claiming ID-backed
coverage. Do not treat UiMap IDs as AreaTable IDs. Check legacy/modern city-map
number collisions against the selected client profile rather than assuming the
existing mixed-ID set is valid in every edition. Add explicit known interior
subareas only with evidence tying them to the town; never infer an arbitrary
inn as a town or carry a previous town classification across an unreadable
transition. English exact names provide an honest fallback on English clients.
Localized catalogs/fallbacks must be tested; translated UI strings alone do not
prove location recognition in that locale.

Minimum catalog coverage is Razor Hill and Booty Bay plus their verified
interior variants. Broader town coverage should reuse a provenance-reviewed
bounded catalog if available; otherwise list supported locations honestly in
help/diagnostics and record the limitation. No speculative huge hand-translated
list, world-map scans or new external runtime database is required. If evidence
cannot establish requested town interiors in this checkout/client, report that
specific field-verification gap rather than claiming complete coverage.

Read APIs through existing readability/type/pcall guards, including map parent
data; bound parent traversal and avoid cycles. GetAreaInfo name resolution may
be cached by locale/client for the fixed catalog, without repeated full-world
lookups. Refresh location evidence only from existing zone/world events (plus
supported resting/location events if necessary). No polling timer is introduced.

Classification priority: readable in-instance state excludes outdoor city/town
policy; confirmed city precedes town; confirmed town precedes other. Missing,
throwing or protected input yields unknown, not confirmed town. A readable
nonmatching subzone is other only with enough readable context to exclude known
city/town matches. Unknown does not pause solely because town/city settings are
enabled, does not remain stuck at the previous settlement, and is reported in
diagnostics. It must never weaken existing combat/death/secure guards.

## UI Mockup Before Code

```text
Behavior > Where BuffRadar Pauses

[x] Pause in Major Cities
    Orgrimmar, Stormwind, Thunder Bluff and other supported capitals.
[ ] Pause in Towns
    Smaller settlements, including Razor Hill and Booty Bay.
[ ] Pause in Battlegrounds and Arenas
[ ] Pause on Flight Paths

Current Location: Razor Hill — Town
BuffRadar Is Active / Paused in a Town
```

Use two distinct controls, familiar text and independent values. Explain catalog
limits/unknown recognition in the town tooltip. Preserve row spacing, current
Behavior casting controls and translated label room; re-anchor the left column
rather than overlap controls. Register search aliases for town, settlement,
Razor Hill, Booty Bay, city, capital and the slash commands. Use existing keyboard,
controller and narration registration, including visible disabled reasons.

`/br cities` retains toggle behavior. `/br towns` adds toggle behavior and may
accept explicit on/off using the existing command conventions. Add it through an
extension handler or existing scoped path without exhausting Slash.lua upvalues.
Both UI/CLI setters use the ordinary preference transaction layer for undo,
validation, failure reporting and refresh; do not directly overwrite future data.

## State, Persistence and Integration

Add `pauseInTowns` to defaults, ordinary preference validation, serialization,
profile export/import, diff classification and buff-rules grouping. Bump the
SavedVariables schema from 27 to 28 with migration smoke fixtures, preserving
existing values and defaulting the new option false. Loading an older profile
without the field must retain the current option rather than resetting it.
Future schemas remain read-only. One toggle creates one undo entry.

PauseReason returns a distinct town reason, localized `Paused in a town.`, and
idle policy. DiagnosticContext and the complete support policy/blocker enum
allowlists include town; add only bounded recognized location-kind/evidence enum
fields if useful. `/br debug` reports classification and evidence; `/br why`,
readiness/status and applicable help must explain the same active pause policy.
Do not report city when only the town option caused the pause.

Entering a supported town with town pause enabled disarms queued secure offers
and parks the owned macro using existing pause code. Leaving triggers the normal
zone event and rebuilds fresh recipients/deadlines once allowed. Toggling while
inside takes effect through one coalesced refresh. Combat/death precedence and
the current frozen-row/secure-write contract remain intact; location events may
record pending work but cannot force unsafe secure mutation. Resume determines
location afresh. Instances ignore outdoor settlement matches; battleground and
taxi policies continue independently. An ordinary wilderness inn does not count
as a town merely because resting is true.

Add all visible labels/help/reasons in English and deDE/esES/frFR/ruRU/zhCN.
Support reports retain their privacy limits. Keep user docs on/off defaults and
real-client verification state accurate; no local mock result establishes actual
Forever area boundaries.

## Required Evidence

Test all four city/town option combinations in Razor Hill, Booty Bay and each
requested capital; no cross-activation. Prove nearby Durotar/Stranglethorn
wilderness remains active, supported inn/subarea evidence works, and arbitrary
resting/wilderness inns do not become towns. Cover locale-resolved names,
unavailable/throwing/protected APIs, parent-map cycles, instances, unknown
transitions, combat/death entry/exit and fresh resume. Assert paused key/row/macro
disarming and no deadline timer chain while paused. Verify UI/CLI/search,
keyboard/controller navigation, reason/support enums, undo, schema migration,
old profiles and future-schema refusal. Run focused Lua 5.1 regressions, full
gate, real luacheck and quick raid stress after integration; preserve existing
passing rank behavior. Independently audit final diffs before local completion.

## Source Limits

Existing classifier and event behavior are grounded in this checkout. Blizzard's
generated map API source, mirrored in the UI-source repository, declares
GetAreaInfo's areaID-to-name mapping and nullable GetBestMapForUnit result:
[MapDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/MapDocumentation.lua).
That current source is reference evidence, not proof of Forever 16001 availability,
settlement IDs or boundaries. Verify against the selected client/API profile;
do not infer an IsTown contract from it.

## Multiple Windows: Proposal Only

Several simultaneous views are feasible with one canonical scan and shared
eligibility/status snapshot. The current interactive Window module owns singleton
frame/viewport/caches, row pool, selection and next-cast buttons; creating a second
copy would duplicate state and risk conflicting secure bindings, alerts and
recipient identities. Do not run another scanner or copy the module namespace.

A possible later design separates per-window presentation state (position,
filter, layout, visible rows) from the canonical scan/cast planner. For example,
Raid and Nearby windows could independently filter one completed snapshot.
Recommend read-only coverage views plus one secure casting primary as the first
possible design. Clickable extra views need
distinct pre-created secure row pools, shared GUID validation and explicitly
defined ownership of selection/next-cast/macro. One successful cast produces one
history/sync/alert event regardless of how many windows display it. All secure
creation/rebinding/layout follows combat guards and queue-generation rules.

Before implementation, the user chooses intended windows, independent filters,
whether each is clickable and what Cast Next follows. Prepare mockups covering
those choices and a focused architecture/verification plan. No multiwindow
production change is authorized by this proposal.
