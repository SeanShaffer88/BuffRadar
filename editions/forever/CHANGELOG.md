# Changelog

All notable changes to BuffRadar are listed here. Newest first.

## 1.33.7 — WoW: Forever (unreleased candidate)

- The main window is organized into smaller modules; its original fixed
  15-button secure pool and cast ownership are retained.
- Essential offline, dead, out-of-range and unknown recipient states stay
  visible independently of optional row tags. Normal list rows show a
  localized reason when it fits; compact, Grid, enlarged or narrow rows
  display a contrast-backed symbol (O, X, R or ?), with full reason on hover.
  Selection has a distinct > marker alongside the existing highlight.
- Quick Setup offers opt-in keyboard navigation, including Tab, Shift+Tab,
  activation and cancellation. It uses a separate opaque foreground dialog,
  suspending Settings input and restoring its prior owner on normal close.
  The final labeled review has a separated footer. Simple Mode recovers
  its Settings viewport after deferred transitions and shows thirteen
  everyday choices with help.
- The field evidence and release checklist keep native solo observations,
  offline verification and untested group/combat behavior separate.

This is a private maintenance candidate, not a published release.
Real Forever rendering, keyboard/focus, protected casts, group coordination
and live performance remain **Unverified** on 1.33.7 until exact-build tests.

## 1.33.6 — WoW: Forever

Maintenance patch. No new features or gameplay changes.

- The module guide now explains ownership and load order. Offline regression
  checks make the fixed 15-button pool and overflow paging explicit.
- Tests cover safe casting, combat lockdown, Simple Mode, recovery, and the
  final visible range. No user-facing strings changed.

Live party, raid, battleground, and post-combat casting are **Unverified**
in this patch. They still need a test in the game.

## 1.33.5 — WoW: Forever

Maintenance patch. No new features.

- **A newer game build no longer turns BuffRadar off.** Before, any client
  update past Interface 16001 disabled casting until a new BuffRadar
  release shipped. Now BuffRadar keeps working on a newer build and prints
  one warning at login that the build is untested. An older build, or the
  wrong package on the wrong client, still disables casting as before.
- **Less work in the background.** The cooldown sweep and the group scan
  reuse their scratch tables instead of building new ones on every pass,
  and each player's buddy-split share is worked out once and remembered
  instead of on every scan.
- **Lighter login on most clients.** Each language file now loads only on
  its own client language instead of building its full text table on
  every client.

Live party, raid, battleground, and post-combat casting are **Unverified**
in this patch. They need a test in the game.

## 1.33.4 — WoW: Forever

- To stop pet readiness reminders in chat, enter /br petchat off.
  You can also clear **Pet readiness reminders in chat** in **Settings → Alerts**.
  This does not change group pet rows, the Personal checklist or other alerts.
  Enter /br petchat on to turn the reminders on again.

## 1.33.3 — WoW: Forever

- **Paladins in your party or raid now get a second blessing offered.** When
  another Paladin already gave someone your preferred blessing, BuffRadar
  offers your next fitting one. Before, this only worked for players outside
  your group. Blessing plans and class/role rules still come first.
  `/br bless complement off` turns it off. **Unverified** in game.

## 1.33.2 — WoW: Forever

Maintenance patch. No new features. Layout, settings, and casting do not change.

- **Quick Setup no longer reports success when it saves nothing.** If your
  settings come from a newer version, Quick Setup now shows the reason. It
  keeps your choices open. It does not change your settings.
- **Simple Mode no longer hides the whole window.** The all-buffed pill now
  replaces the window in Full Mode only. Your pill choice stays saved. It
  works again when you switch back to Full Mode. `/br show` and `/br hide`
  now update the same visibility state as the window.
- **Help points to the right place.** The first-run banner tooltip now says
  Quick Setup. That is the window the banner opens. `/br plates` now works
  in Simple Mode. The addon recommends this command when friendly nameplates
  are off. Other advanced commands stay hidden in Simple Mode. Nameplates
  never change on their own. Nameplates never change in combat.
- **More text uses your client language.** German, French, Spanish, Russian,
  and Simplified Chinese now cover the per-buff rebuff tooltip, coverage
  notes (Blessings, a missing weapon enchant, one healer drinking), copied
  cast statistics and Discord summaries, wipe reports, and the readable
  parts of `/br apicheck`. The Forever add-on list text now has a version
  for each of these languages.

Live party, raid, battleground, and post-combat casting are **Unverified**
in this patch. They need a test in the game.

## 1.33.1 — WoW: Forever

- **Shadow Protection now shows up by default.** Priests told us Shadow
  Protection never appeared in the list. It was the one priest buff that
  started turned off, and for long-time users it was also limited to
  dungeons and raids. Both limits are gone: it now starts on, for
  everyone, everywhere — the same as Fortitude. If you liked the old
  limit, `/br context SHADOW_PROT instance` brings it back.

## 1.33.0 — WoW: Forever

