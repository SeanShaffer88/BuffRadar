-- BuffRadar - roster scan: unit sources, ignore filtering, entry collection,
-- coverage and incremental fast-aura checks. Owns the canonical scan result
-- and reusable entry records, then publishes them to consumers through X.Core.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, namespace = ...
local X = namespace.X
local core = X.Core
local _G = _G

local db
X.OnDBLoaded(function(value) db = value end)

local L, Print = X.L, X.Print
local Readable = X.Readable
local InRaid, InGroup = X.InRaid, X.InGroup
local seen = core.Seen
local bookState = core.BookState
local scanCtl = core.ScanCtl
local CLASSIC_FEATURES = X.classic
local pairs, ipairs, next, type, pcall = pairs, ipairs, next, type, pcall
local tonumber = tonumber
local math_min, math_floor, math_ceil, math_huge = math.min, math.floor, math.ceil, math.huge
local string_format, table_sort = string.format, table.sort
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local SafeString, AssignedRole, GetField = core.SafeString, core.AssignedRole, core.GetField
local myBuffs, blessKnown, blessKeys = core.Buffs, core.BlessKnown, core.BlessKeys
local Missing, HasAny, Single, IsOn, OnCooldown = core.Missing, core.HasAny, core.Single, core.IsOn, core.OnCooldown
local cdCache, cdLeftCache = core.CdCache, core.CdLeftCache
local UnitExists, UnitName, UnitIsUnit, UnitGUID = UnitExists, UnitName, UnitIsUnit, UnitGUID
local UnitIsPVP, UnitIsPlayer, UnitIsDeadOrGhost, UnitIsConnected, UnitCanAssist =
      UnitIsPVP, UnitIsPlayer, UnitIsDeadOrGhost, UnitIsConnected, UnitCanAssist
-- Fast aura (1.14.0, Brief 2): is this incremental UNIT_AURA payload about
-- a buff BuffRadar watches? Answers from the payload itself: addedAuras
-- carry full aura data; removed/updated instance ids are resolved through
-- a per-unit cache of watched ids seen in addedAuras (a removed aura can no longer
-- be asked about), then through the client API. ANY doubt -- unreadable
-- name, unknown id, missing cache -- answers "relevant", and the caller
-- does the normal full refresh. Never answers from a guess.
---------------------------------------------------------------------------
function X.AuraRelevant(unit, added, updated, removed)
  local watch = X.watchNames
  if not watch then return true end
  local cache = X.auraIds or {}; X.auraIds = cache
  local byUnit = cache[unit]
  local function validID(id)
    return Readable(id) and type(id) == "number" and id > 0 and id < math_huge and id == math_floor(id)
  end
  local function remember(id, nm)
    if nm and watch[nm] then
      if not byUnit then byUnit = {}; cache[unit] = byUnit end
      byUnit[id] = nm
    elseif byUnit then
      byUnit[id] = nil
    end
  end
  local relevant = false
  if added then
    for _, a in ipairs(added) do
      if not Readable(a) or type(a) ~= "table" then cache[unit] = nil; return true end
      local name, id = a.name, a.auraInstanceID
      if not Readable(name) or type(name) ~= "string" or name == "" or not validID(id) then
        cache[unit] = nil
        return true
      end
      if watch[name] or (byUnit and byUnit[id]) then relevant = true end
      remember(id, name)
    end
  end
  if updated then
    for _, id in ipairs(updated) do
      if not validID(id) then cache[unit] = nil; return true end
      local nm = byUnit and byUnit[id]
      if not nm and C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID then
        local ok, d = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, id)
        if ok and Readable(d) and type(d) == "table" then
          local name = GetField(d, "name")
          if Readable(name) and type(name) == "string" and name ~= "" then
            nm = name
            remember(id, nm)
          end
        end
      end
      if not nm or watch[nm] then relevant = true end
    end
  end
  if removed then
    for _, id in ipairs(removed) do
      if not validID(id) then cache[unit] = nil; return true end
      local nm = byUnit and byUnit[id]
      if byUnit then byUnit[id] = nil end
      if not nm or watch[nm] then relevant = true end
    end
  end
  if byUnit and not next(byUnit) then cache[unit] = nil end
  return relevant
end

do
  local function ValidAuraField(value, expectedType)
    return type(value) == "nil" or (Readable(value) and type(value) == expectedType)
  end

  local function InspectAuraEvent(unit, info)
    if not Readable(info) or type(info) ~= "table" then
      if X.auraIds then X.auraIds[unit] = nil end
      return true
    end
    local full, added = info.isFullUpdate, info.addedAuras
    local removed, updated = info.removedAuraInstanceIDs, info.updatedAuraInstanceIDs
    if not ValidAuraField(full, "boolean") or not ValidAuraField(added, "table")
      or not ValidAuraField(removed, "table") or not ValidAuraField(updated, "table") then
      if X.auraIds then X.auraIds[unit] = nil end
      return true
    end
    if not full and not added and not removed and not updated then return false end
    local probe = X.auraProbe or {}; X.auraProbe = probe
    probe.seen = (probe.seen or 0) + 1
    if full then
      probe.full = (probe.full or 0) + 1
      if X.auraIds then X.auraIds[unit] = nil end
    end
    if added then probe.added = (probe.added or 0) + 1 end
    if removed then probe.removed = (probe.removed or 0) + 1 end
    if updated then probe.updated = (probe.updated or 0) + 1 end
    local optional = db and not db.liteMode and ((unit == "player" and db.worldWatch)
      or ((db.consumables or db.drinkWatch) and (unit == "player" or unit:match("^party%d+$") or unit:match("^raid%d+$"))))
    if db and db.fastAura and not full and not optional then
      if not X.AuraRelevant(unit, added, updated, removed) then
        probe.skipped = (probe.skipped or 0) + 1
        return false
      end
    elseif X.auraIds then
      X.auraIds[unit] = nil
    end
    return true
  end

  function X.AuraEventNeedsRefresh(unit, info)
    if not Readable(unit) or type(unit) ~= "string" then return true end
    if unit ~= "player" and unit ~= "target" and unit ~= "mouseover"
      and not unit:find("^party%d+$") and not unit:find("^raid%d+$")
      and not (unit:find("^nameplate%d+$")
               and X.ReadUnitBool(UnitIsPlayer, unit) == true) then return false end
    local ok, refresh = pcall(InspectAuraEvent, unit, info)
    if not ok and X.auraIds then X.auraIds[unit] = nil end
    return not ok or refresh
  end
end


-- Who is around?
---------------------------------------------------------------------------
local RAID, PARTY, PLATES = {}, {}, {}
for i = 1, 40 do RAID[i] = "raid" .. i; PLATES[i] = "nameplate" .. i end
for i = 1, 4 do PARTY[i] = "party" .. i end

