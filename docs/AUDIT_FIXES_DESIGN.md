# BuffRadar 1.22.0 audit fixes

Specification prepared before source changes, 2026-11-28. Baseline: `af4ef9f`,
including the five existing controller commits. Controller changes and these
fixes belong to the same 1.22.0 candidate; schema stays 27.

## Ownership and order

The controller approves this specification before implementation. One implementer
owns `BuffRadar.lua`, `Intelligence.lua`, `Views.lua`, `Window.lua`, locales and
regressions. The controller owns release/version notes and publication evidence.
An independent auditor reviews the final diff and actual verification outputs.
Preserve unrelated work and the untracked audit evidence under `work/`.

1. Fix and prove rebuff/deadline scheduling first.
2. Fix matrix keyboard traversal and self-strip keyboard restoration.
3. Add folded-view selected-recipient feedback.
4. Run focused regressions, the full gate, real luacheck and packaging parity.
5. Independent review, passing PR merge, candidate ZIP validation, tag/release.

No new dependencies, new SavedVariables format, general module extraction or
secure button replacement is required. The existing canonical cast planner,
queue refresh coalescer and suspend/secure-write guards remain authoritative.

## One pending deadline for time-dependent scans

Core owns deadline scheduling because it owns queue lifecycle. Intelligence owns
forecast rules and supplies the next forecast-policy boundary through one small
addon-private entry point if needed. Do not make diagnostic reads schedule work.

During each successful live scan, collect the earliest future boundary at which
the scan result may change: eligible timed aura coverage entering its effective
rebuff threshold (per-buff overrides included), group coverage entering the
five-minute warning, forecast/critical thresholds and preparation deadline ending,
and a suppressed failed recipient becoming eligible again. Include solo/self,
group, ordinary/blessing families and enabled pets where their queue policy uses
timed auras. Permanent, unknown and non-finite durations cannot establish a known
expiry. Reuse the existing family semantics: a shorter equivalent aura expiring
must not imply loss while a longer equivalent still covers it.

Current `HasAny`/`ObserveFamily` early exits discard durations beyond their
lookahead. A deadline collector must retain sufficient finite family timing for
long-lived auras as well as those already within 300 seconds. Obtain this during
the existing bounded live aura pass, including all equivalent names needed to
find the covering duration; avoid a second roster scan or extra scan per aura.
Keep diagnostic/report scratch reads isolated. Do not turn an uncertain family
into confirmed coverage or a forecast just to schedule its next observation.

Commit only the earliest boundary from a successful scan. Maintain at most one
effective scheduled callback and one candidate minimum, rather than per-unit or
per-spell timers. Prefer a cancellable installed C_Timer timer; with After-only
support keep one physical pending callback, let it inspect the latest committed
deadline, and re-arm only when needed. If a newly committed deadline is earlier
than an uncancellable pending timer, the existing UI ticker may dispatch that
earlier due boundary. This bounds timer work without ignoring earlier changes.
When After is available but NewTicker is absent, cap the one physical After
wait to the existing maintenance interval while a known deadline is pending.
This bounded timestamp-only wakeup lets a newly earlier deadline take effect;
it does not scan auras until due and stops when no known deadline remains.
On clients without suitable timers, check only the committed deadline from the
existing maintenance tick; do not introduce per-frame polling.

Callbacks validate current scheduling generation/state before using the ordinary
coalesced refresh. A changed aura, preference, roster, preparation timer, world
or spellbook invalidates/replaces obsolete deadline state through the normal
refresh. Combat/death/pause/fault invalidates active deadlines and cannot mutate
secure rows. Existing resume events perform a fresh scan and reconstruct them.
An early callback re-arms for the remaining delay; a due callback consumes its
deadline before requesting work. Use a small positive boundary tolerance and
the existing coalescer to prevent an exact-boundary immediate callback loop.
No periodic player scan is added and timers never initiate casts.

Acceptance: advance a quiet fake client through rebuff/forecast/retry boundaries
without aura/cooldown/roster events and observe the correct queue/status change.
Prove the per-buff override, a duration initially over 300 seconds, solo coverage,
longer equivalent coverage, permanent/unknown auras, timer replacement and event
bursts. Prove no scan/secure rewrite while suspended, fresh results on resume,
obsolete callbacks harmless, and no continuing timer storm after the boundary.