- **Custom buffs by ID, findable in settings.** The Buffs settings now
  have a **Custom watched spells** row: type a spell ID, press Enter or
  **Add custom buff**, and it joins the watch list — the same as
  `/br custom add <spell ID>`. **Remove** takes it off again and the
  line below lists what is watched. (Player request: "Is there a way to
  add custom buffs by ID? I've been looking for it but can't find it.")
- **Self-only custom watches.** `/br custom add <spell ID> self` — or
  the **Self only** checkbox before adding — watches the spell on your
  own row only: it is checked and cast for you whatever "Buff myself
  first" says, and other players never get its rows. Built for the
  gathering-trackings case (Find Herbs, Find Minerals) you want back
  right after dying; clicking your row casts it on you like any other
  self buff.

## 1.32.0 — WoW: Forever

- **New Quick Start: Simple Mode.** If you just want to buff people quickly,
  the player guide now starts here: `/br simple on` turns the window into a
  plain list of names plus one **Cast Next** button, and the settings shrink
  to the essentials. Nothing is lost — `/br simple off` brings back
  everything exactly as you left it.
- **Same buffing, tidier code inside.** No behavior change. This release
  reorganizes the addon's internals into smaller, focused modules and adds a
  stricter automated check (luacheck) to the release pipeline, so future
  fixes are safer and easier to ship.
- **Our speed promises are now written down.** `docs/PERF_FIELD.md` documents
  how we measure `/br perf` in a full 40-player raid and what the limits are
  (average scan under 2 ms), so performance claims can be checked, not just
  trusted.

## 1.31.0 — WoW: Forever

- **One click back to the simple list.** `/br part all off` hides every extra
  part of the window at the same time — the title, player count, tabs, buff
  strip, name finder, border, portraits, icons, row marks, row boxes,
  "Next buff" line, cast counter, setup tip and buttons — so the window is just
  the list of names you can click to buff. `/br part all on` shows everything
  again. You don't have to type anything: the Window settings' "Show on window"
  section now has **Simple look** and **Show all window parts** buttons that do
  the same thing.
- **Built for WoW Forever 1.60.1 build 71309.** The addon loads on any client
  with Interface 16001, which every 1.60.1 release has, so this build and the
  ones after it all work. The automated checks now test against exactly
  1.60.1 build 71309.

**Verified in game** on WoW Forever 1.60.1 build 71309, 2026-12-05.

## 1.30.0 — WoW: Forever

- **Hold a player on the list.** `/br hold <name> <BUFF>` keeps a player on the
  list as missing that buff — for a Fear Ward that must be recast after fear,
  or a blessing someone keeps dropping — until you release them with
  `/br unhold`. Holds are remembered per player, even after you log out, and the
  row tooltip says the row is held.
- **Show everyone, even when there is nothing to cast.** `/br everyone` adds
  greyed, not-clickable rows for dead, offline and out-of-range players, with
  the reason in the tooltip, so the list shows the whole group during recovery.
- **Consumable reminders know the moment.** `/br strict` chooses when the
  flask/food and weapon reminders speak up: "context" (the default) only during
  a pull timer, combat or a raid; "always" keeps reminding; "lenient" stays
  quiet.
- **Ctrl+right-click a row to target-assist that player** — it runs the game's
  own `/assist`. Nothing is cast or queued by BuffRadar.
- **Row tooltips can name who cast a buff you still have.** Off by default
  (Behavior tab).
- **Ask for one buff at a time.** `/br ask <buff>` (or Shift-click its icon on
  the buff strip) whispers only the players missing that one buff. You review
  the targets and confirm — nothing is ever sent on its own.

Not yet tried in the game.

## 1.29.3 — WoW: Forever

- **Shared buff plans can no longer grow forever.** A plan that would become
  too large is refused before anything changes; you can still edit or remove
  existing entries at the limit.
- **Opening settings no longer changes your values.** Opacity and fade settings
  are no longer rounded just because you opened a page, and the group-buff
  threshold in settings now accepts 2–40 players, matching `/br groupcast`.
- **Lite Mode stays quiet.** It now also pauses the low-charge warnings, as it
  always promised.
- **Settings changes tell the truth.** When a setting from a newer version
  prevents a change, BuffRadar says why instead of claiming success.
- **Instance-entry reminders recover.** Leaving a dungeon while dead, in
  combat or in Lite Mode no longer blocks the "you are missing buffs" reminder
  the next time you safely enter.

Not yet tried in the game.

## 1.29.2 — WoW: Forever

- **The Quest Scroll theme is readable with players listed** — names sit on
  dark strips so class colors show clearly.
- **Profiles saved before 1.29 load again.** They were briefly rejected as
  "damaged" in 1.29.0/1.29.1; they load fine now and keep your choices.
- **Safer in combat.** `/br growup` or clicking the collapsed pill during a
  fight no longer causes a blocked-action error, and the click-to-buff buttons
  always come back after a fight.
- **Opening settings keeps your numbers** — values set with `/br` (for example
  `/br mana 33`) are no longer rounded when you open the settings window.
- `/br rebuff` now only accepts whole seconds from 0 to 3600.
- The cast-method button keeps its label on one line, and the unselected tabs
  in the Void theme are easier to read.

Not yet tried in the game.

## 1.29.1 — WoW: Forever

- **Every option now has a settings control.** Fifteen options that previously
  needed a `/br` command can now be changed in the settings window: locking the
  window, text size, snapping the scale grips with Shift, remembering the scale
  per specialization, symbols on row tags, reduced motion, hiding the window
  when nobody needs a buff, the role filter, the cast method, whether a click
  casts on press or release, pausing below a mana level, skipping PvP-flagged
  players, the range watch, listing players the game can't place, and where
  each buff is offered.
- **A cleaner cast counter.** It sits at the right end of the bottom bar and
  shows just the numbers — this session / all-time. Hover it to see what they
  mean.
- **Theme fonts no longer stick.** Switching away from a styled theme restores
  the normal font immediately.
- Behind the scenes: a new automated check fails the build if any option ever
  loses its settings control again, and all new messages are translated into
  all five language packs.

Not yet tried in the game.

## 1.29.0 — WoW: Forever

- **Make the window yours.** The new **Show on window** section (Window
  settings) has a switch for every part of the window: title, player count,
  the All/Tank/Heal/DPS tabs, the buff strip, the name finder, the border,
  portraits, buff icons and marks on rows, the box behind each row, the
  "Next buff" line, the cast counter, the setup tip and the settings and ?
  buttons. Turn them all off and the window is just the list of names, still
  clickable. Type `/br part` to see every part and `/br part <name> on|off` to
  change one. Everything starts switched on, so nothing changes until you
  choose.
- **Nine new themes** that style the whole window, not just its colors:
  Neon Grid, Void, Stormforged, Quest Scroll, Arcane Sanctum, Fel Ember,
  Frostbound, Alliance and Horde. Pick one with the Theme button or
  `/br theme <name>`.
- **The ? button opens Quick Setup** (the same window as the "New to
  BuffRadar?" tip). The nearby-player check stays on `/br nearby`.
- **Six more alert sounds**, all from the game itself: Ready check, Whisper,
  Map ping, Alarm clock, Friend online and Group invite, alongside the water
  droplet and the raid warning. Pick one in Alerts settings or with
  `/br alertsound`. If a game sound ever fails to play, you hear the water
  droplet instead.
- **A gentler alert sound.** If the alert sound plays six times within two
  minutes, BuffRadar asks once whether to turn it off — **Keep it** stops the
  question for good. It never asks during a fight. Turn the question off in
  Alerts settings or with `/br soundoffer off`.
- Behind the scenes: your saved settings update automatically on load, and
  every new message is translated into all five language packs.

Not yet tried in the game.

## 1.28.0 — WoW: Forever

- **Urgent sort** (`/br sort urgent`, or the List order setting on the
  Behavior tab): the player whose buff runs out soonest comes first, so working
  top-to-bottom refreshes the weakest coverage before it breaks.
- **Plan coverage at a glance.** The Review Changes preview in Class & Role
  Assignments ends with a one-line summary — how many members gain and lose
  coverage — plus, for small plans, which spells are still missing for named
  members after the change.
- **Generate Plan.** A new button next to Refresh Preparation in Raid Coverage
  joins caster coordination, request reports and opens the review in one click.
  Nothing is cast or published without you.
- **Readable plan text** (`/br plan text`): the group's buff plan as plain
  `Buff: holder` lines you can paste into chat or Discord, alongside the
  existing one-string `/br plan export`.
- **Alt-right-click any row** to see why that player is listed, the same
  explanation as `/br why <name>`, in a tooltip.
- **Buffed-you tag.** When a listed player cast one of your tracked buffs on you
  in the last two minutes, their row shows a small *buffed you recently* mark.
  It queues nothing — returning the favor is still your click.
- **First-cast onboarding.** Until your first successful cast, the window shows
  a one-line "New to BuffRadar? Click for Quick Setup." prompt.
- **Minimal mode is now truly bare.** The resize corners, width handle and
  close button no longer appear, even on hover. Change the size in settings or
  with `/br scale` and `/br width`.
- **The portrait grid sizes itself in minimal mode** — the window is exactly as
  wide as its icons and grows as more players need a buff.
- **Choose where the grid grows from** — left, center or right — with the
  **Grid icons** button in settings or `/br align left|center|right`.
- **Show at most a set number of players** with the **Show at most** slider or
  `/br max 1` to `/br max 15`; `/br max 0` shows as many as fit. Scroll to see
  the rest.
- Behind the scenes: your saved settings update automatically, and every new
  message is translated into all five language packs.

Not yet tried in the game.

## 1.27.1 — WoW: Forever

- **The settings sidebar now looks like the game's own list** — plain gold words
  on the dark background, with the current page on a bright gold bar.
- **The settings window is taller**, so more settings fit on screen at once.
- **Sliders are fixed** — clear dark track, full-size gold knob, and the number
  at the right end of the bar, like the game's own sliders.
- **The scroll bar is wider** and easier to grab, and the background color box
  has a gold-brown border.
- **Nothing about how settings work changed** — same pages, controls and
  search, and your saved settings are untouched.

## 1.27.0 — WoW: Forever

- **The settings window now looks like the game's own Options window** — dark
  panels with gold-brown borders, a gold title, page names down the left, white
  section headings, the game's real checkboxes and buttons, and a Close button
  at the bottom right. Panels opened from Settings use the same look.
- **The main BuffRadar window did not change** — it keeps the theme you picked.
- **Nothing about how settings work changed** — same pages, controls, search
  and keyboard navigation, and your saved settings are untouched.

## 1.26.0 — WoW: Forever

- **When the game hides buff info, BuffRadar now tells you.** In PvP matches and
  boss fights the game sometimes stops addons from seeing buffs. Now the first
  time it happens you get one chat message, and the title shows "(data
  hidden)". While the info is hidden you can show a simple one-line list of
  your own buffs, so you don't mistake the frozen list for live info. Turn it
  on or off with `/br checklist on|off` or in Settings → Window. It's on by
  default.
- **Cast milestones (optional).** Get a private chat message each time you pass
  a set number of casts made through BuffRadar — for example every 100 casts.
  Set it with `/br milestone <number>`, or off with `/br milestone off`. Off by
  default. The all-time stats screen (`/br stats all`) now starts with your
  total casts and how many different spells you've cast.
- **Reset all settings.** Restores every window, alert and behavior setting to
  how BuffRadar ships, with a confirmation first so it can't happen by
  accident — Settings → Data → "Reset settings", or `/br resetsettings
  confirm`. Your saved profiles, ignore list, cast counts, history, plans,
  class assignments, saved themes and minimap button position are all kept.
  It won't run during combat.
- **More help text is translated** — five command help lines are now in all
  five languages, not just English.
- **The main window no longer closes when you press Escape** — only the smaller
  panels (settings, setup wizard and similar) do.
- **Ready checks cover more.** Joining a ready check or entering a dungeon or
  raid now also warns about missing food, flasks or elixirs (when those checks
  are on), or a weapon with no oil or stone on it.
- **Low-charge warnings.** Inner Fire, Lightning Shield and Earth Shield now
  warn you when they're down to two charges, then one — even if the charges ran
  out during a fight. The warning resets once you refresh the shield.
- **Paladin and Hunter checks added** — a seal check for paladins, and pet and
  pet-happiness checks for hunters — in the personal ready checks before a pull.
- Behind the scenes: the offline tests were extended to cover all of the above.
  Buffs like Well Rested no longer hide real class buffs from the list.

## 1.25.1 — WoW: Forever

- **Diagnose your own row without a readable name.** `/br why me` and
  `/br why self` run the full self-diagnostic for your own row directly.
- **Self-diagnostic text restored in every language** — the full messages are
  back in all five language packs (German, French, Spanish, Russian and
  Simplified Chinese), matching the English text.

## 1.25.0 — WoW: Forever

Three fixes from player reports:

- **Minimal mode and a portrait grid.** `/br minimal on|off` (Settings →
  Window → Window Layout) hides the title, toggle strip and bottom bars and
  removes the window background and border; while nobody needs a buff the
  window hides completely. `/br layout grid` turns each listed player into a
  portrait button in a wrapping grid — clicking a portrait casts exactly like
  clicking the row. `/br layout list` restores the normal rows (the default).
- **Stronger ranks no longer count as missing.** A player who already has a
  stronger rank of your buff than anything you can cast is no longer listed as
  needing it — your weaker cast could not replace it anyway. Players with a
  rank you *can* cast are still re-listed before it expires.
- **Class rules now stay with the class that set them.** Rules like "do not
  buff mages" used to be account-wide, so a rule made on one character silently
  applied to all your others. They are now per class: your saved settings
  update automatically, your existing rules stay with the class you first log
  in on after updating, and each other class starts clean. Named profiles
  still carry rules explicitly when you load or share one.

Not yet tried in the game.

## 1.24.1 — WoW: Forever

- When shared self-buff tracking is off, `/br why` now explains that choice and
  tells you how to turn it back on in **Buffs → Self & Order** or with
  `/br self`.
- Self-only buffs are still checked. If none are missing, the explanation now
  says so instead of claiming every buff is present.
- The new messages are translated into all five supported language packs.

This update improves explanations only. It does not change which players are
listed, which buffs are detected, or which spell ranks are cast.

## 1.24.0 — WoW: Forever

Combined changes from 1.23.0, 1.23.1 and this update.

- Settings now follow a familiar WoW layout: six categories, named sections, and
  a scrolling list. Search, Actions, and keyboard/controller navigation stay
  available.
- Clicking a section near the bottom keeps that section selected, and search and
  controller navigation bring settings below the visible area into view.
- Solid settings backgrounds, wrapped labels and clearer spacing make settings
  easier to read. Settings opened during combat finish arranging themselves
  when it is safe again.
- The buff window has a cleaner flat look and shows the next player and buff at
  the bottom (hover the bottom of the window on very short screens for the same
  details). Your themes, custom colors, Auto theme choices and transparency are
  kept.
- Simple Mode's blue **Cast next buff** button has its own space below that
  line, hides with the window, and its hover help follows the current player
  and spell.
- Leaving Simple Mode restores your saved title, buff toggles, finder and lock
  choices.
- Choose the highest buff rank you want to cast in **Buffs → Spell Ranks**, or
  with `/br rank settings`. A lower limit can save mana; **Highest Known**
  follows newly learned ranks. Lower-level players still receive a rank they
  can use.
- Set rank limits for every single-target blessing you know. Greater and group
  versions keep their existing rank choices.
- Town and major-city pauses have separate switches in **Behavior**. Town pause
  starts off; your city choice is preserved. Supported towns include Razor Hill
  and Booty Bay; `/br towns` and `/br cities` use the same settings.
- An empty list clears the old player selection, so a returning player does not
  bring back an earlier choice.

Checked in WoW: Forever: all settings sections opened and showed their heading
correctly. This checked settings navigation only; it was not a full gameplay or
combat test.

## 1.23.1 — WoW: Forever

- Settings headings, Search and Actions now have separate space; longer labels
  fit their columns, and solid backgrounds keep game text from showing through.
- The minimap label no longer crowds the idle-fade control, and both scale
  controls show the full custom value.
- Simple Mode's blue **Cast next buff** button has its own space below the
  next-buff line, and hiding the buff window also hides its button.
- Leaving Simple Mode respects your saved title, buff toggles, finder and lock
  choices.

Checked offline. A live-game recheck of these fixes has not been recorded.

## 1.23.0 — WoW: Forever

- A cleaner buff window and settings layout, with six clearly labeled pages down
  the left. Your theme, custom colors and Auto theme choices stay as you set
  them.
- See who **Cast next buff** will buff, and which buff it will cast, at the
  bottom of the buff window.
- Choose a buff's highest allowed rank in **Spell Ranks** on the Buffs page, or
  use `/br rank settings`. Choose lower ranks when you want to save mana.
  Lower-level players still receive a rank they can use.
- Set limits for every single-target blessing you know.
- Choose separate pauses for towns and major cities in **Behavior**; `/br towns`
  and `/br cities` control the same settings.
- Clear player selection when the list becomes empty.
- Behind the scenes: longer offline tests now cover players joining and
  leaving, buffs running out, and repeated combat and death transitions.

Checked offline. Not yet tried in the game.

## 1.22.0 — WoW: Forever

- Buff needs now refresh when a rebuff or forecast deadline arrives, even when
  the group is quiet.
- **Pick who to buff with a controller.** Bind **Select next player** and
  **Select previous player** (for example to the D-pad), then press **Cast next
  buff** to buff the highlighted player instead of the one at the top.
  `/br select next`, `/br select prev` and `/br select clear` do the same from
  chat. The selected row is highlighted and scrolled into view. You can't change
  the selection during combat.
- While you play with a controller, BuffRadar shows controller buttons instead
  of keyboard keys, and switches back when you use the keyboard.
- **Use the settings window with a controller:** move with the D-pad, change
  values with left and right, select with the bottom button, go back with the
  right button.
- **Controller rumble alert** (off by default): the controller rumbles and
  lights up briefly when a new player needs your buff. Turn it on in settings or
  with `/br rumble on`. It never fires in combat.
- Behind the scenes: your saved settings update automatically.

Checked offline. Not yet tried in the game.

## 1.21.1 — WoW: Forever

- With `/br throttle` on, the first buff-cooldown check after combat runs right
  away again instead of waiting out the checks skipped before the fight.
- Cleaned up the remaining static-analysis warnings. No visible text changes.

## 1.21.0 — WoW: Forever

- **Cap a buff at a cheaper rank** with `/br rank <BUFF_KEY> <1-20>`, for example
  `/br rank ARCANE_INTELLECT 2`. Every cast mode casts that rank or lower, and a
  low-level target still falls back to a rank it can receive. `/br rank
  <BUFF_KEY> max` removes the cap, and `/br rank` lists your caps. Caps are saved
  like other buff settings, so they also apply to your other characters and
  travel in shared profiles.

Checked offline. Not yet tried in the game.

## 1.20.2 — WoW: Forever

- Nearby blessing complement is now on by default: another Paladin's Kings can
  be replaced by a fitting blessing you have, such as Might. Opt out with
  `/br bless complement off`.

## 1.20.1 — WoW: Forever

- Clearer wording around `/br throttle` and its settings label. No casting or
  pause behavior changed.
- The verification report now clearly separates automated checks from live
  in-game testing, which has not been performed for this release.

## 1.20.0 — WoW: Forever

- Faster list updates: most refreshes now happen instantly when something
  changes, instead of waiting for a timed rescan.
- Safer during combat, death and protected game actions: settings and display
  changes wait for a safe moment and recover cleanly afterward.
- New Auto Theme Priority controls, and open panels stay put when settings
  refresh live.

## 1.19.1 — WoW: Forever

- The private Support report and local "why is this player listed" explanations
  now cover battlegrounds, pause settings, combat and PvP safety.
- Blessings you detected are shown separately from your preferred blessing, with
  the reason for each offer.
- Explanations for when blessing complement applies, when it is suppressed, and
  when the game withholds the info needed to decide.

## 1.19.0 — WoW: Forever

- **Find advanced actions alongside settings in search**, or browse them from
  Actions. Each action shows its matching slash command and why it is unavailable.
  Open Actions from Settings, `/br actions`, an optional keybind, or
  Shift-left-click on the gear.
- **Open inspection, assignment, profile and troubleshooting screens** without
  memorizing commands. Keyboard navigation and spoken setting names remain
  available.
- **Preview window themes before applying them.** Cancel restores the previous
  look; Apply makes one undoable change.
- **Caster Coordination** now shows peer verification, waiting replies, retries
  and version mismatches, separately from plan acceptance and buff coverage.
- The local Support report includes safe error counts, peer totals and theme
  details — player names, raw errors and your own text are always excluded.

## 1.18.0 — WoW: Forever

- **Copy an assignment** cell or row to another class/role, review the changes,
  then apply them.
- **Import a whole profile or just selected sections** (appearance, alerts,
  buff rules). Selected sections keep player names, connections and supplies.
- **One-click undo for settings:** a bounded local restore point covers existing
  settings and addon upgrades; `/br recovery` opens a review before restoring.
- A dismissible three-item update notice with a Daily Tasks link, plus
  `/br whatsnew`.

## 1.17.0 — WoW: Forever

- **Full translations** in German, French, Spanish, Russian and Simplified
  Chinese, including settings, help and error messages.
- **Daily Tasks** shortcuts for discovery, casting and group preparation, while
  the expert settings tabs and keyboard navigation stay available.
- **Better settings search:** localized intent matching, and focusing a result
  no longer changes the setting by itself.
- Scan freshness is shown separately from attempts, pauses and failures.
- Shared settings now default to preferences without player identities; players
  keep their own ignore lists and named exceptions. Sharing everything stays
  explicit.
- Optional undo (session-only) for ordinary preference changes. Purchases,
  player identities and messages are never part of undo.
- Optional read-only coverage pages and a personal buff-status strip, with
  confirmed / missing / unknown / not-applicable kept clearly distinct.
- Optional reagent targets and reviewed merchant purchases, with conservative
  limits. Each confirmation authorizes exactly one quoted reagent row.

## 1.16.3 — WoW: Forever

- Fixed a shared-scanning edge case where a single-target buff could be counted
  as missing when its current holder was on the ignore list.

Checked offline. Not yet tried in the game.

## 1.16.2 — WoW: Forever

- **Fixed: the action-bar macro keeps working after you log in again.** The game
  returns saved macro text with an extra line break at the end, which stopped
  BuffRadar from recognizing its own macro — it then stayed idle or only buffed
  you. Macros are recognized again without being remade.

Checked offline. Not yet tried in the game.

## 1.16.1 — WoW: Forever

- Casts that succeed after rapid retries on the same player and spell are now
  counted once in the counter and history, instead of being lost or
  double-counted.

Checked offline. Not yet tried in the game.

## 1.16.0 — WoW: Forever

This release ships the hardening changes from the unpublished 1.15.38
candidate. It keeps the existing four keybinds and requires Interface 16001.

- **Forever-only from here on.** On any other client version, BuffRadar leaves
  your saved settings alone, disables casting, and clearly says so.
- **Safer saved settings.** Settings are validated on load and upgrade
  automatically; a save from a newer version is preserved instead of being
  overwritten or lost.
- **Review before applying.** Named profiles and shared plans show what they
  would change before you apply them. Saving a profile does not load it.
- **Smarter group casts.** Buff rank, range and reagents are checked before the
  group version is offered, and any scan error cleans up stale cast buttons
  before recovering.
- **Clearer "unknown" states.** When the game withholds buff or range data,
  BuffRadar says unknown instead of guessing — and tells you it can't guarantee
  line of sight before a cast.
- **Window fits your screen.** The list adjusts to the available height;
  `/br positions on` remembers panel positions and `/br positions reset`
  recenters them.
- **Cleaner group transitions and timers.** Stale roster data no longer leaks
  across group changes, and pull countdowns behave on either timer system.

Checked offline and by the package checks. Not yet tried in the game.

## 1.15.37 — WoW: Forever

- **Buff expiry forecasts and smart priority** in Settings → Readiness: buffs
  approaching expiry are announced with readable lead times, and eligible casts
  can be reordered for roles, wipe recovery and saved instance rules.
- `/br readiness` opens a personal checklist — carried Healthstones, gear
  durability and an optional consumable, alongside food, flask and weapon
  checks.
- `/br debuff` watches specific spells on yourself or your focus target.
- `/br wizard` (or Shift-right-click the minimap) opens Quick Setup; the
  minimap shows coverage status.
- `/br throttle on` adapts the background rescan to movement, group size and
  latency; `/br lite on` pauses optional checks; `/br stats memory` reports
  memory use.
- `/br status export` gives a read-only status string for other addons;
  `/br feedback` copies the feature-request link.

Your saved settings update automatically on load. Not yet tried in the game.

## 1.15.36 — WoW: Forever

- Documentation-only release: the player guide gained the in-game player list
  and settings screenshots, and release notes were refreshed. No addon code
  changed.

## 1.15.35 — WoW: Forever

- **Fixed: the action-bar macro works for nearby players too** — it carries the
  prepared cast directly instead of relying on a macro running inside another
  macro. Existing BuffRadar macros update in place.
- Use `/br gamepad` to find the controller **Cast next buff** binding, or put
  the `/br macro` macro on your controller's action bar.
- **Complement Nearby Blessings** (Buffs → Blessings by class, off by default):
  offers a different known blessing outside your group when another Paladin
  already provides your preferred one.
- **Nearby Player Diagnostics** (`/br nearby` or `/br plates`): check friendly
  nameplates, see how many players the last scan found, and turn nameplates on
  directly from the panel.
- Behind the scenes: the addon's code was split into separate files. Your
  settings and keybinds are unchanged.

Checked offline. Live casting, controller input and nameplate changes still
needed the in-game test at the time.

## 1.15.34 — WoW: Forever

- Hovering a name now highlights its row with a faint wash in your theme's
  border color, instead of a bright yellow glow.

## 1.15.33 — WoW: Forever

- The list keeps updating even when the game refuses to read one player's name,
  class or ID — that player is skipped instead of stopping the scan.
- Imported ignore lists are size-limited and checked before any name is added,
  and names containing special characters are skipped.

## 1.15.32 — WoW: Forever

- Priests can now watch **Shadowguard** on themselves, like Inner Fire — shown
  only when you know the spell, on by default, toggled with
  `/br toggle SHADOWGUARD`.

## 1.15.31 — WoW: Forever

- **Auto theme** (Settings → Window → Theme → Auto): pick a matching color
  scheme for a supported UI addon you run, reorder which match wins, and see
  which one was chosen. Midnight stays the fallback. Ten extra palettes were
  added too.
- Coordination messages (plans, requests, acknowledgements, cast-sync notes)
  now expire cleanly when the roster or leadership changes, and peers are
  re-verified when a previous roster returns. Caster coordination needs updated
  BuffRadar on both ends.
- The all-buffed pill now only appears when the scan has enough evidence, so an
  empty-looking list can't be mistaken for "everyone is buffed".
- Wipe reports need a recorded fight of at least eight seconds, and at most one
  report is generated per fight.

## 1.15.30 — Forever test build

- **Nearby Player Diagnostics** (`/br nearby`, or the ? on the buff window):
  check friendly nameplates, see how many player nameplates the last scan
  found, and learn why your current target is listed or missing. Anything the
  game withholds is shown as unknown.

Field-tested in WoW: Forever.

## 1.15.29 — Forever test build

- The assignment grid opens directly from the Buffs tab, and closing a cell
  editor returns to the grid with your saved choices.
- **Thorns: Any Class Outdoors** — an opt-in setting for open-world play;
  explicit assignment rules still take precedence.

Field-tested in WoW: Forever.

## 1.15.28 — Forever test build

- **Raid Preparation checklist** (from Raid Coverage or `/br prep`): expand a
  player to see missing or expiring buffs and consumable reminders. A Reagents
  view compares your bags with the estimated group need and highlights
  shortfalls.

Field-tested in WoW: Forever.

## 1.15.27 — Forever test build

- **Subgroup Responsibilities:** choose which raid groups get each buff, with a
  roster preview showing why a group cast would fall back to single-target
  casts. `/br subgroup` uses the same session-only rules.

Field-tested in WoW: Forever.

## 1.15.26 — Forever test build

- **Caster Coordination** (`/br coordinate panel`): leaders can review reports,
  publish duties and see acknowledgements; casters can review and respond to
  plans. Stale plans clear when the roster or leadership changes.

Field-tested in WoW: Forever.

## 1.15.25 — WoW: Forever

- **Raid Coverage** shows confirmed, missing and unknown buffs by subgroup, with
  the affected players listed under each buff.
- **Practice Mode** demonstrates assignment edits on a sample roster; **Undo
  Last Change** restores the last live edit.
- **Subgroup Responsibilities** limit the queue per buff and fall back to
  single-target casts when needed.
- **Raid Preparation** collects missing/expiring buffs, consumables and reagent
  estimates.
- **Caster Coordination** lets leaders request learned buffs, review a draft and
  share duties with opted-in players; acknowledgements show who accepted.

## 1.15.24 — Forever test build

- Review staged assignment edits to see whose buff offers would change, with a
  recheck of the current group on apply.

Field-tested in WoW: Forever.

## 1.15.23 — Forever test build

- Open the exact class/role rule or blessing exception behind a group-cast
  blocker, then return to a refreshed blocker list.

Field-tested in WoW: Forever.

## 1.15.22 — Forever test build

- All known group-cast blockers are listed in the assignment preview, with the
  player and the rule behind each. The next-cast tooltip shows the blocker
  count.

Field-tested in WoW: Forever.

## 1.15.21 — Forever test build

- Group-cast skips are now explained in the assignment preview and next-cast
  tooltip, naming the affected player and rule when known — including when the
  game withholds the data needed to be sure.

Field-tested in WoW: Forever.

## 1.15.20 — Forever test build

- The group assignment preview refreshes when members or roles change, keeps
  its page where possible, and closes the role editor if its member leaves.

Field-tested in WoW: Forever.

## 1.15.19 — Forever test build

- Set or clear a temporary assignment role for a group member when the game
  does not provide one; the preview and `/br why <name>` show the manual role
  and the rule it selects. A role from the game always wins.

Not yet tried in the game.

## 1.15.18 — Forever test build

- Preview how the assignment table applies to each member of your current
  group, including buff eligibility and group-cast fallbacks. `/br why <name>`
  shows the effective rule.

Field-tested in WoW: Forever.

## 1.15.17 — Forever test build

- **Class & Role Assignments table** (under Buffs, off by default for existing
  installs): choose which buffs go to which class and role, with a World rule
  for nearby strangers. Rules save inside named profiles.

Field-tested in WoW: Forever.

## 1.15.16 — 2026-11-14 — Forever update

- Explanations for why a nearby player is missing from the list, including when
  friendly nameplates are off or the game withholds buff and range data.
- Reagent checks for group buffs, with a reagent estimate before a pull.
- Rank chosen per recipient when the game provides their level; the cast
  preview shows the next player, spell and rank.
- Set a normal blessing for an individual group member.
- Ready-check panel showing each member's missing, expiring or unreadable
  buffs.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.11 — 2026-11-14 — Forever update

- **Scroll long lists** with the mouse wheel or `/br scroll up|down`; the window
  shows which rows are visible. Clickable rows always stay bound to the player
  they display, and rows disarm during combat and re-arm after.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.10 — 2026-11-14 — Forever update

- Faster aura updates: only changes that touch a watched buff trigger a rescan.
- The fallback refresh now runs promptly after aura and roster events even when
  background scans are throttled in large groups.
- `/br apicheck` reports supported boss-mod countdowns, and replacing or
  cancelling a pull timer no longer leaves stale countdown flashes.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.9 — 2026-11-14 — Forever update

- Casts are matched to the game's cast records — spell, target and timing —
  including two-part character names, and each successful cast is counted once.
- A target is skipped briefly when a failed cast is followed by a line-of-sight
  error in the same moment; cooldown errors keep the target in the queue.
- **Keyboard navigation and narration** for the settings window:
  `/br config navigate`, and `/br config narrate` reads the focused setting
  aloud with the game's text-to-speech.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.8 — 2026-11-14 — Forever update

- Ready checks and recaps report buff coverage independently of range and
  cooldowns, distinguish unreadable coverage, and count each member once in wipe
  reports.
- Settings search counts matches on the active tab; closing search or pressing
  Escape clears the query. `/br config find` opens search from the keyboard.
- The release package is validated against its manifest and keybinds, and the
  published archive and checksum are verified by downloading both.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.7 — 2026-11-14 — Forever update

- Named profiles saved by older versions load again, and automatic profiles
  reapply when you return to a mapped activity.
- Imported settings and plans are validated before applying, so a malformed
  import leaves your current settings and plans intact.
- Sync messages are validated against the current roster, and plan updates check
  permissions.
- BuffRadar hides and pauses while you are dead or a ghost, and restores your
  display preferences after resurrection.
- The main window's close button now appears on hover.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.6 — 2026-11-14 — Forever update

- Settings search is collapsed by default and reopened with a small Find button
  on each tab; switching tabs clears the query.
- **Fixed restricted game data:** several game checks could throw instead of
  answering "no" when the client withholds information. An unreadable answer no
  longer hides a player from the list.
- **`/br apicheck` now reports whether a game API actually answers**, not just
  whether it exists — so an empty list can be told apart from a broken range
  check.
- **List players the game can't place** (`/br assumerange`, off by default):
  when no range check answers, turn this on to list those players with range
  shown as estimated.
- **The cast counter fits narrow windows** — it measures itself and shortens
  instead of being cut off.

Field-tested in WoW: Forever on 2026-11-14.

## 1.15.5 — 2026-11-13 — Forever stable field test

- Safer target discovery and buff checks when the game restricts data, safer
  buff actions through combat, and better profile restoration and Paladin
  blessing preferences.

Tested in game on WoW: Forever and passed.

## 1.15.4 — 2026-11-12 — Forever self-buff fix

- **Fixed: your own row stays clickable** even when the game says a character
  cannot assist itself.

Checked offline; not yet tried in the game.

## 1.15.3 — 2026-11-12 — Forever fixes

- Safely handles hidden range, combat, charm and PvP answers from the game when
  deciding who can receive a buff.
- The buff window hides during combat using the game's safe mechanism and
  applies pending appearance changes after combat.
- Fixed overlapping controls across the settings tabs.

## 1.15.2 — 2026-11-11 — Shared safety update

- Only targets who can currently receive a useful buff are listed: both of you
  out of combat, and the target in cast range.
- The window and buff buttons hide during combat.
- Line-of-sight cast failures temporarily skip that target, so the next key
  press moves on to another eligible player.

## 1.15.1 — 2026-11-11 — Forever edition

Settings-window fixes from the first in-game look at 1.15.0. Your saved
settings are unchanged.

- **The settings window is taller and better spaced** — the lower half of the
  Window tab no longer crowds, and bottom rows sit inside the window.
- **The display options panel** now replaces the tab underneath instead of
  drawing over it; closing it (or clicking any tab) brings the tab back.
- **Four options moved** into the Display options panel under "Row extras":
  duration bars, raid markers, range words on greyed rows, and the focus-target
  watch line. Same options, same `/br` commands (`bars`, `markers`, `range`,
  `focus`).

## 1.15.0 — 2026-11-11 — Forever edition

- **Buff-fell-off sound** (`/br fallsound`, off by default): a distinct alert
  when a watched group buff that was up at the start of a fight is gone after
  it. It has its own sound choice under Settings → Alerts.
- **Pull countdown on the coverage line:** while a pull timer runs (with
  `/br pullflash` on), the coverage line counts down the seconds.
- **Custom group-cast pairs** (`/br grouppair "Single" "Group"`): pair any buff
  with its group version; Shift-click (with `/br modclick` on) casts the group
  one.
- **`/br why <name>`:** ask why a player is or is not on the list — ignore list,
  can't be buffed right now, already fully buffed, out of range, hidden by the
  finder or role filter — or what they are missing.
- **Cast next group buff keybind:** casts the group version of the first row's
  buff; if that buff has no group version it casts the single-target one, so
  the key is never dead.

## 1.14.0 — 2026-11-11 — Forever edition

- **Release repair:** the 1.12.0 release originally shipped with no files
  attached; its zip and checksums are attached now, and the release workflow
  checks that attachments landed.
- **Fast aura updates** (`/br fastaura`, off by default): aura changes that
  touch no buff you can cast skip the rescan.
- **Modifier clicks** (`/br modclick`, off by default): Shift-click a row to
  cast the group version of its buff (Prayer of Fortitude, Gift of the Wild,
  greater blessings). Plain clicks are unchanged.
- **Pull-timer flash** (`/br pullflash`, off by default): when a group pull
  timer starts, the window border flashes and chat shows the seconds left and
  how many casts are still needed.
- Behind the scenes: the addon's code was split into more files. No behavior
  change.

## 1.13.0 — 2026-11-08 — Forever edition

- **`/br apicheck export`** opens the API report in a copyable window (no color
  codes) for bug reports.
- **`/br ignorelist export|import`:** move the ignore list between characters or
  accounts as one string.
- **`/br summary`:** how many casts of each buff the group still needs, biggest
  first.
- Release tooling now builds the Forever zip and checksum and runs the full
  check suite on every push and pull request automatically.

## 1.12.0 — 2026-11-08 — Forever edition

- **Diagnostics:** `/br apicheck` (which game APIs exist on this build),
  `/br buffcheck` (every tracked spell against the client), `/br perf` (scan
  time and memory).
- **Status badges:** the title shows "(data hidden)" while the game withholds
  buff data, and "(update pending)" while a size change waits for combat to end.
- **Edit Mode support:** the window is shown and movable while the game's layout
  editor is open, even when locked.
- **Scale grips:** drag either bottom corner to scale the whole window; hold
  Shift to snap to 75/100/125/150% (`/br snap`). **Right-edge handle** changes
  the width. **Scale per specialization** (`/br specscale`) remembers a scale
  for each spec.
- **Accessibility:** `/br tagsymbols` adds a symbol to every row tag;
  `/br motion` turns off the idle fade and border flash.
- **Range watch** (`/br rangewatch`): a chat line and sound when a player who
  needed a buff walks into range. Casting stays your click.
- **Settings diff:** `/br diff <string>` and `/br profile diff <name>` show what
  an imported settings string would change before you apply it.
- **More languages:** French, Spanish, Russian and Simplified Chinese added.

## 1.11.0 — 2026-11-08 — Forever edition

- **Scale grips in both bottom corners** — drag either to resize the whole
  window (0.5–2.0, same range as `/br scale`). Hidden while locked and refused
  in combat. Releasing saves the scale and position.
- **`/br width <180-400>`** sets the list width.
- Re-audited against Forever build 1.60.1.70862 (interface unchanged): every
  game call that can return hidden data is guarded, and the weapon-enchant
  reminder goes quiet if the game removes that API.

## 1.10.0 — 2026-10-25 — Forever edition

A customization release: ten player-requested options about making the window
look, sound and behave the way you want. Every one is a `/br` command as well as
a settings control.

Improvements:

- **Your own themes** (`/br theme save <name>`, up to four, switched like the
  built-in themes).
- **Row spacing and icon size** (`/br rowgap <0-8>`, `/br iconsize <0|10-24>`).
- **Coverage line, your pick** (`/br cover <part> on|off`): each of the line's
  seven parts can be switched off on its own.
- **A sound per alert** (`/br soundfor`): new-name, buff-drop and buff-request
  alerts each get their own sound choice.
- **Tooltip detail levels** (`/br tooltip`): minimal, standard, or full — full
  adds where the player is and who else could cast the buff.

Additions:

- **Row color marks** (`/br rowcolor`): a thin colored bar on rows that are your
  assignments, tanks, about to expire, or your buddy's half of a split list.
- **Group-by-buff view** (`/br view buffs`): one row per buff still needed, with
  the number of players who need it; click to cast on an in-range player.
- **Your buff order** (`/br prio`): rows offer your buffs in your chosen order.
- **Window layer and click-through** (`/br strata`, `/br clickthrough`): put
  the window above or below others, and — while locked — let clicks pass
  through to the game world.
- **Name formats:** class-colored names on or off, realm names shown or hidden,
  and an optional longest-name length after which names shorten with dots.

Also fixed: a settings layout overlap on the Window tab.

## 1.9.0 — 2026-10-25 — Forever edition

- **Two-column layout** (`/br twocol`): with more than 8 people listed, rows
  split into two side-by-side columns and the window widens.
- **Death recap** (`/br death`, on by default): the moment you die, a chat
  message lists who in your group was missing which buffs — the rebuff list for
  after the rez. `/br death show` reprints it.
- **Post-wipe report** (`/br wipe`, off by default): after a fight of 8+ seconds
  with at least 3 group members dead (2 in a small party), prints who still
  needs buffs; leaders/assistants also get a one-line summary in group chat.
- **Setup wizard** (`/br wizard`): a three-page walkthrough for new users — how
  you play, the window theme, and your buff list. First-time users get a one-line
  hint at login; returning players are never shown it.

Your saved settings upgrade automatically on load.

## 1.8.0 — 2026-10-25 — Forever edition

**BuffRadar is Forever-only from this release.** Retail support was dropped on
2026-10-25: releases from 1.8.0 ship only the Forever zip, and Retail 1.7.0
remains available as the last Retail release.

- **Buff plan strings** (`/br plan export|import`): the whole group plan as one
  copyable string to hand to another BuffRadar user.
- **Name finder** (`/br find <text>`, `/br findbox`): a search box on the window
  filters the list to matching names; reports and announcements are never
  filtered.
- **Duration bars** (`/br bars`): a thin bar under each row shows the shortest
  time left on that player's buffs — green, yellow under 15 minutes, red under
  5.
- **Grow upward** (`/br growup`), **hide in combat** (`/br combat`), **color
  themes** (`/br theme`: Midnight, Crimson, Forest, Parchment), **raid target
  markers** (`/br markers`), **range in words** (`/br range`), **group pets**
  (`/br pets`), **aura/aspect watch** (`/br aura`), **per-buff context**
  (`/br context`), **world-buff watch** (`/br worldbuff`), **healer drinking
  watch** (`/br drink`), **focus watch** (`/br focus`), **repeat offenders**
  (`/br offenders`), **stats export** (`/br stats export`), **Discord summary**
  (`/br discord`), **settings search**, and **sharing one profile**
  (`/br profile share <name>`).

Your saved settings upgrade automatically, and the German translation covers
every string.

## 1.7.0 — 2026-10-25 — Forever edition

- **Cover-me handoff:** when a BuffRadar user in your group dies or goes AFK,
  their buff duties pass to the rest of you automatically (`/br sync`).
- **Ready-check auto-post** (`/br readypost`): leaders/assistants also post the
  ready-check summary to group chat.
- **Coverage roster line:** shows which BuffRadar users are on duty and who is
  away.
- **Pin a player** (`/br pin <name>`): one row stays on top, tagged *pinned*.
- **Row tooltips, completed:** hovering a row also lists the buffs the player
  HAS, with time left, soonest first.
- **Weapon enchant watch** (`/br weapon`): your row is tagged when an equipped
  weapon has no temporary enchant.
- **Instance-entry reminder** (`/br enterflash`, on by default): one chat line
  when you enter a dungeon, raid or battleground with buffs still missing.
- **Group expiry warning:** the coverage line warns when a group buff is in its
  last five minutes on at least half its holders.
- **Cast history** (`/br history`): the last 50 casts through BuffRadar, in a
  copyable window.
- **Scan throttle** (`/br throttle`): in groups over 20, the background rescan
  runs half as often; instant refreshes stay instant.

**Fixed:** an assignment or blessing plan set with a player's short name now
applies to that player correctly, and name matching treats a bare name and a
name with realm as the same person unless the realms differ.

## 1.6.0 — 2026-10-25 — Forever edition

- **Blessing planner** (`/br bless <CLASS> <BLESSING> [name]`): plan which
  blessing each class gets — Kings for warriors, Wisdom for priests. Your casts
  follow the plan automatically; other paladins running BuffRadar see it too.
- **Buff assignments** (`/br assign <BUFF> <name|none>`): assign a buff to one
  player; their row floats tagged *your assignment*.
- **Buddy split** (`/br buddy`): two or more BuffRadar users split the list
  between them.
- **All-buffed pill** (`/br pill`): the window collapses to a small pill while
  everyone is fully buffed; click it to peek for five seconds.
- **Cast queue tag:** the next row is tagged *up next* for a few seconds after
  one of your casts lands.
- **Consumables watch** (`/br consumables`): the coverage line also counts flask
  and food buffs across the group.
- **Custom watched spells** (`/br custom add|remove|list <spell ID>`): watch any
  buff spell you know. Per character.
- **Coverage uptime** (`/br uptime`): the share of scans this session that
  found nobody missing anything.
- **Shipped presets** (`/br preset raid|dungeon|solo`) and **auto-switch
  profiles** (`/br autoprofile <context> <profile>`).

Not yet tried in the game at the time; passed the full offline check suite only.

## 1.5.0 — 2026-10-25 — Forever edition

- **Cast sync between BuffRadar users** (`/br sync`): a cast by anyone in your
  group marks that player *being buffed* on everyone's list for a few seconds,
  so nobody double-casts.
- **Chat buff requests** (`/br requests`): a listed player who asks for a buff
  in chat gets an *asked for a buff* marker.
- **Join digest** (`/br digest`): one line when you join a group — how many
  people are missing buffs and how many casts that is.
- **Buff toggle strip** (`/br strip`): icons for your buffs under the title;
  click to toggle one without opening settings.
- **Need sort** (`/br sort need`): most missing buffs first.
- **Idle fade** (`/br fade <0-90>`): the window fades while your mouse is
  elsewhere.
- **Named settings profiles** (`/br profile save|load|delete|list`).
- **Drop alert** (`/br watch`): a message, sound and border flash when your
  single-target buff drops off its holder.
- **Coverage cooldown note:** a buff on cooldown is flagged on the coverage
  line, since it can't be counted as missing while it cools down.
- **Flight-path pause** (`/br taxi`) and an **off-screen window rescue** plus
  `/br resetpos`.

Not yet tried in the game at the time; passed the full offline check suite only.

## 1.4.0 — 2026-10-25 — Forever edition

- **Rezzed players jump the queue** — someone who just came back from the dead
  has lost every buff; their row moves to the top with a *recently rezzed*
  marker for a minute.
- **Coverage line:** while grouped, a line under the list shows how many members
  are fully buffed plus per-buff coverage.
- **Expired-buff marker and time left:** a buff that disappears outright flags
  its row *a buff just expired*; a buff in its rebuff window shows *~4m left*.
- **Session-only ignore:** Shift-right-click a row (or `/br signore <name>`) to
  ignore someone until you log out; `/br unsignore <name>` undoes it.
- **`/br announce`** posts the group's missing buffs to party/raid chat; a ready
  check prints a local summary of who is missing what.
- **Low-mana pause** (`/br mana <0-100>`): above 0, listing pauses with a *Low
  mana* status while your mana is under that percentage.
- **Distance sort** (`/br sort distance`): nearest first.
- **Per-spec profiles:** buff toggles and rebuff timings are remembered per
  specialization and swap automatically on a spec change.
- **Settings export / import** (`/br export`, `/br import`): copy nearly all
  settings between characters as one string.
- **Compact rows** (`/br compact`) and separate list text size (`/br text
  <0.8-1.5>`).
- **Per-character window position** (`/br charpoint`).
- **Post-combat flash:** when combat ends with buffs still missing, the window
  border pulses once.
- **`/br selftest`** prints one paste-able block for bug reports.
- The settings window text is now translatable; German covers every string.

Not yet tried in the game at the time; passed the full offline check suite only.

## 1.3.2 — 2026-10-23 — Forever edition

BuffRadar now automatically uses the Forever buff set on the Forever client.

- **Resizable window** (drag the bottom-right corner) and **scale dropdowns** for
  the list window and the settings window.
- **Settings window in the standard game style**, with tabs along the bottom.
- **Rebuff timing** in settings, **hover help** on every setting, and clickable
  checkbox labels.
- **Ignore list:** realm-aware, any capitalization, remove names one by one.
- **Buffing group members no longer changes your target.**
- **Addon menu entry:** left-click shows/hides the window, right-click opens
  settings; also listed under Esc → Options → AddOns where the client offers it.
- **Fixes:** right-clicking a row no longer casts; out-of-range rows are marked
  with an *out of range* label in words, not just color; a player returning into
  range loses the grey name.
- **German translation** of the main window, tooltips and minimap tooltips.
- Lighter on busy servers, sturdier with restricted game data, and more of the
  window's text is translatable.

## 1.2.4 — 2026-10-22

- **Fixed: the window no longer jumps as names are added and removed.** It is
  now anchored by its top-left corner, so the top edge stays exactly where you
  put it and the list grows and shrinks downward. Positions saved by older
  versions convert automatically on first load.

## 1.2.3 — 2026-10-22

- **Fixed (paladin): Blessing of Kings is cast when you know it.** Kings used to
  sit behind Might and Wisdom in each class's blessing priority, but Kings is
  learned after both — so any paladin who knew Kings was never offered it. Kings
  now leads every class list; Might and Wisdom remain the fallbacks.
- **Fixed (nearby players): BuffRadar no longer says "everyone nearby is buffed"
  when it cannot see anyone.** Non-group players are only discoverable through
  friendly nameplates, your target, or mouseover. With nameplates off, the
  window now says so, warns once in chat at login, and `/br debug` reports the
  nameplate setting and how many nameplate players the game is showing.

## 1.2.2 — 2026-10-20

- **Fixed: clicking a name in the window did not cast.** The right-click ignore
  handler had been installed in a way that replaced the game's secure cast
  handler, so every click ran only the ignore logic. The ignore toggle now also
  triggers on exactly one click phase.

## 1.2.1 — 2026-10-20

- **Fixed: the window failed to build** ("attempt to call a nil value") because
  one helper was declared after the code that calls it. Reported from a live
  beta session — thank you.

## 1.2.0 — 2026-10-20

Feature release; the settings window was redesigned into tabs (Window / Alerts /
Buffs / Behavior / Ignore & Stats) to hold it all.

- **Group-cast offers:** when enough party or raid members need the same buff,
  the row offers the group version instead (Arcane Brilliance, Prayer of
  Fortitude and friends). On/off and threshold (default 3) in Settings →
  Behavior, or `/br groupcast [on|off|<n>]`.
- **Out-of-range players** can stay listed, greyed and unclickable, instead of
  disappearing (off by default).
- **Ignore list:** right-click a row to ignore that player (for example someone
  AFK); right-click again to undo. `/br ignore`, `/br unignore`, `/br ignorelist`
  and the Ignore & Stats tab manage it.
- **Role ordering:** optional sort putting you, then tanks, then leaders first
  (`/br sort name|role`).
- **Per-buff rebuff timing** (`/br rebuff KEY <seconds>`).
- **Alert choices:** the new-name alert can be the droplet, a system raid
  warning, or silent (`/br alertsound`), and can stay quiet inside dungeons,
  raids and battlegrounds.
- **Minimap button** (draggable; left-click toggles the window, right-click opens
  settings) plus an addon-compartment entry. `/br minimap` toggles it.
- **Battleground pause** (`/br bg`), like the major-city pause.
- **Cast statistics:** all-time casts per spell (`/br stats`).
- Window scale and the cast counter, previously slash-only, now have controls in
  the settings window.

## 1.1.2 — 2026-10-20

Compatibility update for the final beta builds. No new options.

- **Verified against Forever beta build 1.60.1.70450** (interface 16001,
  unchanged). All APIs BuffRadar uses were re-audited against the current build.
- Build 70425 removed Blessing of Salvation from the game; since BuffRadar only
  ever offers spells in your spellbook, it drops out on its own.
- `/br debug` now prints the full client version and build number, so bug reports
  name the exact build.
- Portrait rendering is guarded like the rest of the addon.

## 1.1.1 — 2026-10-15

Performance and robustness pass. No new options.

- **Much lighter in raids:** refreshes create almost no garbage and use less
  CPU time.
- **No redundant redraws:** portraits, icons, text and click bindings update
  only when something actually changed.
- **Bursts of events are batched**, so a flood of buff changes triggers about
  ten refreshes a second instead of one per event.
- **Faster buff checks** on clients that support looking up a buff by name.
- **Non-English clients:** if spell names aren't loaded at login yet, BuffRadar
  switches to the correct localized names when they arrive.
- **Damaged settings are repaired** automatically instead of causing errors.
- A window drag in progress when combat starts is finished cleanly, and
  `/br plates` no longer tries to change nameplate settings during combat.

## 1.1.0 — 2026-10-14

- **Party/raid only:** optionally show the window only while grouped (`/br
  group`). The *Cast next buff* key keeps working while the window is hidden.
- **Show/hide keybind** and a **mute keybind** for the alert sound.
- **No scanning in major cities:** BuffRadar pauses in capital cities and says
  "Paused in a major city." On by default; `/br cities` or Settings to change.
- `/br debug` shows your zone, map ID and whether it counts as a major city.

## 1.0.1 — 2026-10-14

- Updated for Forever beta build 1.60.1.70374 (interface 16001, unchanged).
- Buff checks keep working when the game hides one buff's details from addons —
  that buff is skipped and the rest of the list still works.
- The *Cast next buff* keybind and macro no longer depend on fragile secure
  snippets; if the game rejects them, the window still loads and the key still
  works. `/br debug` shows which method is in use.

## 1.0.0 — 2026-10-13

First release.

- **Buff list:** a small window listing every nearby player who is missing one
  of your buffs, with portrait, class-colored name and icons of what they still
  need.
- **You first:** your own character is always checked first and sits at the top
  whenever you're missing a buff.
- **Class-aware:** each buff only goes to classes it helps (Arcane Intellect to
  mana users, Thorns to melee, Fear Ward to warriors, one fitting blessing per
  class).
- **Buffs covered:** Druid, Priest, Mage, Paladin, Warlock and Shaman buffs,
  including self-buffs such as armors, Inner Fire and Shaman shields.
- **Smart checks:** group versions count as already buffed, nearly expired
  buffs are offered again, spells on cooldown are skipped, and your highest
  rank is always cast.
- **Click, keybind or macro:** click a name, bind *Cast next buff*, or use
  `/br macro` for a ready-made macro. They never fire in combat.
- **Water droplet alert** when someone new appears (optional).
- **Cast counter** for this session and all-time.
- **Settings window** (`/br config`): colors, opacity, title, border, alerts,
  counter, keybind, macro and per-buff on/off switches.
