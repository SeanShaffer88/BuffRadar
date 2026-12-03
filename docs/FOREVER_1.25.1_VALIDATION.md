# BuffRadar 1.25.1 — Forever validation boundary

Scope: `/br why` accepts `me` or `self` to diagnose your own row without
relying on a readable character name, and the full self-diagnostic
translations are restored in all five language packs. The implementation
is frozen at main `25a03b4`; release preparation changes only Forever
version metadata and documentation. Interface 16001 and settings
dbVersion 29 are unchanged. Evidence is from the repository's offline
fake-client gate plus the package checks below. Nothing here is a
live-client result.

## Verified offline

- Full gate (`sh tools/gate.sh`, exit 0) on Linux with Python 3.12 and
  lupa 2.8: Lua 5.1 compile check, advisory limits, locale check and
  fixtures, localization callsites, locale-first flows, pattern check,
  the full smoke trial in all seven setups (including the
  `tools/why_self51.lua` step module, which exercises `/br why me` and
  `/br why self`), two-client coordination, offline relog, theme
  preview, actions search, battleground and blessing diagnostics,
  quick raid stress, and the packaging regression tests.
- Package built with `sh tools/package.sh`: `BuffRadar-1.25.1-Forever.zip`
  (2,461,270 bytes), SHA-256
  `2cf80d5458c84ee29c7fc9f4c1429aca172ff5f2d9f082b3fb09fda61cbd7ccb`.
  `tools/checkpackage.py` passes on it: 42 files, TOC load order and
  bindings verified, simulated startup passed. The packaged TOC reads
  Version 1.25.1 and Interface 16001, and the archive contains no stray
  files.

## Unverified

- Real luacheck 1.2.0 (`tools/check.ps1`) runs on Windows only; it was
  not run for this preparation.
- Windows/POSIX package digest parity is compared by CI; it was not
  compared locally.
- In-game behaviour of `/br why me` / `/br why self` remains
  **Unverified** until checked in the native client against the exact
  candidate ZIP (see `docs/FOREVER_RELEASE_CHECKLIST.md`).
