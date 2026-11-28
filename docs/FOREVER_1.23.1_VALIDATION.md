# Forever 1.23.1 validation

Scope: settings readability, the Simple Mode footer, scale labels, window
hide/show and restoration of saved full-mode controls. SavedVariables schema
stays 28; Retail metadata and historical release records are unchanged.

## Verification Status

Automated/offline verification is required for this release. Native rendering,
secure hidden-window input, combat taint and the corrected build's live recheck
remain **Unverified**. Screenshots and reports of the previous bugs are not a
field pass for these fixes. No authentic captured API profile was fabricated.

The real configured tools are Python with Lupa 2.8 / Lua 5.1 and luacheck 1.2.0.
The full suite covers seven mock-client configurations, locales, queue/cast
attributes, coordination, relog, theme preview, Actions, diagnostics, all three
quick raid-stress schedulers and package regressions.

## Regression Evidence

- Settings regressions first reproduced translucent panel paint, heading overlap
  and vertically centered wrapped labels. Tests inspect actual native/fallback
  paint, parent alpha, full coverage, search/Simple Mode and all eight watch rows.
- Follow-up regressions reproduced the blue-button/status overlap, minimap label
  crowding and native dropdown text clipping. They cover ordinary/compact rows,
  widths 180/400, custom/preset scales in all six locales, actual Text-region
  padding, fallback controls, target identity and tooltip rebind/cleanup.
- Transition regressions used actual mock Hide/Show dispatch and slash routes.
  They reproduced the floating external button and forced title. An additional
  failure confirmed that combat recovery could reveal Simple Mode's strip.
  Tests preserve the shown native key receiver, action attributes, frame and
  click-hook identity while parking its visible presentation. They invoke the
  guarded binding-intent path without claiming the host casts a spell or runs
  native secure snippets.
- Isolated in-memory negative controls restored each original defect and failed
  the relevant assertions. Working sources were not mutated for those controls.

Font metrics and a 44-unit native dropdown padding/arrow model are declared
fixture assumptions. Before/after mock projections use the same exporter and
include the actual UIParent-owned secure button plus its label/texture children,
even when the main window is hidden. The earlier 1.23.0 local packages remain
separate evidence, not the versioned release artifact.

## Final Versioned Checks

- Final Windows full gate: exit 0; DevTools run
  `20261128T231518313Z-38315322dd9c4505b2b9fa4705d0035d`.
- Final POSIX full gate: exit 0; DevTools run
  `20261128T231518291Z-98a8de2398a44711ac414915216cab34`.
- Real Lua 5.1 compilation and luacheck 1.2: zero errors; zero lint warnings in
  31 Lua modules. Locale/callsite/flow checks passed.
- All seven smoke configurations passed, along with coordination, relog, theme
  preview, Actions, diagnostics and all three quick raid schedulers.
- Windows `build.ps1 --tag v1.23.1` and POSIX `tools/package.sh --tag v1.23.1`
  both exited 0 and produced byte-identical archives. Package verification and
  simulated startup exited 0: 41 files, 31 Lua TOC entries and seven bindings.
- Every archive payload was compared with its staged raw Git blob. All 41 matched.
  The final archive digest and private before/after image hashes are retained in
  the local release evidence, without creating a digest self-reference here.
- Packaging regressions passed; the Windows symbolic-link case was explicitly
  skipped where the account lacked permission to create a symbolic link.

The preceding identical runtime passed both local gates before the metadata/docs
bump: Windows `20261128T230900363Z-32cc5a1f440d4554be95926fbabe99c3` and
POSIX `20261128T230900363Z-c6b0750e1ed0448dbd4ae860dba25553`, both exit 0.
Window.lua used 194 of Lua 5.1's 200 chunk-local slots. Final 1.23.1 checks and
artifact identity are recorded above after execution; those earlier runs alone
are not treated as the final versioned gate.

Publication, hosted-byte readback and installation are subsequent operations.
This preparation record does not claim they occurred or replace the live
[Forever checklist](FOREVER_RELEASE_CHECKLIST.md).
