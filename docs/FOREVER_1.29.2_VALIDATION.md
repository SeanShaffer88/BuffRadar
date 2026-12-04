# BuffRadar 1.29.2 — Forever validation boundary

Scope: Quest Scroll readability, plus the fixes from the pre-release audit:
pre-1.29 profiles load again (Profiles featureScalars), `/br growup` and the
pill click make no protected writes in combat, the combat latch retries its
release on the UI tick, reviving after dying in combat rebinds the buttons,
CheckInteractDistance never runs in combat, settings sliders no longer
rewrite values set with `/br`, and `/br rebuff` is bounded to 0-3600.

Originally: Quest Scroll readability. Rows are dark leather strips with light
names; on light themes the cast counter uses the label's dark ink. Settings
schema 31 and Interface 16001 are unchanged. **Nothing here is a live-client
result.**

## Candidate

- **Artifact:** `BuffRadar-1.29.2-Forever.zip`, 2,642,601 bytes.
- **SHA-256:** `5edd202127f5b3eef661eaab30fe8bfbe63b2f0a73d83c9f7ea338d6f00297bf`
- **Built from:** an LF `git archive` export of the release commit.

## Offline evidence

- `sh tools/gate.sh` passed on Windows 11 (Python 3.14, lupa): 4,013 smoke
  steps with 0 errors across the seven fake-client setups, plus settings
  coverage and the other gate suites.
- Real luacheck 1.2.0 reported 0 warnings and 0 errors in 32 files.

## 1.29.1 game check (Forever 1.60.1.71139)

Confirmed: numbers-only counter at the right with its tooltip; leaving Fel
Ember restored the normal font on row names without a reload; the new
Window Layout and Casting & Order controls show current values. Found: Quest
Scroll names and counter numbers unreadable on the paper (fixed here); the
Cast method button label wraps to two lines (cosmetic, open).

## Not verified

Use the 1.29.2 section of [`FOREVER_RELEASE_CHECKLIST.md`](FOREVER_RELEASE_CHECKLIST.md).
