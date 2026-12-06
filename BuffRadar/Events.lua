-- BuffRadar - the event driver, coalesced refresh scheduler, UI tick and
-- spell-data requests. Owns Refresh/QueueRefresh and publishes them.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local ADDON, namespace = ...
local X = namespace.X
local core = X.Core
local _G = _G

local db
X.OnDBLoaded(function(value) db = value end)

local L, Print = X.L, X.Print
local Readable = X.Readable
local InRaid, InGroup = X.InRaid, X.InGroup
local seen, pending, macro = core.Seen, core.Pending, core.Macro
local bookState = core.BookState
local scanCtl = core.ScanCtl
local scanDeadline = scanCtl.deadline
local ALL, BUFF_DEFS, BLESSINGS, CLASSIC_FEATURES = X.ALL, X.BUFF_DEFS, X.BLESSINGS, X.classic
local pairs, ipairs, next, type, select, pcall = pairs, ipairs, next, type, select, pcall
local tostring, tonumber = tostring, tonumber
local math_min, math_max, math_floor, math_ceil, math_huge = math.min, math.max, math.floor, math.ceil, math.huge
local string_format, table_sort = string.format, table.sort
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local CombatLocked = core.CombatLocked
local QueueRefresh  -- assigned to the event coalescer below (Soon)
local iconCache = core.IconCache
local SOON_DELAY, UPDATE_INTERVAL = core.SoonDelay, core.UpdateInterval
local CollectEntries, entries = core.CollectEntries, core.Entries
local myBuffs, known, Missing, Valid, OnCooldown = core.Buffs, core.Known, core.Missing, core.Valid, core.OnCooldown
local InInstanceNow, PlayAlert = core.InInstance, core.PlayAlert
local BuildBuffList = core.BuildBuffList
local UnitIsDeadOrGhost, UnitIsPVP = UnitIsDeadOrGhost, UnitIsPVP
-- Queue refresh
---------------------------------------------------------------------------
X.farNow, X.farPrev = {}, {} -- range-watch sets shared with Wizard.lua

-- While scanning is idle the ticker waits for a spell, zone or roster event.
local refreshIdle = false

local function ClearCastQueue()
  X.ClearKeybindCasts()
  X.SyncCastMacro(true)
end

local function SuspendBuffing()
  scanCtl.deadline.Clear()
  refreshIdle = true
  X.Status.Unavailable("dead")
  X.ResetCastTracking()
  X.SuspendWindow()
  X.SyncCastMacro(true)
end

local lifeRecheckQueued
local function ScheduleLifeRecheck()
  if lifeRecheckQueued or not X.lifeCheckPending or not (C_Timer and C_Timer.After)
      or (C_Timer and C_Timer.NewTicker) then return end
  lifeRecheckQueued = true
  C_Timer.After(0.25, function()
    lifeRecheckQueued = nil
    if not X.lifeCheckPending then return end
    if X.ReadUnitBool(_G.UnitIsDeadOrGhost, "player") == false then
      X.UpdatePlayerLife()
    else
      ScheduleLifeRecheck()
    end
  end)
end

function X.UpdatePlayerLife(event)
  local wasDead = X.playerDead
  if event == "PLAYER_DEAD" then
    X.playerDead = true
    X.lifeCheckPending = nil
  else
    local dead = X.ReadUnitBool(_G.UnitIsDeadOrGhost, "player")
    if dead ~= nil then X.playerDead = dead end
    if event == "PLAYER_UNGHOST" and dead == nil then X.playerDead = false end
    if event == "PLAYER_UNGHOST" or event == "PLAYER_ALIVE" then
      -- The synchronous event can precede the unit flag update. Recheck on
      -- the existing tick until the client confirms that casting can resume.
      X.lifeCheckPending = X.playerDead or nil
    elseif not X.playerDead then
      X.lifeCheckPending = nil
    end
    if X.lifeCheckPending then ScheduleLifeRecheck() end
  end
  if X.playerDead then
    SuspendBuffing()
  elseif wasDead then
    -- Death in combat skips the PLAYER_REGEN_ENABLED rebind: the secure
    -- snippets cleared the click attributes behind the row cache.
    if X.EndWindowCombat and X.SecureWriteAllowed() then X.EndWindowCombat() end
    X.RefreshMinimapButton()
    if QueueRefresh then QueueRefresh() end
  end
  if wasDead ~= X.playerDead and event ~= "PLAYER_LOGIN" then X.SendCover() end
end

local function ScanConfirmsGroupBuffed()
  if X.scanHasUnknownBuffs or X.scanHasMissingBuffs or X.scanNameFiltered then return false end
  local size = X.ReadUnitNumber(_G.GetNumGroupMembers)
  return size ~= nil and size > 1 and X.tallyUnits == size
end

-- Focus is outside the group tallies. Pass display text, not aura reads,
-- back to the window.
local focusMissing = {}
local function FocusLine()
  local valid, isSelf = core.Valid("focus")
  if not valid then return end
  local name = X.UnitNameOf("focus")
  if not name then return end
  local count = core.Missing("focus", focusMissing, false, isSelf)
  if count > 0 then
    return string_format(L["Focus %s: needs %s"], name,
      table.concat(focusMissing, ", ", 1, math_min(count, 3)) .. (count > 3 and (" +" .. (count - 3)) or ""))
  end
  if not X.auraUnknown then return string_format(L["Focus %s: buffed"],name) end
end

