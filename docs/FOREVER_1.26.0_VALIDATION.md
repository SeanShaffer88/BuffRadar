# BuffRadar 1.26.0 — Forever validation boundary

Scope: restricted-data clarity (a one-time chat note on the first scan
taken while Forever hides aura values, plus an optional data-hidden
checklist line on the main window), optional cast milestones
(`/br milestone`), all-time totals in `/br stats all`, the confirmed
reset-all-settings command (`/br resetsettings confirm` and the
Settings → Data button), and localized help lines. The implementation is
frozen at main `4ef3447`; release preparation changes only Forever
version metadata and documentation. Interface 16001 is unchanged;
settings gain `restrictChecklist` (default on) and `milestone` (default
off) with `Sanitize()` supplying both for existing users. Evidence is
from the repository's offline fake-client gate plus the package checks
below. Nothing here is a live-client result.

## Verified offline

- Full gate (`sh tools/gate.sh`, exit 0) on Linux with Python 3.12 and
  lupa: Lua 5.1 compile check, advisory limits, locale check and
  fixtures, localization callsites, locale-first flows, pattern check,
  the full smoke trial in all seven setups (including the new
  `tools/restricted51.lua` step module: one-time hidden-data note,
  checklist line and its setting, milestone cadence and command, and the
  camp-aura coverage guarantee), rank-cap churn regression, two-client
  coordination, offline relog, theme preview, actions search,
  battleground and blessing diagnostics, quick raid stress, and the
  packaging regression tests.
- Smoke counts on the 1.26.0 tree: 548–554 steps, 0 with errors across
  the seven setups.
- Real luacheck 1.2.0: 0 warnings and 0 errors in 32 files on the
  1.26.0 tree.
- Localization check: all five packs (deDE, esES, frFR, ruRU, zhCN)
  complete at 1657 of 1657 English strings.
- Package built with `sh tools/package.sh` from the release-preparation
  tree: `BuffRadar-1.26.0-Forever.zip` (2,498,391 bytes), SHA-256
  `7afd9653445a40818f4cb187faabd985f3306633a035087a93252ceb9bf031b3`.
  `tools/checkpackage.py` passes on it: 42 files, TOC load order and
  bindings verified, simulated startup passed. The packaged TOC reads
  Version 1.26.0 and Interface 16001, and the archive contains no stray
  files.

## Unverified

- Windows/POSIX package digest parity is compared by CI; the local
  build is POSIX-only.
- In-game behaviour of the hidden-data note, the data-hidden checklist,
  `/br milestone`, the `/br stats all` total line and
  `/br resetsettings confirm` remains **Unverified** until checked in
  the native client against the exact candidate ZIP (see
  `docs/FOREVER_RELEASE_CHECKLIST.md`).
