# Settings readability and Simple Mode recovery

## Native observation

At released 1.33.6, a mage in a major city opened Settings using the gear with Window selected. The Simple Mode button left only the shell, Window navigation, Show all settings and the bottom actions visible; the content remained blank. Show all settings recovered it. Find 'motion' located Reduce motion and moved focus to it; Tab reached Text size, and F1 toggled narration. These are native baseline observations by the session owner.

## Verified code changes

The baseline fake client did not reproduce the native blank page. It did show a distinct failure under an intentionally deferred transition: the active viewport can remain hidden on a later safe refresh, and switching modes retained the old scroll offset. Settings now reconciles both the original content and its scroll viewport on safe layout refresh, refreshes native scroll bounds where supported, and resets the active scroll during mode changes. This is a recovery fix, not a proven root cause for the native screenshot.

Simple Mode uses the original registered controls, with thirteen everyday choices and only sections containing useful controls. It keeps Theme, background/opacity, window and settings scale, text size, reduced motion, lock, compact rows, title, minimap, auto-hide and Quick Setup. Existing tooltip explanations appear inline when available, with a brighter foreground. The scroll remains bounded, and the visible subsections can jump to their contents. Show all settings restores the full page and search, without replacing saved values. The mode switch is keyboard-reachable, and /br config navigate remains available in Simple Mode.

The existing Simple Mode preference also affects gameplay/HUD feature visibility; this work deliberately retains its existing default and behavior rather than silently turning it on for existing users.

## Proof and remaining work

The exact repo's Forever TOC was loaded in a fresh Lua 5.1 fake client for focused regressions. The mode-transition test fails against the original SettingsLayout source; the updated test passes. The curated-mode test passes in English, German, Spanish, French, Russian and Chinese, verifies thirteen visible everyday controls, hidden advanced rows, keyboard mode switch and restored settings. Existing localization and compiler/limit checks pass.

The [exact R4 field record](FOREVER_1.33.7_R4_FIELD_20261225.md) confirms actual Full/Basic visibility, bounded Positions & Tools jump and return from Quick Setup to the original section. This is a scoped recovery witness, not proof of the original blank page root cause or every viewport. Minimum native viewport, long localized labels, exact search/narration audio and other release checks remain **Unverified**. Do not treat fixture metrics as screenshots or accessibility certification.
