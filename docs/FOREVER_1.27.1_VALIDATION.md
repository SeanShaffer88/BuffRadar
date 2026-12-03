# BuffRadar 1.27.1 — Forever validation boundary

Scope: visual fixes to the 1.27.0 native settings skin, driven by
SEAN's in-game screenshots of 1.27.0 (his screenshots are the spec),
plus his ask to make the settings window taller. The sidebar is now a
plain list like the native Options window (gold text on dark, the
selected page or section on a bright gold fill with dark text), the
shell is 700 tall instead of 610, sliders have a visible dark track
with a gold-brown edge, a sized gold thumb and the value at the right
end of the line, the scroll bar is wider with a tall gold thumb, and
the background color swatch has a gold-brown border. No setting,
behavior or saved variable changed; `dbVersion` stays 29. Interface
16001 is unchanged. Evidence is from the repository's offline
fake-client gate plus the package checks below. Nothing here is a
live-client result.

## What SEAN's screenshots showed, and the fix

- **Sidebar was a stack of red buttons.** Every page tab and section
  button rendered the red `UIPanelButtonTemplate` fill, and several
  labels were near-black on dark red. Root cause: `PanelWidget`
  paints template buttons once as role "button" at creation, so
  `UIStyle`'s surface step ran before the widgets were registered as
  "navigation" and the native mode kept the template chrome. Fix:
  native navigation widgets now drop the template fill (normal,
  pushed and disabled textures cleared, hover highlight kept) — in
  the surface step and again at paint time, where the role is
  current — so the backdrop is the row: dark when idle, gold when
  selected.
- **Selected section showed only a pale border.** Same root cause:
  the red fill covered the gold backdrop. The selected fill is also
  brighter now (0.52, 0.38, 0.09) with near-black text, and the
  scroll-driven selection path (`Owner.UpdateSelection`) repaints it
  the same way.
- **Window taller.** `CONFIG_HEIGHT` 610 → 700; the settings layout
  viewport grows by the same 90 (474 → 564), so more rows show
  without scrolling. The existing fit-scale clamp in
  `ApplyConfigScale` already shrinks the window on small screens, and
  the small-viewport fit is covered by the smoke. Panels anchored to
  the shell's bottom or center needed no changes.
- **Sliders looked broken.** The thumb texture
  (`UI-SliderBar-Button-Horizontal`) was never sized, so it rendered
  as a tiny diamond at the track's top edge, and the value sat under
  the slider at the left. Fix: native slider paint sizes the thumb
  (16×16; a tall 14×36 bar on the vertical scrollbar), the track
  backdrop takes the gold-brown native edge, and the layout anchors
  each slider's value at the right end of the slider's own line
  (x 508, just past the 282..500 track), keeping the row height.
- **Swatch border.** The background color swatch's border was light
  grey (0.8); it is now the native gold-brown (0.55, 0.42, 0.18). The
  fill was never repainted by `UIStyle` (the swatch is not
  registered with it); `RefreshConfig` still applies the current
  color, and the existing smoke step proves the registry does not
  overwrite it.
- **Scrollbar.** The settings scroll slider widens 12 → 16, its
  track takes the same gold-brown edge, and its thumb is the tall
  gold bar above.
- **Left as-is, on purpose:** the red content buttons (Actions, Find,
  Close, Simple Mode, and in-content buttons) match the native red
  Defaults/Close buttons; checkboxes and dropdowns already matched.

## Verified offline

- Full gate (`sh tools/gate.sh`, exit 0) on Linux with Python 3.12
  and lupa: Lua 5.1 compile check, advisory limits, locale check and
  fixtures, localization callsites, locale-first flows, pattern
  check, the full smoke trial in all seven setups, two-client
  coordination, offline relog, theme preview, actions search,
  battleground and blessing diagnostics, quick raid stress, and the
  packaging regression tests.
- The native-skin smoke step in `tools/flat_settings51.lua` now also
  proves: page and section buttons have no template fill in native
  mode, the selected fill is the gold one, an unselected row is dark,
  a scroll-driven jump moves the gold fill to the reached section,
  slider values anchor at the right end of the line, content and
  scrollbar thumbs are sized, the scrollbar is 16 wide, and the
  swatch border is gold-brown. The fake client
  (`tools/wowstub.lua`) learned to record normal/thumb textures and
  slider orientation so these are real assertions, not paint flags.
- One test-fixture adjustment, recorded honestly: in the fake
  client the Retail Buffs page is 554 tall, so with the taller
  shell it fits on one screen (564) and its scrollbar is hidden —
  the sidebar-clicks step's "drag the hidden scrollbar to the top"
  pokes are no-ops there. That step now runs its clamped-end scroll
  assertions only on pages that actually scroll, and asserts click
  selection persists on fitting pages instead. In the real client
  the Buffs page is far taller than the window, so this is a
  fixture-only path.
- Real luacheck 1.2.0 is not available on this VM (it runs in CI and
  via `tools/check.ps1` on Windows); not run locally, not faked.
- Package built with `sh tools/package.sh` from this tree:
  `BuffRadar-1.27.1-Forever.zip` (2,508,221 bytes), SHA-256
  `ce6d5fed270a44befb68710528ea29a9fd9165d902ee1823620c046c6ebe3545`.
  `tools/checkpackage.py` passes on it: 42 files, TOC load order and
  bindings verified. The packaged TOC reads Version 1.27.1 and
  Interface 16001.

## Unverified

- Windows/POSIX package digest parity is compared by CI; the local
  build is POSIX-only.
- The in-game look of the fixed skin — how closely the plain sidebar
  list, taller window and fixed sliders match the real Options
  window on the native client — remains **Unverified** until SEAN's
  next screenshot pass against the exact candidate ZIP (see
  `docs/FOREVER_RELEASE_CHECKLIST.md`). Known remaining
  approximations from 1.27.0 stand: the outer border is a gold-brown
  line rather than the game's ornate frame texture, the sidebar has
  no separate group-header bars, and the selected-row highlight is a
  flat gold fill instead of the game's gradient texture.