local function PauseReason()
  local location = X.LocationContext()
  if db.pauseInCities and location.kind == "city" then return L["Paused in a major city."], true, "city" end
  if db.pauseInTowns and location.kind == "town" then return L["Paused in a town."], true, "town" end
  if db.pauseInBG then
    local instance = core.InInstance()
    if instance == "pvp" or instance == "arena" then return L["Paused in a battleground."], true, "battleground" end
  end
  if db.pauseTaxi and _G.UnitOnTaxi then
    local ok, onTaxi = pcall(_G.UnitOnTaxi, "player")
    if ok and onTaxi then return L["Paused on a flight path."], true, "taxi" end
  end
  if db.lowMana and db.lowMana > 0 and X.LowMana() then return L["Low mana -- buffing paused."], nil, "low_mana" end
  return nil, nil, "none"
end

X.ext.towns = function(rest)
  local mode = rest:lower()
  if mode ~= "" and mode ~= "on" and mode ~= "off" then Print(L["Usage: /br towns [on|off]"]); return true end
  if not X.CombatSafe() or X.combatLatch then Print(L["Pause setting could not be changed."]); return true end
  local value = mode == "on" or (mode == "" and not db.pauseInTowns)
  if not X.SetPreference("pauseInTowns", value, "slash") then Print(L["Pause setting could not be changed."]); return true end
  Print(string_format(L["Pause in towns %s"], X.OnOff(db.pauseInTowns)))
  if X.RefreshConfig then X.RefreshConfig() end
  return true
end

-- Live context, kept separate from cached discovery results and recipient needs.
function X.DiagnosticContext()
  local function flag(api, ...)
    if type(api) ~= "function" then return nil end
    local ok, value = pcall(api, ...)
    if ok and Readable(value) and type(value) == "boolean" then return value end
  end
  local location = X.LocationContext()
  local context = { instance = "unknown", policy = "unknown", blocker = "unknown",
    locationKind = location.kind, locationEvidence = location.evidence }
  local ok, inside, kind = pcall(function() return IsInInstance() end)
  if ok and Readable(inside) and type(inside) == "boolean" then
    if not inside then context.instance = "none"
    elseif Readable(kind) and type(kind) == "string" and ({party=true,raid=true,pvp=true,arena=true})[kind] then context.instance = kind end
  end
  context.dead = flag(UnitIsDeadOrGhost, "player")
  context.combat = flag(UnitAffectingCombat, "player")
  context.pvp = flag(UnitIsPVP, "player")
  context.class = X.UnitClassToken("player")
  local lock = flag(InCombatLockdown)
  local paused, _, _, policy = pcall(PauseReason)
  if paused then context.policy = policy end
  if context.policy == "none" then
    if (db.pauseInCities or db.pauseInTowns) and location.kind == "unknown" then context.policy = "unknown" end
    if db.pauseInBG and context.instance == "unknown" then context.policy = "unknown" end
    if db.pauseTaxi and flag(_G.UnitOnTaxi, "player") == nil then context.policy = "unknown" end
  end
  if X.playerDead == true or context.dead == true then context.blocker = "dead"
  elseif context.combat == true or lock == true then context.blocker = "combat"
  elseif not bookState.cacheReady or context.dead == nil or context.combat == nil or lock == nil or context.pvp == nil then context.blocker = "unknown"
  elseif not bookState.hasAnyBuff then context.blocker = "no_buffs"
  else context.blocker = context.policy end
  return context
end

local function OfferGroupCast(n)
  -- Group-cast mode: if enough group members need the same group-castable
  -- buff, the first such row offers the group version instead (one cast
  -- covers the party). Only the first matching row is converted.
  if db.groupCast and n > 0 then
    local tally = {}
    for i = 1, n do
      local e = core.Entries[i]
      if e.group and not e.isSelf and not e.pet and X.RowTargetMatches(e) then
        for _, spell in ipairs(e.missing) do
          for _, b in ipairs(core.Buffs) do
            if b.name == spell and b.groupName then
              tally[b.key] = (tally[b.key] or 0) + 1
            end
          end
        end
      end
    end
    for i = 1, n do
      local e = core.Entries[i]
      local converted = false
      if e.group and not e.pet then
        for _, b in ipairs(core.Buffs) do
          if b.name == e.missing[1] and b.groupName
             and (tally[b.key] or 0) >= (db.groupCastMin or 3) then
            local offer, item, count, reason, _, blocker = X.GroupOffer(b.name, e.unit)
            if offer then
              e.missing[1] = offer
              e.groupCast = true
              converted = true
            else
              X.groupFallback = X.GroupOfferReason(item, count, reason, blocker)
              X.groupFallbackSummary = blocker and X.GroupOfferReason(item, count, reason, blocker, true) or X.groupFallback
              X.groupFallbackEntry = X.groupFallback and e or nil
            end
            break
          end
        end
      end
      if converted then break end
    end
  end
end

-- Reuse the two listing sets instead of allocating one on every scan.
local listA, listB, recentlyGone = {}, {}, {}
local listedBefore = listA

local function AlertOnNewEntries(n)
  -- Droplet sound when someone new appears on the board
  local now, newName = GetTime(), false
  local listedNow = (listedBefore == listA) and listB or listA
  wipe(listedNow)
  for i = 1, n do
    local guid = core.Entries[i].guid
    listedNow[guid] = true
    -- (greyed out-of-range rows don't ding: they're not castable yet)
    if not listedBefore[guid] then
      local gone = recentlyGone[guid]
      if not gone or now - gone > 10 then newName = true end
    end
  end
  for guid in pairs(listedBefore) do
    if not listedNow[guid] then recentlyGone[guid] = now end
  end
  for guid, t in pairs(recentlyGone) do
    if now - t > 60 then recentlyGone[guid] = nil end
  end
  listedBefore = listedNow
  if newName then
    X.VisualBuffAlert()
    X.GamepadAlert()
    if db.playSound and now - X.lastSoundAt > 1 then
      X.lastSoundAt = now
      core.PlayAlert("new", true)
    end
  end
