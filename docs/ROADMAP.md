# BuffRadar Roadmap

This is the public roadmap for BuffRadar on WoW: Forever. Priorities follow
player feedback and the information the client can reliably provide. Suggest
features through the
[feature request form](https://github.com/SeanShaffer88/BuffRadar/issues/new?template=feature_request.md)
or **Settings → Readiness → Feedback** (`/br feedback`).

| Status | Work |
| --- | --- |
| **1.29.3 — Audit Fixes** | Keep shared assignments within a fixed limit, preserve settings when pages open, honor Lite Mode, explain refused changes, and restore reminders after leaving an instance while paused. See the [1.29.3 validation record](FOREVER_1.29.3_VALIDATION.md). |
| **Current Features** | Click-to-buff rows and keybindings, class and role assignments, caster and subgroup coordination, raid coverage and preparation, spell-rank limits, profiles, searchable settings, customizable themes, and controller support. The [README](../README.md) describes the available controls. |
| **Next: Verify in Forever** | Use the exact 1.29.3 ZIP and its recorded digest with the [release checklist](FOREVER_RELEASE_CHECKLIST.md). Confirm real casts, settings controls, shared plans, Lite Mode and instance transitions. Native verification is pending. |
| **Ongoing Reliability Work** | Expand offline tests around settings imports, long group sessions, roster changes and unavailable aura data. Investigate player reports using current support details rather than guessing at missing information. |
| **Under Consideration** | Shareable encounter presets after spell IDs and aura availability are confirmed, more choices for placing the debuff strip, and community examples using the [status API](STATUS_API.md). |
| **Waiting on Client Data** | Confirming that a placed Soulwell is reachable and usable, and predicting upcoming encounter mechanics. BuffRadar does not guess at data the client does not expose. |

## Historical Validation

Earlier work and its original verification boundaries remain documented in the
[1.16.0 validation record](FOREVER_1.16.0_VALIDATION.md),
[1.29.1 validation record](FOREVER_1.29.1_VALIDATION.md), and
[1.29.2 validation record](FOREVER_1.29.2_VALIDATION.md). Those records do not
establish verification of a newer build.
