# BuffRadar 1.29.0 — Forever validation boundary

Scope: player customization and alert work (#93).

- **Show on window:** a switch for each of 14 window parts (settings section
  and `/br part`); every part off leaves a bare, clickable list of names.
- **Nine styled themes:** Neon Grid, Void, Stormforged, Quest Scroll, Arcane
  Sanctum, Fel Ember, Frostbound, Alliance and Horde, with the game's own
  fonts and tooltip/dialog borders.
- **Alert sounds:** six built-in game sounds with a droplet fallback, and a
  one-time offer after six live alert sounds within two minutes.
- The window's **?** opens Quick Setup.

Settings schema 31 adds nine booleans; Interface 16001 is unchanged. Evidence
is from the offline fake-client gate and the package checks below. **Nothing
here is a live-client result.**

## Candidate

- **Artifact:** `BuffRadar-1.29.0-Forever.zip`, 2,591,452 bytes.
- **SHA-256:** `4413da8afd4445abb78c7ab245be271596fa26fddf5554ed96cc859559307862`
- **Built from:** an LF `git archive` export of the release commit, so the
  bytes match what CI packages.

## Offline evidence

- `sh tools/gate.sh` passed on Windows 11 (Python 3.14, lupa): 3,929 smoke
  steps with 0 errors across the seven fake-client setups, plus coordination,
  relog, theme, Actions, diagnostics, raid-stress and packaging tests.
- Real luacheck 1.2.0 reported 0 warnings and 0 errors in 32 files.
- Pull-request CI for #93: the gate, luacheck and the Windows/POSIX
  package-digest comparison.

## Not verified

Every feature above is **Unverified** in the native client. Use the 1.29.0
section of [`FOREVER_RELEASE_CHECKLIST.md`](FOREVER_RELEASE_CHECKLIST.md),
and record the client build and the ZIP digest above with the results.