end

local function Refresh()
  if not X.WindowReady() or X.macroParked then scanCtl.deadline.Clear(); return end
  if X.PlayerSuspended() then
    if not refreshIdle or not X.playerDead then X.UpdatePlayerLife() end
    return
  end
  -- The combat-edge latch freezes the visible queue immediately. Outside the
  -- latch, read-only eligibility still observes UnitAffectingCombat so stale
  -- test/client flags can filter recipients without blocking the whole scan.
  if X.combatLatch or CombatLocked() then scanCtl.deadline.Clear(); X.Status.Unavailable("combat"); return end
  if X.HasHeldRow() then return end
  X.assignmentGroupConflicts = X.AssignmentEnabled() and next(db.buffAssignments) and {} or nil
  refreshIdle = false
  X.applyFilter = true  -- the window honors the role filter; reports turn it off
  local wasAfterCombat = X.afterCombat
  X.afterCombat = nil
  X.afterCombatScan = wasAfterCombat or nil
  X.PrepareWindowScan()

  if not bookState.hasAnyBuff then
    refreshIdle = true
    scanCtl.deadline.Clear()
    ClearCastQueue()
    X.Status.Unavailable("inactive")
    X.ShowWindowStatus(bookState.sessionShow and not db.hidden and L["No supported buffs in your spellbook."])
    return
  end

  local groupHidden = db.groupOnly and not InGroup()
  local reason, idle = PauseReason()
  if reason then
    refreshIdle = idle or false
    scanCtl.deadline.Clear()
    ClearCastQueue()
    X.Status.Unavailable("paused")
    wipe(listedBefore)
    local showStatus = not (db.hidden or groupHidden or db.autoHide)
    X.ShowWindowStatus(showStatus and reason, not showStatus)
    return
  end

  X.groupFallback, X.groupFallbackEntry, X.groupFallbackSummary = nil, nil, nil
  local n = core.CollectEntries()
  X.CheckDrops()
  X.CheckRange()
  X.CheckFalls()
  X.RefreshWindowHeader()
  OfferGroupCast(n)

  -- The native keys and bar macro follow the scan even when the list is hidden,
  -- and a player picked with Select next/previous while they are still listed.
  if n == 0 then X.selectedGuid = nil end
  X.SetNextCast(n > 0 and (X.SelectedEntry(core.Entries, n) or core.Entries[1]) or nil)
  X.SyncCastMacro()
  if db.hidden or groupHidden then
    X.ShowWindowStatus()
    wipe(listedBefore)
    if X.UpdateNearbyTargetAfterScan then X.UpdateNearbyTargetAfterScan() end
  else
    X.RenderQueue(core.Entries, n, bookState.sessionShow, wasAfterCombat)
    AlertOnNewEntries(n)
  end
  X.Status.Publish(core.Entries, n)
  scanCtl.deadline.Commit()
  X.missPrev, X.missNow = X.missNow, X.missPrev
end

-- Player selection (gamepad D-pad or any key): a cursor over the listed
-- players. Cast next buff, the group key and the bar macro follow it while
-- that player is listed, then fall back to the top of the list. Changing it
-- rewrites secure attributes, so it is refused in combat.
function X.SelectedEntry(list, n)
  local guid = X.selectedGuid
  if not guid then return nil end
  for i = 1, n do
    if list[i] and list[i].guid == guid then return list[i], i end
  end
  X.selectedGuid = nil
end

function X.SelectPlayer(step)
  if not db or not X.CombatSafe() or not X.SecureWriteAllowed() then return false end
  local n = core.EntryCount()
  if n == 0 then X.selectedGuid = nil; return false end
  local _, current = X.SelectedEntry(core.Entries, n)
  local entry = core.Entries[((current or 1) - 1 + step) % n + 1]
  X.selectedGuid = entry.guid
  X.SetNextCast(entry)
  X.SyncCastMacro()
  if X.RevealSelection then X.RevealSelection(entry) end
  return true
end

function BuffRadar_SelectNextPlayer() return X.SelectPlayer(1) end
function BuffRadar_SelectPreviousPlayer() return X.SelectPlayer(-1) end

X.ext.select = function(rest)
  rest = rest:lower()
  if rest == "next" then X.SelectPlayer(1)
  elseif rest == "prev" or rest == "previous" then X.SelectPlayer(-1)
  elseif rest == "clear" then
    X.selectedGuid = nil
    if QueueRefresh then QueueRefresh() end
  else
    Print(L["Usage: /br select next|prev|clear"])
  end
  return true
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local driver = CreateFrame("Frame")
local refreshQueued = false
local ticker

do
  local function RecordTiming(kind, start, ...)
    local stop = X.ReadUnitNumber(debugprofilestop)
    if stop and stop >= start then
      local dt, stat = stop - start, X.timings[kind]
      stat.n, stat.total, stat.last = stat.n + 1, stat.total + dt, dt
      if dt > stat.max then stat.max = dt end
    end
    return ...
  end

  function X.Measure(kind, work, ...)
    local start = X.ReadUnitNumber(debugprofilestop)
    if not start then return work(...) end
    return RecordTiming(kind, start, work(...))
  end
end

X.timings = {}
for _, kind in ipairs({ "scan", "prepare", "import", "debuff", "combatDebuff" }) do
  X.timings[kind] = { n = 0, total = 0, max = 0, last = 0 }
end

