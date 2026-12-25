# BuffRadar 1.33.6 — solo field observation, December 25, 2026

This record is a proposed addition to the repository's field evidence. It is not a release approval or certification of all live behavior.

## Provenance

- Edition: WoW: Forever. Official [1.33.6 release](https://github.com/SeanShaffer88/BuffRadar/releases/tag/v1.33.6), ZIP SHA-256 `2749d99f68eabe7c6382cd610587423d566c86949f14d63dc40f85d50af043cf`, 2,749,530 bytes.
- Before the session, the public ZIP was read into memory and its digest and size matched the published values. All 48 installed addon files matched their individual archive members by SHA-256, with no missing, extra, or differing files. The installed TOC declares version 1.33.6 and Interface 16001.
- Client: Launcher showed 1.60.1.71619. The installed executable metadata was 1.60.1.71542 before launch, then 1.60.1.71619 (both FileVersion and ProductVersion) after the session. The observed change is consistent with a client update. The runtime `GetBuildInfo()` result was not obtained because chat UI overlapped; the live API build is therefore **Not Run**, not inferred from executable metadata. No private logs were needed or read.
- Tester: authorized computer-use observation of the user's actual client. Mage, Orgrimmar, solo, no movement, no cast, no group traffic. Normal login and game-menu exit. No loaded-profile files were read, no package changed, and no account settings were changed. Full Mode and narration-off were restored. This is not a fresh-profile or clean-client fixture.

## Observations

| Gate | Result | Evidence and limit |
|---|---|---|
| Startup / current UI | Partial pass | Main HUD rendered and correctly reported the major-city pause. No cast eligibility claim; paused city context. |
| Full Settings | Pass, visibility only | Full Settings visible. Page/control coverage, clipping across display sizes and complete keyboard accessibility not tested. |
| Simple Mode | Fail / regression candidate | On switching to Simple Mode the settings header rendered but its visual content remained blank for multiple seconds. The main HUD still displayed Cast next buff. Restored Full Mode. Settings content was not merely a cast-list state; the main HUD and Full Settings remained available. Reproduce outside the city and on a clean compatible UI before attributing the defect to a specific module. |
| Settings search | Partial | Exact query "reduced motion" returned no match; "motion" returned one Reduce motion result. Selecting that result jumped to the focused row; footer said Not checked. Treat the synonym miss as a search discoverability gap, not a total search failure. |
| Keyboard navigation | Partial pass | Tab moved from Reduce motion to Text size. Reverse, activation, focus visibility across controls, Escape and combat-return checks remain Not Run. |
| Narration toggle | Partial pass | F1 produced chat status for narration on/off, restored off. No audio was measured, no spoken-label or screen-reader behavior certified. |
| Assignments Preview | Pass, no-group guard only | Action displayed "No group to preview". Not a rule-edit or scope-preview pass. |
| Caster Coordination | Pass, no-peer UI only | Local panel visible, opt-in untouched, no peers; acknowledgement/coverage distinction text observed. No packets, duties, acceptance, authority or stale-plan invalidation tested. |
| Raid Coverage / Preparation | Pass, no-group guard only | Coverage said to join party/raid; Preparation button refused through local message. No raid coverage correctness or checklist refresh claim. |
| Self-Test through Actions | Partial evidence | Known Arcane Intellect and Frost Armor, group false, last problem none. This is not full API coverage or a proof of secure actions. |
| Exit | Pass, normal UI command | Exited via normal game menu. Reload, relog persistence and logout save bytes not tested. |

## Gates still open

The result is **Partially Verified (solo UI only)** for this exact installed 1.33.6 package. Keep the existing 1.33.6 field gate open: party, raid, battleground, protected cast paths, post-combat recovery, and genuine performance/latency. Do not mark historical checklist sections passed automatically. No live taint or blocked-action log inspection was performed. Ability to load and render is not proof that the new client build supports every required API. Record a runtime `GetBuildInfo()` value on retest. The Simple Mode empty-settings defect and search synonym gap warrant specific regression retests.

## Next focused retest

1. Once the next candidate is built, test an exact release ZIP in a copied test profile. Record ZIP SHA, file-by-file installed parity, client build via visible runtime result, edition, and tested character class. Before modifying anything, close the game and make a binary backup of only BuffRadar SavedVariables and its .bak; avoid reading or sharing personal values.
2. Reproduce Simple Mode with a fresh/disposable fixture, then with the prior copied profile: list+Cast Next visible; settings essentials rendered; click and keyboard navigation possible; Full restores prior visibility/options. Test settings search for exact label "Reduce motion", common phrase "reduced motion", and "motion", then keyboard focus, Tab/Shift+Tab, activation, Escape, and narration off/on/off. Verify spoken feedback with consent rather than infer from a chat toggle. Do not change unrelated addons solely to make the test succeed; record UI interactions or reproduce in a known compatible isolated profile.
3. Recruit a consenting real party member with a missing known buff; confirm local eligibility and one physical input per cast (row, cast key, macro), correct recipient, independent action-bar cast attribution, failure recovery, combat disarm and recovery only on new input. Test no movement/combat/group side effect without participant consent; do not automate protected casts or repeat keys. Add a second consenting BuffRadar caster for explicit cast-sync opt-in, requested reports, review and publish, accept/decline, acknowledgement vs confirmed aura coverage, and roster/leader churn. Inspect stale actions without executing an invalid duty. Do not send whispers/purchases during neutral testing. Each independently consented test gets separate evidence.
4. A consenting raid fixture is required for subgroup duties, roster identity, empty/unknown allowlist, real >15-row overflow and independent Cast Next selection, and 40-player `/br perf` thresholds (mean <= 2 ms; worst <= 8 ms). Battleground, hardware controller, speech and non-English rendering checks stay Not Run until their real environments are available.

Suggested wording: BuffRadar identifies eligible targets and recommends a cast. It never casts automatically. Each cast requires a click or bound input outside combat; after combat it refreshes and waits for the next input.

Evidence from this session is limited to the reported computer-use observations and the independently reproduced static package/build metadata. There is no fabricated screenshot, chat transcript, taint log, casting receipt, or group-player identity in this record.
