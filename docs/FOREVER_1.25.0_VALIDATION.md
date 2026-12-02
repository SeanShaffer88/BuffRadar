# BuffRadar 1.25.0 — Forever validation boundary

Scope: the three player-report fixes — minimal chrome + portrait grid,
stronger-rank coverage, and per-class class-target rules. Evidence is
from the repository's offline fake-client gate (`tools/gate.sh`: compile,
limits, locales, patterns, coordination, relog, theme preview, actions,
diagnostics, raid stress, packaging, and the full smoke trial) plus the
static checks named below. Nothing here is a live-client result.

## Verified offline

- Minimal chrome: with `minimalChrome` on, the frame hides while the
  entry list is empty, shows again when a player is listed, and the
  coverage line stays hidden while listed. The toggle round-trips
  through `/br minimal on|off` and the Window settings checkboxes.
- Portrait grid: rows become square portrait buttons at the grid cell
  size, the second button sits beside the first, the sixth wraps to the
  next grid row at the default window width, portraits show while names
  hide, and the row keeps its secure cast attribute. Switching back to
  list mode restores the normal row height. Grid buttons are the same
  pooled secure rows as list mode (HookScript click path only).
- Stronger-rank coverage (Forever fixture: priest book ranks 1243/1244):
  a holder whose Fortitude aura carries an unlearned spell ID is not
  listed inside the rebuff window; a holder of the caster's own top rank
  is listed near expiry; with a rank cap of 1, a rank-2 holder is not
  listed while a rank-1 holder is.
- Per-class rules (dbVersion 29): the first class to load claims the
  existing live assignment/blessing maps; loading as a different class
  archives them under the first class and starts empty; loading back
  restores both maps exactly. The v2→current migration fixture and the
  detached-validation fixtures pass unchanged apart from the version
  constant.
- Locales: the ten new strings exist in all five packs; the locale gate
  reports full key parity for every pack, and the German locale-first
  flows pass.

## Unverified — needs a real Forever client

- All in-game behaviour: minimal/grid rendering and click-casting on
  the real 16001 client, portrait textures for real units, grid layout
  at non-default window widths, and combat-lockdown behaviour of the
  re-anchored rows.
- Stronger-rank suppression against real aura spell IDs. The harness
  spellbook is synthetic (Fortitude 1243/1244); the comparison logic is
  ID-based and conservative (anything unreadable falls back to the old
  name-only behaviour), but real-client aura IDs — especially group-buff
  ranks and buffs from other classes — have not been observed live.
- The class-rule swap across real characters on one account, including
  the first-login claim landing on the intended character's class.
- Whether the "more powerful spell" refusal the reporter hit is fully
  explained by rank strength; the 1.24.1 validation note listed other
  possible blockers (for example group/single overlap) that this change
  does not address.