function X.RefreshFault(err)
  scanCtl.deadline.Clear()
  bookState.scanFaults = math_min(1000000, bookState.scanFaults + 1)
  scanCtl.horizon = nil
  core.SetEntryCount(0)
  X.afterCombatScan, X.fallPending = nil, nil
  X.groupFallback, X.groupFallbackEntry, X.groupFallbackSummary = nil, nil, nil
  X.scanUnit, X.blessingScanUnit = nil, nil
  X.scanHasUnknownBuffs, X.scanHasMissingBuffs, X.scanNameFiltered = true, false, false
  X.tallyUnits, X.tallyMissingUnits, X.tallyUnknownUnits = 0, 0, 0
  wipe(X.tally); wipe(X.consTally); wipe(X.expiryTally)
  X.ClearCastIntent()
  pcall(X.AbortWindowScan)
  pcall(X.SyncCastMacro, true)
  pcall(X.Status.Unavailable, InCombatLockdown() and "combat" or "updating")
  if err ~= bookState.lastError then
    bookState.lastError = err
    Print(string_format(L["|cffff4040error:|r %s"],tostring(err)))
  end
end

local refreshRunning, refreshPending = false, false
local function SafeRefresh()
  if refreshRunning then refreshPending = true; return end
  refreshRunning = true
  local passes = 0
  repeat
    refreshPending = false
    passes = passes + 1
    local ok, err = X.Measure("scan", pcall, Refresh)
    if not ok then X.RefreshFault(err) end
  until not refreshPending or passes >= 3
  refreshRunning = false
end

-- Event bursts (UNIT_AURA storms in raids, nameplates appearing, roster
-- changes and cooldown updates) collapse into one refresh SOON_DELAY later.
-- There is no per-frame or periodic player/aura scan. A 1.5 s C_Timer ticker
-- maintains UI state, checks core.Known-buff cooldown readiness and dispatches core.Known
-- aura/retry deadlines through the same coalescer. It never initiates a cast.
-- How many players are in my group, me included (0 when solo)?
local function GroupSize()
  if GetNumGroupMembers then
    local n = X.ReadUnitNumber(GetNumGroupMembers)
    if n then return n end
  end
  local raid = X.ReadUnitNumber(GetNumRaidMembers)
  if raid and raid > 0 then return raid end
  local party = X.ReadUnitNumber(GetNumPartyMembers)
  return party and party > 0 and party + 1 or 0
end

local UI_TICK_INTERVAL = UPDATE_INTERVAL
local Soon, StartTicker
local sweepTicksRemaining = 0  -- adaptive cooldown-sweep policy; primary queue refreshes are event-driven
local cooldownSweepState = {}

local function QueuedRefresh()
  refreshQueued = false
  SafeRefresh()
end

if C_Timer and C_Timer.After then
  -- Only the queued callback clears its own flag, so event bursts cannot spawn
  -- parallel chains of refreshes.
  Soon = function()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(SOON_DELAY, QueuedRefresh)
  end
else
  -- A client without C_Timer.After still runs refreshes only from events. The
  -- reentrancy guard above coalesces refreshes requested during a refresh.
  Soon = function()
    if refreshQueued then return end
    if refreshRunning then refreshPending = true; return end
    refreshQueued = true
    QueuedRefresh()
  end
end

-- After-only clients retain one physical callback even when its deadline
-- changes. The existing maintenance ticker can dispatch an earlier replacement;
-- without NewTicker, bounded After waits check only the committed timestamp.
do
  local due, pending, timer, generation = nil, false, nil, 0
  local Arm
  function scanCtl.deadline.Clear()
    due, scanCtl.deadline.candidate = nil, nil
    if timer then
      generation = generation + 1
      pcall(timer.Cancel, timer)
      timer, pending = nil, false
    end
  end
  function scanCtl.deadline.Check()
    if not due then return end
    if not X.CombatSafe() or X.macroParked then scanCtl.deadline.Clear(); return end
    if GetTime() < due then return end
    due = nil
    Soon()
  end
  Arm = function()
    if pending or not due then return end
    local timers = C_Timer
    local after = timers and timers.After
    local new = timers and timers.NewTimer
    if type(after) ~= "function" and type(new) ~= "function" then return end
    generation = generation + 1
    local current = generation
    pending = true
    local function callback()
      if current ~= generation then return end
      timer, pending = nil, false
      scanCtl.deadline.Check()
      Arm() -- early callbacks wait for the latest committed boundary
    end
    local delay = math_max(0.01, due - GetTime())
    if type(new) ~= "function" and type(timers.NewTicker) ~= "function" then
      delay = math_min(delay, UPDATE_INTERVAL)
    end
    local ok, handle = pcall(type(new) == "function" and new or after, delay, callback)
    if ok and (type(handle) == "table" or type(handle) == "userdata")
        and type(handle.Cancel) == "function" then timer = handle end
    if not ok then pending = false end -- maintenance tick remains the fallback
  end
  function scanCtl.deadline.Commit()
    if timer then
      generation = generation + 1
      pcall(timer.Cancel, timer)
      timer, pending = nil, false
    end
    due, scanCtl.deadline.candidate = scanCtl.deadline.candidate, nil
    Arm()
  end
end

-- A cooldown sweep is display-only work. It reads the watched spellbook and
-- asks for one coalesced refresh only when a spell's readiness actually flips.
local function CooldownSweep()
  if not db or not X.CombatSafe() then
    if next(cooldownSweepState) then wipe(cooldownSweepState) end
    return false
  end
  local changed, present, cache = false, {}, {}
  for i = 1, #core.Buffs do
    local buff = core.Buffs[i]
    local name = buff and buff.name
    if X.Readable(name) and type(name) == "string" and name ~= "" then
      local ok, cooling = pcall(core.OnCooldown, name, cache)
      cooling = ok and cooling and true or false
      if cooldownSweepState[name] ~= cooling then changed = true end
      present[name] = cooling
    end
  end
  for name in pairs(cooldownSweepState) do
    if present[name] == nil then changed = true end
  end
  wipe(cooldownSweepState)
  for name, cooling in pairs(present) do cooldownSweepState[name] = cooling end
  return changed
