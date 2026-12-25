# BuffRadar 1.33.7 R4 — scoped Forever field verification, December 25, 2026

**Partially Verified (solo Settings and Quick Setup UI); release not certified.**
The current downloadable stable release remains 1.33.6. This evidence is
for the exact unreleased candidate, not the installed public version or
a future repackaged archive.

| Identity | Exact value |
|---|---|
| Candidate source | `34c28c88c7c11cf1e2155c3cc721500f03132a9b` |
| Source tree | `5912aafa4765508b1d431cad378a099356057f92` |
| Package SHA-256 | `38fad74f9451c85fc17f650b8011cc11125cf299fdea64a1d0f506fdfcb32aea` |
| Package size | 2,777,153 bytes (52 members) |
| Native target | WoW: Forever 1.60.1, build 71619, Interface 16001 |
| Tester | Maintainer-controlled isolated solo session, December 25, 2026 |

The local package was built twice with identical bytes. Package verification
checked all 52 files, 42 TOC entries, seven bindings and simulated startup.
The exact installed candidate was verified before the live UI checks.
The operator exited the game normally; independently verified restoration
matched the original public 1.33.6 installation (48/48 files) and the two
opaque SavedVariables file hashes. Game and voice processes were absent
after exit. No player identity, location, chat content or saved values
are published in this record.

## Exact observed R4 checks

| Check | Result and observed boundary |
|---|---|
| Full and Basic Settings | **Pass**: actual bordered Settings rows rendered, Basic visible; Positions & Tools jumped to the bounded bottom. Compact and Auto-hide remained unchecked. |
| Settings-to-wizard modal | **Pass**: opaque foreground wizard, no active Settings behind it; focused Close activated with Enter returned to the original section, with chat placeholder still visible and no chat focus. |
| Exit Navigation | **Pass**: keyboard Enter on the marked Exit Navigation kept wizard step 1 open, restored the Keyboard Navigation label, and did not focus chat. |
| Draft and review | **Pass**: Solo/DPS reached all six labeled Activity, Role, Settings, Group, Alerts and Buffs cards, all text visible; mouse Close returned to Basic. No preset applied. |
| Standalone slash navigation and keyboard Close | **Pass**: `/br wizard navigate` opened step 1; selection occurred only after submission. Shift+Tab marked Close, Enter closed the wizard, chat placeholder remained and chat was not focused. |
| Exit and rollback | **Pass**: normal exit and exact original byte restoration as recorded above. |

## Predecessor observations (not R4 proof)

R1 had visible Basic Settings but a modal click reached the underlying
Settings checkbox; see [R1 field observation](FOREVER_1.33.7_R1_FIELD_20261225.md).
R2 SHA `02939edd6ad1fb8464d462db512363e8905cad3da8d84533e2b1d17a4c75ef10`
fixed the foreground but the ongoing simple-mode mask hid Quick Setup.
R3 source `9231a5cc690a5b05f73f4df1f1044375e5aa947f`, ZIP SHA
`2c9cb3af9bc7987612f834d0ace595ccf3ff6f36c44efe0ae805d47d8a310c91`
(2,776,595 bytes) corrected that mask. Its actual HUD refreshes no longer
closed the wizard; mouse choice, review, Escape returning Basic without
game menu, and mouse Close were observed. Slash navigation opened step 1,
but keyboard Enter on Close also focused empty native chat. No message
was sent and the empty input was dismissed.

R4 extends deferred consumed terminal activation to Close, Apply and
Exit Navigation. Its exact native keyboard Close and Exit Navigation
results above establish the fix for the observed empty-chat issue. The
predecessor's Escape and refresh successes remain separate observations.

## Automated evidence and remaining gates

Exact R4 repository gate: **4,265/4,265** steps in seven fake-client
TOC setups; five complete translations / 1,879 localized keys; 115
preferences reachable; all relog, coordination, actions and diagnostic
checks and ten packaging tests passed. Official Luacheck 1.2.0 library
under Lua 5.1 with repository configuration: 42 files, zero warnings,
errors or fatals. All three deterministic offline raid stress digests
match the baseline. Local gate log SHA-256
`160bbfe0fda797982d9e46ff7ecede10824be0172c1f07f259f51434f0d92332`.
The focused fixture verifies terminal action identity, old callback refusal,
repeat and pointer ordering, no-timer fallback and exactly one synthetic
Apply through the real Lua callback; this is not native Apply evidence.

**Unverified on the exact candidate:** live Apply, protected casts and
attribution, combat/taint/death/post-combat recovery, party, raid and
battleground gameplay or coordination, >15-player scroll and recipient
identity, controller hardware, spoken TTS, non-English/small-viewport
native clipping, contrast and focused row-state cues, real 40-player
performance. Hosted CI and Windows/POSIX package parity for this source
also remain pending here. No blanket exclusion is inferred. Complete the
applicable [release checklist](FOREVER_RELEASE_CHECKLIST.md) before
certification or release.
