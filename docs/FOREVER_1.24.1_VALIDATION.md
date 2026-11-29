# Forever 1.24.1 Validation

## Scope

This patch corrects `/br why` when shared self-buff tracking is disabled. After
existing ignore and invalid-recipient checks, it explains the setting and the
existing checkbox/command remedy. Self-only needs remain checked. Only the
known-present conclusion is narrowed to self-only coverage; missing, unknown
and cooldown explanations retain their meaning. All five language packs have
the two new messages.

The implementation is frozen at `970bdd99e6fc320d7c7aad48d5ab113ad8f66f52`.
Release preparation changes only Forever version metadata and documentation.
All 32 Lua files, Bindings.xml and media must match that commit and the tested
local diagnostic archive. Interface 16001, schema 28 and Retail stay unchanged.

## Diagnostic Evidence And Limits

The focused actual-module regression passed 12 cases across Retail, Forever
and German fixtures, including all six language choices, rejection precedence,
self-only missing/unknown/cooldown cases, ordinary self/allies, and unchanged
preferences, queue, armed attributes, cache markers and network sends.
In-memory negative controls restoring the false every-buff conclusion or
removing the remedy both failed as expected, without changing working source.

No general self-queue defect or the reporting player's underlying cause was
confirmed. Existing Priest class assignments already allow excluding other
Priests while retaining the self bypass. Canonical-name aura coverage was
checked through three readers; synthetic rank metadata in that matrix was not
actual rank/ID coverage. A separate aura ID 1244 probe showed that a buff near
its rebuff threshold can offer capped spell ID 1243. That timing observation
does not establish the reported stronger-spell failure or a safe strength
comparison. Aura, queue, class and rank policies have not changed.

## Fresh Versioned Verification

Both fresh full gates completed on 2026-11-29 at 02:33:41 UTC with process and
runner exit 0:

- Windows: `20261129T023018125Z-32d875a2cd6b4c0aaa70fea083434e3c`.
- POSIX: `20261129T023018125Z-2d05d8004ad84a3ead2a80891c8e2aa6`.

All seven smoke configurations passed 539/540/540/540/545/545/540 steps with
zero errors. Actual Lua 5.1 compilation, real luacheck 1.2.0, all five locale
packs (1615 keys each), coordination, relog, themes, Actions, diagnostics, all
three quick stress scheduler profiles and packaging regressions passed. The
Windows filesystem-symlink creation fixture was skipped because this host
lacks the required privilege; it is not claimed as executed.

Windows and POSIX `--tag v1.24.1` packages are byte-identical. All 42 payloads
match the raw staged Git source; source comparison and packaged startup pass
with 32 Lua modules and seven bindings. A separate host loaded the Lua directly
from the ZIP and verified the corrected self-tracking context and scoped
conclusion without preference or queue changes. Static Test-WowAddon passed
against declared Interface 16001 with no findings. All 36 Lua/XML/media
payloads match the frozen diagnostic commit; the TOC changes only its version.
The exact archive digest is retained in private release records to avoid a
self-referential packaged document.

## Native Verification

The new messages remain **Unverified** in WoW: Forever. The earlier 31 physical
settings-subsection clicks apply to the prior settings code only; they do not
verify these messages, gameplay or combat behavior. The extra live wheel check
was incomplete. Installed client binary file metadata was 1.60.1.71139, not a
captured in-game GetBuildInfo/API profile. Interface 16001 remains the declared
static target. No source profile or live result has been fabricated.
