"""Every ordinary saved preference must be reachable from the settings window.

A preference counts as covered when a settings file names it (db.<key>, "<key>"
or a SetPreference call). The few reached indirectly are listed with the
reason. Usage: python tools/settingscoverage.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "BuffRadar"
SETTINGS_FILES = ["Config.lua", "Assignments.lua", "SettingsLayout.lua", "Readiness.lua", "Supplies.lua", "Views.lua",
                  "Recovery.lua", "Daily.lua", "Workflow.lua"]
INDIRECT = {
    # The Show on window section builds one check per entry in X.windowParts.
    "showCount": "Show on window part", "showRoleTabs": "Show on window part",
    "showRowIcons": "Show on window part", "showNextLine": "Show on window part",
    "showSetupTip": "Show on window part", "showButtons": "Show on window part",
    "showRowTags": "Show on window part", "showRowBoxes": "Show on window part",
    # Edited by panels that the settings window opens.
    "autoThemePriority": "Auto Theme Priority panel",
    "rowColors": "Row color marks in More display options",
    # Written by its parent setting, not chosen directly.
    "specScales": "stored by Remember scale per specialization",
}


def main():
    sv = (ROOT / "SavedVariables.lua").read_text(encoding="utf-8")
    keys = re.search(r'for key in \("([^"]+)"\):gmatch', sv).group(1).split()
    ui = "\n".join((ROOT / f).read_text(encoding="utf-8") for f in SETTINGS_FILES if (ROOT / f).exists())
    missing = []
    for key in keys:
        if key in INDIRECT:
            continue
        if not re.search(r'(db\.%s\b|"%s")' % (key, key), ui):
            missing.append(key)
    if missing:
        print("Saved preferences with no settings control: " + ", ".join(missing))
        return 1
    print("settings coverage: %d preferences, all reachable from the settings window" % len(keys))
    return 0


if __name__ == "__main__":
    sys.exit(main())