end

local function UITick()
  scanCtl.deadline.Check()
  if X.lifeCheckPending then
    if X.ReadUnitBool(_G.UnitIsDeadOrGhost, "player") == false then X.UpdatePlayerLife() end
  end
  if X.ExpireReadyCheck then X.ExpireReadyCheck() end
  X.UpdateFade()
  X.TickMinimapPulse()
  if X.RunDueSyncWarmupRetry then X.RunDueSyncWarmupRetry() end
  if X.UpdateSimpleMode then X.UpdateSimpleMode() end
  -- The combat flag can lag PLAYER_REGEN_ENABLED, leaving the latch set
  -- after combat; finish the post-combat work here once the client agrees.
  if X.combatLatch and X.ReleaseCombatGate() and X.CombatSafe() then
    X.afterCombat = true
    sweepTicksRemaining = 0
    if X.Intel and X.Intel.WakeAfterCombat then X.Intel.WakeAfterCombat() end
    if X.Debuffs and X.Debuffs.Refresh then X.Debuffs.Refresh() end
    X.SyncCastMacro(true)
    if X.EndWindowCombat() then Soon() end
    if db and X.WipeCheck then X.WipeCheck() end
  end
  if X.CombatSafe() then
    local sweep = true
    if db and db.scanThrottle and sweepTicksRemaining > 0 then
      sweepTicksRemaining = sweepTicksRemaining - 1
      sweep = false
    else
      local ticks = X.Intel and X.Intel.SweepTicks and X.Intel.SweepTicks(GroupSize) or 1
      sweepTicksRemaining = ticks - 1
    end
    if sweep and CooldownSweep() then Soon() end
  end
end

StartTicker = function()
  if not ticker and C_Timer and C_Timer.NewTicker then
    ticker = C_Timer.NewTicker(UI_TICK_INTERVAL, UITick)
  end
end

QueueRefresh = Soon

-- Spellbook changes arrive in bursts (SPELLS_CHANGED can fire many times in a row):
-- rebuild the buff list once, shortly after the burst.
local rebuildQueued = false
local function RebuildNow()
  rebuildQueued = false
  if not db then return end
  wipe(core.IconCache)
  local ok, err = pcall(BuildBuffList)
  if not ok then Print(string_format(L["|cffff4040error reading spellbook:|r %s"],tostring(err))) end
  X.prioDirty = true
  if X.WindowReady() then
    X.InvalidateRows()
    X.ApplyRowLayout()
  end
  if X.RefreshConfig then X.RefreshConfig() end
  Soon()
end
local function ScheduleRebuild()
  if rebuildQueued then return end
  rebuildQueued = true
  if C_Timer and C_Timer.After then C_Timer.After(0.25, RebuildNow) else RebuildNow() end
end

-- Spell names come from the client cache. On a cold cache, ask for the data and rebuild
-- when it arrives (until then the English fallback names are used).
local watchedSpells = {}
local function WantSpell(id)
  if type(id) ~= "number" or not (C_Spell and C_Spell.RequestLoadSpellData) then return end
  local cached = true
  if C_Spell.IsSpellDataCached then
    local ok, c = pcall(C_Spell.IsSpellDataCached, id)
    cached = ok and c and true or false
  end
  if not cached then
    watchedSpells[id] = true
    pcall(C_Spell.RequestLoadSpellData, id)
  end
end
local function RequestSpellData()
  for _, d in ipairs(BUFF_DEFS) do
    WantSpell(d.id)
    if d.groupCast then WantSpell(d.groupCast[1]) end
    if d.choices then for _, c in ipairs(d.choices) do WantSpell(c[1]) end end
    if d.also then for _, a in ipairs(d.also) do WantSpell(a[1]) end end
  end
  for _, b in pairs(CLASSIC_FEATURES and BLESSINGS or {}) do
    WantSpell(b.id)
    WantSpell(b.greater[1])
  end
end

-- An incompatible install needs only the startup warning and, if locked
-- down, one combat-exit callback to park an owned action-bar macro.
if not X.supported then
  driver:RegisterEvent("ADDON_LOADED")
  driver:RegisterEvent("PLAYER_LOGIN")
else
  -- Register events one at a time and ignore any this client doesn't have
  -- (newer clients throw an error for unknown event names, which would stop the whole file).
  for _, ev in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE",
    "GROUP_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE", "PARTY_LEADER_CHANGED",
    "PLAYER_ROLES_ASSIGNED", "GROUP_LEFT", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED",
    "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "UNIT_AURA", "UNIT_HAPPINESS", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
    "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED", "UI_ERROR_MESSAGE",
    "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "CVAR_UPDATE", "UPDATE_BINDINGS", "UPDATE_MACROS",
    "GAME_PAD_ACTIVE_CHANGED",
    "PLAYER_LEAVING_WORLD", "PLAYER_LOGOUT",
    "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
    "SPELL_DATA_LOAD_RESULT", "UNIT_PORTRAIT_UPDATE", "BAG_UPDATE_DELAYED",
    "READY_CHECK", "READY_CHECK_CONFIRM", "READY_CHECK_FINISHED",
    "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
    "CHAT_MSG_ADDON", "CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHALLENGE_MODE_START",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_FLAGS_CHANGED",
    "PLAYER_FOCUS_CHANGED", "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING",
    "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN", "UNIT_IN_RANGE_UPDATE", "UNIT_FLAGS",
    "ENCOUNTER_START", "ENCOUNTER_END", "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "UNIT_PET",
  }) do
    pcall(driver.RegisterEvent, driver, ev)
  end