local function Valid(unit, detail)
  if detail then
    local ok, flagged = pcall(UnitIsPVP, unit)
    if ok and Readable(flagged) and type(flagged) == "boolean" then detail.recipientPvP = flagged end
  end
  local function reject(reason)
    if detail then detail.rejection = reason end
    return false
  end
  if X.ReadUnitBool(UnitExists, unit) ~= true then return reject("absent") end
  if X.ReadUnitBool(UnitIsPlayer, unit) ~= true then return reject("not_player") end
  if X.ReadUnitBool(UnitIsDeadOrGhost, unit) == true then return reject("dead") end
  if X.ReadUnitBool(UnitIsConnected, unit) == false then return reject("offline") end
  local isSelf = X.IsSelf(unit)
  if isSelf == nil then return reject("identity_unknown") end
  if not isSelf and X.ReadUnitBool(UnitCanAssist, "player", unit) == false then return reject("hostile") end
  if not UnitAffectingCombat then return reject("combat_unknown") end
  local okPlayer, playerCombat = pcall(UnitAffectingCombat, "player")
  if detail and okPlayer and Readable(playerCombat) and type(playerCombat) == "boolean" then detail.playerCombat = playerCombat end
  if not okPlayer or not Readable(playerCombat) or playerCombat ~= false then
    return reject(okPlayer and Readable(playerCombat) and playerCombat == true and "player_combat" or "combat_unknown")
  end
  local okUnit, unitCombat = pcall(UnitAffectingCombat, unit)
  if detail and okUnit and Readable(unitCombat) and type(unitCombat) == "boolean" then detail.recipientCombat = unitCombat end
  if not okUnit or not Readable(unitCombat) or unitCombat ~= false then
    return reject(okUnit and Readable(unitCombat) and unitCombat == true and "recipient_combat" or "combat_unknown")
  end
  if UnitIsCharmed then
    local ok, charmed = pcall(UnitIsCharmed, unit)
    if not ok or not Readable(charmed) or charmed ~= false then return reject("charmed_or_unknown") end
  end
  if _G.UnitInPhase then
    if X.ReadUnitBool(_G.UnitInPhase, unit) == false then return reject("phase") end
  end
  if db.avoidPvP then
    local ok, flagged = pcall(UnitIsPVP, unit)
    if detail and ok and Readable(flagged) and type(flagged) == "boolean" then detail.recipientPvP = flagged end
    if not ok or not Readable(flagged) or flagged ~= false then
      local okPlayerPvP, playerFlagged = pcall(UnitIsPVP, "player")
      if detail and okPlayerPvP and Readable(playerFlagged) and type(playerFlagged) == "boolean" then detail.playerPvP = playerFlagged end
      if not okPlayerPvP or not Readable(playerFlagged) or playerFlagged ~= true then
        return reject(ok and Readable(flagged) and flagged == true and okPlayerPvP
          and Readable(playerFlagged) and playerFlagged == false and "pvp_filtered" or "pvp_unknown")
      end
    end
  end
  if detail then detail.rejection = "allowed" end
  return true, isSelf
end

-- Your buff priority (1.10.0): db.buffPrio holds buff keys in the
-- order you want them offered. The map (display name -> position) is
-- rebuilt lazily whenever the spellbook or the saved order changed.
X.prioDirty = true
function X.RebuildPrio()
  X.prioDirty = false
  X.prioIdx = {}
  if not db or not db.buffPrio then return end
  local byKey = {}
  for _, b in ipairs(myBuffs) do byKey[b.key] = b.name end
  for i, key in ipairs(db.buffPrio) do
    local nm = byKey[key]
    if nm and not X.prioIdx[nm] then X.prioIdx[nm] = i end
    if key == "BLESSINGS" then
      for name in pairs(blessKeys) do if not X.prioIdx[name] then X.prioIdx[name] = i end end
    end
  end
end

-- Entry tables are pooled and reused every refresh (no per-refresh garbage).
local entries, entryPool = {}, {}
local listedGUIDs = {}  -- show-everyone scratch: guids with a real row this scan
local nEntries = 0

local function EntryOrder(a, b)
  if a.isSelf ~= b.isSelf then return a.isSelf end
  if (a.pinned or false) ~= (b.pinned or false) then return a.pinned ~= nil end
  -- Buff locks (1.30.0): held players list right after the pinned one.
  if (a.locked or false) ~= (b.locked or false) then return a.locked ~= nil end
  if (a.rezzed or false) ~= (b.rezzed or false) then return a.rezzed ~= nil end
  if (a.mine or false) ~= (b.mine or false) then return a.mine ~= nil end
  if (a.theirs or false) ~= (b.theirs or false) then return not a.theirs end
  if (a.buddy or false) ~= (b.buddy or false) then return not a.buddy end
  if (a.handled or false) ~= (b.handled or false) then return not a.handled end
  if (a.pet or false) ~= (b.pet or false) then return not a.pet end
  -- Show-everyone (1.30.0): greyed diagnostic rows always sink to the end.
  if (a.everyone or false) ~= (b.everyone or false) then return not a.everyone end
  if a.smartTier ~= b.smartTier then return a.smartTier < b.smartTier end
  if db.sortMode == "need" and (a.prio1 or 999) ~= (b.prio1 or 999) then
    return (a.prio1 or 999) < (b.prio1 or 999)
  end
  if db.sortMode == "need" and #a.missing ~= #b.missing then return #a.missing > #b.missing end
  -- Urgent order (1.27.0): the entry whose listed buff runs out soonest
  -- is cast next; needs with no readable timer sort after timed ones.
  if db.sortMode == "urgent" and (a.remain1 or math_huge) ~= (b.remain1 or math_huge) then
    return (a.remain1 or math_huge) < (b.remain1 or math_huge)
  end
  if db.sortMode == "distance" and (a.rangeBucket or 2) ~= (b.rangeBucket or 2) then
    return (a.rangeBucket or 2) < (b.rangeBucket or 2)
  end
  if db.sortMode == "role" and (a.role or 3) ~= (b.role or 3) then
    return (a.role or 3) < (b.role or 3)
  end
  if a.group ~= b.group then return a.group end
  return a.sortName < b.sortName  -- readable name, or "" (a shown name may be protected)
end

-- Sort priority for "role" mode: you, then tanks, then group leaders, then
-- everyone else. Tanks are players with the TANK group role (retail role
-- check / dungeon finder) or the raid MAINTANK/MAINASSIST flag — never a
-- guess from class.
local function RoleOf(unit, isSelf)
  if isSelf then return 0, db.smartPriority and AssignedRole(unit) or nil end
  local assigned = AssignedRole(unit)
  if assigned == "TANK" then return 1, assigned end
  local idx = unit:match("^raid(%d+)$")
  if idx and GetRaidRosterInfo then
    local ok, _, _, _, _, _, _, _, _, _, role = pcall(GetRaidRosterInfo, tonumber(idx))
    if ok and Readable(role) and (role == "MAINTANK" or role == "MAINASSIST") then
      return 1, assigned or (role == "MAINTANK" and "TANK" or nil)
    end
  end
  if UnitIsGroupLeader then
    local ok, leader = pcall(UnitIsGroupLeader, unit)
    if ok and Readable(leader) and leader == true then return 2, assigned end
  end
  return 3, assigned
end

---------------------------------------------------------------------------
-- Ignore list. db.ignored keeps names as entered (value true -- the same
-- format as before 1.3.2); matching goes through Ignore.index, keyed by
-- Ignore.Key(): lowercase, spaces removed. "Name-Realm" ignores one player;
-- a bare "Name" (every entry saved before 1.3.2) ignores that name on any realm.
---------------------------------------------------------------------------
--   index: Ignore.Key(name) -> name as stored in db.ignored
--   realm: your own realm, filled in on first use
local Ignore = { index = {} }

function Ignore.Key(name) return (name:gsub("%s+", "")):lower() end
X.Ignore = Ignore  -- for Extras.lua (1.13.0)

