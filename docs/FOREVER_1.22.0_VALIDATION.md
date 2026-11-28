# BuffRadar 1.22.0 Validation

Target: WoW: Forever, Interface 16001. Observed November 28, 2026
(America/Chicago). This candidate includes the five controller commits through
`af4ef9f` and the four audit fixes. Saved settings schema stays 27. All checks
below are offline; no current live-client or controller-hardware pass is claimed.

## Behavior and Review

- A successful live scan commits the earliest known rebuff, coverage, forecast,
  expiry or failed-recipient retry boundary. One effective callback requests the
  normal coalesced refresh, with no automatic cast. Diagnostic reads cannot add
  deadlines. Combat, death and faults clear them; recovery rebuilds them.
- Cancellable timers are preferred. After-only clients retain one physical
  callback. Without a native ticker, its bounded timestamp check runs only
  while a known deadline is pending and scans only when due.
- Matrix keyboard traversal filters visible enabled controls, clears departed
  handlers and reconciles focus. Self Buff Status restores input through its
  show/hide lifecycle after combat and death.
- By Buff view reserves a line for the actual selected next-cast recipient.
  The line works independently of title, counter and normal preview settings;
  aggregate row click targets stay unchanged.
- Opt-in controller output requires cleanup and a timer, protects color
  creation and immediately stops output if cleanup scheduling fails.

Independent source review found and verified fixes for a zero-delay timer storm,
the actual aura-expiry transition, partial timer APIs, and unrelated Unicode
corruption before the candidate was frozen. The old cooldown test now explicitly
establishes its alive precondition; separate fresh-client tests exercise real
mocked combat/death transitions and clock-driven recovery.

## Regression Evidence

Both complete gates exited 0 (native process and DevTools runner):

- Windows `tools/check.ps1`: `C:/Users/Sean Shaffer/Repo/DevTools/runs/20261128T193914690Z-a6efac9dc39e44c6b782fd2ad8fa6c98`
- POSIX `sh tools/gate.sh`: `C:/Users/Sean Shaffer/Repo/DevTools/runs/20261128T193914690Z-2a8b7abfdc1e42eb96bf27791e27ff00`

Copies of stdout, stderr and result.json are under
`work/release-1.22.0/windows/` and `work/release-1.22.0/posix/`.

Real Lua 5.1 compilation and Luacheck 1.2.0 pass with zero warnings/errors in
30 addon files. Seven smoke configurations pass 3,418 steps with zero errors.
All five locales contain 1,556 of 1,556 strings. Coordination, 21 independent
relog scenarios, themes, Actions, Support/Why diagnostics and packaging pass.

The deadline suite covers clock-only forecast/rebuff/expiry, per-buff overrides,
long solo auras, longer equivalents, permanent/unknown evidence, retries,
preparation/critical boundaries, earlier replacement, bursts, stale and early
callbacks, suspension and cleanup failures. UI tests cover hidden/disabled
controls, roster/page changes, post-combat/death restoration and folded feedback.

Baseline source reproduces all three UI failures. Five isolated removals fail
their intended regressions: deadline commit, hardware cleanup prerequisites,
matrix navigation, strip lifecycle and selected-status height. Intentional
mutation child exits are 1; the normal final focused and full gates exit 0.
Evidence is retained under `work/audit-2026-11-28/` in the focused and mutation
logs, including `deadlines-focused-final2.log` and `ui-final-focused.txt`.

## Candidate

ZIP: `C:/Users/Sean Shaffer/Repo/BuffRadar/dist/BuffRadar-1.22.0-Forever.zip`

Size: 2,325,845 bytes; 40 files; 30 TOC entries; seven bindings.

SHA-256: `fe7cf147e35398891166bf2f34f769e7a0c8e9151ac1c402234a289a63e1d8ee`

Two builds produced identical bytes. The packaging runner exited 0:
`C:/Users/Sean Shaffer/Repo/DevTools/runs/20261128T194231454Z-171ff48a7ebe42a3b14168bf7fcd2132`.
Package verification passes. Expanded DevTools validation exited 0 with
valid=true, Interface 16001 and no findings; JSON is retained at
`work/release-1.22.0/addon-validation-final.json`.

The first candidate was rejected by independent raw-blob comparison because
the unchanged working-copy LICENSE used CRLF while Git stored LF. Restoring
that file to the exact committed bytes changed no Git source or Lua behavior.
The rebuilt candidate above passes repeat-build and package verification,
and expanded static validation. Earlier full-gate Lua evidence is retained;
CI must confirm the final package and native cross-platform parity.

Local packaging ran on Windows, including the POSIX wrapper. Windows skipped
the symlink fixture because privilege is absent (WinError 1314); require that
fixture on Linux CI and equal Windows/POSIX package digests before merging.
Lua limit estimates remain advisory; the real compiler passes.

## Publication Gates and Limits

Require independent final review, raw Git-blob equality for every ZIP entry,
passing PR CI and an exact reviewed-head merge before tagging. Publish through
the existing tag workflow, then re-download both assets and compare checksums,
package contents and raw tagged blobs to this candidate.

Offline evidence does not establish live taint, protected-action behavior,
native input, rendering, range, game-channel delivery or measured raid CPU cost.
The future field steps are in `FOREVER_RELEASE_CHECKLIST.md`; none is marked
passed based on mocks. No dependencies were added.
