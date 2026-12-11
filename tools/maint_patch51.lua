-- Maintenance patch regressions (1.33.2): Quick Setup refusal, Simple Mode
-- visibility, the nameplate recovery path, and translated display text.
return function(step, fresh, _, _, forever)
  local LOCALES = { "enUS", "deDE", "frFR", "esES", "ruRU", "zhCN" }
  local function Localized(saved, locale, roster, setup)
    return fresh(saved, roster, function(c, units)
      if locale then c.GetLocale = function() return locale end end
      if setup then setup(c, units) end
    end)
  end
  local function Since(f, first, text)
    for i = first + 1, #f.messages do
      if f.messages[i]:find(text, 1, true) then return true end
    end
    return false
  end

  step("maint: Quick Setup keeps choices and settings when a newer save refuses the preset", function()
    local f = fresh({ dbVersion = 31, sortMode = "name", forecastSeconds = 7 }, true)
    local X, c = f.X, f.client
    local original = c.BuffRadarDB
    original.dbVersion = 900
    assert(X.Settings.Load(true) == "future")
    local live = X.GetDB()
    local before = { live.sortMode, live.forecastSeconds, live.smartPriority, live.scanThrottle,
      live.visualAlerts, live.statusMinimap, live.wizardSeen, live.groupCast }
    local first = #f.messages
    X.OpenWizard()
    local w = assert(X.wizardFrame, "wizard did not open")
    assert(w:IsShown(), "wizard not shown")
    w.choice[2]:Click() -- Dungeons
    w.choice[2]:Click() -- Heal
    assert(w.page == 3 and w.draft and w.draft.activity == "dungeon", "wizard did not reach the review page")
    w.next:Click()
    assert(w:IsShown(), "wizard closed after a refused preset")
    assert(w.draft and w.draft.activity == "dungeon" and w.draft.role == "HEALER",
      "wizard choices were lost after a refused preset")
    local after = { live.sortMode, live.forecastSeconds, live.smartPriority, live.scanThrottle,
      live.visualAlerts, live.statusMinimap, live.wizardSeen, live.groupCast }
    for i = 1, #before do assert(after[i] == before[i], "refused Quick Setup changed a live setting") end
    assert(Since(f, first, X.L["Unavailable with settings from a newer addon version."]),
      "refused Quick Setup did not show the translated reason")
    assert(not Since(f, first, X.L["Quick Setup is complete. Use /br firstcast for a guided first cast."]),
      "refused Quick Setup reported success")
  end)

  step("maint: Quick Setup still completes a normal setup", function()
    local f = fresh({ dbVersion = 31 }, true)
    local X = f.X
    local first = #f.messages
    X.OpenWizard()
    local w = assert(X.wizardFrame, "wizard did not open")
    w.choice[2]:Click() -- Dungeons
    w.choice[2]:Click() -- Heal
    w.next:Click()
    assert(not w:IsShown(), "wizard stayed open after a successful setup")
    assert(f.db.wizardSeen == true and f.db.sortMode == "role" and f.db.forecastSeconds == 60
      and f.db.smartPriority == true, "successful Quick Setup did not apply its choices")
    assert(Since(f, first, X.L["Quick Setup is complete. Use /br firstcast for a guided first cast."]),
      "successful Quick Setup did not report completion")
  end)

  step("maint: /br show and /br hide update the shared visibility state with Auto Hide and an empty list", function()
    local f = Localized({ autoHide = true, includeSelf = true }, nil, false)
    local X, c = f.X, f.client
    f.O.Aura = function() return { expirationTime = 10000 } end
    X.Refresh()
    assert(not c.BuffRadarFrame:IsShown(), "Auto Hide did not hide the empty window first")
    f.slash("show")
    assert(X.Core.SessionShow() == true, "/br show did not set the shared visibility state")
    X.Refresh()
    assert(c.BuffRadarFrame:IsShown(), "/br show did not show the window with Auto Hide on and an empty list")
    f.slash("hide")
    assert(X.Core.SessionShow() == false, "/br hide did not clear the shared visibility state")
    assert(f.db.hidden == true, "/br hide did not set the saved hidden flag")
    X.Refresh()
    assert(not c.BuffRadarFrame:IsShown(), "/br hide did not hide the window")
  end)

  step("maint: the all-buffed pill replaces the window only in Full Mode", function()
    local f = Localized({ pill = true, simpleMode = false }, nil, true)
    local X, c = f.X, f.client
    f.O.Aura = function() return { expirationTime = 10000 } end
    X.Refresh()
    local frame, pill = c.BuffRadarFrame, c.BuffRadarPill
    assert(pill and pill:IsShown() and not frame:IsShown(), "Full Mode pill did not replace the window")
    f.slash("simple on")
    X.Refresh()
    assert(f.db.simpleMode == true and f.db.pill == true, "Simple Mode changed the saved pill preference")
    assert(frame:IsShown(), "Simple Mode hid the entire window")
    assert(not pill:IsShown(), "pill stayed visible in Simple Mode")
    f.slash("simple off")
    X.Refresh()
    assert(pill:IsShown() and not frame:IsShown(), "pill did not return when switching back to Full Mode")
  end)

  step("maint: first-run banner tooltip names Quick Setup, the action it opens", function()
    local f = fresh({}, true)
    local X, c = f.X, f.client
    X.Refresh()
    local onboard = assert(c.BuffRadarFrame.onboardText, "first-run banner missing")
    local lines, old = {}, c.GameTooltip
    c.GameTooltip = { SetOwner = function() end, AddLine = function(_, line) lines[#lines + 1] = line end,
      Show = function() end, Hide = function() end }
    onboard.scripts.OnEnter(onboard)
    c.GameTooltip = old
    assert(lines[1] == X.L["Open Quick Setup"], "banner tooltip does not say Quick Setup")
  end)

  step("maint: /br plates works in Simple Mode, including the older setting name, and never in combat", function()
    local vars = { nameplateShowFriends = "0" }
    local f = Localized({ simpleMode = true }, nil, false, function(c)
      c.C_CVar = { GetCVar = function(k) return vars[k] end,
        SetCVar = function(k, v) vars[k] = v end }
      c.GetCVar, c.GetCVarBool, c.SetCVar = nil, nil, nil
    end)
    local X = f.X
    assert(X.SimpleMode and X.SimpleMode(), "fixture is not in Simple Mode")
    X.Refresh()
    assert(vars.nameplateShowFriends == "0", "a refresh changed nameplates on its own")
    local first = #f.messages
    f.slash("plates on")
    assert(vars.nameplateShowFriends == "1", "/br plates on did nothing in Simple Mode")
    assert(f.db.plateRestore.nameplateShowFriends == false, "plates on did not remember the old value")
    assert(Since(f, first, X.L["Friendly nameplates turned on, so nearby non-group players can be listed."]),
      "plates on gave no confirmation")
    f.slash("plates restore")
    assert(vars.nameplateShowFriends == "0", "/br plates restore did not restore the old value")
    assert(not next(f.db.plateRestore), "restore left remembered nameplate values behind")
    local sortBefore = f.db.sortMode
    f.slash("preset solo")
    assert(f.db.sortMode == sortBefore, "Simple Mode unlocked an unrelated advanced command")
    f.client.__combat = true
    f.slash("plates on")
    assert(vars.nameplateShowFriends == "0", "nameplates changed during combat")
    f.client.__combat = false
  end)

  step("maint: own-row report check: /br why Me and the redacted support report show no fault", function()
    local f = fresh({ includeSelf = true }, true)
    local X = f.X
    X.Refresh()
    local listed = false
    for i = 1, X.Core.EntryCount() do
      if X.Core.Entries[i].isSelf then listed = true end
    end
    assert(listed, "your own row is missing while you miss an enabled buff")
    local first = #f.messages
    f.slash("why Me")
    local explained = false
    for i = first + 1, #f.messages do
      if f.messages[i]:find(X.L["Still needs:"], 1, true) or f.messages[i]:find("Inner Fire", 1, true)
          or f.messages[i]:find("Power Word: Fortitude", 1, true) then explained = true end
    end
    assert(explained, "/br why Me did not explain your own row")
    local report = X.Support.Report()
    assert(report:find("BuffRadarSupport/1", 1, true) == 1, "support report has the wrong shape")
    assert(not report:find("Me%-Realm") and not report:find("Alia", 1, true) and not report:find("Bren", 1, true),
      "support report is not redacted")
  end)

  step("maint: copied statistics, Discord summary, coverage, wipe and apicheck text use the client locale", function()
    for _, locale in ipairs(LOCALES) do
      if locale ~= "deDE" and locale ~= "enUS" and not forever then return end
      local f = Localized({ dbVersion = 31, weaponWatch = true, drinkWatch = true, wipeReport = true }, locale, true)
      local X, c = f.X, f.client
      local L = X.L
      -- Every string this patch localizes must have a real translation, not
      -- the English fallback, in a translated client.
      if locale ~= "enUS" then
        for _, key in ipairs({
          "Offer this buff again when less than this many seconds of it remain. Leave empty to use the all-buffs time below. Press Enter to save, Esc to cancel.",
          "BuffRadar cast statistics", "By spell:", "**BuffRadar — group buff check**", "Still needs buffs:",
          "Your weapon has no enchant", "Healer drinking",
          "Death status could not be verified for %d player.", "Death status could not be verified for %d players.",
          "BuffRadar wipe report: %d of %d died. %d %s missing buffs (%d buffs needed).%s",
          "API check -- client %s build %s interface %s:", "yes", "no", "absent", "errors", "nil", "restricted",
          "readable", "skipped in combat", "your target", "a player nameplate",
          "yourself -- target a nearby player for a fuller picture",
          "spell range answers", "legacy spell range answers", "group range answers", "interaction distance answers",
          "  weapon-enchant candidates: %s", "none found",
          "  %d of %d listed APIs missing. A missing optional API is handled; missing ones BuffRadar needs are marked in /br debug.",
          "  readability on %s (%s), spell %s:", "  range verdict: %s for this unit.",
          "  range verdict: no range API answers for this unit, so it cannot be listed.",
          "    /br assumerange lists players anyway, with their range shown as estimated.",
          "  UNIT_AURA payloads seen: %d (full %d, with adds %d, with removals %d, with updates %d, skipped by fast aura %d)",
          "  UNIT_AURA payloads seen: none yet (cast or receive a buff, then run this again)",
          "  Pull timers: START_TIMER seen %d (timerTypes: %s), DBM PT seen %d",
          "  Pull timers: none seen yet (start a /countdown or a boss-mod /pull in a group, then run this again)",
        }) do
          -- Spanish "no" is spelled the same as English; it is a reviewed
          -- identical entry in tools/locale-identical.json, not a fallback.
          assert(L[key] and (L[key] ~= key or (locale == "esES" and key == "no")),
            locale .. ": no translation for " .. key)
        end
      end
      -- Per-buff rebuff tooltip text in the settings window.
      X.OpenConfig(true)
      local cfg = c.BuffRadarConfig
      local tip = cfg and cfg.buffChecks and cfg.buffChecks[1] and cfg.buffChecks[1].rebuffBox
        and cfg.buffChecks[1].rebuffBox.settingsHelp
      assert(tip == L["Offer this buff again when less than this many seconds of it remain. Leave empty to use the all-buffs time below. Press Enter to save, Esc to cancel."],
        locale .. ": per-buff rebuff tooltip is not localized")
      -- Copied cast statistics.
      f.db.stats = { Fortitude = 3 }
      local stats = X.StatsText()
      assert(stats:find(L["BuffRadar cast statistics"], 1, true) == 1, locale .. ": statistics heading is not localized")
      assert(stats:find(L["By spell:"], 1, true), locale .. ": statistics spell heading is not localized")
      -- Discord summary, both branches.
      f.O.Aura = function() return { expirationTime = 10000 } end
      local discord = X.DiscordText()
      assert(discord:find(L["**BuffRadar — group buff check**"], 1, true) == 1, locale .. ": Discord heading is not localized")
      assert(discord:find(L["All checked buffs are present."], 1, true), locale .. ": Discord all-present line is not localized")
      f.O.Aura = nil
      discord = X.DiscordText()
      assert(discord:find(L["Still needs buffs:"], 1, true), locale .. ": Discord needs-buffs line is not localized")
      -- Coverage line: Blessings expiry name, weapon enchant, one healer drinking.
      X.WeaponEnchantMissing = function() return true end
      X.ConsumStrictActive = function() return true end
      X.tallyUnits, X.tallyMissingUnits, X.tallyUnknownUnits = 4, 0, 0
      X.tally.BLESSINGS = { total = 4, miss = 1 }
      X.expiryTally = { BLESSINGS = 3 }
      X.drinkHealers = 1
      X.RenderQueue({}, 0, true)
      local cover
      for _, fs in ipairs(c.__fontstrings) do
        if type(fs.text) == "string" and fs.text:find(L["Your weapon has no enchant"], 1, true) then cover = fs.text end
      end
      assert(cover, locale .. ": coverage line has no localized weapon enchant note")
      assert(cover:find(L["Healer drinking"], 1, true), locale .. ": coverage line has no localized drinking note")
      assert(cover:find(string.format(L["%s <5m on %d/%d"], L["Blessings"], 3, 4), 1, true),
        locale .. ": coverage line has no localized Blessings expiry note")
      -- Wipe report: unreadable death status line and the group-chat summary.
      -- An unreadable (secret) value, not nil: ReadUnitBool maps nil to false.
      X.combatStart = 10
      local secret = {}
      c.canaccessvalue = function(v) return v ~= secret end
      f.O.UnitIsDeadOrGhost = function(unit) if unit == "party2" then return secret end return true end
      local sent
      c.SendChatMessage = function(text) sent = text end
      if c.C_ChatInfo then c.C_ChatInfo.SendChatMessage = function(text) sent = text end end
      X.WipeCheck()
      local wipeText = table.concat(X.lastWipe or {}, "\n")
      assert(wipeText:find(string.format(L["Death status could not be verified for %d player."], 1), 1, true),
        locale .. ": wipe report death status line is not localized")
      X.combatStart = 10
      c.canaccessvalue = nil
      f.O.UnitIsDeadOrGhost = function() return true end
      X.WipeCheck()
      if sent then
        local prefix = L["BuffRadar wipe report: %d of %d died. %d %s missing buffs (%d buffs needed).%s"]:match("^(.-)%%d")
        assert(sent:find(prefix, 1, true) == 1, locale .. ": wipe group-chat summary is not localized")
      end
      -- /br apicheck human-readable text; the readable decision must not
      -- depend on the translated word. (Extras is absent from one setup.)
      if X.ApiCheck then
      local first = #f.messages
      X.ApiCheck(false)
      local api = {}
      for i = first + 1, #f.messages do api[#api + 1] = f.messages[i] end
      local apiText = table.concat(api, "\n")
      local head = L["API check -- client %s build %s interface %s:"]:match("^(.-)%%s")
      assert(apiText:find(head, 1, true), locale .. ": apicheck heading is not localized")
      local spellApi = c.C_Spell and c.C_Spell.IsSpellInRange
      local verdict = string.format(L["  range verdict: %s for this unit."],
        spellApi and L["spell range answers"] or L["legacy spell range answers"])
      assert(apiText:find(verdict, 1, true), locale .. ": apicheck range verdict is missing or not localized")
      assert(apiText:find(L["readable"], 1, true), locale .. ": apicheck readability states are not localized")
      end
    end
  end)
end