-- Called after the saved settings load: builds the index and drops entries
-- that differ only in case or spacing ("bob" next to "Bob").
function Ignore.Rebuild()
  wipe(Ignore.index)
  local dupes
  for _, name in ipairs(Ignore.Sorted()) do
    local k = Ignore.Key(name)
    if Ignore.index[k] then
      dupes = dupes or {}
      dupes[#dupes + 1] = name
    else
      Ignore.index[k] = name
    end
  end
  if dupes then
    for _, name in ipairs(dupes) do db.ignored[name] = nil end
  end
end

-- Returns false when the name (in any spelling) is already on the list.
-- What a stored ignore entry may be: a plausible name or name-realm. Game
-- escape codes ("|"), control characters and the list separator never occur
-- in player names, and a stored one would render as markup in the list.
Ignore.Valid = X.Settings.ValidIgnore

function Ignore.AddMany(names)
  local add, pending = {}, {}
  local available = X.Settings.Limits.ignored - X.Settings.Count(db.ignored)
  for _, name in ipairs(names) do
    if Ignore.Valid(name) then
      local key = Ignore.Key(name)
      if not Ignore.index[key] and not pending[key] then
        if #add >= available then return nil, L["Ignore list is full. Remove entries first."] end
        pending[key] = true
        add[#add + 1] = name
      end
    end
  end
  for _, name in ipairs(add) do db.ignored[name], Ignore.index[Ignore.Key(name)] = true, name end
  return #add
end

function Ignore.Add(name)
  local n, err = Ignore.AddMany({ name })
  return n == 1, err
end

-- Removes the matching entry. Unless exact, a bare name also removes that
-- name's Name-Realm entries, so "/br unignore Bob" clears Bob on every realm.
-- Returns the removed names as they were stored.
function Ignore.Remove(name, exact)
  local k, removed = Ignore.Key(name), {}
  if Ignore.index[k] then removed[1] = Ignore.index[k] end
  if not exact and not k:find("-", 1, true) then
    local prefix = k .. "-"
    for key, stored in pairs(Ignore.index) do
      if key:sub(1, #prefix) == prefix then removed[#removed + 1] = stored end
    end
  end
  for _, stored in ipairs(removed) do
    db.ignored[stored] = nil
    Ignore.index[Ignore.Key(stored)] = nil
  end
  return removed
end

-- "Name-Realm" (your own realm filled in) and the bare name; nil when unreadable.
function Ignore.UnitNames(unit)
  local name, realm
  if UnitFullName then
    local ok, n, r = pcall(UnitFullName, unit)
    if ok then name, realm = SafeString(n), SafeString(r) end
  end
  if not name then
    local ok, n = pcall(UnitName, unit)
    name = ok and SafeString(n) or nil
  end
  if not name then return nil, nil end
  if not realm or realm == "" then
    if not Ignore.realm and GetNormalizedRealmName then
      local ok, r = pcall(GetNormalizedRealmName)
      Ignore.realm = ok and SafeString(r) or nil
    end
    realm = Ignore.realm
  end
  return realm and realm ~= "" and (name .. "-" .. realm) or name, name
end

-- Your own "Name-Realm", for per-character settings.
function X.CharKey()
  local full = Ignore.UnitNames("player")
  return full
end

function Ignore.Has(full, short)
  if full and Ignore.index[Ignore.Key(full)] then return true end
  return short ~= nil and Ignore.index[Ignore.Key(short)] ~= nil
end

function Ignore.ByKey(a, b) return Ignore.Key(a) < Ignore.Key(b) end
-- Ignored names as stored, sorted alphabetically (case-insensitive).
function Ignore.Sorted()
  local names = {}
  for name in pairs(db.ignored) do names[#names + 1] = name end
  table_sort(names, Ignore.ByKey)
  return names
end

-- Session-only ignore (1.4.0): same keying as the saved list, never persisted.
function X.SessionHas(full, short)
  if full and X.session[Ignore.Key(full)] then return true end
  return short ~= nil and X.session[Ignore.Key(short)] ~= nil
end

-- Assist on a row (1.30.0): the game's own /assist on that player. A
-- targeting convenience only -- BuffRadar never casts; you still make
-- every cast. Out-of-range or gone targets simply do nothing.
function X.AssistEntry(e)
  if not e or not e.unit or not X.UnitPresent(e.unit) then return end
  local ok = pcall(_G.AssistUnit or _G.TargetUnit, e.unit)
  if ok then
    Print(string.format(L["Assisting %s."], e.sortName ~= "" and e.sortName or e.name or e.unit))
  end
end

-- Buff locks (1.30.0): db.buffLocks maps Ignore.Key("Name-Realm") ->
-- { [BUFF_KEY] = true }. Persisted per player, so a feared-away Fear Ward
-- or an assigned blessing stays on the list until you release it with
-- /br unhold. Read-only during scans; only /br hold and /br unhold write.
function X.BuffLocksFor(full, nm)
  local all = db and db.buffLocks
  if not all or not next(all) then return nil end
  local hit = (full and full ~= "" and all[Ignore.Key(full)])
    or (nm and nm ~= "" and all[Ignore.Key(nm)]) or nil
  if hit and next(hit) then return hit end
  return nil
end

function X.BuffLockNames(who)
  local all = db and db.buffLocks
  if not all or not next(all) then return nil end
  local hit = all[Ignore.Key(who or "")]
  return hit and next(hit) and hit or nil
end

local function ObserveSingleHolder(unit, isSelf)
  if isSelf then return end
  local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
  if not lookup then return end
  for _, buff in ipairs(myBuffs) do
    if buff.single and not Single.holder[buff.key] then
      local aura = X.QueryNamedAura(lookup, unit, buff.name, "HELPFUL|PLAYER")
      if aura then Single.holder[buff.key], Single.spell[buff.key] = unit, buff.name end
    end
  end
end

local function Consider(unit, isGroup)
  local valid, isSelf = Valid(unit)
  if not valid then return end
  -- The GUID is a table key (seen[], the listed sets) and gets compared; a
  -- protected one can't be either, so that unit is skipped.
  local guid = X.UnitGUIDOf(unit)
  if not guid or seen[guid] then return end
  -- A hidden row still owns its single-target buff, so observe it before
  -- ignore, retry and role filters can exclude its recipient.
  ObserveSingleHolder(unit, isSelf)
  local blockedUntil = X.failedTargets[guid]
  if blockedUntil then
    if blockedUntil > GetTime() then scanCtl.deadline.Add(blockedUntil - GetTime()); return end
    X.failedTargets[guid] = nil
  end
  local full, nm = Ignore.UnitNames(unit)
  if next(Ignore.index) and Ignore.Has(full, nm) then return end  -- on the ignore list
  if next(X.session) and X.SessionHas(full, nm) then return end  -- session-only ignore
  if X.applyFilter and isGroup and db.roleFilter ~= "ALL"
     and _G.UnitGroupRolesAssigned  -- clients without assigned roles: no filtering
     and not isSelf
     and AssignedRole(unit) ~= db.roleFilter then return end  -- role filter (window only)
  seen[guid] = true
  -- Healer drinking (1.8.0, Forever): anyone in the group with a Drink
  -- aura is marked; healing classes also feed the coverage line count.
  X.scanUnit = nil
  if isGroup and X.ScanConsumables(unit) then
    X.drinkSet[guid] = true
    local dclass = X.UnitClassToken(unit)
    if dclass == "PRIEST" or dclass == "PALADIN" or dclass == "SHAMAN"
       or dclass == "DRUID" then
      X.drinkHealers = (X.drinkHealers or 0) + 1
    end
  end
  local slot = nEntries + 1
  local e = entries[slot]
  if not e then
    local p = #entryPool
    if p > 0 then e = entryPool[p]; entryPool[p] = nil else e = { missing = {}, allMissing = {} } end
    entries[slot] = e
  end
  if not e.allMissing then e.allMissing = {} end
  local allN = Missing(unit, e.allMissing, isGroup, isSelf)
  local auraUnknown = X.auraUnknown
  if auraUnknown then X.scanHasUnknownBuffs = true end
  if allN > 0 or X.auraNeedsBuff then X.scanHasMissingBuffs = true end
  e.remain1, e.expiringSpell = X.remainTmp, e.allMissing[1]
  local expired, fallExpired
  if isGroup then expired, fallExpired = X.RecordMissing(guid, unit, e.allMissing, auraUnknown) end
  if expired then X.expiredAt[guid] = GetTime() end
  if fallExpired and db.fallSound and X.afterCombatScan then X.fallPending = true end
  local queue = e.allMissing
  if X.subgroupDuties and next(X.subgroupDuties) and InRaid() then
    e.subgroupMissing = e.subgroupMissing or {}
    queue = X.FilterSubgroupDuties(unit, isGroup, e.allMissing, e.subgroupMissing)
  end
  local n, approximate = X.FilterInRange(unit, queue, e.missing, isSelf)
  if #queue > 0 and n == 0 and (db.rangeWatch or db.showEveryone) then X.farNow[guid] = nm or true end
  -- Buff locks (1.30.0): a player held as "always missing <buff>" stays on
  -- the list even when they have the buff. Strictly advisory -- the lock
  -- only changes what the list says, never what gets cast.
  local locks = (isGroup and not isSelf and X.BuffLocksFor)
    and X.BuffLocksFor(full, nm) or nil
  if locks and next(locks) then
    for _, b in ipairs(myBuffs) do
      if locks[b.key] then
        local present
        for i = 1, #e.missing do if e.missing[i] == b.name then present = true break end end
        if not present then e.missing[#e.missing + 1] = b.name end
      end
    end
  end
  if n == 0 and not (locks and next(locks)) then return end
  local class = X.UnitClassToken(unit)
  e.unit, e.guid, e.name, e.class, e.group = unit, guid, nm or unit, class, isGroup
  e.fullName, e.sortName = full, nm or ""
  e.isSelf = isSelf
  e.rangeBucket = 0
  e.approximateRange = approximate
  e.marker = X.ReadRaidMarker(unit)
  local ea = X.expiredAt[guid]
  e.expired = isGroup and not auraUnknown and (expired or (ea and GetTime() - ea < 10)) or nil
  nEntries = slot
  local rz = X.rezAt[guid]
  e.rezzed = (rz and GetTime() - rz < 60) or nil
  local br = (full and X.buffedMe[full]) or (nm and X.buffedMe[nm]) or nil
  e.buffedYou = (br and GetTime() - br.t <= 120) or nil
  e.groupCast = false
  e.role, e.groupRole = RoleOf(unit, isSelf)
  e.pet = nil
  e.everyone = nil  -- pooled entries may carry a show-everyone mark (1.30.0)
end

-- Show everyone (1.30.0, opt-in diagnostic): dead, offline and out-of-range
-- group members get a greyed, not-castable row instead of silently missing
-- from the list. The rows carry no missing buffs and no cast binding --
-- they answer "where is everyone?", nothing more.
local function GreyedConsider(unit, listed)
  local guid = X.UnitGUIDOf(unit)
  if not guid or (listed and listed[guid]) then return end
  local isSelf = X.IsSelf(unit)
  if isSelf == nil then return end
  local full, nm = Ignore.UnitNames(unit)
  if next(Ignore.index) and Ignore.Has(full, nm) then return end
  if next(X.session) and X.SessionHas(full, nm) then return end
  local reason
  if X.ReadUnitBool(UnitIsConnected, unit) == false then reason = "offline"
  elseif X.ReadUnitBool(UnitIsDeadOrGhost, unit) == true then reason = "dead"
  elseif X.farNow[guid] then reason = "far"
  else return end
  local slot = nEntries + 1
  local e = entries[slot]
  if not e then
    local p = #entryPool
    if p > 0 then e = entryPool[p]; entryPool[p] = nil else e = { missing = {}, allMissing = {} } end
    entries[slot] = e
  end
  wipe(e.missing)
  wipe(e.allMissing)
  local class = X.UnitClassToken(unit)
  e.unit, e.guid, e.name, e.class, e.group = unit, guid, nm or unit, class, isGroup
  e.fullName, e.sortName = full, nm or ""
  e.isSelf = isSelf
  e.everyone = reason
  e.rangeBucket = 0
  e.approximateRange = nil
  e.marker = nil
  e.expired, e.rezzed, e.buffedYou = nil, nil, nil
  e.groupCast = false
  e.role, e.groupRole = nil, nil
  e.pet = nil
  e.remain1, e.expiringSpell = nil, nil
  nEntries = slot
end

-- What a pet still needs (1.8.0): only the buffs whose definitions say
-- they land on pets (Fortitude, Mark of the Wild, Arcane Intellect).
-- Pets have no class list to check against, and they never feed the
-- coverage tallies -- this writes only the entry's missing list.
function X.PetMissing(unit, out)
  wipe(out)
  X.scanUnit = nil
  local n = 0
  for i = 1, #myBuffs do
    local b = myBuffs[i]
    if b.pets and not b.self and IsOn(b.key, b.default) and X.ContextOK(b.key)
       and not OnCooldown(b.name) then
      local thr = (db.rebuffPer and db.rebuffPer[b.key]) or db.rebuff
      local has, left = HasAny(unit, b.names, thr, scanCtl.horizon)
      if scanCtl.horizon and has ~= nil and left then scanCtl.deadline.Add(left); scanCtl.deadline.Add(left - thr) end
      if has == false then
        n = n + 1
        out[n] = b.name
      end
    end
  end
  return n
end

-- A group pet joins the list as its own row (1.8.0): the row targets the
-- pet unit, shows the pet's name and portrait, and sorts just after the
-- players. Pooled-entry hygiene mirrors Consider, plus pet=true.
function X.ConsiderPet(petUnit, ownerUnit)
  if not X.UnitPresent(petUnit) then return end
  if X.ReadUnitBool(UnitIsDeadOrGhost, petUnit) == true then return end
  if X.ReadUnitBool(UnitCanAssist, "player", petUnit) == false then return end
  local isSelf = X.IsSelf(petUnit)
  if isSelf == nil then return end
  local guid = X.UnitGUIDOf(petUnit)
  if not guid or seen[guid] then return end
  seen[guid] = true
  local pname = X.UnitNameOf(petUnit)
  if not pname then return end
  local slot = nEntries + 1
  local e = entries[slot]
  if not e then
    local p = #entryPool
    if p > 0 then e = entryPool[p]; entryPool[p] = nil else e = { missing = {}, allMissing = {} } end
    entries[slot] = e
  end
  if not e.allMissing then e.allMissing = {} end
  local allN = X.PetMissing(petUnit, e.allMissing)
  if allN == 0 then return end
  local queue = e.allMissing
  if X.subgroupDuties and next(X.subgroupDuties) and InRaid() then
    e.subgroupMissing = e.subgroupMissing or {}
    queue = X.FilterSubgroupDuties(ownerUnit, true, e.allMissing, e.subgroupMissing)
  end
  local n, approximate = X.FilterInRange(petUnit, queue, e.missing, isSelf)
  if n == 0 then return end
  nEntries = slot
  local oclass = X.UnitClassToken(ownerUnit)
  e.unit, e.guid, e.name = petUnit, guid, pname
  e.sortName = (X.UnitNameOf(ownerUnit) or "") .. " " .. pname
  e.fullName = nil
  e.class = SafeString(oclass)
  e.group, e.isSelf, e.pet = true, false, true
  e.rangeBucket = 0
  e.approximateRange = approximate
  e.marker = X.ReadRaidMarker(petUnit)
  e.remain1, e.expiringSpell, e.groupRole = nil, nil, nil
  e.expired, e.rezzed, e.buffedYou = nil, nil, nil
  e.groupCast = false
  e.role = 3
end

-- Last-scan diagnostics for /br debug: how many nameplate units the client
-- handed us on the latest pass, and how many of them were players.

local function MissingOrder(entry, spell)
  local manual = X.prioIdx and X.prioIdx[spell] or 999
  local tier = db.smartPriority and X.Intel.Tier(entry, X.KeyOfName(spell), blessKeys[spell]) or 3
  return tier * 1000 + manual
end

local function OrderMissing(entry)
  local m = entry.missing
  if db.smartPriority or (X.prioIdx and next(X.prioIdx)) then
    for i = 2, #m do
      local v, order = m[i], MissingOrder(entry, m[i])
      local j = i - 1
      while j >= 1 and MissingOrder(entry, m[j]) > order do
        m[j + 1] = m[j]
        j = j - 1
      end
      m[j + 1] = v
    end
  end
  entry.smartTier = math_floor(MissingOrder(entry, m[1]) / 1000)
  entry.prio1 = X.prioIdx and X.prioIdx[m[1]] or nil
  if entry.expiringSpell ~= m[1] then entry.remain1 = nil end
end

do
  local committed={group={generation=0,buffs={},members={},incomplete=true},self={generation=0,buffs={},members={},incomplete=true}}
  local pending
  local function Clone(value)
    if type(value)~="table" then return value end
    local out={};for k,v in pairs(value) do out[k]=Clone(v) end;return out
  end
  local function Build(scope)
    local selfOnly=scope=="self"
    local result={buffs={},members={},incomplete=false,overflow=false}
    local definitions={}
    for _,b in ipairs(myBuffs) do definitions[#definitions+1]={key=b.key,name=b.name,spellID=b.id} end
    if next(blessKnown) then definitions[#definitions+1]={key="BLESSINGS",name=L["Blessings"]} end
    table_sort(definitions,function(a,b) return a.key<b.key end)
    local maxBuffs=selfOnly and 16 or 24
    local admitted={}
    for i,b in ipairs(definitions) do
      if i>maxBuffs then result.overflow,result.incomplete=true,true;break end
      result.buffs[#result.buffs+1]=b;admitted[b.key]=true
    end
    local knownGUIDs={}
    local function Member(unit)
      if X.ReadUnitBool(UnitExists,unit)~=true then return end
      local guid=X.UnitGUIDOf(unit)
      if not guid then result.incomplete=true;return end
      if knownGUIDs[guid] then return end
      if #result.members>=40 then result.overflow,result.incomplete=true,true;return end
      knownGUIDs[guid]=true
      local full,name=Ignore.UnitNames(unit)
      local subgroup=InRaid() and X.RaidSubgroup(tonumber(unit:match("^raid(%d+)$"))) or 1
      local row={guid=guid,unit=unit,label=full or name or unit,subgroup=subgroup or 0,cells={}}
      for _,b in ipairs(result.buffs) do row.cells[b.key]={state="unknown"} end
      result.members[#result.members+1]=row
      local observable=X.ReadUnitBool(UnitIsConnected,unit)==true and X.ReadUnitBool(UnitIsDeadOrGhost,unit)==false
      if UnitInPhase and X.ReadUnitBool(UnitInPhase,unit)~=true then observable=false end
      local isSelf=X.ReadUnitBool(UnitIsUnit,unit,"player")
      if isSelf==nil then result.incomplete=true;return end
      Missing(unit,{},true,isSelf,"evidence",{selfOnly=selfOnly,observable=observable,record=function(key,eligible,has,left)
        if not admitted[key] then return end
        local state=not eligible and "not-applicable" or has==true and "confirmed" or has==false and "missing" or "unknown"
        local cell={state=state};row.cells[key]=cell
        if state=="unknown" then result.incomplete=true end
        if state=="confirmed" and X.Readable(left) and type(left)=="number" and left==left and left>=0 and left<math.huge then
          local now=X.ReadUnitNumber(GetTime);if now and now>=0 then cell.expiresAt=now+left end
        end
      end})
    end
    if selfOnly then Member("player")
    else
      local list=InRaid() and RAID or PARTY
      for i=1,#list do Member(list[i]) end
      Member("player")
      local expected=X.ReadUnitNumber(GetNumGroupMembers)
      if expected and expected>0 and #result.members~=expected then result.incomplete=true end
    end
    return result
  end
  function X.BeginCoverageEvidence()
    pending={}
    if db.matrixView then pending.group=Build("group") end
    if db.selfStatusStrip then pending.self=Build("self") end
  end
  function X.CommitCoverageEvidence(generation,at)
    for _,scope in ipairs({"group","self"}) do
      local value=pending and pending[scope]
      if value then value.generation,value.observedAt=generation,at;committed[scope]=value
      elseif not (scope=="group" and db.matrixView or scope=="self" and db.selfStatusStrip) then
        committed[scope]={generation=generation,observedAt=at,buffs={},members={},incomplete=true}
      end
    end
    pending=nil
  end
  function X.CoverageEvidence(scope)
    local result=Clone(committed[scope=="self" and "self" or "group"])
    result.freshness=X.Status.Freshness();return result
  end
end

-- The buddy split hashes a GUID by its byte sum. The sum never changes for
-- a GUID, so cache it across scans instead of re-adding every byte on every
-- scan; the cache is bounded and simply resets when full.
local guidHash, guidHashCount = {}, 0
local function GuidByteSum(guid)
  local s = guidHash[guid]
  if s == nil then
    s = 0
    for j = 1, #guid do s = s + guid:byte(j) end
    if guidHashCount >= 512 then wipe(guidHash); guidHashCount = 0 end
    guidHash[guid] = s
    guidHashCount = guidHashCount + 1
  end
  return s
end

local function CollectEntries()
  X.Status.Attempt()
  X.BeginCoverageEvidence()
  local nowT = GetTime()
  scanCtl.deadline.candidate = nil
  scanCtl.horizon = X.Intel.BeginScan()
  local preparation = X.Intel.PreparationDeadline()
  if preparation then scanCtl.deadline.Add(preparation - nowT) end
  for guid, untilTime in pairs(X.failedTargets) do
    if untilTime <= nowT then X.failedTargets[guid] = nil end
  end
  wipe(seen)
  wipe(cdCache)
  wipe(cdLeftCache)
  wipe(Single.holder)
  wipe(X.tally)
  wipe(X.consTally)
  wipe(X.expiryTally)
  wipe(X.drinkSet)
  X.drinkHealers = 0
  X.tallyUnits, X.tallyMissingUnits, X.tallyUnknownUnits = 0, 0, 0
  X.scanHasUnknownBuffs, X.scanHasMissingBuffs, X.scanNameFiltered = false, false, false
  X.rangeSilent = false
  X.ResetMissingScan()
  X.fallPending = nil
  nEntries = 0
  X.platesSeen, X.playersSeen = 0, 0
  -- Buffed-you records age out after two minutes.
  if next(X.buffedMe) then
    for who, record in pairs(X.buffedMe) do
      if nowT - record.t > 120 then X.buffedMe[who] = nil end
    end
  end
  if X.TrackBuffedMe then X.TrackBuffedMe() end
  local list = InRaid() and RAID or PARTY
  X.TrackDeaths(list)
  for i = 1, #list do Consider(list[i], true) end
  Consider("player", true)
  -- Group pets (1.8.0): your pet and your group members' pets, as rows.
  if db.pets and not db.liteMode then
    X.ConsiderPet("pet", "player")
    if InRaid() then
      for i = 1, 40 do X.ConsiderPet("raidpet" .. i, RAID[i]) end
    else
      for i = 1, 4 do X.ConsiderPet("partypet" .. i, PARTY[i]) end
    end
  end
  Consider("target", false)
  Consider("mouseover", false)
  for i = 1, #PLATES do
    local u = PLATES[i]
    if X.ReadUnitBool(UnitExists, u) == true then
      X.platesSeen = X.platesSeen + 1
      if X.ReadUnitBool(UnitIsPlayer, u) == true then X.playersSeen = X.playersSeen + 1 end
      Consider(u, false)
    end
  end
  if X.UpdateNearbyScanCount then X.UpdateNearbyScanCount() end
  -- Name finder (1.8.0): with a search text set, the window lists only
  -- matching names. Reports (announce, digests) turn it off together with
  -- the role filter, so their counts stay honest.
  if X.applyFilter and X.search and X.search ~= "" then
    local keep, drop = Single.keep, Single.drop
    wipe(keep); wipe(drop)
    for i = 1, nEntries do
      local e = entries[i]
      if (e.sortName or ""):lower():find(X.search, 1, true) then
        keep[#keep + 1] = e
      else
        drop[#drop + 1] = e
      end
    end
    for i = 1, #keep do entries[i] = keep[i] end
    for i = 1, #drop do entries[#keep + i] = drop[i] end
    X.scanNameFiltered = #drop > 0
    nEntries = #keep
  end
  -- Single-target buffs whose holder was found: only the holder's row may
  -- still offer it (when it's about to run out). Rows left with nothing to
  -- cast drop off; every entry object stays in entries[] exactly once, the
  -- dropped ones after nEntries, so the tail loop below pools them.
  if next(Single.holder) then
    local keep, drop = Single.keep, Single.drop
    wipe(keep); wipe(drop)
    -- Flatten the holder map once per scan into pooled {unit, spell} pairs,
    -- then strip each row's missing list with one in-place compaction pass
    -- instead of a table.remove scan per holder per row.
    local strip, nStrip = Single.strip, 0
    for key, holderUnit in pairs(Single.holder) do
      local spell = Single.spell[key]
      if spell then
        nStrip = nStrip + 1
        local s = strip[nStrip]
        if s then s.unit, s.spell = holderUnit, spell
        else strip[nStrip] = { unit = holderUnit, spell = spell } end
      end
    end
    for i = 1, nEntries do
      local e = entries[i]
      local m = e.missing
      local n = #m
      if n > 0 and nStrip > 0 then
        local w = 0
        for j = 1, n do
          local spell = m[j]
          local stripIt = false
          for k = 1, nStrip do
            if strip[k].spell == spell and strip[k].unit ~= e.unit then stripIt = true break end
          end
          if not stripIt then w = w + 1; m[w] = spell end
        end
        for j = n, w + 1, -1 do m[j] = nil end
      end
      if e.missing[1] then keep[#keep + 1] = e else drop[#drop + 1] = e end
    end
    for i = 1, #keep do entries[i] = keep[i] end
    for i = 1, #drop do entries[#keep + i] = drop[i] end
    nEntries = #keep
  end
  for i = #entries, nEntries + 1, -1 do  -- return the unused tail to the pool
    entryPool[#entryPool + 1] = entries[i]
    entries[i] = nil
  end
  -- Show everyone (1.30.0): the greyed pass runs after the real scan, so it
  -- only ever adds players the scan itself had to drop.
  if db.showEveryone and not db.liteMode then
    wipe(listedGUIDs)
    for i = 1, nEntries do listedGUIDs[entries[i].guid] = true end
    for i = 1, #list do GreyedConsider(list[i], listedGUIDs) end
  end
  if X.prioDirty then X.RebuildPrio() end
  -- Set the primary spell before classifying casts handled by another
  -- player, assignments, and duration tags. All consume that same offer.
  for i = 1, nEntries do OrderMissing(entries[i]) end
  -- Coordination marks (1.5.0): a player another BuffRadar user just buffed
  -- sinks in the order (see EntryOrder) and shows a tag; a player who asked
  -- for a buff in chat is tagged while the request is fresh.
  for i = 1, nEntries do
    local e = entries[i]
    local h = X.handled[e.guid]
    e.handled = (h and nowT - h.t < 5 and h.key == X.KeyOfName(e.missing[1])) or nil
    local ak = X.asked[e.guid]
    e.asked = (ak and nowT - ak < 120) or nil
    e.drinking = X.drinkSet[e.guid] or nil
    -- Buff locks (1.30.0): mark rows kept on the list by /br hold.
    e.locked, e.lockList = nil, nil
    if not e.isSelf and not e.pet and e.fullName and not e.everyone then
      local ls = X.BuffLocksFor(e.fullName, e.sortName)
      if ls then
        e.locked = true
        local ln
        for _, b in ipairs(myBuffs) do
          if ls[b.key] then ln = ln or {}; ln[#ln + 1] = b.name end
        end
        e.lockList = ln
      end
    end
    -- Repeat-offender history (1.8.0): remember who was seen unbuffed
    -- this group session; the count lands when the group ends.
    if e.group and not e.isSelf and not e.pet and e.fullName and not e.everyone then X.TrackOffender(e.guid, e.fullName) end
    e.queued = nil  -- set after the sort, on the new top row only
    e.weapon = nil  -- set below, on your own row only (pooled entries)
  end
  -- Weapon watch (1.7.0): your own row carries the reminder tag.
  if db.weaponWatch and not db.liteMode and X.WeaponEnchantMissing() then
    for i = 1, nEntries do
      if entries[i].isSelf then entries[i].weapon = true end
    end
  end
  for guid, h in pairs(X.handled) do if nowT - h.t > 60 then X.handled[guid] = nil end end
  for key, p in pairs(X.peers) do if nowT - p.t >= 90 then X.peers[key] = nil end end
  for name, exp in pairs(X.cover) do if exp <= nowT then X.cover[name] = nil end end
  for guid, t in pairs(X.asked) do if nowT - t > 180 then X.asked[guid] = nil end end
  -- Assignments + buddy split (1.6.0): your assigned buffs float, buffs
  -- assigned to someone else sink; with buddy split on, the entries are
  -- shared between the BuffRadar users present by a stable hash of the
  -- player GUID, so every user works their own share of the list.
  local meFull = Ignore.UnitNames("player")
  local myKey = meFull and Ignore.Key(meFull)
  local users, myIdx = nil, 0
  if db and db.buddySplit and InGroup() and myKey then
    local keys = { myKey }
    for k, p in pairs(X.peers) do
      -- A covered (dead/AFK) buddy leaves the rotation: their share is
      -- redistributed among the users who are actually here (1.7.0).
      local away = false
      for cname, exp in pairs(X.cover) do
        if exp > nowT and X.SameUser(p.name, cname) then away = true break end
      end
      if nowT - p.t < 90 and k ~= myKey and not away then
        keys[#keys + 1] = k
      end
    end
    if #keys >= 2 then
      table_sort(keys)
      users = keys
      for i, k in ipairs(keys) do if k == myKey then myIdx = i break end end
    end
  end
  for i = 1, nEntries do
    local e = entries[i]
    local k = X.KeyOfName(e.missing[1])
    local who = k and (X.assign[k] or X.CoordinatedHolder(k))
    -- Holder identity goes through SameUser: assignments carry the
    -- name as typed (often short), my identity is the full name.
    -- An assignment held by a covered (dead/AFK) user counts as mine:
    -- that's the handoff doing its job (1.7.0).
    e.mine = nil
    if who then
      if meFull and X.SameUser(who, meFull) then
        e.mine = true
      else
        for cname, exp in pairs(X.cover) do
          if exp > nowT and X.SameUser(who, cname) then e.mine = true break end
        end
      end
    end
    e.theirs = (who and not e.mine) or nil
    -- Pin (1.7.0): one named player floats above every sort.
    e.pinned = (db and db.pinned ~= ""
      and X.SameUser(db.pinned, e.fullName or "")) or nil
    e.buddy = nil
    if users and not e.isSelf and not e.rezzed then
      if GuidByteSum(e.guid) % #users ~= myIdx - 1 then e.buddy = true end
    end
  end
  if nEntries > 1 then table_sort(entries, EntryOrder) end
  -- Cast queue highlight (1.6.0): right after one of your casts lands, the
  -- new top row is where the next cast should go.
  if nEntries > 0 and db and db.queueTag and nowT - (X.queueAt or 0) < 3 then
    entries[1].queued = true
  end
  scanCtl.horizon = nil
  return nEntries
end

-- Spell name -> buff key, rebuilt when the spellbook changes. Used to tell
-- "this buff vanished" (expired / dispelled / death) from "never had it".
function X.KeyOfName(name)
  if X.nameKeyStamp ~= bookState.bookCount then
    X.nameKeyStamp = bookState.bookCount
    X.nameKey = {}
    for _, b in ipairs(myBuffs) do X.nameKey[b.name] = b.key end
    for _, b in pairs(blessKnown) do X.nameKey[b.name] = "BLESSINGS" end
  end
  return X.nameKey[name]
end

X.ext = {}   -- extra slash commands, registered by Extras.lua: name -> function(rest)

-- Per-spec profiles (retail-style specialization API only; clients without
-- it simply never swap). Only the buff toggles and rebuff timings are
-- per-spec -- the rest of the settings are about the window, not the spec.
function X.SpecKey()
  if not _G.GetSpecialization then return nil end
  local ok, idx = pcall(_G.GetSpecialization)
  if ok and Readable(idx) and type(idx) == "number" and idx >= 1 and idx <= 4 and idx == math_floor(idx) then return "s" .. idx end
  return nil
end


function X.SpecSwap()
  local key = X.SpecKey()
  if not key or X.spec == key then return end
  if X.spec then
    local p = db.specProfiles[X.spec] or {}
    p.enabled, p.rebuffPer = db.enabled, db.rebuffPer
    db.specProfiles[X.spec] = p
  end
  if db.scalePerSpec then
    if X.spec then db.specScales[X.spec] = db.scale end
    local sc = db.specScales[key]
    if sc and sc ~= db.scale then
      db.scale = sc
      if X.ApplyGeometry then X.ApplyGeometry() end
    end
  end
  X.spec = key
  local p = db.specProfiles[key]
  if p then
    db.enabled = p.enabled or {}
    db.rebuffPer = p.rebuffPer or {}
  else
    -- First visit to this spec: it inherits a copy of the current toggles,
    -- so later edits here can't leak into the previous spec's profile.
    local e, r = {}, {}
    for k, v in pairs(db.enabled) do e[k] = v end
    for k, v in pairs(db.rebuffPer) do r[k] = v end
    db.enabled, db.rebuffPer = e, r
  end
end

-- Raid tokens already include the player. In a party, scan the player once
-- before the party tokens. An unreadable occupied slot is unknown, not absent.
function X.ForReportRoster(visit, limit)
  local raid = InRaid()
  local roster = raid and RAID or PARTY
  for i = raid and 1 or 0, limit and math_min(limit, #roster) or #roster do
    local unit = roster[i] or "player"
    local exists = X.ReadUnitBool(UnitExists, unit)
    if exists ~= false then visit(unit, exists) end
  end
end

function X.ReadyIdentity(unit)
  local ok, guid = pcall(UnitGUID, unit)
  local full, name = Ignore.UnitNames(unit)
  return ok and SafeString(guid) or nil, full, name
end

function X.RaidSubgroup(index)
  if not index or not GetRaidRosterInfo then return nil end
  local ok, _, _, subgroup = pcall(GetRaidRosterInfo, index)
  if ok and Readable(subgroup) and type(subgroup) == "number"
    and subgroup >= 1 and subgroup <= 8 and subgroup == math_floor(subgroup) then return subgroup end
end

function X.RaidCoverage()
  if not CLASSIC_FEATURES or not db or InCombatLockdown() or X.PlayerSuspended() then return nil end
  local raid = InRaid()
  local report = { raid = raid, incomplete = false, groups = {}, grouped = InGroup() }
  if not report.grouped then return report end
  local count, seenGUIDs, groups = 0, {}, {}
  local size = X.ReadUnitNumber(GetNumGroupMembers)
  X.ForReportRoster(function(unit, exists)
    if not exists then report.incomplete = true; return end
    local guid, full, short = X.ReadyIdentity(unit)
    if not guid or guid == "" or seenGUIDs[guid] then report.incomplete = true; return end
    seenGUIDs[guid], count = true, count + 1
    local isSelf = X.IsSelf(unit)
    if not full or full == "" or isSelf == nil then report.incomplete = true; return end
    if Ignore.Has(full, short) or X.SessionHas(full, short) then return end
    local subgroup = 1
    if raid then
      subgroup = X.RaidSubgroup(tonumber(unit:match("^raid(%d+)$"))) or 0
      if subgroup == 0 then report.incomplete = true end
    end
    local group = groups[subgroup]
    if not group then group = {}; groups[subgroup] = group end
    local memberStatus = {}
    local observable = X.ReadUnitBool(UnitIsDeadOrGhost, unit) == false
      and X.ReadUnitBool(UnitIsConnected, unit) == true
    if _G.UnitInPhase and X.ReadUnitBool(_G.UnitInPhase, unit) ~= true then observable = false end
    local _, unknown = Missing(unit, {}, true, isSelf, "raidCoverage", {
      observable = observable,
      record = function(spell, has)
        local rank = has == true and 3 or has == nil and 2 or 1
        if rank > (memberStatus[spell] or 0) then memberStatus[spell] = rank end
      end,
    })
    if unknown then report.incomplete = true end
    for spell, rank in pairs(memberStatus) do
      local row = group[spell]
      if not row then row = { name = spell, confirmed = 0, missing = {}, unknown = {} }; group[spell] = row end
      if rank == 3 then row.confirmed = row.confirmed + 1
      elseif rank == 2 then row.unknown[#row.unknown + 1] = full
      else row.missing[#row.missing + 1] = full end
    end
  end)
  X.scanUnit = nil
  if count ~= size then report.incomplete = true end
  for offset = 1, 9 do
    local subgroup = offset % 9
    local group = groups[subgroup]
    if group and next(group) then
      local buffs = {}
      for _, buff in pairs(group) do
        table_sort(buff.missing)
        table_sort(buff.unknown)
        buffs[#buffs + 1] = buff
      end
      table_sort(buffs, function(a, b) return a.name < b.name end)
      report.groups[#report.groups + 1] = { id = subgroup, buffs = buffs }
    end
  end
  return report
end

do
  local function MemberGUID(unit)
    local ok, guid = pcall(UnitGUID, unit)
    if ok and type(guid) == "string" and Readable(guid) and guid ~= "" then return guid end
  end

  function X.GetAssignmentRoleOverride(unit)
    if not X.assignmentRoleOverrides or not next(X.assignmentRoleOverrides) then return nil end
    local guid = MemberGUID(unit)
    return guid and X.assignmentRoleOverrides[guid]
  end

  function X.SetAssignmentRole(unit, guid, role)
    if not X.AssignmentEnabled() or InCombatLockdown() or X.PlayerSuspended() or not InGroup()
      or not Readable(unit) or type(unit) ~= "string"
      or not Readable(guid) or type(guid) ~= "string" or guid == ""
      or (type(role) ~= "nil" and (not Readable(role)
        or (role ~= "TANK" and role ~= "HEALER" and role ~= "DAMAGER"))) then
      return false
    end
    local matched = false
    X.ForReportRoster(function(member, exists)
      if exists and member == unit and X.IsSelf(member) == false
        and MemberGUID(member) == guid and (role == nil or not AssignedRole(member)) then
        matched = true
      end
    end)
    if not matched then return false end
    X.assignmentRoleOverrides = X.assignmentRoleOverrides or {}
    X.assignmentRoleOverrides[guid] = role
    X.assignmentGroupConflicts = nil
    return true
  end

  function X.PruneAssignmentRoleOverrides()
    if not X.assignmentRoleOverrides or not next(X.assignmentRoleOverrides) then return end
    local size = X.ReadUnitNumber(GetNumGroupMembers)
    if not size or size <= 0 then return end  -- GROUP_LEFT clears the entire session
    local limit = math_floor(size) - (InRaid() and 0 or 1)
    local rosterGUIDs, count, incomplete = {}, 0, false
    X.ForReportRoster(function(member, exists)
      local guid = exists and MemberGUID(member)
      if guid and not rosterGUIDs[guid] then
        rosterGUIDs[guid], count = true, count + 1
      else
        incomplete = true
      end
    end, limit)
    if incomplete or count ~= size then return end
    for guid in pairs(X.assignmentRoleOverrides) do
      if not rosterGUIDs[guid] then X.assignmentRoleOverrides[guid] = nil end
    end
  end

  function X.AssignmentRoleEditorState(unit, exists)
    if not exists or not X.AssignmentEnabled() or X.IsSelf(unit) ~= false then return end
    local guid = MemberGUID(unit)
    if not guid then return end
    local manual = X.assignmentRoleOverrides and X.assignmentRoleOverrides[guid]
    local canSet = AssignedRole(unit) == nil
    return guid, manual, canSet or manual ~= nil, canSet
  end
end

-- Coverage is independent of cast distance, cooldowns and window filters.
-- Keep the report out of the live entry pool so it cannot alter click metadata.
function X.GroupBuffReport(survivorsOnly, details, preparation)
  local report = { people = {}, buffs = 0, checked = 0, unknown = 0 }
  if details then report.members = {} end
  local seenGUIDs = preparation and {}
  X.ForReportRoster(function(unit, exists)
    local dead = X.ReadUnitBool(UnitIsDeadOrGhost, unit)
    if survivorsOnly and dead == true then return end
    local isSelf = X.IsSelf(unit)
    local full, name
    if exists then full, name = Ignore.UnitNames(unit) end
    local detail
    if details then
      local guid
      if exists then guid = X.ReadyIdentity(unit) end
      detail = { unit = unit, name = name or unit, full = full,
        guid = guid, missing = {}, expiring = {}, unavailable = {} }
      report.members[#report.members + 1] = detail
    end
    if preparation and detail then
      local guid = detail.guid
      if not guid or guid == "" or seenGUIDs[guid] then
        detail.guid, detail.unknown = nil, true
        report.unknown = report.unknown + 1
        return
      end
      seenGUIDs[guid] = true
    end
    local ignored
    if preparation then
      ignored = Ignore.Has(full, name) or X.SessionHas(full, name)
      if ignored and detail then detail.ignored = true end
      if ignored then return end
    end
    local connected
    if exists and isSelf ~= nil and dead == false then
      connected = X.ReadUnitBool(UnitIsConnected, unit)
    end
    local observable = exists and isSelf ~= nil and dead == false and connected == true
    if preparation then
      if observable and _G.UnitInPhase and X.ReadUnitBool(_G.UnitInPhase, unit) ~= true then observable = false end
      if detail then detail.observable = observable end
    end
    if not exists or isSelf == nil or dead ~= false or connected == false
      or (preparation and not observable) then
      report.unknown = report.unknown + 1
      if detail then detail.unknown = true end
      return
    end
    if not preparation and (Ignore.Has(full, name) or X.SessionHas(full, name)) then
      if detail then detail.ignored = true end
      return
    end
    local buffs = detail and detail.missing or {}
    local n, unknown, checked = Missing(unit, buffs, true, isSelf, detail and "ready" or true, detail)
    if detail then detail.unknown, detail.checked = unknown, checked end
    if unknown then report.unknown = report.unknown + 1
    elseif checked then report.checked = report.checked + 1 end
    if n > 0 then
      report.people[#report.people + 1] = { name = name or unit, buffs = buffs, unit = unit,
        guid = detail and detail.guid }
      report.buffs = report.buffs + n
    end
  end)
  -- The fallback aura cache belongs to the last scanned unit.
  X.scanUnit = nil
  return report
end

function X.RecordReadyAura(detail, unit, spell, names, has, key)
  if has == nil then
    detail.unavailable[#detail.unavailable + 1] = spell
  elseif has == true then
    local limit = (db.rebuffPer and db.rebuffPer[key]) or db.rebuff
    local longest, timerUnknown = 0, false
    for _, name in ipairs(names) do
      local seconds, presence, uncertain = X.Remaining(unit, name)
      if seconds and seconds > longest then longest = seconds end
      if presence == "unknown" or (presence == "present" and (not seconds or uncertain)) then
        timerUnknown = true
      end
    end
    if longest > 0 and longest <= limit and timerUnknown then
      detail.unavailable[#detail.unavailable + 1] = spell
    elseif longest > 0 and longest <= limit then
      detail.expiring[#detail.expiring + 1] = { name = spell, seconds = math_ceil(longest) }
    elseif longest == 0 and timerUnknown then
      detail.unavailable[#detail.unavailable + 1] = spell
    end
  end
end

function X.GroupCoverageNote(report)
  if report.unknown > 0 then
    return string_format(L[report.unknown == 1 and "Buff coverage could not be verified for %d player."
      or "Buff coverage could not be verified for %d players."], report.unknown)
  end
  if report.checked == 0 then return L["No applicable buffs were found to check."] end
end

-- WoW owns group-chat permissions. A refused send leaves the report local.
function X.SendGroupReport(text)
  local channel = InRaid() and "RAID" or (InGroup() and "PARTY" or nil)
  local send = (_G.C_ChatInfo and _G.C_ChatInfo.SendChatMessage) or _G.SendChatMessage
  if not channel then return nil, L["No group channel."] end
  if type(send) ~= "function" then return nil, L["Group chat is unavailable."] end
  if #text > 255 then return nil, L["The message exceeds the chat limit."] end
  local ok, accepted = pcall(send, text, channel)
  if ok and type(accepted) == "nil" then return channel, nil, false end -- no delivery result from the client
  if ok and Readable(accepted) and accepted == true then return channel, nil, true end
  return nil, L["The game did not accept the send."]
end

function X.SnapshotMissing(report)
  local lines = {}
  for _, person in ipairs(report.people) do
    lines[#lines + 1] = "  " .. person.name .. ": " .. table.concat(person.buffs, ", ")
  end
  return lines
end

function X.ReadyReport(report)
  if X.PlayerSuspended() then return end
  report = report or X.GroupBuffReport()
  local people = #report.people
  local note = X.GroupCoverageNote(report)
  if people == 0 then
    Print(string_format(L["Ready check: %s"],note or L["all checked buffs are present."]))
  else
    Print(string_format(L["Ready check: %d %s missing buffs (%d buffs needed). /br announce posts the list."],
      people, people == 1 and L["person is"] or L["people are"], report.buffs))
    if note then Print(note) end
    -- Auto-post (1.7.0): the leader or an assistant can have the summary
    -- posted to group chat too, so the group sees it without asking.
    if db.readyPost and X.AmLead() then
      local sent, failure = X.SendGroupReport(string_format(L["BuffRadar ready check: %d %s missing buffs (%d buffs needed).%s"],
        people, people == 1 and L["person is"] or L["people are"], report.buffs,
        note and (" " .. note) or ""))
      if not sent then Print(string_format(L["Local only — not sent: %s"], failure)) end
    end
  end
end

-- /br announce: post the group's missing buffs to party/raid chat (or
-- print them locally when solo).
function X.Announce()
  local report = X.GroupBuffReport()
  local note = X.GroupCoverageNote(report)
  local per, order = {}, {}
  for _, person in ipairs(report.people) do
    for _, spell in ipairs(person.buffs) do
      if not per[spell] then per[spell] = {}; order[#order + 1] = spell end
      per[spell][#per[spell] + 1] = person.name
    end
  end
  if #order == 0 then
    Print(note or L["All checked buffs are present -- nothing to announce."])
    return
  end
  local segs = {}
  for _, spell in ipairs(order) do
    local names = per[spell]
    local shownNames = {}
    for i = 1, math_min(3, #names) do shownNames[i] = names[i] end
    local seg = spell .. ": " .. table.concat(shownNames, ", ")
    if #names > 3 then seg = seg .. " +" .. (#names - 3) end
    segs[#segs + 1] = seg
  end
  local text = L["BuffRadar -- missing buffs: "] .. table.concat(segs, " · ")
    .. (note and (" · " .. note) or "")
  local channel, failure, accepted = X.SendGroupReport(text)
  if channel then
    Print(L[accepted and "Game accepted the group chat send; delivery is not confirmed."
      or "Group chat send requested; delivery is not confirmed."])
  else
    Print(string_format(L["Local only — not sent: %s"], failure))
    Print(text)
  end
end

---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Publish this module's tables and accessors on the addon-private interface.
---------------------------------------------------------------------------
core.RAID, core.PARTY, core.PLATES = RAID, PARTY, PLATES
core.Valid, core.Entries, core.CollectEntries = Valid, entries, CollectEntries
core.EntryCount = function() return nEntries end
core.SetEntryCount = function(n) nEntries = n end
X.Ignore = Ignore
