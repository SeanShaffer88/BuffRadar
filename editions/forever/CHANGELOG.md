# Changelog

All notable changes to BuffRadar are listed here. Newest first.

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

Native game verification is pending.

## 1.30.0 — WoW: Forever

- **Hold a player on the list with buff locks.** `/br hold <name> <BUFF>`
  always lists a player as missing that buff — for a Fear Ward that must be
  recast after fear, or a blessing assignment someone keeps dropping — until
  you release it with `/br unhold`. Locks persist per player across sessions,
  and the row tooltip says the row is held.
- **Show everyone, even when there is nothing to cast.** `/br everyone` adds
  greyed, not-castable rows for dead, offline and out-of-range players, with
  the reason on the row tooltip, so the list shows the whole group during
  recovery instead of silently skipping them.
- **Consumable reminders know the moment.** `/br strict` picks how the
  consumable and weapon reminders behave: "context" (default) nags only
  during a pull timer, combat or a raid; "always" keeps the old nag; "lenient"
  stays quiet. The coverage line counts consumables either way.
- **Ctrl+right-click a row to assist that player.** Runs the game's own
  `/assist`, so you can jump to whoever needs a buff. A targeting convenience
  only — nothing is cast or queued by BuffRadar.
- **Row tooltips name who cast a buff you still hold.** When your tracked
  buff was cast by someone else, the tooltip says who, so you know whether
  it is yours to refresh. Off by default (`tooltipCasters` on the Behavior
  tab).
- **Ask for one buff at a time.** `/br ask <buff>` (or Shift-click its icon
  on the buff strip) whispers only the players missing that one buff. You
  review the targets and confirm — nothing is ever sent on its own. Asked
  players carry the usual "asked" tag and replies land in the requests view.

Native game verification is pending.

## 1.29.3 — WoW: Forever

- **Shared buff plans stay within a fixed limit.** Repeated assignment messages
  can no longer keep filling memory. Existing assignments can still be changed
  or removed at the limit. A plan that is too large is refused before anything
  changes.
- **Opening settings keeps your exact values.** Saved opacity and idle fade are
  no longer rounded just because you open a page. The group-buff threshold now
  allows 2–40 players in settings, matching `/br groupcast`.
- **Lite Mode stays quiet.** It now pauses the extra checks and warnings for
  buffs with low charges, as its description promises.
- **Settings changes report the right result.** Profiles, presets and personal
  consumable choices no longer claim to work when settings from a newer addon
  version prevent the change. BuffRadar explains why the change was refused.
- **Instance-entry reminders recover after an unsafe exit.** Leaving a dungeon
  or raid while dead, in combat or using Lite Mode no longer blocks the reminder
  on your next safe entry. Reminders stay quiet while those pauses apply.

Native game verification is pending.

## 1.29.2 — WoW: Forever

- **Quest Scroll is readable with players listed.** Names now sit on dark
  leather strips, so class colors show clearly, and the cast counter's
  numbers are dark ink instead of white on the paper. (Found in the 1.29.1
  game test.)
- **Profiles saved before 1.29 load again.** 1.29.0 and 1.29.1 rejected
  older saved profiles and exported settings as "damaged". They load again,
  and the new 1.29 window options keep your current choices.
- **Safer in combat.** Typing `/br growup` or clicking the collapsed pill
  during a fight no longer triggers a blocked-action error. After a fight
  (or after dying in one and coming back) the click-to-buff buttons always
  come back.
- **Opening settings keeps your numbers.** A mana pause or text size set
  with `/br` (for example `/br mana 33`) is no longer rounded when you open
  the settings window.
- `/br rebuff` only accepts whole seconds from 0 to 3600.
- The cast method button keeps its label on one line, and Void's unselected
  tabs are easier to read.

Not yet tried in the game.

## 1.29.1 — WoW: Forever

- **Every option is in the settings window.** Fifteen options that could
  only be changed by typing a `/br` command now have their own control:
  lock the window, text size, Shift-snap on the scale grips, remember the
  scale per specialization, symbols for row tags, reduced motion, hide the
  window when nobody needs a buff, the role filter, the cast method, whether
  a click casts on press or release, pausing below a mana level, skipping
  PvP-flagged players, range watch, listing players the game can't place,
  and where each buff is offered.
- **A cleaner cast counter.** The counter moved to the right end of the
  bottom bar and shows just the numbers, this session / all-time. Point at
  it to see what they mean.
- **Theme fonts no longer stick.** Switching away from Neon Grid or Fel
  Ember now puts the normal font back straight away; before, the old font
  stayed on the title until you reloaded. (Found in the 1.29.0 game test.)
- **Quest Scroll is easier to read.** It keeps the game's normal font, and
  the unselected Tank / Heal / DPS tabs are darker on the paper.
- Behind the scenes: a new check fails the build when a saved option has no
  settings control, so this can't drift again. Every new message is
  translated into all five language packs.

None of this has been tried in the game yet.

## 1.29.0 — WoW: Forever

- **Make the window yours.** A new **Show on window** section (Window
  settings) has a switch for every part of the BuffRadar window: the title,
  the player count, the All/Tank/Heal/DPS tabs, the buff strip, the name
  finder, the border, portraits, buff icons and marks on rows, the box behind
  each row, the "Next buff" line, the cast counter, the setup tip and the
  settings and ? buttons. Turn them all off and the window is just the list of
  names, still clickable. Type `/br part` to see every part, and
  `/br part <name> on|off` to change one. Everything starts switched on, so
  nothing changes until you choose.
- **Nine new themes** that style the whole window, not just its colors:
  Neon Grid (cyberpunk), Void (plain dark), Stormforged (stone with the
  game's gold dialog border), Quest Scroll (light paper with a storybook
  font), Arcane Sanctum, Fel Ember, Frostbound, Alliance and Horde. Each one
  sets the title, tabs, rows and names, and some use the game's own frame
  borders and fonts. Pick one with the Theme button or `/br theme <name>`.
- **The ? button opens Quick Setup**, the same window as the "New to
  BuffRadar?" tip. The nearby-player check is still on `/br nearby`.
- **Six more alert sounds**, all from the game itself: Ready check, Whisper,
  Map ping, Alarm clock, Friend online and Group invite, alongside the water
  droplet and the raid warning. Pick one with the Sound button in Alerts
  settings, or `/br alertsound`. If a game sound ever fails to play, you hear
  the water droplet instead.
- **A gentler alert sound.** If the alert sound plays six times within two
  minutes, BuffRadar asks once whether to turn it off. **Keep it** stops the
  question for good. It never asks during a fight. Switch the question off in
  Alerts settings or with `/br soundoffer off`.
- Behind the scenes: settings format 31 adds the new switches and keeps the
  role tabs the way the buff strip had them, so no window changes on update.
  Every new message is translated into all five language packs.

None of this has been tried in the game yet.

## 1.28.0 — WoW: Forever

- **Urgent sort** (`/br sort urgent`, or the List order setting on the
  Behavior tab): the listed player whose buff runs out soonest comes first,
  so working top-to-bottom refreshes the weakest coverage before it breaks.
  Needs with no readable timer sort after timed ones.
- **Plan coverage at a glance.** The Review Changes preview in Class & Role
  Assignments now ends with a one-line summary — how many members gain and
  lose coverage — plus, for small plans, which spells are still missing for
  named members after the change.
- **Generate Plan.** A new button next to Refresh Preparation in Raid
  Coverage joins caster coordination, requests reports and opens the review
  in one click. It only ever hands off to the existing workflow; nothing is
  cast or published without you.
- **Readable plan text** (`/br plan text`): the group's buff plan as plain
  `Buff: holder` lines you can paste into chat or Discord for players
  without BuffRadar, alongside the existing one-string `/br plan export`.
- **Alt-right-click any row** to see the same explanation as
  `/br why <name>` in a tooltip — why that player is listed — without
  touching the slash command. The row tooltip mentions the shortcut.
- **Buffed-you tag.** When a listed player cast one of your tracked buffs
  on you in the last two minutes, their row shows a small *buffed you
  recently* mark and the tooltip names the spell. Advisory only: it queues
  nothing; returning the favor is still your click.
- **First-cast onboarding.** Until your first successful cast, the window
  shows a one-line "New to BuffRadar? Click for Quick Setup." prompt that
  opens the First Cast Guide; the cast itself retires it.
- **Minimal chrome is now truly bare.** The resize corners, the width
  handle and the close button no longer appear, even when you point at
  the window. Change the size in settings or with `/br scale` and
  `/br width`.
- **The portrait grid sizes itself in minimal chrome.** The window is
  exactly as wide as its icons, and grows as more players need a buff, up
  to the width you set.
- **Choose where the grid grows from.** Line the icons up on the left, in
  the centre or on the right with the new **Grid icons** button in
  settings, or `/br align left`, `/br align center` and `/br align right`.
  A short last row lines up the same way.
- **Show at most a set number of players.** The new **Show at most**
  slider (or `/br max 1` to `/br max 15`) stops the list or grid flooding
  the screen. `/br max 0` shows as many as fit again. Scroll to see the
  rest.
- Behind the scenes: settings format 30 adds the two new window options, and
  every new message is translated into all five language packs.

None of this has been tried in the game yet.

## 1.27.1 — WoW: Forever

- **The settings sidebar now looks like the game's own list.** In
  1.27.0 the page names on the left were red buttons. Now they are
  plain gold words on the dark background, like the game's Options
  window. The page you are on sits on a bright gold bar with dark
  words, so it is easy to read.
- **The settings window is taller.** More settings fit on the screen
  at once, so you scroll less.
- **Sliders are fixed.** The bar is now a clear dark track with a
  gold-brown edge. The gold knob is full size and sits on the track.
  The number sits at the right end of the bar, like the game's own
  sliders.
- **The scroll bar on the right is wider.** Its gold thumb is taller
  and easier to grab.
- **The background color box has a gold-brown border** instead of the
  white one.
- **Nothing about how settings work has changed.** Same pages, same
  controls, same search. Your saved settings are untouched.

## 1.27.0 — WoW: Forever

