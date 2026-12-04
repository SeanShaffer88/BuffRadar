# BuffRadar 1.29.1 — Forever validation boundary

Scope: settings coverage, cast counter and a theme fix.

- **Every option in settings:** fifteen `/br`-only options gained settings
  controls; `tools/settingscoverage.py` (in the gate) fails when a saved
  option has no control.
- **Cast counter:** numbers only ("session / all-time") at the right of the
  bottom bar, with a tooltip.
- **Theme font fix:** switching away from a theme with its own font restores
  the original font (the live client keeps a `SetFont` through
  `SetFontObject`; found in the 1.29.0 game check). Quest Scroll uses the
  normal font and darker unselected tabs.

Settings schema 31 and Interface 16001 are unchanged. Evidence is from the
offline fake-client gate and the package checks below. **Nothing here is a
live-client result.**

## Candidate

- **Artifact:** `BuffRadar-1.29.1-Forever.zip`, 2,637,096 bytes.
- **SHA-256:** `714958fa1091a9bef7cef87f96deb9ff3962470b5c7a92466dbc4d70a2f66764`
- **Built from:** an LF `git archive` export of the release commit, so the
  bytes match what CI packages.

## Offline evidence

- `sh tools/gate.sh` passed on Windows 11 (Python 3.14, lupa): 3,943 smoke
  steps with 0 errors across the seven fake-client setups, plus settings
  coverage, coordination, relog, theme, Actions, diagnostics, raid-stress and
  packaging tests.
- Real luacheck 1.2.0 reported 0 warnings and 0 errors in 32 files.

## 1.29.0 game check (Forever 1.60.1.71139)

Window parts (`/br part`, hide and show), the Show on window section, the
nine themes' colors and edges, alert-sound names and the ? opening Quick
Setup worked. Found: a theme font stuck after switching themes (fixed here)
and Quest Scroll readability (improved here). Not checked: sounds (not
audible), the busy-sound offer, row colors with players listed.

## Not verified

Every 1.29.1 change is **Unverified** in the native client. Use the 1.29.1
section of [`FOREVER_RELEASE_CHECKLIST.md`](FOREVER_RELEASE_CHECKLIST.md).
