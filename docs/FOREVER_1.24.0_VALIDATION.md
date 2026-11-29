# Forever 1.24.0 Validation

## Scope

Version 1.24.0 combines the previously published 1.23.0 and 1.23.1 improvements
with the category/section settings layout and sidebar-selection correction.
The requested 1.22.1 comparison point was not found as a remote tag or release;
1.22.0 is the preceding published baseline. Historical changelog entries remain
intact; no 1.22.1 release history is invented.

Release preparation changes only the Forever TOC version and documentation.
All 32 Lua files, Bindings.xml and media must remain byte-identical to commit
`f0635e3ab27ad6127249046e8d610c953490f2ad` and the installed r3 archive
`0df95d28e6d6ffd14a0e66391052b102d7ded09681ea833832e4d9de9254d048`.
The TOC load order is unchanged apart from version 1.23.1 becoming 1.24.0.
Interface 16001, SavedVariables schema 28 and historical Retail metadata remain.

## Recorded Live Evidence

After the authorized r3 installation and reload, physical mouse clicks on every
settings subsection showed the correct selection and a visible matching heading:

| Category | Checked |
| --- | ---: |
| Window | 5/5 |
| Alerts | 5/5 |
| Buffs | 5/5 |
| Behavior | 5/5 |
| Ignore & Stats | 5/5 |
| Readiness | 6/6 |
| Total | 31/31 |

This check ran on the unchanged runtime before the version/documentation update.
No setting toggles, casts or macros were used. No Lua-error popup was observed;
there was no exhaustive error-log inspection. Opening Settings through the gear
started controller navigation, and the first physical mouse click exited it.
An extra live wheel check was interrupted and remains **Incomplete**, not passed.

The installed client binary's file metadata reports 1.60.1.71139. That does not
constitute a captured in-game GetBuildInfo/API profile. Interface 16001 is the
declared static target; no authentic client profile has been fabricated.

The local evidence record and its installation/archive/commit cross-references
were independently reviewed. That reviewer did not independently witness the
live UI. These observations do not certify broader gameplay, native wheel
behavior, protected input, combat taint, accessibility or native performance.

## Offline Verification

The existing real toolchain is Python 3.14.10, Lupa 2.8 with actual Lua 5.1 and
luacheck 1.2.0. Required checks include both full Windows/POSIX gates, seven
client configurations, locale flows, controller/search/focus, invalid and unsafe
scroll requests, coordination, relog, themes, Actions, diagnostics, all three
quick raid-stress timer profiles, package regression tests and packaged startup.

Before release metadata changed, the final r3 gates passed with 535/536/536/536/
541/541/536 smoke steps and zero errors in each configuration. New sidebar
regressions failed on the original logic, passed after correction, and failed
again under an in-memory inferred-only negative control. They verify every
section, clamped equal offsets, refresh persistence, actual and no-motion scroll
callbacks, invalid input, protected-call failure and unchanged preferences.
Existing layout regressions cover first combat opening, bounded retry and
terminal unsupported-host fallback without repeated frame allocation.

The fresh 1.24.0 full Windows and POSIX gates both completed with process and
runner exit 0 on 2026-11-29 at 01:40:21 UTC:

- Windows: `20261129T013606086Z-f655f661204748178b0a70f7115f1315`.
- POSIX: `20261129T013606093Z-37ad05a749fe408e934eb6d532984046`.
- Seven smoke configurations passed 535/536/536/536/541/541/536 steps with zero
  errors in each. Real luacheck, actual Lua 5.1 compilation, locale checks,
  coordination, relog, theme preview, Actions, diagnostics and all three quick
  stress scheduler profiles passed.
- Windows/POSIX packaging with `--tag v1.24.0` produced byte-identical ZIPs.
  Source comparison and simulated startup passed: 42 files, 32 Lua TOC entries
  and seven bindings. The extracted package passed Test-WowAddon against the
  declared Interface 16001 with no findings.
- All 36 Lua/XML/media payloads match the raw baseline Git blobs and the
  installed r3 ZIP. The Forever TOC differs only in its version; Retail metadata
  and every historical changelog entry remain unchanged.

No final release ZIP digest is embedded here; the exact candidate digest is
recorded in the manual release checklist and private artifact records. The
filesystem-symlink creation fixture was skipped on this Windows host because
the required privilege is unavailable; other packaging fixtures passed.

## Release Boundary

Passing offline checks and the scoped 31-selection live check are separate
evidence. Unchecked native gameplay remains **Unverified**. Existing quality
waivers and standing maintainer release approval remain documented in QUALITY.md;
this release does not claim a new full field pass or a higher quality score.