## Matrix keyboard navigation

`Views.lua` owns panel navigation. Tab/Shift-Tab traverse only currently shown,
enabled controls. Enter/Space must revalidate the current target before Click.
When the model/page changes, reconcile focus to a visible control and remove the
old highlight. Clear stale row OnClick and tooltip scripts when a row has no
member. Do not retain an invokable departed-member closure on a hidden widget.

Textual interaction mockup (two rows become one):

```text
Coverage Matrix
[Alia]    !  +  ?
          (empty rows are absent from keyboard navigation)
[Previous Players] [Next Players] [Previous Buffs] [Next Buffs]
[Close]

Tab: Alia -> Previous Players -> Next Players -> ... -> Close -> Alia
After focused Bren leaves: focus moves to a visible control; Enter never opens Bren.
```

Keep existing dimensions, mouse behavior, panel positions and semantic colors.
Tests cover partial/empty pages, departure while focused, page changes, forward
and backward wrap, visible disabled controls, and activation after refresh.

## Self-strip restoration

`Views.lua` restores keyboard input whenever its configured self strip is shown
outside combat/death, including the normal automatic post-combat restoration.
Hide disables keyboard and clears propagation/focus state as appropriate. Keep
Escape/Close turning off `selfStatusStrip`, and prevent any combat interaction.
Use one explicit panel show/hide lifecycle instead of enabling input only from
the slash toggle. Tests cover toggle-on, combat hide, regen restoration, keyboard
Close/Escape, repeated combat transitions, and mouse recovery.

## Selected recipient in folded view

`Window.lua` owns visible selection feedback; core remains the only recipient
selector. Folded buff rows are aggregate rows and retain their existing click
recipient and synthetic identity. Do not highlight an aggregate as though its
row click necessarily targets the separately selected player.

Show a localized selected-player description in the existing preview/status area
when the buff view has a valid explicit selection. Derive the name from the
actual current cast-next entry after binding; never show a stale selected GUID.
Preserve the counter/help footer. Reuse an existing next-cast preview where its
layout can guarantee this feedback; otherwise reserve one bounded text line while
an explicit selection is active. The line must also work with the normal preview
setting off, counters off, title hidden and pill display. Include its height in
viewport/row capacity rather than overlaying a row or footer. Truncate long names
visually and keep full text in its tooltip. Ordinary people view keeps its highlight.

Textual UI mockup:

```text
BuffRadar
Power Word: Fortitude x3      [buff icon]
Divine Spirit x2             [buff icon]
Selected player: Bren        (reserved, single line)
[count/help footer unchanged]
```

Selection-next/previous updates the text immediately, including a selected player
offscreen in people view. Clearing selection, empty queue, selected departure,
view changes and suspension clear or refresh the description consistently.
Add an English localization key and complete German translation. Test both
views, next/previous wrap, hidden window, disappearance, clear, and combat refusal.

## Controller alert prerequisite guard

Keep the current opt-in behavior. Before each hardware write, require callable
start, matching cleanup and timer functions. Create the LED color through pcall
and validate success before SetLedColor. Never start vibration/LED output when
its cleanup cannot be scheduled. Guard cleanup as today. Verify missing timer,
missing cleanup, throwing color factory and throwing hardware methods do not
abort the queue refresh or leave newly started output without cleanup.

## Verification and release boundary

Regressions execute actual addon modules through the existing Lua 5.1 fake-client
harness. Reproduce each original failure before the source change and demonstrate
the new tests fail when its fix is selectively removed in an isolated copy.
Run `sh tools/gate.sh` and real luacheck 1.2.0 (zero warnings/errors), plus the
verified Windows wrapper and POSIX packaging parity. Keep the native Lua limits
within budget. Reuse existing toolchain evidence where checkout/tool paths match.

Prepare version 1.22.0 and plain-English changelog/release notes, preserving frozen
Retail documentation. Package the exact reviewed commit and record source/ZIP
identity, byte parity and SHA-256. Merge only passing PR checks. Release assets
must be downloaded and compared to the packaged bytes after publication.
Read `docs/FOREVER_RELEASE_CHECKLIST.md` and record actual client evidence honestly:
offline success does not establish in-game taint, controller hardware, combat,
accessibility or range behavior. Never label an unperformed field check passed.