- **The settings window now looks like the game's own Options window.**
  The panels are dark blue-black with gold-brown borders. The title sits
  in gold at the top center. Page names run down the left side in gold,
  and the page you are on sits on a gold highlight. Section headings are
  large and white. Row labels are gold, checkboxes show the game's real
  gold check, and buttons, dropdowns and sliders keep the game's own
  look. A red-brown Close button sits at the bottom right, next to the
  keyboard navigation button. Panels opened from Settings (display
  options, blessings, assignments, spell ranks, theme preview and the
  rest) use the same look.
- **The main BuffRadar window did not change.** It keeps the theme look
  you picked. Only the settings window and its panels were restyled.
- **Nothing about how settings work has changed.** Same pages, same
  controls, same search, same keyboard navigation. Your saved settings
  are untouched.

## 1.26.0 — WoW: Forever

- **When the game hides buff info, BuffRadar now tells you.** In PvP matches
  and boss fights, the game sometimes stops addons from seeing buffs. Before,
  the list just froze with no explanation. Now the first time it happens, you
  get one chat message saying BuffRadar has paused, and the title shows
  "(data hidden)". While the info is hidden, the window can show a simple
  one-line list of your own buffs that you turned on, so you don't mistake the
  old frozen list for live info. Turn it on or off with `/br checklist on|off`,
  or in Settings → Window. It's on by default.
- **Cast milestones (optional).** Turn this on and you get a private chat
  message each time you pass a set number of casts made through BuffRadar —
  for example, every 100 casts. Set it with `/br milestone <number>`, or turn
  it off with `/br milestone off`. It's off by default. The all-time stats
  screen (`/br stats all`) now starts with your total casts and how many
  different spells you've cast.
- **Reset all settings.** A new option restores every window, alert, and
  behavior setting back to how BuffRadar ships. Find it in Settings → Data →
  "Reset settings", or type `/br resetsettings confirm`. It asks you to
  confirm first — the settings button needs two clicks, and the typed command
  needs the word `confirm` — so it can't happen by accident. Your saved
  profiles, ignore list, cast counts and history, plans, class assignments,
  saved themes, and the minimap button's spot are all kept. It won't run
  during combat.
- **More of the help text is translated.** Five command help lines are now in
  all five languages, not just English.
- **The main window no longer closes when you press Escape.** Only the
  smaller panels — settings, setup wizard, and similar — close that way.
- **Ready checks now cover more.** When you join a ready check or walk into
  a dungeon or raid, BuffRadar warns you if you're missing food, a flask, or
  an elixir (when those checks are on), or if your weapon has no oil or stone
  on it (when weapon watch is on).
- **Low-charge warnings.** Inner Fire, Lightning Shield, and Earth Shield
  now warn you when they're down to two charges, then one — even if the
  charges ran out during a fight. The warning resets once you refresh the
  shield.
- **Paladin and Hunter checks added.** Paladins get a seal check, and
  Hunters get a pet and pet-happiness check, as part of the personal ready
  checks before a pull.
- **Behind the scenes.** The offline tests were extended to cover all of the
  above, so future changes can't quietly break them. Buffs like Well Rested
  no longer hide real class buffs from the list, and a past bug where rank
  limits could rewrite saved settings is now covered by a test too.

## 1.25.1 — WoW: Forever

- **Diagnose your own row without a readable name.** `/br why` now accepts
  `me` or `self`: `/br why me` and `/br why self` run the full
  self-diagnostic for your own row directly, without relying on your
  character name being readable.
- **Self-diagnostic text restored in every language.** The full
  self-diagnostic messages are back in all five language packs (German,
  French, Spanish, Russian and Simplified Chinese), matching the English
  text.

## 1.25.0 — WoW: Forever

Three fixes from player reports:

- **Minimal chrome + portrait grid.** `/br minimal [on|off]` (Settings →
  Window → Window Layout) hides the title, the toggle strip and the bottom
  bars and removes the window background and border; while nobody needs a
  buff the window hides completely, and listed players show as plain rows
  with no background. `/br layout grid` (same settings section) turns each
  listed player into a portrait button in a wrapping grid — clicking a
  portrait casts exactly like clicking the row. `/br layout list` restores
  the normal rows, which stay the default.
- **Stronger ranks no longer count as missing.** A player who already has a
  rank of your buff that is stronger than anything you can cast — a higher
  learned rank, a rank above your saved rank cap, or a rank you have not
  learned yet — is no longer listed as needing it, even inside the rebuff
  window: your weaker cast could not replace it anyway. Holders of a rank
  you *can* cast are still re-listed before it expires, as before.