end

driver:SetScript("OnEvent", function(self, event, arg1, ...)
  if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
    X.ReleaseCombatGate()
    if X.Readiness then X.Readiness.OnAuraUpdate() end
    if X.SoundOffer then X.SoundOffer.Resume() end
  elseif event == "PLAYER_REGEN_DISABLED" then
    X.NoteCombatEdge(true)
  elseif event == "ENCOUNTER_START" or event == "CHALLENGE_MODE_START" then
    -- Encounter/run notifications can arrive outside player combat (for
    -- example before a pull); only latch when the client combat APIs agree.
    X.NoteCombatEdge()
  elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_FLAGS_CHANGED"
      or event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN"
      or (event == "UNIT_FLAGS" and arg1 == "player") then
    X.NoteCombatEdge()
  end
  if not X.supported then
    if event == "PLAYER_LOGIN" or (event == "ADDON_LOADED" and arg1 == ADDON) then
      self:UnregisterAllEvents()
      if InCombatLockdown() then self:RegisterEvent("PLAYER_REGEN_ENABLED") else X.SyncCastMacro(true) end
      Print(L["BuffRadar requires the Forever package on Interface 16001. Casting is disabled."])
    elseif event == "PLAYER_REGEN_ENABLED" and not InCombatLockdown() then
      self:UnregisterAllEvents()
      X.SyncCastMacro(true)
    end
    return
  end
  if X.auraIds then
    if event == "PLAYER_TARGET_CHANGED" then X.auraIds.target = nil
    elseif event == "UPDATE_MOUSEOVER_UNIT" then X.auraIds.mouseover = nil
    elseif (event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED")
      and type(arg1) == "string" and Readable(arg1) then X.auraIds[arg1] = nil
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED"
      or event == "RAID_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
      wipe(X.auraIds)
    end
  end
  -- The flattened action-bar macro has no pre-cast GUID check. Park it
  -- immediately if a tracked token changes, without rebuilding the list.
  if event == "NAME_PLATE_UNIT_REMOVED" or event == "NAME_PLATE_UNIT_ADDED" then
    if type(arg1) == "string" and Readable(arg1) then X.DisarmStaleCastMacro(arg1, event == "NAME_PLATE_UNIT_REMOVED") end
  elseif event == "PLAYER_TARGET_CHANGED" then
    X.DisarmStaleCastMacro("target")
  elseif event == "UPDATE_MOUSEOVER_UNIT" then
    X.DisarmStaleCastMacro("mouseover")
  elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE"
      or event == "GROUP_LEFT" or event == "UNIT_PET" then
    X.DisarmStaleCastMacro()
  end
  -- The busiest events, filtered first. They queue a list refresh:
  --  * in combat the list is frozen and PLAYER_REGEN_ENABLED refreshes it
  --    afterwards, so they're dropped outright;
  --  * UNIT_AURA also fires for units BuffRadar never lists (enemy and NPC
  --    nameplates, pets, bosses, arena opponents) -- those are dropped too.
  if event == "UNIT_AURA" or event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED"
     or event == "UPDATE_MOUSEOVER_UNIT" then
    if InCombatLockdown() or X.playerDead then
      if event == "UNIT_AURA" and X.auraIds and Readable(arg1) and type(arg1) == "string" then
        X.auraIds[arg1] = nil
      end
      return
    end
    if event == "UNIT_AURA" then
      if X.QueuePersonalReadiness and Readable(arg1) and arg1 == "player" then X.QueuePersonalReadiness() end
      if X.Readiness and Readable(arg1) and arg1 == "player" then X.Readiness.OnAuraUpdate() end
      if not X.AuraEventNeedsRefresh(arg1, ...) then return end
    end
    Soon()
    return
  end
  if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    if arg1 == ADDON then
      if X.Support then X.Support.RecordFault(event == "ADDON_ACTION_BLOCKED" and "blocked" or "forbidden") end
      Print(string_format(L["|cffff4040the game blocked a BuffRadar action|r (%s)"],event .. ": " .. tostring((...))))
    end
    return
  end
  if event == "UNIT_SPELLCAST_SENT" or event == "UNIT_SPELLCAST_SUCCEEDED"
     or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_FAILED_QUIET"
     or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UI_ERROR_MESSAGE" then
    if db and X.CastEvent(event, arg1, ...) then Soon() end
    return
  end
  if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED"
      or event == "SPELL_UPDATE_COOLDOWN" or event == "ACTIONBAR_UPDATE_COOLDOWN"
      or event == "UNIT_IN_RANGE_UPDATE" or event == "UNIT_FLAGS" then
    Soon() -- relevant client events replace periodic range/cooldown polling
    return
  elseif event == "PLAYER_STARTED_MOVING" or event == "PLAYER_STOPPED_MOVING" then
    sweepTicksRemaining = 0
    if db and db.scanThrottle and not refreshIdle and not InCombatLockdown() then Soon() end
    return
  elseif event == "ENCOUNTER_START" then
    X.Intel.ClearPreparation()
    X.Debuffs.Encounter(arg1)
    if db and db.forecastSeconds > 0 and not InCombatLockdown() then Soon() end
    return
  elseif event == "ENCOUNTER_END" then
    X.Debuffs.Encounter(nil)
    local success = select(4, ...)
    if Readable(success) and (success == 0 or success == false) then
      X.Intel.MarkWipe()
      if db and db.smartPriority and not InCombatLockdown() then Soon() end
    end
    return
  elseif event == "UNIT_HAPPINESS" then
    if Readable(arg1) and arg1 == "pet" and X.Readiness then X.Readiness.Check("pet") end
    return
  elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "UNIT_PET" then
    if X.QueuePersonalReadiness and (event ~= "UNIT_PET" or Readable(arg1) and arg1 == "player") then
      X.QueuePersonalReadiness()
    end
    if event == "UNIT_PET" and Readable(arg1) and arg1 == "player" and X.Readiness then X.Readiness.Check("pet") end
    if event == "UNIT_PET" and db and db.pets and not InCombatLockdown() then Soon() end
    return
  elseif event == "CVAR_UPDATE" then
    local name = type(arg1) == "string" and Readable(arg1) and arg1:lower()
    if name == "actionbuttonusekeydown" or name == "action_button_use_key_down" then
      X.ApplyNextRegistration()
      if db then X.SyncCastMacro() end
    elseif name == "nameplateshowfriendlyplayers" or name == "nameplateshowfriends"
        or name == "nameplateshowall" or name == "nameplateshowonlynameforfriendlyplayerunits" then
      Soon()
    end
    return
  elseif event == "UPDATE_MACROS" then
    if X.InvalidateCastMacro() and db then Soon() end
    return
  elseif event == "UPDATE_BINDINGS" then
    if X.RefreshConfig then X.RefreshConfig() end
    return
  elseif event == "GAME_PAD_ACTIVE_CHANGED" then
    -- Show controller buttons or keyboard keys for the device in use.
    X.gamepadActive = arg1 == true
    if X.RefreshConfig then X.RefreshConfig() end
    return
  elseif event == "PARTY_LEADER_CHANGED" then
    X.CheckLegacyAuthority()
    if X.CheckPullRoster then X.CheckPullRoster() end
    X.OnCoordinationRoster(true)
    Soon()
    return
  elseif event == "PLAYER_ROLES_ASSIGNED" then
    X.OnCoordinationRoster()
    local assignments = X.AssignmentEnabled()
    if assignments then X.assignmentGroupConflicts = nil end
    if db and (db.smartPriority or assignments) then Soon() end
    if X.QueueAssignmentPreviewRefresh then X.QueueAssignmentPreviewRefresh() end
    return
  elseif event == "GROUP_LEFT" then
    X.CheckLegacyAuthority(not InGroup())
    X.joinGeneration = (X.joinGeneration or 0) + 1
    X.OnRoster()
    X.OnCoordinationRoster(true)
    if not InGroup() then
      X.Intel.ResetContext()
      if X.CloseRaidPreparation then X.CloseRaidPreparation(true) end
    end
    X.Status.Unavailable("updating")
    if not InRaid() then X.subgroupDuties = nil end
    local size = X.ReadUnitNumber(GetNumGroupMembers)
    if (size and size <= 0) or (not size and not InGroup()) then
      X.assignmentRoleOverrides = nil
      X.blockerUndo = nil
    else
      X.PruneAssignmentRoleOverrides()
    end
    X.assignmentGroupConflicts = nil
    Soon()
    if X.QueueAssignmentPreviewRefresh then X.QueueAssignmentPreviewRefresh() end
    return
  elseif event == "BAG_UPDATE_DELAYED" then
    X.InvalidateReagents()
    if X.QueueAssignmentPreviewRefresh then X.QueueAssignmentPreviewRefresh(true) end
    Soon()
    return
  elseif event == "SPELL_DATA_LOAD_RESULT" then
    if watchedSpells[arg1] then
      watchedSpells[arg1] = nil
      ScheduleRebuild()
    end
    return
  elseif event == "READY_CHECK" then
    if db then X.ReadyReport(X.StartReadyCheck()) end
    if X.Readiness then X.Readiness.Check("ready") end
    return
  elseif event == "READY_CHECK_CONFIRM" then
    if db then X.ConfirmReadyCheck(arg1, (...)) end
    return
  elseif event == "READY_CHECK_FINISHED" then
    if db then X.FinishReadyCheck(arg1) end
    return
  elseif event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
    if db then X.SpecSwap(); Soon() end
    return
  elseif event == "UNIT_PORTRAIT_UPDATE" then
    X.InvalidatePortrait(arg1)
    Soon()
    return
  end
  if event == "CHAT_MSG_ADDON" then
    if db then X.OnAddonMsg(arg1, ...) end
    return
  end
  if event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_SAY" then
    if db then X.OnChatAsk(arg1, (select(1, ...))) end
    return
  end
  if event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
    X.UpdatePlayerLife(event)
    X.Debuffs.Refresh()
    if event == "PLAYER_DEAD" and db then
      X.Intel.ClearPreparation()
      X.ClearReadyCheck()
      if X.DeathRecap then X.DeathRecap(db.deathRecap) end
    end
    return
  end
  if event == "PLAYER_FLAGS_CHANGED" then
    if db then X.SendCover() end
    return
  end
  if event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_LOGOUT" then
    X.macroParked = true
    ClearCastQueue()
    X.Status.Unavailable("updating")
    X.Intel.ResetContext()
    X.Debuffs.Clear()
    return
  end
  if event == "PLAYER_ENTERING_WORLD" then
    X.InvalidateLocationNames()
    X.macroParked = nil
    ClearCastQueue()
    X.OnCoordinationRoster()
    X.ResetCastTracking()
    X.ClearReadyCheck()
    X.UpdatePlayerLife(event)
    X.Status.Unavailable(X.playerDead and "dead" or "updating")
    X.Intel.ResetContext()
    X.Debuffs.Encounter(nil)
    Soon()
    return
  end
  if event == "GROUP_ROSTER_UPDATE" then
    X.assignmentGroupConflicts = nil
    X.OnCoordinationRoster()
    if db then X.OnRoster() end
    if not InGroup() then
      X.ClearReadyCheck()
      X.Intel.ResetContext()
    end
    if not InCombatLockdown() and not X.playerDead then X.Status.Unavailable("updating") end
    if db and X.AutoProfileCheck then X.AutoProfileCheck() end
    Soon()
    if X.QueueAssignmentPreviewRefresh then X.QueueAssignmentPreviewRefresh() end
    return
  end
  if event == "CHALLENGE_MODE_START" then
    if db then
      X.upTotal, X.upFull = 0, 0  -- a fresh run, a fresh uptime score (1.6.0)
      Soon()
      if db.joinDigest and bookState.hasAnyBuff then X.JoinDigest("run") end
    end
    return
  end
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then
      if db and db.theme == X.AUTO_THEME_ID then
        for _, entry in ipairs(X.AUTO_THEME_ADDONS) do
          if arg1 == entry[1] then X.ResolveAutoTheme(); break end
        end
      end
      return
    end
    X.ShowSaveState(X.Settings.Load(true))
    X.Status.Unavailable("updating")
    X.Ignore.Rebuild()
    X.SpecSwap()
    X.ResolveAutoTheme()
  elseif event == "PLAYER_LOGIN" then
    driver:UnregisterEvent("PLAYER_LOGIN")  -- one-off
    if not db then
      -- Defensive fallback: normally ADDON_LOADED has already migrated the save.
      X.ShowSaveState(X.Settings.Load(false))
      X.Ignore.Rebuild()
    end
    X.ResolveAutoTheme()
    X.UpdatePlayerLife(event)
    X.InitSync()
    X.SendCover()
    X.inGroupPrev = InGroup()
    RequestSpellData()
    local ok, err = pcall(BuildBuffList)
    if not ok then Print(string_format(L["|cffff4040error reading spellbook:|r %s"],tostring(err))) end
    X.prioDirty = true
    ok, err = pcall(X.BuildUI)
    if not ok then Print(string_format(L["|cffff4040error building window:|r %s"],tostring(err))) end
    X.ApplyClickThrough()
    X.Debuffs.Apply()
    X.SyncCastMacro(true) -- migrate the built-in macro, but never arm a prior session's queue
    Print(L["loaded. Type /br to show the window."])
    if not db.wizardSeen then
      Print(L["New to BuffRadar? Run /br wizard for Quick Setup."])
    end
    if X.FriendlyPlatesOn() == false then
      Print(L["friendly nameplates are |cffff4040off|r - nearby players outside your group can't be listed until they're on. Type /br plates to turn them on (or press Shift+V)."])
    end
    if not bookState.hasAnyBuff then
      Print(L["You don't know any buffs this addon handles yet; the window will appear once you learn one."])
    end
    StartTicker()
    Soon()
  elseif event == "PLAYER_REGEN_DISABLED" then
    scanCtl.deadline.Clear()
    if X.CloseNearbyDiagnostics then X.CloseNearbyDiagnostics() end
    if X.CloseRaidPreparation then X.CloseRaidPreparation() end
    X.auraIds = nil
    X.ClearCastIntent()
    X.combatStart = GetTime()  -- the wipe report times the fight from here (1.9.0)
    X.BeginWindowCombat()
    X.Intel.ClearPreparation()
    X.Status.Unavailable(X.playerDead and "dead" or "combat")
    X.TickMinimapPulse()
    X.Debuffs.Refresh()
  elseif event == "PLAYER_REGEN_ENABLED" then
    X.afterCombat = true  -- Refresh() pulses the border if work is waiting
    if not X.CombatSafe() then return end
    sweepTicksRemaining = 0
    X.Intel.WakeAfterCombat()
    X.Debuffs.Refresh()
    X.SyncCastMacro(true)
    if not X.EndWindowCombat() then
      SuspendBuffing()
      if db and X.WipeCheck then X.WipeCheck() end
      return
    end
    if db and X.WipeCheck then X.WipeCheck() end  -- post-wipe report (1.9.0)
    Soon()
  elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "LEARNED_SPELL_IN_SKILL_LINE" then
    if db then ScheduleRebuild() end
  else
    if (event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE") and db then
      X.OnCoordinationRoster()
      X.OnRoster()
      if not InGroup() then X.Intel.ResetContext() end
      if not InCombatLockdown() and not X.playerDead then X.Status.Unavailable("updating") end
      if X.QueueAssignmentPreviewRefresh then X.QueueAssignmentPreviewRefresh() end
    end
    if (event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED"
        or event == "ZONE_CHANGED_INDOORS") and db then
      X.InvalidateLocationNames()
      if X.AutoProfileCheck then X.AutoProfileCheck() end
      if event == "ZONE_CHANGED_NEW_AREA" then
        X.Intel.ResetContext()
        X.Debuffs.Encounter(nil)
        if not InCombatLockdown() and not X.playerDead then X.Status.Unavailable("updating") end
        X.InstanceCheck()
        if X.Readiness then X.Readiness.Check("entry") end
      end
    end
    Soon()
  end
end)

---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Publish this module's entry points on the addon-private interface.
---------------------------------------------------------------------------
X.Refresh = SafeRefresh
core.QueueRefresh = QueueRefresh
core.FocusLine = FocusLine
core.ScanConfirmsGroupBuffed = ScanConfirmsGroupBuffed
core.Soon = function(...) return Soon(...) end
