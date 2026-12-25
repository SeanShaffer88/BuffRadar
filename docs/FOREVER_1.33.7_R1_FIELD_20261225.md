# BuffRadar 1.33.7 — private R1 field observation, December 25, 2026

Package tested: exact private 1.33.7 predecessor source
`2e701d8e1931488dc75b4ed4659a73b5c4afb7c3`, ZIP SHA-256
`c79680e876e41a22881fec6b0df322ed70046d872020077858bf302758682ec2`.
Actual visible in-game metadata was BuffRadar 1.33.7 / Forever 1.60.1
build 71619 (December 21, 2026), Interface 16001. Self-test reported
window built true, in group false, last problem none. This is a solo UI
observation, not cast, group, raid, taint or performance certification.

- Basic Settings was visible, including the Positions & Tools section
  jump and bounded bottom, and Full Settings restored. This is evidence
  for the prior blank Simple Mode report in the observed context only.
- Opening Quick Setup from Basic Settings reproduced an actual ownership
  failure: underlying Settings content showed through the dialog and
  clicking Keyboard Navigation instead closed the wizard and toggled
  the underlying auto-hide checkbox. The operator immediately restored
  that checkbox. No wizard preset was applied.
- With Settings closed, the standalone Quick Setup dialog was opaque.
  Tab/Shift+Tab moved the visible focus, Enter advanced, and Space
  activated Back. The Solo/DPS draft reached the review, without Apply.
  Escape canceled the draft but also opened the native game menu;
  exclusive Escape behavior is not verified.
- The game was exited normally. Original installation and SavedVariables
  restoration are an operator-owned recovery check, not established
  merely by this UI observation.

The successor changes hide Settings while the separate foreground wizard
owns input and restore the previous Settings navigation context on normal
close. They organize the review into labeled, wrapped rows, separate the
footer buttons, and defer the opt-in Escape cancellation until after
its key event. Offline fixtures can verify these state transitions, not
actual native hit testing, key propagation or visual fit.

Recheck the exact successor's Settings and Quick Setup together, pointer
and keyboard paths, Back, Cancel, Escape (including native menu behavior),
complete review contents, and return focus. Never claim this predecessor
observation as a pass for the newer candidate or as a public release.