- **Class rules stay with the class that set them.** Assignments and
  blessing preferences (`buffAssignments` / `blessingPreferences`) used to
  be one account-wide set, so a rule made on one character — for example
  "do not buff mages", set on a mage — silently applied to every other
  character, including a priest. They are now scoped per caster class:
  settings format is now dbVersion 29, the rules you already have stay
  with the class you first log in on after updating, each other class
  starts with a clean set, and switching characters swaps each class's
  own rules back in. Named profiles still carry rules explicitly when you
  load or share one. The existing per-class assignment setting that
  excludes other priests (report 2's workaround) is unchanged — and with
  the stronger-rank fix, a low-level priest is no longer offered players
  a stronger priest has already buffed.

All three behaviours are covered by the offline fake-client gate and are
**Unverified** in game until a field pass on Forever.

## 1.24.1 — WoW: Forever

- When shared self-buff tracking is off, `/br why` now explains that choice
  and tells you how to turn it back on in **Buffs → Self & Order** or with
  `/br self`.
- Self-only buffs are still checked. If none are missing, the explanation now
  says so instead of claiming that every buff is present. Missing self-only
  buffs, unreadable buffs and cooldowns keep their own explanations.
- The new messages are translated into all five supported language packs.

This update improves the explanation only. It does not change which players
are listed, which buffs are detected, or which spell ranks are cast.

## 1.24.0 — WoW: Forever

Combined changes from 1.23.0, 1.23.1 and this update.

- Settings now follow a familiar WoW layout: six categories, named sections,
  and a scrolling list with aligned labels and controls. Find, Actions,
  keyboard/controller navigation and spoken setting names stay available.
- Clicking a section near the bottom keeps that section selected, even when
  several sections share the same scroll position. Search and controller
  navigation bring settings below the visible area into view.
- Solid settings backgrounds, wrapped labels and clearer spacing make settings
  easier to read. The minimap label stays clear of Idle Fade, and both scale
  controls show complete custom values. Settings opened during combat finish
  arranging themselves when it is safe again.
- The buff window has a cleaner flat look and shows the next player and buff
  at the bottom. On very short screens, hover over the bottom of the window
  for the same details. Your themes, custom colors, Auto theme choices and
  buff-window transparency are kept.
- Simple Mode's blue **Cast next buff** button has its own space below that
  line and hides with the window. Its hover help follows the current player
  and spell; the existing hidden-window Cast Next keybind remains available.
- Leaving Simple Mode restores your saved title, buff toggles, finder and lock
  choices. Returning from combat keeps Simple Mode's extra controls hidden.
- Choose the highest buff rank you want to cast in **Buffs → Spell Ranks**, or
  with `/br rank settings`. A lower limit can save mana. **Highest Known**
  follows newly learned ranks; a numbered limit stays fixed. Lower-level
  players still receive a rank they can use.
- Set rank limits for every single-target blessing you know. Greater and group
  versions keep their existing rank choices.
- Town and major-city pauses have separate switches in **Behavior**. Town
  pause starts off, and your city choice is preserved. Supported towns include
  Razor Hill and Booty Bay; `/br towns` and `/br cities` use the same settings.
- An empty list clears the old player selection, so a returning player does
  not bring back an earlier choice.
- Longer offline tests cover players joining and leaving, buffs wearing off,
  and repeated combat and death transitions.

The same addon code was checked in WoW: Forever: all 31 settings subsections
selected correctly and showed their heading when clicked. This checked settings
navigation; it was not a full gameplay or combat test. Automated checks cover
other changes. An extra mouse-wheel check was not completed.

## 1.23.1 — WoW: Forever

- Settings headings, Find and Actions now have separate space. Longer labels
  fit their columns, and solid settings backgrounds keep game text from showing
  through. Your buff window keeps its chosen transparency.
- The minimap label no longer crowds Idle Fade. Both scale controls show the
  full custom value, with more room around nearby controls.
- Simple Mode's blue **Cast next buff** button has its own space below the
  next-buff line. Hovering over it shows the current recipient and spell.
- Hiding the buff window also hides its blue button, while keeping the existing
  Cast Next keybind available. Showing the window restores the button.
- Leaving Simple Mode respects your saved title, buff toggles, finder and lock
  choices. Returning from combat keeps Simple Mode's extra controls hidden.

Checked offline. A live-game recheck of these fixes has not been recorded.

## 1.23.0 — WoW: Forever

- A cleaner buff window and settings layout, with six clearly labeled pages
  down the left. Your theme, custom colors and Auto theme choices stay as you
  set them.
- See who **Cast next buff** will buff, and which buff it will cast,
  at the bottom of the buff window. On very short screens, hover over the
  bottom of the window for the same details.
- Choose a buff's highest allowed rank in **Spell Ranks** on the Buffs page,
  or use `/br rank settings`. Choose lower ranks when you want to save mana.
  **Highest Known** follows new ranks as you learn them; a numbered limit stays
  fixed. Lower-level players still receive a rank they can use.
- Set limits for every single-target blessing you know. Greater and group
  versions keep their existing rank choices.
- Choose separate pauses for towns and major cities in **Behavior**. Town
  pause starts off, and your existing city choice is kept. Supported towns
  include Razor Hill and Booty Bay; `/br towns` and `/br cities` control the
  same settings.
- Clear player selection when the list becomes empty, so a returning player
  does not bring back an old selection.
- Add offline checks for long simulated raids, including players joining and
  leaving, buffs running out, and repeated combat and death transitions.

Checked offline. In-game verification for this version has not been recorded.
Multiple windows and the other proposed layouts are not part of this release.

## 1.22.0 — WoW: Forever

- Refresh buff needs when a rebuff or forecast deadline arrives, even when
  the group is quiet and no spell cooldown changes.
- Keep Coverage Matrix keyboard focus on visible players and controls after
  the roster changes.
- Restore Self Buff Status keyboard controls when it returns after combat.
- Show the selected recipient in the By Buff view when choosing a player
  with a controller or the selection commands.
- Start controller alerts only when their cleanup is available, and stop
  them immediately if scheduling that cleanup fails.

- Pick who to buff with a controller. Bind **Select next player** and
  **Select previous player** (for example to the D-pad), then press your
  **Cast next buff** button to buff the highlighted player instead of the one
  at the top. The action-bar macro follows your choice too. `/br select next`,
  `/br select prev` and `/br select clear` do the same from chat.
- The selected player's row is highlighted, and the list scrolls to show it.
  You can't change the selection during combat.
- While you play with a controller, BuffRadar shows your controller buttons
  instead of keyboard keys, and switches back when you use the keyboard.
  Hovering the row that **Cast next buff** will hit shows its button.
- Use the settings window with a controller. With a controller in use,
  opening settings lets you move with the D-pad up and down, change values
  with left and right, select with the bottom button and go back with the
  right button.
- New, off by default: **Controller rumble alert** makes your controller
  rumble and light up briefly when a new player needs your buff. Turn it on in
  settings or with `/br rumble on`. It never fires in combat.
- Behind the scenes: settings format 27 adds the controller alert option.

Offline regression checks cover these changes. In-game verification has not
been performed for 1.22.0.

## 1.21.1 — WoW: Forever

- With `/br throttle` on, the first cooldown check after combat runs right away
  again instead of waiting out checks skipped before the fight. The reset was
  writing to a stray global variable since 1.20.1.
- Clean up the remaining static-analysis warnings: a duplicated settings label
  in every language and two unused names. No visible text changes.

## 1.21.0 — WoW: Forever

- Cap a buff at a cheaper rank with `/br rank <BUFF_KEY> <1-20>`, for example
  `/br rank ARCANE_INTELLECT 2`. Every cast mode, including macro mode, casts
  that rank or lower; a low-level target still falls back to a rank it can
  receive. `/br rank <BUFF_KEY> max` removes the cap, and `/br rank` lists the
  caps. Caps are saved for your account like other buff settings, so they also
  apply to your other characters with that buff, and travel in shared profiles.
- Settings schema 26 adds the empty rank-cap list; no existing setting changes.

Automated checks cover every cast mode; live behavior remains **Unverified**.

## 1.20.2 — WoW: Forever

- Enable nearby blessing complement by default, so another Paladin's Kings
  can be replaced by an available class-appropriate blessing such as Might.
- Migrate existing settings to the new default; use
  `/br bless complement off` to opt out.

## 1.20.1 — WoW: Forever

- Clarify that queue refreshes are event-driven while the low-frequency
  cooldown-readiness sweep remains an adaptive fallback.
- Add an explicit verification report separating automated fake-client results
  from live-client testing, which remains unperformed for this release.
- Improve the settings label and help for `/br throttle`; no casting or pause
  behavior is changed by this documentation-focused update.

## 1.20.0 — WoW: Forever

- Replace recurring polling with event-driven refreshes where supported, and
  expose read-only status for integrations through the display bridge.
- Harden combat, death, and protected-action handling; settings and display
  changes now respect client lockdown and recover from delayed life-state flags.
- Add Auto Theme Priority controls and preserve modal editors during live
  settings refreshes.
- Expand offline coverage for timer variants, fallback UI templates, combat
  transitions, and configuration panels.

## 1.19.1 — WoW: Forever

- Add battleground, pause-setting, combat and PvP safety details to the private
  Support report and local player explanations.
- Show detected blessings separately from the preferred blessing, and explain
  which assignment, plan or preference selected the offer.
- Explain when blessing complement applies, why it is suppressed, and when an
  unreadable aura or caster prevents a confident choice.
- Cover diagnostic privacy, unknown API results and isolation from scan state
  with offline regression checks.

## 1.19.0 — WoW: Forever

- Find advanced actions alongside settings in search, or browse them from
  Actions. See the matching slash command and why an action is unavailable.
- Open Actions from Settings, `/br actions`, an optional keybind, or
  Shift-left-click on the gear. Ordinary gear clicks keep their existing uses.
- Open existing inspection, assignment, profile, and troubleshooting screens
  without memorizing commands. Keyboard navigation and narration remain available.
- Preview window themes before applying them. Cancel restores the previous
  appearance; Apply creates one undoable preference change.
- See peer verification, waiting replies, retries, and protocol mismatches in
  Caster Coordination, separately from plan acceptance and buff coverage.
- Include safe error counts, peer totals, and theme details in the local Support
  report, with player names, raw errors, and user text excluded.
- Add offline restart tests for settings, macros, bindings, queue recipients,
  and Auto themes using independent Lua clients.

## 1.18.0 — WoW: Forever

- Copy an assignment cell or row to an explicit destination, review configured
  rules and current-group changes, then apply locally.
- Import a Whole Profile or selected Appearance, Alerts and Buff Rules sections.
  Selected sections preserve identities, connections and supplies.
- Keep one bounded local preference restore point for existing settings or an
  addon upgrade; `/br recovery` opens a review before restoring.
- Add a dismissible, three-item update notice with a Daily Tasks link and manual
  `/br whatsnew` access. Settings provides both recovery and update links.
- Retain normal assignment-picker selections through Done, X and Escape.
  Blocker-draft Cancel, X and Escape discard staged edits; review Back retains
  the draft. Cover the Mage / All Roles / Thorns route with focused regressions.

## 1.17.0 — WoW: Forever

- Complete visible-message localization in German, French, Spanish, Russian
  and Simplified Chinese, including settings, help and error paths.
- Add Daily Tasks navigation for discovery, cast delivery and preparation,
  while retaining the expert settings tabs and keyboard navigation.
- Improve settings search with localized intent matching and direct-control
  focus without changing a setting when a result is selected.
- Show completed-scan freshness separately from attempts, pauses and failures.
- Default shared settings to preferences without player identities; recipients
  keep their ignored players and named exceptions. Full sharing is explicit.
- Add bounded, session-only recovery for ordinary preferences. Purchases,
  identities and network actions are excluded from undo history.
- Add optional read-only coverage pages and a fixed personal aura-status strip.
  Confirmed, missing, unknown and not-applicable evidence remain distinct.
- Add opt-in reagent targets and reviewed merchant purchases with conservative
  bag, stock, bundle, copper and item limits. Each confirmation authorizes one
  quoted reagent row; changed quotes and combat cancel that authorization.

**Verification:** covers Lua 5.1 compilation, automated mock-client and locale
checks, and package integrity. Interface remains 16001 and SavedVariables
schema remains 23.

## 1.16.3 — WoW: Forever

- Include a shared-scanner correction that preserves single-recipient buff
  ownership when the current holder is ignored or filtered out of the list.
  Regression checks cover the historical Retail Earth Shield definition;
  Forever's current buff definitions do not use this mode.

Automated checks cover both editions; live behavior remains **Unverified**.

## 1.16.2 — WoW: Forever

- Keep the BuffRadar action-bar macro following the next buff after you log
  in again. The game returns saved macro text with a trailing line break, so
  BuffRadar stopped recognizing its own macro. The macro then stayed idle, or
  buffed only you, until it was deleted and remade.

Automated checks cover the line-break cases; live behavior remains **Unverified**.

## 1.16.1 — WoW: Forever

- Keep confirmed casts in the counter and history when Forever reports a
  successful cast after rapid retries on the same player and spell.
- Keep overlapping attempts on different targets uncredited when their origin
  is ambiguous.

Automated checks cover the retry case; live behavior remains **Unverified**.

## 1.16.0 — WoW: Forever

This release ships the hardening changes from the unpublished 1.15.38
candidate. It retains the existing four bindings and requires Interface 16001.

- Require the Forever package on Interface 16001. On another interface,
  BuffRadar leaves the save alone, disables casting, and parks only its own
  Cast Next Buff macro when the client allows edits.
- Upgrade saves to schema 23 with validated nested settings and window
  positions. A newer save or one over the profile or ignore limit is
  preserved, with a temporary working copy instead of silent data loss.
- Review settings, named profiles, and plans before applying them. Named
  profile collisions show affected auto-profile mappings; saving a profile
  doesn't load it. Plans apply locally unless you choose **Apply and share**
  with current group permission. Chat and plan sends don't promise delivery.
- Check ranks, group spell range and reagents before offering the group
  version. A pet row uses its pet unit and stays out of the group threshold.
  A scan or row paint error clears stale cast actions before recovery.
- Use recognised spell IDs for food, flasks, drinking and world buffs. Mark
  unreadable data unknown and distinguish a missing temporary weapon coating
  from an inapplicable or unreadable slot.
- Fit the scrollable list to available screen height without changing the
  next cast. `/br positions on` remembers Settings and Ready Check panel
  positions; `/br positions reset` recenters them. Nearby diagnostics update
  on target and nameplate setting changes while open.
- Keep stale roster data and delayed join notices from crossing group
  transitions. Pull countdowns ignore unrelated cancellations and expire
  on either timer backend. `/br perf` separates scan, preparation, import
  and debuff timings.
- Use one deterministic Forever ZIP builder from Windows and POSIX. Verify
  the TOC, SHA-256, packaged Lua startup, and all four existing bindings.

**Verification:** Lua 5.1 and ZIP checks cover the release; CI compares the
Windows and POSIX package bytes. Live WoW: Forever behavior remains
**Unverified** on this build.

## 1.15.37 — WoW: Forever

- Open **Settings → Readiness** for buff expiry forecasts and smart priority.
  Forecasts use confirmed aura durations and supported pull countdowns or a
  local deadline. Smart priority reorders eligible casts for roles, wipe
  recovery, and saved instance rules.
- Use `/br readiness` for a solo-accessible Personal tab that checks carried
  Healthstones, gear durability, and an optional consumable aura alongside
  food, flask, and weapon checks. Placed Soulwell availability is not reported.
- Use `/br debuff` to watch specific spell IDs on yourself or your focus,
  with stacks and optional encounter scope, separate from the cast queue.
- Run `/br wizard` or Shift-right-click the minimap for role/activity Quick
  Setup. The minimap shows coverage status, with optional quiet alerts.
- Enable adaptive periodic scans with `/br throttle on`, report memory with
  `/br stats memory`, or use `/br lite on` to pause optional checks.
- Read queued buff status through the versioned read-only API or `/br status
  export`. `/br feedback` copies the feature-request link.

Forever only (Interface 16001). Existing settings upgrade to schema v22
without a reset. **In-game behavior is Unverified** on this build.

## 1.15.36 — WoW: Forever

- Refresh the Forever README with the v1.15.35 in-game player list and all five settings screenshots.
- Update release and field-test information.

Documentation-only release; no addon runtime code changed. In-game behavior
remains Unverified for v1.15.34–v1.15.36.

## 1.15.35 — WoW: Forever

- Fix the action-bar macro for nearby players. It carries the prepared cast
  directly when WoW would otherwise have to run a macro from inside another
  macro. Existing BuffRadar-generated macros update in place. If an exact
  name can no longer be targeted, BuffRadar won't cast on you or your old target.
- Use `/br gamepad` to find the native **Cast next buff** controller binding,
  or put the macro from `/br macro` on your controller's action bar.
- Add **Complement Nearby Blessings** under **Buffs → Blessings by class**.
  It offers a different known blessing outside your group when another Paladin
  already provides your preferred one. It starts off and respects explicit rules.
- In Nearby Player Diagnostics, show names instead of friendly health bars
  without losing nearby-player discovery, disable friendly nameplates, or
  restore the game settings BuffRadar changed. Use `/br nearby` or `/br plates`.
- Internally, the buff queue, window, minimap, and saved settings now live in
  separate addon files. The split retains existing saves and bindings.

Automated checks passed; live casting, controller input, and nameplate
appearance still need the Forever field test.

## 1.15.34 — WoW: Forever

- Hovering a name now lights its row with a faint wash in your theme's
  border colour, replacing the bright yellow glow.
- Move coordination code into `Coordination.lua`, the setup wizard and
  diagnostics tools into `Wizard.lua`, and the window, toggle strip and
  cast buttons into `Window.lua`. Nothing else changes.

## 1.15.33 — WoW: Forever

- Keep the list updating when the game refuses to read one player's name,
  class or ID: that player is skipped for the scan instead of stopping it.
- Refuse ignore-list imports over 16 KiB, checked before any name is added.
- Skip ignore-list names with `|` escape codes, `;` or control characters,
  in `/br ignore` and in imports. No player name contains them.
- Refuse plan holders that contain control characters.

## 1.15.32 — WoW: Forever

- Watch **Shadowguard** on yourself as a priest self buff, like Inner Fire.
  It shows only when you know the spell, is on by default, and can be
  toggled with `/br toggle SHADOWGUARD`.

## 1.15.31 — WoW: Forever

- Select **Auto** under **Settings → Window → Theme** to match a supported
  UI addon. Open **Auto Theme Priority** to reorder matches and see the addon
  selected. Midnight is the fallback. Manual and saved palettes are available.
- Add ten UI-inspired window palettes for backgrounds and borders.
- Expire stale caster coordination requests, plans, acknowledgements, and
  cast sync messages after roster or leadership changes. When a previous
  roster returns, BuffRadar verifies peers up front and retries once after
  three seconds if verification is incomplete. Caster coordination and cast
  sync require updated BuffRadar clients on both ends.

- Clear a stale cast-next binding if a roster slot changes occupants before
  the list refreshes. This applies to both cast-next bindings.
- Distinguish an empty cast queue from unavailable buff information. Show
  the all-buffed pill only when the scan has enough evidence.
- Require a recorded fight of at least eight seconds before generating a
  wipe report. Generate at most one report per recorded fight.

## 1.15.30 — Forever test build

- Open **Nearby Player Diagnostics** from the question mark on the buff
  window or with `/br nearby`. Check friendly nameplates, see how many player
  nameplates the last scan found, and learn why your current target is listed
  or missing.
- Enable friendly nameplates directly from the panel when the game reports
  they are off. Unreadable settings, range, and buff data are shown as unknown.

Live verification passed on WoW: Forever for candidate `0d9a013ce320`.

## 1.15.29 — Forever test build

- Open the assignment grid directly from the Buffs tab. Close a cell editor
  to return to the grid with the saved choices.
- Add **Thorns: Any Class Outdoors**, an opt-in setting for solo and grouped
  open-world play. Explicit assignment rules still take precedence.

Live verification passed on WoW: Forever for candidate `3f286ba1b130`.

## 1.15.28 — Forever test build

- Open the read-only **Raid Preparation** checklist from **Raid Coverage**
  or with `/br prep`. Expand a player to see missing or expiring buffs,
  consumable reminders, and unavailable readings.
- Compare carried reagents against the estimated group requirement and see
  any shortfalls. The checklist refreshes in place when the roster changes.

Live verification passed on WoW: Forever for candidate `00ae3d4656cb`.

## 1.15.27 — Forever test build

- Open **Subgroup Responsibilities** to select raid groups for each buff.
  Preview the current roster and see why a group cast would fall back to a
  single-target cast before applying the selection.
- Existing `/br subgroup` commands share the same session-only rules.

Live verification passed on WoW: Forever for candidate `8b47a34bf47b`.

## 1.15.26 — Forever test build

- Open **Caster Coordination** from Class & Role Assignments or with
  `/br coordinate panel`. Leaders can review reports, publish duties,
  and see acknowledgements. Casters can review and respond to plans.
- Clear stale plans after a roster or leadership change. The existing
  `/br coordinate` commands are still available.

Live verification passed on WoW: Forever for candidate `80227573d22f`.

## 1.15.25 — WoW: Forever

- **Raid Coverage** shows confirmed, missing, and unknown buffs by subgroup,
  with affected players listed under each buff.
- **Practice Mode** demonstrates blocker edits and Review Changes on a sample
  roster. **Undo Last Change** restores the last eligible live blocker edit.
- **Subgroup Responsibilities** limit the cast queue for each buff and fall
  back to single-target casts when the group version could reach an unassigned group.
- **Raid Preparation** collects missing or expiring buffs, consumables, estimated
  group reagents, and optional personal reminders.
- **Caster Coordination** lets leaders request learned buff capabilities, review
  a draft, and share duties with opted-in players. Acknowledgements show which
  casters accepted a duty.

## 1.15.24 — Forever test build

- Review staged blocker edits to see whose buff offers would change.
- Recheck the current group on Apply and refresh the blocker list after
  saving.

The maintainer confirmed live verification of the 1.15.24 field-test
build `d79512f7b020` in WoW: Forever.

## 1.15.23 — Forever test build

- Open the exact class and role rule or local blessing exception from an
  actionable group-cast blocker, then return to a refreshed blocker list.

The maintainer confirmed live verification of the 1.15.23 field-test
build `a07c748668ef` in WoW: Forever.

## 1.15.22 — Forever test build

- List all known group-cast blockers in the assignment preview, with
  the player and applicable rule or blessing exception.
- Show the known blocker count in the next-cast tooltip, with a warning
  when some roster information is unavailable.

The maintainer confirmed live verification of the 1.15.22 field-test
build `575ff478c890` in WoW: Forever.

## 1.15.21 — Forever test build

- Explain why a group cast was skipped in the assignment preview and
  next-cast tooltip. Show the affected player and rule or blessing
  exception when those details are available.
- Show when group-cast safety cannot be verified because roster data or
  the spell's coverage is unavailable.

The maintainer confirmed live verification of the 1.15.21 field-test
build `570be5d20ae2` in WoW: Forever.

## 1.15.20 — Forever test build

- Refresh the open group assignment preview when members or group roles
  change. Keep the current page where possible, and close the role
  editor if its selected member leaves or can no longer be edited.
- Add regression coverage for class and role assignments in a mixed raid.

The maintainer confirmed live verification of the 1.15.20 field-test
build `131a423b1504` in WoW: Forever.

## 1.15.19 — Forever test build

- Set or clear a session-only assignment role from the current group
  preview when Forever does not provide that member's role.
- Show the manual role and the rule it selects in the preview and
  `/br why <name>`. A role reported by the game takes precedence.

In-game verification is pending for this build.

## 1.15.18 — Forever test build

- Preview how the assignment table applies to each member of your current
  group, including buff eligibility and group-cast fallbacks.
- Show the effective assignment rule in `/br why <name>`, including
  inheritance and role information that Forever cannot provide.

The maintainer confirmed live verification of the 1.15.18 field-test
build `ab67482a16e0` in WoW: Forever.

## 1.15.17 — Forever test build

- Add an optional Class & Role Assignments table under Buffs. Choose
  targeted buffs for recipients by class and role, with a World rule for
  nearby strangers and recipients whose role is unavailable.
- Save assignment rules in named profiles. The table starts off for
  existing installations, and an unset cell uses the standard buff rules.

The maintainer confirmed live verification of the 1.15.17 field-test
build `5578fbd4cce8` in WoW: Forever.

## 1.15.16 — 2026-11-14 — Forever update

- Explain why a nearby player is missing from the list, including when
  friendly nameplates are off or buff and range information is unavailable.
- Check reagents for group buffs, offer a single-target cast when the group
  cast is blocked, and show an estimate of the reagents needed before a pull.
- Choose a buff rank for the recipient when the client provides their level,
  and show the next player, spell, and rank in the cast preview.
- Set a normal blessing for an individual in your current group.
- View ready-check responses with each member's missing, expiring, or
  unreadable buff information in a local panel.

The maintainer confirmed live verification in WoW: Forever on 2026-11-14
using field-test build `d05115bdb03d`.


## 1.15.11 — 2026-11-14 — Forever update

- Browse lists with more than 15 rows using the mouse wheel or
  `/br scroll up` and `/br scroll down`. The window shows the visible row range.
- Scrolling keeps each clickable row bound to the player it displays. Cast Next Buff
  still selects the first eligible player in the full queue.
- Rows disarm in combat and rebind after combat.

The maintainer confirmed live verification of scrollable rows in WoW: Forever
on 2026-11-14 using field-test build `650f5c603781`.

## 1.15.10 — 2026-11-14 — Forever update

- Fast aura updates cache only watched buffs. An unrecognized removal triggers
  a rescan so the buff list can reflect the change.
- The fallback timer now refreshes promptly after aura and roster events even
  when periodic scans are throttled in large groups.
- `/br apicheck` reports supported boss-mod countdowns without requiring a
  native countdown first. Replacing or cancelling a pull timer prevents its
  old callbacks from flashing or clearing the current countdown.

The maintainer confirmed live verification in WoW: Forever on 2026-11-14
using field-test build `274b0298d250`.

## 1.15.9 — 2026-11-14 — Forever update

- Match BuffRadar casts to the game’s cast GUID, spell, and recipient, including
  characters with two-part names. Count each successful cast once and handle
  cast events that arrive after either phase of a click.
- Temporarily skip a target when a matching cast failure is followed by a
  line-of-sight error in the same frame. Cooldown errors keep the target in
  the queue.
- Navigate settings with `/br config navigate` or the **Keyboard Navigation**
  button. Use `/br config narrate` to hear the focused setting through the
  game’s text-to-speech voice.

The maintainer confirmed keyboard navigation and narration in field-test
build `56e47f9` and cast behavior in field-test build `580bf3f` in WoW: Forever
on 2026-11-14.

## 1.15.8 — 2026-11-14 — Forever update

- Ready checks and recaps report buff coverage independently of cast range and
  cooldowns, distinguish unreadable coverage, and preserve the displayed cast target.
- Raid wipe reports count each member once.
- Settings search counts matches on the active tab. Closing Find or pressing
  Escape clears the query and restores control contrast. Use `/br config find`
  to open and focus search from the keyboard.
- Expire stale failed-cast targets and reset aura cache entries when unit tokens
  change. Guard restricted chat values and use the client’s group-chat API.
- Keep localized strings in the addon namespace and preserve UTF-8 characters
  when trimming player names.
- Validate the Forever package against its TOC and XML bindings and verify the
  published archive and checksum by downloading both assets.

The maintainer confirmed that field-test build `fce8554aceae` passed live
verification in WoW: Forever on 2026-11-14.

## 1.15.7 — 2026-11-14 — Forever update

- Load named profiles saved in 1.15.5 and reapply automatic profiles when
  returning to a mapped context.
- Validate settings and plan imports before applying them so malformed input
  leaves existing settings and plans intact.
- Validate party and raid sync messages against the current group roster and
  check permissions for plan updates.
- Hide BuffRadar and suspend buff scanning and casting while dead or a ghost.
  Restore the player's display preferences after resurrection.
- Show the main window's close button on hover. Hiding the title removes the
  unused header.
- Add contributor setup instructions, issue templates, and a CI badge.

- Move profile, import/export, plan, and preset code into `Profiles.lua`.
  Move the death recap and post-wipe report into `Recaps.lua`.

The maintainer confirmed that field-test build `d5283de` passed live verification
in WoW: Forever on 2026-11-14.

## 1.15.6 — 2026-11-14 — Forever update

- Collapse settings search by default and reopen it with a small Find button
  on each tab. Switching tabs clears the query and closes search.
- Keep the main window and all-buffed pill on the client's default frame
  layer; remove the custom layer control and its runtime `SetFrameStrata`
  calls, which could trigger `ADDON_ACTION_BLOCKED` on Forever.

- **Restricted game data in the eligibility check:** the phase check compared
  a value the client can refuse to describe, which throws rather than
  returning false, and five more unit flags were read the same raw way. All of
  them are screened now. An unreadable answer no longer hides a player, since
  listing someone who cannot be buffed costs one failed cast while excluding
  everyone costs the whole window.
- **`/br apicheck` reports whether an API answers, not just whether it
  exists.** Several range APIs are present on this client and still never
  return a readable value, so the old presence table could show nothing wrong
  while the list stayed empty. Each range and eligibility API is now called and
  its result classified, and the section ends with a verdict naming which range
  check actually answers, or stating that none does.
- **List players the client refuses to place (`/br assumerange`, off by
  default):** when no range check answers, the window is empty no matter what
  else is set. Turning this on lists those players with their range shown as
  estimated. An answer the game does give still wins, so this only covers the
  case where it says nothing. Settings format 17.
- **Cast counter fits the window.** It shares its row with the settings gear
  and stops short of the resize grip, so a narrow window used to cut it to
  "39 all-t...". It now measures itself and falls back to a short form.
- `/br debug` printed a "combat hide" state that lost its control and its
  command in 1.15.2 and is reset on every load, so it could only read "on".
  That slot now reports the new range setting.

**Verification:** the full offline gate and post-merge GitHub Actions gate passed
(static checks, Lua 5.1 limits, German locale check and six fake-client setups).
This release was field-tested on WoW Classic Forever on 2026-11-14 and passed.


## 1.15.5 — 2026-11-13 — Forever stable field test

- Harden Forever target discovery and aura checks against restricted game data, preserve safe buff actions through combat, and improve settings-profile restoration and Paladin blessing preferences.
- Promote the 1.15.4 field-test source tree as a stable release after its successful in-game test.

**Verification:** tested in-game on WoW Classic Forever and passed.


## 1.15.4 — 2026-11-12 — Forever self-buff fix

- Keep your own character eligible for the list even when the game says it cannot assist itself; clicks on your row target `player` directly.
- Add an offline regression check for self-row eligibility and its secure cast target.

**Verification:** the full offline gate passes; this self-buff fix is unverified in game.

## 1.15.3 — 2026-11-12 — Forever fixes

- Safely handle hidden range, combat, charm, and PvP results from the
  game when deciding who can receive a buff.
- Skip unreadable raid-marker values and avoid marker lookups when the
  display option is off.
- Use the game's secure visibility driver to hide the buff window in
  combat and apply pending appearance changes after combat.
- Fix overlapping controls across all five settings tabs. Give search
  its own footer and hide it while More Display Options is open.

## 1.15.2 — 2026-11-11 — Shared safety update

- Only list targets who can currently receive a useful buff: the target
  and caster must be out of combat, and the target must be in cast range.
- Hide the window and disable buff buttons during combat.
- Detect line-of-sight cast failures and temporarily skip that target,
  allowing the next keybind press to continue to another eligible player.
- Remove obsolete range-display and combat-hide controls and commands.

## 1.15.1 — 2026-11-11 — Forever edition

Settings-window fixes from the first in-game look at 1.15.0. No
settings-format change.

- **Window tab re-spaced:** the settings window is taller, and the
  lower half of the Window tab no longer crowds — the idle-fade
  slider, "Grow the list upward", "Hide the window in combat", the
  Layer button and the settings-scale row each have their own space,
  and the bottom rows sit inside the window instead of spilling
  below it.
- **Display options panel:** opening it now replaces the tab
  underneath instead of drawing over it (the tab shows through the
  panel's background on this client, which made both unreadable).
  Closing it — or clicking any tab — brings the tab back.
- **Four options moved** from the Window tab into the Display
  options panel, under "Row extras": duration bars, raid markers,
  range words on greyed rows, and the focus target watch line. Same
  options, same `/br` commands (`bars`, `markers`, `range`, `focus`).

## 1.15.0 — 2026-11-11 — Forever edition

The last parked item lands, the pull countdown moves onto the coverage
line, modifier clicks gain custom pairs and a keybind, and the file
split finishes. Settings format version 15.

- **Buff-fell-off sound (`/br fallsound`, off by default; #33):** a
  distinct alert sound when a watched group buff that was up at the
  start of a fight is gone at the first scan after it — told apart
  from a fresh arrival, which the new-name alert cannot do. It has its
  own sound choice under Settings > Alerts ("Buff fell off").
  Single-target buffs keep their own drop alert.
- **Pull countdown on the coverage line:** while a pull timer runs
  (with `/br pullflash` on), the coverage line itself counts down the
  seconds, next to the chat line and border flash from 1.14.0.
- **Custom group-cast pairs (`/br grouppair`):** pair any buff with
  its group version — `/br grouppair "Single" "Group"` — and
  Shift-click (with `/br modclick` on) casts yours. `/br grouppair`
  lists your pairs; `clear` removes one.
- **`/br why <name>`:** ask why a player is or is not on the list —
  the answer names the deciding reason (ignore list, can't be buffed
  right now, already fully buffed, out of range, hidden by the finder
  or the role filter) or what they are missing.
- **Group-cast keybind:** a new "Cast next group buff" key binding
  casts the group version of the first row's buff. When that buff has
  no group version it casts the buff itself, so the key is never dead.
- **File split finished (#17):** the settings window moved to
  `Config.lua` and the slash commands to `Slash.lua`, alongside
  `Data.lua` from 1.14.0. Internal only; no behaviour change.
- **Workflows:** the CI and release actions moved off their deprecated
  runtime, so releases keep building.

## 1.14.0 — 2026-11-11 — Forever edition

Three long-parked items land, all off by default until they have been
run in game, plus a packaging repair and an internal file split.

- **Release repair:** the 1.12.0 release originally shipped
  with no files attached; its Forever zip and checksums are attached
  now. 1.13.0 is released as well. The release workflow now checks its
  own attachments landed, and publishing a version that already has a
  release adds the files to it instead of failing.
- **Fast aura updates (`/br fastaura`, off by default):**
  aura-change events now report what actually changed. With fast aura
  on, a change that touches no buff you can cast skips the rescan (the
  steady refresh still runs, and any doubtful payload rescans as
  before). `/br apicheck` and `/br perf` report the payload shapes
  this client sends and how many were skipped.
- **Modifier clicks (`/br modclick`, off by default; #19):** Shift-click a row to cast the group version of its
  buff (Prayer of Fortitude, Gift of the Wild, greater blessings)
  instead of the single-target version. Plain clicks are unchanged.
  Row tooltips show the Shift-click spell while the option is on.
- **Pull-timer flash (`/br pullflash`, off by default; #8):** when a group pull timer starts — the game's own
  /countdown, or a boss-mod pull timer from a trusted sender — the
  border flashes and chat shows the seconds left and how many casts
  are still needed. `/br apicheck` reports which pull-timer sources
  this client actually delivers.
- **File split, slice A (#17):** the buff tables, class sets,
  blessings, presets and themes moved to a new `Data.lua`, loaded
  first. No behaviour change; the settings and slash code moves in
  later slices.
- Settings format is now dbVersion 14 (the three new options take
  their defaults; nothing else changes).

## 1.13.0 — 2026-11-08 — Forever edition

1.12.0 was verified in game on Forever 1.60.1.70862. This release adds
the tooling and small features left on the suggestion list.

- **`/br apicheck export`** opens the API report in a copy window (no
  color codes) so it can be pasted into a bug report.
- **`/br ignorelist export` / `import`:** the ignore list as one
  `BRI1;` string, so it moves between characters or accounts. Import
  skips names already listed and reports the counts.
- **`/br summary`:** how many casts of each buff the group still needs,
  biggest first.
- **Release tooling:** `tools/package.sh` builds the Forever zip and
  `SHA256SUMS.txt`; `.github/workflows/ci.yml` runs the gate on every
  push and PR; `release.yml` builds and publishes a release when a `v*`
  tag matching the TOC version is pushed.
- **Tests:** smoke steps for per-spec scale, ignore-list round trip and
  the new commands (255 steps on each of the six setups).

## 1.12.0 — 2026-11-08 — Forever edition

Everything in the 20-item suggestion list (`docs/SUGGESTIONS.md`); in-game
behaviour is Unverified.

- **Diagnostics:** `/br apicheck` (which APIs exist on this build, plus a
  hunt for weapon-enchant API names), `/br buffcheck` (every spell id in the
  buff table against the client), `/br perf` (scan time and memory).
- **Hidden-data badge:** the title shows "(data hidden)" while the game is
  withholding aura data (secret values). **Update-pending badge:** the title
  shows "(update pending)" while a scale/size change waits for combat.
- **Incremental aura updates:** a `UNIT_AURA` payload that adds, removes and
  changes nothing no longer triggers a rescan.
- **Edit Mode:** while the game's layout editor is open the window is shown
  and movable even when locked; closing it restores the lock.
- **Scale grips:** hold Shift to snap to 75/100/125/150% (`/br snap`);
  the tooltip shows the percentage. **Right-edge handle** changes the width.
  **Scale per spec** (`/br specscale`): each specialization remembers its scale.
- **Accessibility:** `/br tagsymbols` adds a symbol to every row tag;
  `/br motion` turns off the idle fade and border flash.
- **Range watch** (`/br rangewatch`): one chat line and the alert sound when
  a player who needed a buff walks into range. The game does not allow casting
  automatically, so the click stays yours.
- **Settings diff:** `/br diff <string>` and `/br profile diff <name>` list what
  a settings string would change; importing now prints that list first.
- **Languages:** French, Spanish, Russian and Simplified Chinese added
  (81 of 81 strings each).
- **Code health:** new code lives in `Extras.lua`; the shared state table moved
  to the top of the main file so both files reach it. Local pre-push gate:
  `sh tools/gate.sh`, `sh tools/install-hooks.sh`. 252 smoke steps per setup,
  including a randomized roster/combat fuzz step.
- Saved variables: dbVersion 13 (new settings take their defaults).

## 1.11.0 — 2026-11-08 — Forever edition

- **Scale grips in both bottom corners.** Drag either bottom corner to
  scale the whole window — frame, rows, icons and text — together
  (0.5 – 2.0, same range as `/br scale`). The opposite bottom corner stays
  where it is on screen; the top edge stays put (the bottom edge when
  the list grows up). Hidden while locked; refused in combat; a drag in
  progress ends when combat starts. Releasing saves the scale and the
  position; the Window scale dropdown follows.
- **`/br width <180-400>`** sets the list width. The old corner grip that
  changed only the width is replaced by the scale grips, so the width now
  has this command.
- **Build 1.60.1.70862 audit.** Interface 16001 is unchanged. Aura, range
  and spell reads were re-checked: every secret-value-prone call is already
  wrapped in `pcall` with `issecretvalue` / `canaccessvalue` guards. The
  weapon-enchant reminder still relies on `GetWeaponEnchantInfo`; it is
  `pcall`-guarded and goes quiet if the function is missing. In game:
  Unverified.
- Tests: one new trial step (both grips, clamp, lock, combat, `/br width`);
  247 steps across six fake-client setups, 0 errors.
- Saved variables unchanged (dbVersion stays 12).

## 1.10.0 — 2026-10-25 — Forever edition

A customization release: ten player-requested options — five
improvements to things already there, five new additions — all about
making the window look, sound and behave the way you want. Every one
is a `/br` command as well as a settings control where it has one.

Improvements:

- **Your own themes** (`/br theme save <name>`, `/br theme delete
  <name>`, Settings > Window): save the window colors you have set as
  a named theme — up to four — and switch between them like the
  built-in themes.
- **Row spacing and icon size** (`/br rowgap <0-8>`, `/br iconsize
  <0|10-24>`, Settings > Window): pad the rows out vertically, and
  make the missing-buff icons bigger — or leave the size automatic.
- **Coverage line, your pick** (`/br cover <part> on|off`, Settings >
  Window > More display options): each of the line's seven parts —
  progress, your buffs, uptime, group, expiry, world buffs, healer
  drinking — can be switched off on its own.
- **A sound per alert** (`/br soundfor`, Settings > Alerts): the
  new-name, buff-drop and buff-request alerts each get their own
  sound choice; any kind without one uses the main sound.
- **Tooltip detail levels** (`/br tooltip`, Settings > Window > More
  display options): minimal (the cast line only), standard, or full —
  full adds where the player is and who else could cast the buff.

Additions:

- **Row color marks** (`/br rowcolor`, Settings > Window > More
  display options): a thin color bar on the left edge of rows that
  are your assignments, tanks, about to expire, or your buddy's half
  of a split list — pick a color per kind, or turn each off.
- **Group-by-buff view** (`/br view buffs`, Settings > Window > More
  display options): one row per buff still needed, with the number
  of players who need it; click a row to cast that buff on an
  in-range player who needs it.
- **Your buff order** (`/br prio`, Settings > Buffs): rows offer
  your buffs in the order you choose — the first one is the click
  target and first icon — and "need" sorting prefers rows whose top
  buff sits highest in your order.
- **Window layer and click-through** (`/br strata`, `/br
  clickthrough`, Settings > Window / Behavior): put the window on a
  higher or lower layer, and — while it is locked — let clicks pass
  through it to the game world behind.
- **Name formats** (Settings > Window > More display options):
  class-colored names on or off, realm names shown or hidden, and a
  longest-name length after which names shorten with dots.

Also fixed: a settings layout overlap on the Window tab — the
two-column and duration-bars checkboxes, and the setup-wizard
button and the range-words checkbox, could sit on top of each other.

## 1.9.0 — 2026-10-25 — Forever edition

The final batch of the 50-item enhancement program: the last four
buildable items. With this release the program is complete — 44 of
50 shipped, 3 duplicates resolved along the way, and 3 items parked
under investigation (#8 pull-timer flash, #19 modifier clicks,
#33 newly-unbuffed sound; each needs in-game evidence or a sharper
definition — see `../../docs/PARITY.md`).

- **Two-column layout** (`/br twocol`, Settings > Window): with more
  than 8 people on the list, the rows split into two side-by-side
  columns and the window widens — each column keeps your chosen width
  — instead of growing one tall column.
- **Death recap** (`/br death`, Settings > Behavior): the moment you
  die, BuffRadar prints who in your group was missing which buffs —
  the rebuff list for after the rez. `/br death show` reprints the
  last recap. On by default.
- **Post-wipe report** (`/br wipe`, Settings > Behavior): when a
  fight of 8 seconds or more ends with at least 3 group members dead
  (2 in a small party), BuffRadar prints who still needs buffs; if
  you lead or assist, a one-line summary also goes to group chat.
  `/br wipe show` reprints the last report. Off by default.
- **Setup wizard** (`/br wizard`, Settings > Window): a three-page
  walkthrough for new users — how you play (applies the matching
  preset), the window theme, and your buff list. First-time users
  get a one-line hint about it at login; players upgrading from an
  older version are marked as already set up and never see the hint.

Settings storage moves to version 11; older saves upgrade themselves
on load, as always.

## 1.8.0 — 2026-10-25 — Forever edition

**BuffRadar is Forever-only from this release.** Retail support was
dropped by SEAN on 2026-10-25: releases from 1.8.0 ship only the
Forever zip. Retail 1.7.0 remains available as the last Retail
release, and the Retail docs in this repo stay frozen at 1.7.0. The
shared source still carries the Retail spell tables, untouched.

Twenty more items from the 50-item enhancement program. Two items on
the original list turned out to be already shipped and are marked † —
each was replaced in the same batch, not silently dropped.

- **Buff plan strings** (`/br plan export|import`): the whole group
  plan — assignments, the blessing plan and your auto-profile map —
  as one copyable string you can hand to another BuffRadar user.
  Importing applies it locally and shares it onward.
- **Name finder** (`/br find <text>`, `/br findbox`, Settings >
  Window): a search box on the window filters the list to matching
  names; reports and announcements are never filtered.
- **Duration bars** (`/br bars`, Settings > Window): a thin bar
  under each row shows the shortest time left on that player's
  buffs from your set — green, yellow under 15 minutes, red under 5.
- **Grow upward** (`/br growup`, Settings > Window): the list can
  grow up from a bottom anchor instead of down.
- **Hide in combat** (`/br combat`, Settings > Window): the window
  and the all-buffed pill hide while you're in combat and return
  when it ends.
- **Color themes** (`/br theme`, Settings > Window): Midnight,
  Crimson, Forest and Parchment window color schemes; picking a
  custom background color switches the theme to Custom.
- **Raid target markers** (`/br markers`, Settings > Window): a row
  shows the raid marker (skull, cross, …) currently on that player.
- **Range in words** (`/br range`, Settings > Window): rows that
  are only just out of range say *near* instead of out of range.
- **Group pets** (`/br pets`, Settings > Behavior): party and raid
  pets get their own rows when they're missing Fortitude, Mark of
  the Wild or Arcane Intellect. Pets never appear in reports,
  announcements or offender counts.
- **Aura / aspect watch** (`/br aura`, Settings > Behavior):
  hunters are reminded to keep an aspect up, paladins an aura.
- **Per-buff context** (`/br context KEY raid|instance|always`): a
  buff can matter only in raids, only in instances (dungeons and
  battlegrounds count), or always. Bare `/br context` lists them.
- **World-buff watch** (`/br worldbuff`, Settings > Behavior): the
  coverage line lists the world buffs on you with time left —
  Rallying Cry of the Dragonslayer, Warchief's Blessing,
  Songflower Serenade, Spirit of Zandalar and friends.
- **Resistance context**: on Forever, Shadow Protection now starts
  in *instance* context — it's a pre-pull buff, not an always-on
  need. Change it any time with `/br context SHADOW_PROT always`.
- **Healer drinking** (`/br drink`, Settings > Behavior): healers
  sitting down to drink are tagged *drinking*, and the coverage
  line counts them, so pulls can wait for mana.
- **Focus watch** † (`/br focus`, Settings > Window): your focus
  target's missing buffs show as one line above the coverage line.
  († replaces #15 "opacity slider" — the background-opacity slider
  already shipped in the Window tab long ago.)
- **Repeat offenders** (`/br offenders`): when a group session
  ends, everyone seen unbuffed during it gains a count; the command
  lists the worst repeat offenders across sessions.
- **Stats export** (`/br stats export`): the cast statistics as
  copyable text.
- **Discord summary** † (`/br discord`): the group's buff state as
  a small markdown block, ready to paste into Discord.
  († replaces #10 "missing-buff icons" — rows have always shown
  icons of exactly what each player is missing.)
- **Settings search** (Settings window, bottom left): type to dim
  every setting that doesn't match, with a match count.
- **Share one profile** (`/br profile share <name>`,
  `/br profile import`, and a Share button on the Data tab): send a
  single named profile to another player as one text; importing
  stores it under its name, unapplied.

Settings format is now dbVersion 10; older saves migrate
automatically, as before. German translation covers all 78 strings;
`/br selftest` also reports the 1.8.0 state (grow up, combat hide,
theme, find, bars, markers, focus, pets, aura, world, drink,
offender count).

## 1.7.0 — 2026-10-25 — Forever edition

The same ten enhancements as retail 1.7.0, from the shared source.
(One item on the list, row tooltips, was half-built already — rows
had tooltips without remaining times — so this release completes
them; see the retail changelog. The short-name fix below matters
doubly here, where the blessing planner rides on the same names.)

- **Cover-me handoff.** When a BuffRadar user in your group dies or
  goes AFK, their buff duties pass to the rest of you automatically:
  their buddy-split share is redistributed, and any buff assigned to
  them counts as yours until they're back. Travels over the sync
  channel (`/br sync`); no setting.
- **Ready-check auto-post** (`/br readypost`, Settings > Behavior):
  as leader or assistant, the ready-check summary is also posted to
  group chat.
- **Coverage roster line.** The coverage line now shows which
  BuffRadar users are on duty, how many assignments each holds, and
  who is away (dead/AFK) — e.g. `Radar: Me (1), Aaron, Zed (away)`.
- **Pin a player** (`/br pin <name>`, `/br pin none`): one player's
  row stays at the top of the list, tagged *pinned*, whatever the
  sort says.
- **Row tooltips, completed.** Hovering a row now also lists the
  buffs that player HAS from your set, with the time left on each,
  soonest first.
- **Weapon enchant watch** (`/br weapon`, Settings > Behavior):
  your own row gets a *weapon enchant missing* tag when an equipped
  weapon has no temporary enchant — imbue, poison, oil or stone. If
  your row isn't on the list, the coverage line says it instead.
- **Instance-entry reminder** (`/br enterflash`, on by default):
  one chat line when you step into a dungeon, raid or battleground
  with buffs still missing — how many people, and how many casts.
- **Group expiry warning.** The coverage line warns when a group
  buff is inside its last five minutes on at least half its
  holders: `Blessings <5m on 18/30`.
- **Cast history** (`/br history`): the last 50 buffs you cast
  through BuffRadar — spell, target, time — in a copyable window.
  Cleared by `/br resetcount`.
- **Scan throttle** (`/br throttle`, Settings > Behavior): in
  groups over 20, the steady rescan runs half as often;
  event-driven refreshes stay instant.

**Fixed (from 1.6.0):** an assignment or blessing plan set with a
player's short name now floats correctly on that player's own list
— it sank as "someone else's" before. Name matching now treats a
bare name and the same name with a realm as the same person, unless
the realms actually differ.

Settings format is now dbVersion 9; older saves migrate
automatically, as before. German translation covers all 68 strings;
`/br selftest` also reports the 1.7.0 state (ready-post, pin,
weapon watch, entry reminder, throttle, cover count, history).

## 1.6.0 — 2026-10-25 — Forever edition

The same ten enhancements as retail 1.6.0, from the shared source —
plus the blessing planner, which belongs to this edition. (One item
on the original list, a buff-next keybind, duplicated the existing
*Cast next buff* keybind and was replaced by the shipped presets;
see the retail changelog.)

- **Blessing planner** (`/br bless <CLASS> <BLESSING> [name]`): the
  leader, an assistant or any paladin can plan which blessing each
  class gets — e.g. Kings for warriors, Wisdom for priests. Your own
  casts follow the plan automatically; other paladins running
  BuffRadar see the planned blessing on their rows for that class,
  and a named paladin can be given a class personally. The plan
  travels over the cast-sync channel (`/br sync`) and lasts for the
  group session.
- **Buff assignments** (`/br assign <BUFF> <name|none>`): the leader
  or an assistant assigns a buff to one player; their rows for it
  float tagged *your assignment*, everyone else's sink tagged
  *assigned elsewhere*.
- **Buddy split** (`/br buddy`): two or more BuffRadar users split
  the list between them by a stable hash; your share floats, the
  rest sink tagged *buddy's watch*.
- **All-buffed pill** (`/br pill`): the window collapses to a small
  pill showing the coverage count while everyone is fully buffed;
  click it to peek for five seconds.
- **Cast queue tag:** the next row is tagged *up next* for a few
  seconds after one of your casts lands.
- **Consumables watch** (`/br consumables`): the coverage line also
  counts flask and food buffs across the group. (No Augment Rune
  count on this edition — the item doesn't exist here.)
- **Custom watched spells** (`/br custom add|remove|list <spell ID>`):
  watch any buff spell you know. Per character; not carried by
  settings export or named profiles.
- **Coverage uptime** (`/br uptime`): the share of grouped scans this
  session that found nobody missing anything; resets when the group
  ends.
- **Shipped presets** (`/br preset raid|dungeon|solo`) and
  **auto-switch profiles** (`/br autoprofile <context> <profile>`),
  as on retail.
- Internals: `/br selftest` reports the 1.6.0 state; SavedVariables
  dbVersion is now 8 (old saves migrate automatically); the German
  translation covers all 62 strings. The trial run covers all of the
  above — 174 steps (175 on the German setup) in each of six
  fake-client setups.
- **Not yet verified in game.** 1.6.0 has passed the full offline
  check suite only; the in-game check is still owed.

## 1.5.0 — 2026-10-25 — Forever edition

The same fourteen enhancements as retail 1.5.0, from the shared
source (four items on the original list duplicated 1.4.0 features and
were replaced — see the retail changelog):

- **Cast sync between BuffRadar users** (`/br sync`): a cast by any
  BuffRadar user in your group marks that player *being buffed* on
  everyone's list for a few seconds, so nobody double-casts.
- **Chat buff requests** (`/br requests`): a listed player who
  whispers or says they need a buff gets an *asked for a buff* marker.
- **Join digest** (`/br digest`): one line when you join a group —
  how many people are missing buffs, and how many casts that is.
- **Buff toggle strip** (`/br strip`): icons for your buffs under the
  title; click to toggle one without opening settings. The role
  filter chips beside them need assigned group roles, which this
  client doesn't expose, so the chips have no effect here.
- **Need sort** (`/br sort need`): most missing buffs first.
- **Idle fade** (`/br fade <0-90>`): the window fades while your
  mouse is elsewhere.
- **Named settings profiles** (`/br profile save|load|delete|list`).
- **Drop alert** (`/br watch`): a message, sound and border flash
  when your single-target buff drops off its holder.
- **Coverage cooldown note:** a buff on cooldown is flagged on the
  coverage line, e.g. *Fortitude 15/15 (~3m cd)*, since it can't be
  counted as missing while it cools down.
- **Flight-path pause** (optional, `/br taxi`) and an **off-screen
  window rescue** plus `/br resetpos`.
- Internals: SavedVariables dbVersion is now 7 (old saves migrate
  automatically); the German translation covers all 53 strings; the
  trial run covers all of the above (164 steps per fake-client
  setup).
- **Not yet verified in game.** 1.5.0 has passed the full offline
  check suite only; 1.2.2 remains the last version confirmed live on
  this client (beta build 1.60.1.70450).

## 1.4.0 — 2026-10-25 — Forever edition

The same twenty enhancements as retail 1.4.0, from the shared
source:

- **Rezzed players jump the queue.** Someone who just came back from the
  dead has lost every buff; their row moves to the top (below yours) with
  a *recently rezzed* marker for a minute.
- **Coverage line.** While grouped, a line under the list shows how many
  members are fully buffed plus per-buff coverage ("12/15 fully buffed ·
  Fortitude 14/15 ...") — it doubles as progress while you work a fresh group.
- **Expired-buff marker and time left.** A buff that disappears outright
  (expired, dispelled, death) flags its row *a buff just expired* for a
  few seconds; a buff inside its rebuff window shows *~4m left* /
  *~20s left* on the row.
- **Session-only ignore.** Shift-right-click a row (or `/br signore
  <name>`) to ignore someone until you log out; nothing is saved.
  `/br unsignore <name>` undoes it.
- **`/br announce`** posts the group's missing buffs to party/raid chat,
  and a ready check now prints a local summary of who is missing what.
- **Low-mana pause** (`/br mana <0-100>`): above 0, listing pauses with
  a *Low mana* status while your mana is under that percentage.
- **Distance sort** (`/br sort distance`, also the Settings sort
  button): nearest first — in cast range, then in group range, then
  everyone else.
- **Per-spec profiles** (uses the client's specialization API where it has one; clients without it are unaffected): buff toggles and rebuff timings are
  remembered per specialization and swap automatically on a spec change.
- **Settings export / import** (`/br export`, `/br import`): copy nearly
  all settings between characters as one string.
- **Compact rows** (Settings > Window, or `/br compact`): half-height
  rows without portraits. List text size is separate from window scale
  (`/br text <0.8-1.5>`).
- **Per-character window position** (Settings > Window, or
  `/br charpoint`).
- **Post-combat flash:** when combat ends with buffs still missing, the
  window border pulses once.
- **`/br selftest`** prints one paste-able block for bug reports.
- **Settings-window translation:** tab titles and the main checkboxes
  now use the translation table; German covers all 44 strings.
- Internals: scattered state consolidated into one table (the file sits
  at 184 of Lua 5.1's 200 top-level locals, peak function 45 of 60
  upvalues), SavedVariables migration from every old layout is now
  covered by the trial run, and the trial run checks all of the above
  (128–129 steps in each of six fake-client setups). Settings dbVersion
  is now 6; old saves migrate automatically.
- **Not yet verified in game.** 1.4.0 has passed the full offline check
  suite only; the in-game check is still owed.

## 1.3.2 — 2026-10-23 — Forever edition

Built from the same source as retail 1.3.2: BuffRadar now picks the
Forever buff set (unchanged from 1.2.4) when it loads on the Forever
client. Everything below also applies to the retail edition.

- **Resizable window** (drag the bottom-right corner) and **scale
  dropdowns** for the list window and the settings window.
- **Settings window in the standard game style,** with tabs along the
  bottom; a client without those parts keeps the previous look.
- **Rebuff timing** in the settings window (Buffs tab), **hover help** on
  every setting, and checkbox labels that can be clicked.
- **Ignore list:** realm-aware, any capitalization, remove names one by
  one on the Ignore & Stats tab. Names ignored before keep working.
- **Buffing group members no longer changes your target.**
- **Addon menu entry:** left-click shows or hides the window, right-click
  opens settings. Where the client lists addon options, BuffRadar appears
  under Esc > Options > AddOns.
- **Fixes:** right-clicking a row no longer casts; right-clicking the
  minimap button opens settings as its tooltip says.
- **Out-of-range rows are marked,** with *out of range* under the greyed
  name, so the state doesn't rely on color alone. Fixed alongside: a
  player who came back into range kept the grey name.
- **German translation** of the main window, its tooltips and the minimap
  tooltips (`Locales\deDE.lua`), which is also the template for other
  languages.
- **Less work in busy places,** sturdier handling of protected game values,
  and more of the window's text can be translated.

## 1.2.4 — 2026-10-22

- **Fix: the window no longer moves as names are added and removed.** The
  list's height changes with every name, but the window was anchored by
  its left edge (or by whatever point a drag left it on), so growing and
  shrinking happened around that anchor and the whole window — top edge
  included — jumped up and down. The window is now anchored by its
  top-left corner only: the top edge stays exactly where you put it and
  the list grows and shrinks downward. Positions saved by older versions
  are converted automatically on first load; a position saved mid-drag
  by an older version may shift slightly that one time, because the old
  save didn't record the window's height.

## 1.2.3 — 2026-10-22

- **Fix (paladin): Blessing of Kings is now cast when known.** Kings sat
  second in each class's blessing priority, behind Might or Wisdom — but
  Kings is learned after both, so any paladin who knew Kings already knew
  the first-choice blessing too and Kings was never selected. Kings now
  leads every class list; Might (warriors, rogues) and Wisdom (everyone
  else) remain the fallbacks for paladins who don't know Kings yet.
- **Fix (nearby players): BuffRadar no longer stays silent when it can't
  see anyone.** Non-group players can only be discovered through friendly
  nameplates, your target, or your mouseover — there is no API that lists
  nearby players. With friendly nameplates off, the window previously read
  "Everyone nearby is buffed." even though nobody outside the group could
  be seen at all. Now: the window says "Friendly nameplates are off.",
  BuffRadar warns once in chat at login, mouseover is checked as an extra
  discovery source, and `/br debug` reports the nameplate setting plus
  how many nameplate units (and players) the game is currently showing,
  so "it only works when I target people" can be told apart from a
  scanning problem at a glance.

## 1.2.2 — 2026-10-20

- **Fix:** clicking a name in the window did not cast. The right-click
  ignore handler (added in 1.2.0) was installed with `SetScript("OnClick")`,
  which *replaces* the SecureActionButtonTemplate's own OnClick — the
  handler that actually performs the cast — so every click ran only the
  ignore logic and no spell was ever cast. The handler is now installed
  with `HookScript`, so the secure cast fires first. The ignore toggle
  also now triggers on exactly one click phase (with the default
  press+release registration it previously would have toggled twice).

## 1.2.1 — 2026-10-20

- **Fix:** the window failed to build with "attempt to call a nil value"
  (BuffRadar.lua:1240) because the minimap-button builder was declared
  after the UI builder that calls it, and Lua locals only exist from their
  declaration point. It is now forward-declared like the other cross-section
  helpers. Reported from a live beta session — thank you.

## 1.2.0 — 2026-10-20

Feature release, and the settings window is redesigned into tabs
(Window / Alerts / Buffs / Behavior / Ignore & Stats) to hold it all.
Includes everything from the 1.1.2 compatibility pass below.

- **Group-cast offers:** in a party or raid, when enough group members need
  the same buff, the first matching row offers the group version instead
  (Arcane Brilliance, Prayer of Fortitude, Prayer of Spirit, Prayer of
  Shadow Protection, Gift of the Wild). On/off and threshold (default 3) in
  Settings > Behavior, or `/br groupcast [on|off|<n>]`.
- **Out-of-range players** can stay listed, greyed and unclickable, instead
  of disappearing (Settings > Behavior, off by default). They sort last and
  never trigger the alert sound.
- **Ignore list:** right-click any row to ignore that player (for example
  someone AFK); right-click again to undo. Manage with `/br ignore`,
  `/br unignore`, `/br ignorelist`, or the Ignore & Stats settings tab.
- **Role ordering:** optional sort putting you, then raid tanks
  (MAINTANK/MAINASSIST flags), then group leaders first
  (`/br sort name|role`, or Settings > Behavior).
- **Per-buff rebuff timing:** `/br rebuff KEY <seconds>` (for example
  `/br rebuff THORNS 60`) overrides the global rebuff threshold per buff.
- **Alert choices:** the new-name alert can be the droplet, a system raid
  warning, or silent (`/br alertsound`), and can stay quiet inside
  dungeons, raids and battlegrounds (Settings > Alerts).
- **Minimap button** (draggable, left-click toggles the window, right-click
  opens settings) plus an addon-compartment entry. `/br minimap` toggles it.
- **Battleground pause:** optional pause in battlegrounds and arenas
  (`/br bg`), like the major-city pause.
- **Cast statistics:** all-time casts per spell, shown with `/br stats` and
  on the Ignore & Stats settings tab.
- **Localization scaffolding:** window status lines go through a locale
  table (`BuffRadarLocales`), so translation files can override them.
- Settings that used to be slash-only (window scale, cast counter) now have
  controls in the new tabbed settings window.

## 1.1.2 — 2026-10-20

Compatibility update for the final beta builds. No new options.

- **Verified against Forever beta build 1.60.1.70450** (October 18; interface
  16001, unchanged from 1.1.1's 70374 target). All APIs BuffRadar uses were
  re-audited against the current build.
- **Build 70425 spell removals need no action:** Blessing of Salvation and
  Greater Blessing of Salvation were removed from the game, and BuffRadar
  only ever offers spells found in your spellbook, so they drop out on their
  own. (They were never in the per-class blessing priority lists.)
- `/br debug` now prints the full client version and build number, so bug
  reports name the exact build.
- Portrait rendering is guarded like the rest of the addon: if a future
  build renames or restricts the portrait call, rows still render.

## 1.1.1 — 2026-10-15

Performance and robustness pass. No new options.

- **Much lighter in raids:** refreshes no longer create garbage (about 317 KB per refresh
  before, near zero now with 25 raid members and 40 nameplates in view), and CPU time per
  refresh is lower.
- **No redundant redraws:** portraits, icons, text and click bindings are only updated
  when something actually changed.
- **Bursts of events are batched:** a flood of buff changes in a raid now triggers about
  ten refreshes a second instead of one per event. Spellbook changes are batched too.
- **Faster buff checks** on clients that support looking up a buff by name.
- **Non-English clients:** if spell names aren't loaded yet at login, BuffRadar requests
  them and switches to the correct localized names when they arrive.
- **Damaged settings are repaired** automatically instead of causing errors.
- A window drag still in progress when combat starts is finished cleanly.
- `/br plates` no longer tries to change nameplate settings during combat.

## 1.1.0 — 2026-10-14

- **Party/raid only:** new option to show the window only while you're in a party or
  raid (`/br group`, or Settings > When to show). The *Cast next buff* key keeps
  working while the window is hidden.
- **Show / hide keybind:** bind it under BuffRadar in Key Bindings. Pressed during
  combat, the change applies when combat ends.
- **Mute keybind:** turns the water droplet sound off and on.
- **No scanning in major cities:** BuffRadar pauses in capital cities and shows
  "Paused in a major city." On by default; turn it off with `/br cities` or in Settings.
- Settings window lists all three keybinds. `/br debug` now shows your zone, map ID
  and whether it counts as a major city.

## 1.0.1 — 2026-10-14

- Updated for Forever beta build 1.60.1.70374 (interface 16001, unchanged).
- Buff checks no longer stop working if the game hides a buff's details from addons;
  that one buff is skipped and the rest of the list still works.
- The *Cast next buff* keybind and macro no longer depend on secure snippets. If the game
  rejects them, the window still loads and the key still clears after each press and
  when combat starts. `/br debug` shows which method is in use.

## 1.0.0 — 2026-10-13

First release.

- **Buff list:** a small window listing every nearby player who is missing one of your
  buffs, with portrait, class-colored name and icons of the buffs they still need.
- **You first:** your own character is always checked first and sits at the top of the
  list whenever you're missing a buff.
- **Class-aware:** each buff only goes to classes it helps (Arcane Intellect to mana
  users, Thorns to melee, Fear Ward to warriors, one fitting blessing per class).
- **Buffs covered:** Druid, Priest, Mage, Paladin, Warlock and Shaman buffs, including
  self-buffs such as armors, Inner Fire and Shaman shields. Situational buffs are off
  by default and can be switched on.
- **Smart checks:** group versions count as already buffed, nearly expired buffs are
  offered again, spells on cooldown are skipped, and your highest rank is always cast.
- **Click, keybind or macro:** click a name, bind *Cast next buff*, or use `/br macro`
  for a ready-made macro. The keybind and macro never fire in combat.
- **Water droplet alert** when someone new appears (optional).
- **Cast counter** for this session and all-time.
- **Settings window** (`/br config`): background color, opacity, title, border, alerts,
  counter, keybind, macro and per-buff on/off switches.
