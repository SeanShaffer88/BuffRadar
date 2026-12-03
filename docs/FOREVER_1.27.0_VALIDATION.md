# BuffRadar 1.27.0 — Forever validation boundary

Scope: the settings window (and the panels opened from it) restyled to
match the native WoW: Forever Options window — dark blue-black panels,
gold-brown borders, a centered gold title, gold page and row labels,
large white section headings, native checkboxes with the real gold
check, native buttons, dropdowns and sliders, a gold highlight on the
selected page and section, and a Close button at the bottom right.
`UIStyle` paints the native skin only inside the settings root; the
main window keeps the user's theme look, and the theme preview's
sample swatch still shows the previewed theme color. No setting,
behavior or saved variable changed; `dbVersion` stays 29. Interface
16001 is unchanged. Evidence is from the repository's offline
fake-client gate plus the package checks below. Nothing here is a
live-client result.

## Verified offline

- Full gate (`sh tools/gate.sh`, exit 0) on Linux with Python 3.12 and
  lupa: Lua 5.1 compile check, advisory limits, locale check and
  fixtures, localization callsites, locale-first flows, pattern check,
  the full smoke trial in all seven setups (including the new native
  settings skin step in `tools/flat_settings51.lua`: settings root and
  checkbox paint native, gold row labels, white page title and section
  headings, gold selected-page highlight, gold slider values, main
  window not pulled into the skin, theme sample opt-out, and the
  bottom-right Close button hiding the window), two-client
  coordination, offline relog, theme preview, actions search,
  battleground and blessing diagnostics, quick raid stress, and the
  packaging regression tests.
- Real luacheck 1.2.0 runs in CI (the local VM has no luacheck); the
  CI luacheck job passed on the release tree.
- Package built with `sh tools/package.sh` from the published tree:
  `BuffRadar-1.27.0-Forever.zip` (2,503,692 bytes), SHA-256
  `ae2caff8259c7ff115fca4be65af548799ffc8186beaf61f7aeb8fad14b7decd`.
  `tools/checkpackage.py` passes on it: 42 files, TOC load order and
  bindings verified. The packaged TOC reads Version 1.27.0 and
  Interface 16001, every packaged Lua file is byte-identical to the
  published tree, and the archive contains no stray files.

## Unverified

- Windows/POSIX package digest parity is compared by CI; the local
  build is POSIX-only.
- The in-game look of the native settings skin — how closely it
  matches the real Options window on the native client, including the
  ornate frame art the game draws itself — remains **Unverified**
  until seen in the native client against the exact candidate ZIP
  (see `docs/FOREVER_RELEASE_CHECKLIST.md`). Known approximations:
  the outer border is a gold-brown line in the native palette rather
  than the game's ornate frame texture, the sidebar has no separate
  group-header bars (BuffRadar's six pages are the groups), and the
  selected-row highlight is a flat dark-gold fill instead of the
  game's gradient texture.
