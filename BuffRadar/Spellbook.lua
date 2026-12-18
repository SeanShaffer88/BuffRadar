-- BuffRadar - spellbook knowledge: known buffs, ranks, blessings, assignments,
-- cooldowns and the per-unit Missing() check. Publishes its tables and
-- accessors on X.Core for the scan, casting, events and macro modules.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, namespace = ...
local X = namespace.X
local core = X.Core
local _G = _G

local db
X.OnDBLoaded(function(value) db = value end)

local L = X.L
local Readable = X.Readable
local InGroup = X.InGroup
local bookState = core.BookState
local scanCtl = core.ScanCtl
local ALL, BUFF_DEFS, BLESSINGS, CLASSIC_FEATURES = X.ALL, X.BUFF_DEFS, X.BLESSINGS, X.classic
local pairs, ipairs, next, type, pcall = pairs, ipairs, next, type, pcall
local tonumber = tonumber
local math_min, math_max, math_floor, math_huge = math.min, math.max, math.floor, math.huge
local string_format, table_sort = string.format, table.sort
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local SafeString, SpellName, SpellIcon, BookInfo = core.SafeString, core.SpellName, core.SpellIcon, core.BookInfo
local AssignedRole, GetField = core.AssignedRole, core.GetField
local UnitName, UnitGUID, UnitClass, UnitExists, UnitIsDeadOrGhost =
      UnitName, UnitGUID, UnitClass, UnitExists, UnitIsDeadOrGhost
local function HasAny(unit, names, minLeft, measure)
  minLeft = minLeft or db.rebuff or 0
  local ceiling = measure and math_max(minLeft, measure) or minLeft
  local longest, unknown, untimed = 0, false, false
  for i = 1, #names do
    local rem, presence, uncertainTimer, auraID = X.Remaining(unit, names[i])
    -- A rank stronger than anything this character can cast cannot be
    -- refreshed or replaced by them (the game refuses the weaker cast), so
    -- it counts as covered however little time it has left.
    if presence == "present" and X.StrongerAura and X.StrongerAura(names[i], auraID) then return true end
    if rem and rem > ceiling and not scanCtl.horizon then return true end
    if rem and rem > longest then longest = rem end
    if presence == "present" and rem == nil then
      if minLeft == 0 and not measure then return true end
      untimed = true
    end
    if presence == "unknown" or (presence == "present" and (rem == nil or uncertainTimer)) then
      unknown = true
    end
  end
  -- When measuring, an unreadable or later equivalent can outlast the
  -- shorter aura. Only forecast loss of coverage when the whole family ends.
  local has = longest > minLeft or (minLeft == 0 and untimed)
  if unknown then return has and true or nil end
  return has, longest
end

do
  local function ObserveFamily(unit, names, cutoff)
    local longest, partial, untimed = 0, false, false
    for _, name in ipairs(names) do
      local left, presence, uncertain, auraID = X.Remaining(unit, name)
      if presence == "present" and X.StrongerAura and X.StrongerAura(name, auraID) then
        return "present", math_huge, false, false -- stronger rank: covered, not rebuffable by me
      end
      if left and left > cutoff and not scanCtl.horizon then return "present", nil, nil, true end
      if left and left > longest then longest = left end
      if presence == "present" and not left then untimed = true end
      if presence == "unknown" or (presence == "present" and (not left or uncertain)) then partial = true end
    end
    if longest > 0 or untimed then return "present", longest, partial, untimed end
    return partial and "unknown" or "absent", longest, partial
  end

  function X.FortitudeCoverage(unit, names, threshold, measure)
    local state, longest, uncertain, untimed = ObserveFamily(unit, names, math_max(threshold, measure or 0))
    if state == "present" and not longest then return true end
    if state == "unknown" then return nil end
    local covered = state == "present" and (longest > threshold or (threshold == 0 and untimed))
    if uncertain then return covered and true or nil end
    return covered, longest
  end
end

---------------------------------------------------------------------------
-- What can I cast?
---------------------------------------------------------------------------
local known, myBuffs, myBlessing, blessKnown, blessKeys = {}, {}, {}, {}, {}
local ranks = {}   -- ranks[name] = { {rank=n, sub="Rank n", id=spellID}, ... } ascending

local BuildBuffList  -- reads the spellbook; helpers block-scoped (200-local limit)
do
local function KnowsSpell(id, name)
  if known[name] then return true end
  if C_SpellBook and C_SpellBook.IsSpellKnown then
    local ok, k = pcall(C_SpellBook.IsSpellKnown, id)
    if ok and k then return true end
  end
  if IsPlayerSpell and IsPlayerSpell(id) then return true end
  if IsSpellKnown and IsSpellKnown(id) then return true end
  return false
end

-- Number of spellbook slots, from the modern skill-line API or legacy tabs; 0 = unknown.
local function SpellbookSize()
  local total, completeBook = 0, true
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo then
    local ok, lines = pcall(C_SpellBook.GetNumSpellBookSkillLines)
    if ok and type(lines) == "number" then
      for t = 1, lines do
        local okI, info = pcall(C_SpellBook.GetSpellBookSkillLineInfo, t)
        if okI and type(info) == "table" then
          total = math_max(total, (info.itemIndexOffset or 0) + (info.numSpellBookItems or 0))
        else completeBook = false end
      end
    else completeBook = false end
  end
  if total == 0 and GetNumSpellTabs and GetSpellTabInfo then
    local ok, tabs = pcall(GetNumSpellTabs)
    if ok and type(tabs) == "number" then
      for t = 1, tabs do
        local _, _, offset, num = GetSpellTabInfo(t)
        total = math_max(total, (offset or 0) + (num or 0))
      end
    end
  end
  return total, completeBook
end

local function ByRank(a, b) return a.rank < b.rank end

function BuildBuffList()
  bookState.cacheReady = false
  X.nameKeyStamp = nil -- custom buffs can change without changing the spellbook size
  wipe(known)
  local total, completeBook = SpellbookSize()
  local probing = total == 0      -- size unknown: walk until the book clearly ends
  if probing then total = 600 end
  bookState.bookCount = 0
  wipe(ranks)
  local misses, bookComplete = 0, completeBook
  for i = 1, total do
    local ok, n, sub, id = pcall(BookInfo, i)
    if ok and n then
      misses = 0
      known[n] = true  -- name-based fallback for KnowsSpell: kept on every edition
      bookState.bookCount = bookState.bookCount + 1
      if CLASSIC_FEATURES then  -- spell ranks: Forever only (retail has none)
        ranks[n] = ranks[n] or {}
        local rankText = Readable(sub) and type(sub) == "string" and sub or nil
        local observed = rankText and tonumber(rankText:match("(%d+)")) or nil
        local num = observed or 0
        table.insert(ranks[n], { rank = num, sub = rankText, id = id, observedRank = observed })
      end
    else
      if not ok or not probing then bookComplete = false end
      misses = misses + 1
      if probing and misses >= 30 then break end
    end
  end
  for _, list in pairs(ranks) do
    table_sort(list, ByRank)
  end

  wipe(myBuffs)
  for _, d in ipairs(BUFF_DEFS) do
    local castName, names = nil, {}
    if d.choices then
      for _, c in ipairs(d.choices) do
        local n = SpellName(c[1], c[2])
        names[#names + 1] = n
        if not castName and KnowsSpell(c[1], n) then castName = n end
      end
    else
      local n = SpellName(d.id, d.name)
      names[1] = n
      if KnowsSpell(d.id, n) then castName = n end
    end
    if castName then
      for _, a in ipairs(d.also or {}) do names[#names + 1] = SpellName(a[1], a[2]) end
      local groupName
      if d.groupCast then
        local gn = SpellName(d.groupCast[1], d.groupCast[2])
        if KnowsSpell(d.groupCast[1], gn) then groupName = gn end
      end
      myBuffs[#myBuffs + 1] = { key = d.key, name = castName, names = names,
                                classes = d.classes or ALL, self = d.self,
                                groupOnly = d.groupOnly, role = d.role, single = d.single, who = d.who, default = d.on, groupName = groupName, pets = d.pets }
    end
  end

  -- Custom watched spells (1.6.0): any spell you know can join the list.
  -- A spell whose name matches a built-in buff is skipped -- it is already
  -- watched, and listing it twice would double its rows. The self-only subset
  -- (1.33.0, db.customSelfSpells) rides the buff.self paths like the aura
  -- watch below: it is checked and cast on your own row whatever includeSelf
  -- says, so a gathering tracking comes back after a death, while group
  -- members never get its rows.
  for _, id in ipairs(db and db.customSpells or {}) do
    local n = SpellName(id, nil)
    if n and KnowsSpell(id, n) then
      local dup = false
      for _, b in ipairs(myBuffs) do if b.name == n then dup = true break end end
      if not dup then
        local selfOnly = db.customSelfSpells and db.customSelfSpells[id] or nil
        myBuffs[#myBuffs + 1] = { key = "CUSTOM" .. id, name = n, names = { n },
                                  classes = ALL, default = true, custom = id,
                                  self = selfOnly, who = selfOnly and "you" or "everyone" }
      end
    end
  end

  -- Aura / aspect watch (1.8.0, Forever): self-only stances join the
  -- buff list while the watch is on, like the custom spells above.
  if CLASSIC_FEATURES and db and db.auraWatch then
    for _, d in ipairs(X.AURA_DEFS or {}) do
      local castName, names = nil, {}
      for _, c in ipairs(d.choices) do
        local n = SpellName(c[1], c[2])
        names[#names + 1] = n
        if not castName and KnowsSpell(c[1], n) then castName = n end
      end
      if castName then
        local dup = false
        for _, b in ipairs(myBuffs) do if b.name == castName then dup = true break end end
        if not dup then
          myBuffs[#myBuffs + 1] = { key = d.key, name = castName, names = names,
                                    classes = ALL, self = true, aura = true,
                                    who = d.who, default = true }
        end
      end
    end
  end

  wipe(myBlessing)
  for class, list in pairs(CLASSIC_FEATURES and X.BLESSING_PRIORITY or {}) do
    for _, k in ipairs(list) do
      local b = BLESSINGS[k]
      local name = SpellName(b.id, b.name)
      if KnowsSpell(b.id, name) then
        myBlessing[class] = { name = name, priorityKey = "BLESS_" .. k,
                              names = { name, SpellName(b.greater[1], b.greater[2]) } }
        break
      end
    end
  end

  -- Every blessing you know, by key: the blessing planner (1.6.0) picks
  -- from this instead of the per-class priority list when a plan is set.
  wipe(blessKnown)
  wipe(blessKeys)
  for k, b in pairs(BLESSINGS) do
    local name = SpellName(b.id, b.name)
    if KnowsSpell(b.id, name) then
      blessKeys[name] = "BLESS_" .. k
      blessKnown[k] = { name = name, priorityKey = blessKeys[name],
                        names = { name, SpellName(b.greater[1], b.greater[2]) } }
    end
  end

  do  -- watched aura names for the fast-aura relevance check (1.14.0)
    local watch = {}
    for _, b in ipairs(myBuffs) do
      if b.name then watch[b.name] = true end
      for _, n in ipairs(b.names or {}) do watch[n] = true end
    end
    for _, b in pairs(blessKnown) do
      if type(b) == "table" then
        if b.name then watch[b.name] = true end
        for _, n in ipairs(b.names or {}) do watch[n] = true end
      end
    end
    X.watchNames, X.auraIds = watch, nil
  end
  bookState.hasAnyBuff = (#myBuffs > 0) or (CLASSIC_FEATURES and next(blessKnown) ~= nil)
  bookState.cacheReady = bookState.bookCount > 0 and bookComplete
end
end -- BuildBuffList block

-- Custom watched spells, one shared implementation for /br custom (1.6.0)
-- and the Buffs tab controls (1.33.0) so both paths behave the same. Each
-- returns the message to print and whether anything changed, so callers
-- refresh the window only when the list actually moved.
function X.AddCustomSpell(id, selfOnly)
  if not X.Settings.PositiveID(id) then
    return L["Usage: /br custom add|remove|list <spell ID> [self]"], false
  end
  local have = false
  for _, x in ipairs(db.customSpells) do
    if x == id then have = true break end
  end
  local flagged = db.customSelfSpells and db.customSelfSpells[id] or false
  if have and flagged == (selfOnly and true or false) then
    return L["That spell is already on the custom list."], false
  end
  if not have then
    if #db.customSpells >= 20 then
      return L["The custom list is full (20 spells)."], false
    end
    db.customSpells[#db.customSpells + 1] = id
  end
  if selfOnly then
    db.customSelfSpells[id] = true
  else
    db.customSelfSpells[id] = nil
  end
  pcall(BuildBuffList)
  return string_format(L["Custom spell added: %s -- watched from now on if you know it."],
                       tostring(SpellName(id, id))), true
end

function X.RemoveCustomSpell(id)
  if not id then
    return L["Usage: /br custom add|remove|list <spell ID> [self]"], false
  end
  local gone = false
  for i = #db.customSpells, 1, -1 do
    if db.customSpells[i] == id then
      table.remove(db.customSpells, i)
      gone = true
    end
  end
  if gone then
    db.customSelfSpells[id] = nil
    db.enabled["CUSTOM" .. id], db.rebuffPer["CUSTOM" .. id] = nil, nil
    pcall(BuildBuffList)
    return L["Custom spell removed."], true
  end
  return L["That spell is not on the custom list."], false
end

-- The one list of custom watched spells, shared by /br custom list and the
-- Buffs tab's watch line; self-only entries say so after their ID (1.33.0).
function X.CustomSpellsStatus()
  if #db.customSpells == 0 then
    return L["No custom spells. /br custom add <spell ID> watches one."]
  end
  local parts = {}
  for _, x in ipairs(db.customSpells) do
    local mark = db.customSelfSpells and db.customSelfSpells[x]
    parts[#parts + 1] = tostring(SpellName(x, x)) .. " (" .. x
      .. (mark and (", " .. L["Self only"]) or "") .. ")"
  end
  return string_format(L["Custom spells: %s"], table.concat(parts, ", "))
end

function X.HasKnownBlessings()
  return CLASSIC_FEATURES and next(blessKnown) ~= nil
end

-- Cached spellbook evidence, never a request to scan or infer an unlearned spell.
function X.BlessingKnowledge()
  local result = { cacheReady = bookState.cacheReady, detected = {}, ranks = {}, maxRank = {} }
  if not bookState.cacheReady then return result end
  if bookState.bookCount >= 0 and bookState.bookCount <= 5000 then result.bookEntries = bookState.bookCount end
  for _, key in ipairs(X.BLESSING_KEYS) do
    local blessing = blessKnown[key]
    result.detected[key] = blessing ~= nil
    local list = blessing and ranks[blessing.name] or {}
    if #list <= 600 then result.ranks[key] = #list end
    local rank, completeRanks
    completeRanks = #list > 0
    for _, record in ipairs(list) do
      local observed = record.observedRank
      if type(observed) ~= "number" or not (observed > 0 and observed <= 100) then completeRanks = false
      elseif not rank or observed > rank then rank = observed end
    end
    if completeRanks then result.maxRank[key] = rank end
  end
  return result
end

-- Fresh settings evidence from the existing spellbook cache; opening settings
-- never discovers spells, warms rank-level caches or changes saved caps.
function X.RankCapSettingsModel()
  local model = { available = false, buffs = {} }
  if not CLASSIC_FEATURES then model.reason = "unsupported"; return model end
  if not db or not bookState.cacheReady then model.reason = "not_ready"; return model end
  model.available = true
  local function Add(key, name)
    if #model.buffs >= 64 then return end
    local list, learned, seen = ranks[name] or {}, {}, {}
    local complete, highest = #list > 0 and #list <= 600, nil
    for i = 1, math_min(#list, 600) do
      local observed = list[i].observedRank
      if type(observed) ~= "number" or observed < 1 or observed > 20 or observed ~= math_floor(observed) then
        complete = false
      elseif not seen[observed] then
        seen[observed] = true
        learned[#learned + 1] = observed
        highest = math_max(highest or 0, observed)
      end
    end
    table_sort(learned)
    local cap = db.rankCap and db.rankCap[key]
    if type(cap) ~= "number" or cap < 1 or cap > 20 or cap ~= math_floor(cap) then cap = nil end
    model.buffs[#model.buffs + 1] = { key = key, name = name, savedCap = cap,
      learnedRanks = learned, highestKnown = complete and highest or nil, rankEvidenceComplete = complete }
  end
  for _, buff in ipairs(myBuffs) do
    if not buff.custom and not buff.aura then Add(buff.key, buff.name) end
  end
  for _, key in ipairs(X.BLESSING_KEYS) do
    local blessing = blessKnown[key]
    if blessing then Add("BLESS_" .. key, blessing.name) end
  end
  return model
end

-- Buff-key to display-name map (1.27.0) for readable plan copies.
function X.BuffKeyNames()
  local names = {}
  for _, buff in ipairs(myBuffs) do names[buff.key] = buff.name end
  if CLASSIC_FEATURES then
    for _, key in ipairs(X.BLESSING_KEYS) do
      local blessing = blessKnown[key]
      if blessing then names["BLESS_" .. key] = blessing.name end
    end
  end
  return names
end

-- Buffed-you tag (1.27.0): note which of your tracked buffs someone else
-- cast on you, so their row can carry a "buffed you recently" mark.
-- Strictly advisory: nothing is queued, cast or sent automatically.
local buffedFamily = {}
function X.TrackBuffedMe()
  wipe(buffedFamily)
  for _, buff in ipairs(myBuffs) do buffedFamily[buff.name] = true end
  if not X.InGroup() or (db and db.liteMode) or InCombatLockdown() then return end
  local now = GetTime()
  for i = 1, 40 do
    local done, name, _, _, owner, _, _, source = X.ReadBuff("player", i, true, false, true)
    if done then break end
    if name and buffedFamily[name] and owner == "other" then
      local who
      if source and source ~= "player" and source ~= "pet" then
        local ok, raw = pcall(UnitName, source)
        if ok then who = SafeString(raw) end
      end
      if who and who ~= "" then
        local record = X.buffedMe[who]
        if not record or now - record.t > 5 then
          X.buffedMe[who] = { t = now, names = { [name] = true } }
        else
          record.t = now
          record.names[name] = true
        end
      end
    end
  end
end

-- Consumable strictness (1.30.0): the second level for the consumable and
-- weapon reminders. "context" nags only when it matters -- a pull timer is
-- running, you are in combat, or you are in a raid -- and stays quiet during
-- dungeon trash and idle time. "always" keeps the old behavior, "lenient"
-- never nags. The scan still tallies consumables either way; only what the
-- report says changes.
function X.ConsumStrictActive()
  if not db then return true end
  local mode = db.consumStrict or "context"
  if mode == "always" then return true end
  if mode == "lenient" then return false end
  if X.pull then return true end
  if X.ReadUnitBool(IsInRaid) then return true end
  local ok, combat = pcall(UnitAffectingCombat, "player")
  return ok and combat == true
end

-- Caster attribution (1.30.0): for one unit, note who cast each of your
-- tracked buffs that they still hold. Called from row tooltips (a hover is
-- rare; no state is kept) and strictly read-only.
local heldFamily, heldCasters = {}, {}
function X.ReadHeldCasters(unit)
  wipe(heldCasters)
  if (db and db.liteMode) or InCombatLockdown() then return heldCasters end
  wipe(heldFamily)
  for _, buff in ipairs(myBuffs) do heldFamily[buff.name] = true end
  local now = GetTime()
  for i = 1, 40 do
    local done, name, expiry, _, owner, _, _, source = X.ReadBuff(unit, i, true, false, true)
    if done then break end
    if name and heldFamily[name] and owner == "other" then
      local who
      if source and source ~= "player" and source ~= "pet" then
        local ok, raw = pcall(UnitName, source)
        if ok then who = SafeString(raw) end
      end
      if who and who ~= "" then
        heldCasters[name] = { by = who, left = expiry and expiry > now and expiry - now or nil }
      end
    end
  end
  return heldCasters
end

-- The restricted-data checklist (1.26.0): the enabled buffs the window's
-- checklist line names while the game hides aura data.
function X.ChecklistBuffs()
  local names = {}
  for _, buff in ipairs(myBuffs) do names[#names + 1] = buff.name end
  if CLASSIC_FEATURES then
    for _, key in ipairs(X.BLESSING_KEYS) do
      local blessing = blessKnown[key]
      if blessing then names[#names + 1] = blessing.name end
    end
  end
  return names
end

local function BlessingKey(blessing)
  return blessing and blessing.priorityKey and blessing.priorityKey:match("^BLESS_(%u+)$") or nil
end

function X.BlessingOptions(class)
  if not X.BLESSING_CLASSES[class] then return {} end
  local list = { { key = "DEFAULT", name = myBlessing[class] and myBlessing[class].name } }
  for _, key in ipairs(X.BLESSING_KEYS) do
    local knownBlessing = blessKnown[key]
    if knownBlessing then list[#list + 1] = { key = key, name = knownBlessing.name } end
  end
  return list
end

function X.BlessingPreference(class)
  return db.blessingPreferences[class] or "DEFAULT"
end

function X.SetBlessingPreference(class, key)
  if not CLASSIC_FEATURES or not X.BLESSING_CLASSES[class] then return false end
  if key == "DEFAULT" then
    db.blessingPreferences[class] = nil
  elseif blessKnown[key] then
    db.blessingPreferences[class] = key
  else
    return false
  end
  return true
end

function X.SetBlessingComplement(enabled)
  if not X.HasKnownBlessings() or X.PlayerSuspended() then return false end
  db.blessingComplement = enabled == true
  X.Refresh()
  if X.RefreshConfig then X.RefreshConfig() end
  return true
end

function X.ComplementWorldBlessing(unit, class, preferred, detail)
  local owner = X.BlessingOwner(unit, preferred.names)
  if detail then detail.preferredOwner = owner end
  if owner ~= "other" then
    -- With an unreadable caster, don't switch blessing or top up one that
    -- could belong to a different Paladin. Regular missing-aura checks stay in force.
    if detail then detail.outcome = owner == "unknown" and "ownership_unknown" or "preferred_kept" end
    return preferred, owner == "unknown" and HasAny(unit, preferred.names, 0) == true
  end
  local alternate, uncertain, alternatives = nil, nil, 0
  for _, key in ipairs(X.BLESSING_PRIORITY[class] or {}) do
    local blessing = blessKnown[key]
    if blessing and blessing.name ~= preferred.name then
      alternatives = alternatives + 1
      local source = X.BlessingOwner(unit, blessing.names)
      if source == "mine" then
        if detail then detail.selected, detail.selectedName, detail.outcome = key, blessing.name, "own_alternate" end
        return blessing -- keep our own alternate, even if an earlier one is now free
      end
      if source == "absent" and not alternate then alternate = blessing end
      if source == "unknown" then uncertain = true end
    end
  end
  if alternate and not uncertain then
    if detail then detail.selected, detail.selectedName, detail.outcome = BlessingKey(alternate), alternate.name, "alternate_available" end
    return alternate
  end
  if detail then detail.outcome = uncertain and "ownership_unknown"
    or alternatives == 0 and "no_known_alternative" or "all_alternatives_covered" end
  return preferred, true -- already covered; do not refresh another Paladin's copy
end

function X.AssignmentEnabled()
  return CLASSIC_FEATURES and db and db.assignmentEnabled == true or false
end

function X.SetAssignmentEnabled(enabled)
  if not CLASSIC_FEATURES or not db or type(enabled) ~= "boolean" then return false end
  db.assignmentEnabled = enabled
  X.assignmentGroupConflicts = nil
  return true
end

function X.SetThornsAnyClassOutdoors(enabled)
  if not CLASSIC_FEATURES or not db or type(enabled) ~= "boolean" then return false end
  db.thornsAnyClassOutdoors = enabled
  X.Refresh()
  if X.RefreshConfig then X.RefreshConfig() end
  if X.QueueAssignmentPreviewRefresh then X.QueueAssignmentPreviewRefresh() end
  return true
end

function X.ThornsAnyClassOutdoors()
  if not CLASSIC_FEATURES or not db.thornsAnyClassOutdoors then return false end
  local ok, instanced = pcall(_G.IsInInstance)
  return ok and type(instanced) == "boolean" and Readable(instanced) and not instanced
end

function X.GetAssignment(class, slot)
  local row = db and db.buffAssignments[class]
  if row then return X.CopyAssignment(row[slot]) end
end

function X.SetAssignment(class, slot, value)
  if not CLASSIC_FEATURES or not db or not X.ValidAssignmentCell(class, slot) then return false end
  local cell = X.CopyAssignment(value)
  if value ~= nil and cell == nil then return false end
  local row = db.buffAssignments[class]
  if cell ~= nil then
    row = row or {}
    row[slot], db.buffAssignments[class] = cell, row
  elseif row then
    row[slot] = nil
    if not next(row) then db.buffAssignments[class] = nil end
  end
  local undo = X.blockerUndo
  if undo and undo.kind == "rule" and undo.class == class and undo.slot == slot then X.blockerUndo = nil end
  X.assignmentGroupConflicts = nil
  return true
end

function X.AssignmentOptions()
  local options = {}
  if not CLASSIC_FEATURES then return options end
  for _, buff in ipairs(myBuffs) do
    if not buff.self and not buff.custom then
      options[#options + 1] = { key = buff.key, name = buff.name, icon = SpellIcon(buff.name) }
    end
  end
  for _, key in ipairs(X.BLESSING_KEYS) do
    local blessing = blessKnown[key]
    if blessing then
      options[#options + 1] = { key = "BLESS_" .. key, name = blessing.name, icon = SpellIcon(blessing.name) }
    end
  end
  return options
end

function X.ResolveAssignment(class, role, proposal)
  if not X.AssignmentEnabled() then return nil, "DEFAULT" end
  local row = db.buffAssignments[class]
  if proposal and proposal.kind == "row" and proposal.class == class then row = proposal.values end
  if proposal and proposal.kind == "rule" and proposal.class == class then
    local slot = role or "WORLD"
    local roleCell, allCell = row and row[slot], row and row.ALL
    if proposal.slot == slot then roleCell = proposal.value end
    if proposal.slot == "ALL" then allCell = proposal.value end
    if roleCell ~= nil then return roleCell, slot end
    if allCell ~= nil then return allCell, "ALL" end
    return nil, "DEFAULT"
  end
  if row then
    local slot = role or "WORLD"
    local cell = row[slot]
    if cell ~= nil then return cell, slot end
    if row.ALL ~= nil then return row.ALL, "ALL" end
  end
  return nil, "DEFAULT"
end

function X.BlessingForClass(class, unit, assignment, proposal, rosterMember, detail)
  local function chosen(blessing, source, origin)
    if detail then
      detail.preferred, detail.selected, detail.source = BlessingKey(blessing), BlessingKey(blessing), origin
      detail.preferredName, detail.selectedName = blessing and blessing.name, blessing and blessing.name
    end
    return blessing, source -- the nil second return permits world complement; preserve it
  end
  local plan = X.blessPlan[class]
  if plan and not plan.mine then return chosen(nil, "other", "plan_other") end
  if unit and X.blessingExceptions then
    local key = rosterMember and rosterMember.guid
    if not rosterMember then
      local ok, guid = pcall(UnitGUID, unit)
      key = ok and SafeString(guid)
    end
    local exception = key and X.blessingExceptions[key]
    if proposal and proposal.kind == "exception" and proposal.guid == key then exception = proposal.value end
    if exception then return chosen(blessKnown[exception], "exception", "exception") end
  end
  if plan then return chosen(blessKnown[plan.key], "plan", "plan") end
  if assignment ~= nil then
    if assignment then
      for _, key in ipairs(X.BLESSING_KEYS) do
        if assignment["BLESS_" .. key] then return chosen(blessKnown[key], nil, "assignment") end
      end
    end
    return chosen(nil, nil, "assignment")
  end
  local preferred = blessKnown[db.blessingPreferences[class]]
  return chosen(preferred or myBlessing[class], nil, preferred and "preference" or "default")
end

function X.AssignmentForUnit(class, unit, isGroup, isSelf, proposal, rosterMember)
  if not class or isSelf ~= false or not X.AssignmentEnabled() then return nil, "DEFAULT" end
  local role, manual
  if rosterMember then
    role, manual = rosterMember.role, rosterMember.manual
  elseif isGroup then
    role, manual = AssignedRole(unit), X.GetAssignmentRoleOverride(unit)
  end
  local assignment, source = X.ResolveAssignment(class, role or manual, proposal)
  return assignment, source, role, isGroup, manual
end

function X.AssignmentRuleText(class, role, source, assignment, isGroup, manual)
  if not class then return L["Rule unavailable"] end
  local names = _G.LOCALIZED_CLASS_NAMES_MALE
  local name = names and names[class] or class
  local text
  if not source or source == "DEFAULT" then
    text = string_format(L["%s · Built-in rules"], name)
  else
    local label = source == "ALL" and L["All Roles"] or source == "WORLD" and L["World"]
      or source == "TANK" and L["Tank"] or source == "HEALER" and L["Heal"] or L["DPS"]
    local format = L["%s · %s rule"]
    if source == "WORLD" or (source == "ALL" and not role and not manual) then
      format = isGroup and L["%s · %s rule (role unavailable)"] or L["%s · %s rule (nearby player)"]
    end
    text = string_format(format, name, label)
    if assignment == false then text = string_format(L["%s · None"], text) end
  end
  if manual then
    local manualLabel = manual == "TANK" and L["Tank"] or manual == "HEALER" and L["Heal"] or L["DPS"]
    text = string_format(role and L["%s · Manual role: %s (game role takes precedence)"]
      or L["%s · Manual role: %s"], text, manualLabel)
  end
  return text
end

do
local function ReadBlessingGUID(unit)
  local ok, guid = pcall(UnitGUID, unit)
  if ok and Readable(guid) and type(guid) == "string" and guid ~= "" then return guid end
end

local function CanEditBlessing()
  return CLASSIC_FEATURES and not InCombatLockdown() and InGroup() and not X.PlayerSuspended()
end

local function BlessingMemberClass(unit, guid)
  if not guid or ReadBlessingGUID(unit) ~= guid then return nil end
  local ok, _, class = pcall(UnitClass, unit)
  class = ok and SafeString(class)
  if X.BLESSING_CLASSES[class] then return class end
end

local function ChangeBlessingException(unit, guid, key)
  local class = BlessingMemberClass(unit, guid)
  if not class then return nil, "Choose an exact party or raid member name." end
  local plan = X.blessPlan[class]
  if key ~= "DEFAULT" and plan and not plan.mine then
    return nil, "The group plan assigns that class to another paladin."
  end
  X.blessingExceptions = X.blessingExceptions or {}
  if key == "DEFAULT" then X.blessingExceptions[guid] = nil
  else X.blessingExceptions[guid] = key end
  local undo = X.blockerUndo
  if undo and undo.kind == "exception" and undo.guid == guid then X.blockerUndo = nil end
  X.assignmentGroupConflicts = nil
  return X.Ignore.UnitNames(unit)
end

local function FindBlessingMember(guid)
  local match
  X.ForReportRoster(function(unit, exists)
    if not match and exists and ReadBlessingGUID(unit) == guid then match = unit end
  end)
  return match
end

function X.GetBlessingExceptionForGUID(guid)
  if not CanEditBlessing() or not Readable(guid) or type(guid) ~= "string" or guid == ""
    or not X.blessingExceptions or not X.blessingExceptions[guid] then return nil end
  local unit = FindBlessingMember(guid)
  local class = unit and BlessingMemberClass(unit, guid)
  if not class then return nil end
  local name = X.Ignore.UnitNames(unit)
  if not name or name == "" then return nil end
  local plan = X.blessPlan[class]
  local options = {}
  for _, key in ipairs(X.BLESSING_KEYS) do
    local spell = blessKnown[key]
    if spell then options[#options + 1] = { key = key, name = spell.name } end
  end
  return { name = name, key = X.blessingExceptions[guid], options = options, canSet = not plan or plan.mine == true }
end

function X.SetBlessingExceptionForGUID(guid, key, restore)
  if not CanEditBlessing() or not Readable(guid) or type(guid) ~= "string" or guid == "" then return nil end
  if not restore and (not X.blessingExceptions or not X.blessingExceptions[guid]) then return nil end
  if not Readable(key) or type(key) ~= "string" or (key ~= "DEFAULT" and not blessKnown[key]) then return nil end
  local unit = FindBlessingMember(guid)
  local name = unit and X.Ignore.UnitNames(unit)
  if not name or name == "" then return nil end
  return ChangeBlessingException(unit, guid, key)
end

function X.SetBlessingException(name, key)
  if not CanEditBlessing() then
    return nil, "Join a group and leave combat to set a blessing exception."
  end
  if key ~= "DEFAULT" and not blessKnown[key] then return nil, "Choose a blessing you know or use DEFAULT." end
  local targetGUID
  if name == "target" then
    targetGUID = ReadBlessingGUID("target")
    if not targetGUID then return nil, "Target an exact party or raid member." end
  end
  local exact, exactGUID, short, shortGUID, exactAmbiguous, shortAmbiguous
  X.ForReportRoster(function(unit, exists)
    if not exists then return end
    local full, first = X.Ignore.UnitNames(unit)
    local guid = ReadBlessingGUID(unit)
    if not guid then return end
    if guid == targetGUID or (not targetGUID and full and full:lower() == name) then
      if exactGUID and exactGUID ~= guid then exactAmbiguous = true end
      exact, exactGUID = unit, guid
    end
    if not targetGUID and first and first:lower() == name then
      if shortGUID and shortGUID ~= guid then shortAmbiguous = true end
      short, shortGUID = unit, guid
    end
  end)
  local unit = not exactAmbiguous and (exact or (not shortAmbiguous and short))
  if not unit then return nil, "Choose an exact party or raid member name." end
  return ChangeBlessingException(unit, exact and exactGUID or shortGUID, key)
end
end

-- A roster update retires departed GUIDs, even if their unit tokens are reused.
function X.PruneBlessingExceptions()
  if not X.blessingExceptions or not next(X.blessingExceptions) then return end
  if not InGroup() then wipe(X.blessingExceptions); return end
  local seen, incomplete = {}, false
  X.ForReportRoster(function(unit, exists)
    local ok, guid = pcall(UnitGUID, unit)
    guid = ok and SafeString(guid)
    if exists and guid then seen[guid] = true end
    if not exists or not guid then incomplete = true end
  end)
  if incomplete then return end
  for guid in pairs(X.blessingExceptions) do
    if not seen[guid] then X.blessingExceptions[guid] = nil end
  end
end

local function IsOn(key, default)
  local v = db.enabled[key]
  if v == nil then return default end
  return v
end

-- True while a spell is on a real cooldown (longer than the global cooldown), e.g. Fear Ward.
-- Answers are cached for the duration of one refresh (cdCache is wiped per refresh).
local cdCache = {}
local function IsCooling(start, duration)
  return start ~= nil and duration ~= nil and start > 0 and duration > 1.5
end
local function SpellCD(name)
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, info = pcall(C_Spell.GetSpellCooldown, name)
    if ok and type(info) == "table" then
      local okS, st = pcall(GetField, info, "startTime")
      local okD, du = pcall(GetField, info, "duration")
      if okS and okD then return st, du end
    end
    return nil, nil
  elseif GetSpellCooldown then
    local ok, st, du = pcall(GetSpellCooldown, name)
    if ok then return st, du end
  end
  return nil, nil
end
local function OnCooldown(name, cache)
  cache = cache or cdCache
  local c = cache[name]
  if c ~= nil then return c end
  local start, duration = SpellCD(name)
  local ok, cooling = pcall(IsCooling, start, duration)
  c = (ok and cooling) and true or false
  cache[name] = c
  return c
end

-- Seconds left on a spell's real cooldown (0 when ready or only the GCD is
-- running). Cached per refresh like OnCooldown (wiped with cdCache).
local cdLeftCache = {}
local function CooldownLeft(name)
  local c = cdLeftCache[name]
  if c ~= nil then return c end
  local start, duration = SpellCD(name)
  local left = 0
  local ok, cooling = pcall(IsCooling, start, duration)
  if ok and cooling then
    left = start + duration - GetTime()
    if left < 0 then left = 0 end
  end
  cdLeftCache[name] = left
  return left
end

-- Ordered list of my spells this unit still needs.
-- Your own row: self-only buffs always; other buffs only with /br self.
-- isGroup: the unit came from your party/raid roster (or is you); group-only
-- buffs are skipped for everyone else.

-- Single-target buffs (Earth Shield): during each scan, holder[key] is the
-- unit that has YOUR copy (found with the "PLAYER" aura filter, i.e. cast by
-- you), and core.CollectEntries then drops that buff from everyone else's row.
-- If the game can't tell whose it is, nothing is dropped (the old behavior).
-- keep/drop are scratch lists reused by core.CollectEntries; strip is its
-- pooled {unit, spell} pair list for the holder pass.
local Single = { holder = {}, spell = {}, keep = {}, drop = {}, strip = {} }

do -- one bounded helpful-aura observation, no aura state kept across units
  local english = not GetLocale or GetLocale() == "enUS" or GetLocale() == "enGB"
  local function Family(key, label, ids, name, fragment)
    local def = { key = key, label = label, ids = {}, names = {}, unresolved = ids, retryAt = 0,
      legacyName = not CLASSIC_FEATURES and english and name or nil,
      legacyFragment = not CLASSIC_FEATURES and english and fragment or nil }
    for _, id in ipairs(ids) do def.ids[id] = true end
    return def
  end
  X.CONS_DEFS = {
    Family("FLASK", "Flask", { 17626, 17627, 17628, 17629 }, nil, "Flask of"),
    Family("FOOD", "Food", { 19705, 19706, 19708, 19709, 19710 }, "Well Fed"),
  }
  if CLASSIC_FEATURES then
    local elixir = Family("ELIXIR", "Elixir", {}, nil, "Elixir")
    elixir.legacyFragment = L["Elixir"]
    X.CONS_DEFS[3] = elixir
  else
    X.CONS_DEFS[3] = Family("RUNE", "Rune", {}, nil, "Augment Rune")
  end
  local drink = Family("DRINK", "Drink", { 430, 431, 432, 1133, 1135, 1137, 10250, 22734 })
  local world = Family("WORLD", "World", { 22888, 16609, 15366, 24425, 22817, 22818, 22820, 29534,
    23735, 23736, 23737, 23738, 23766, 23767, 23768, 23769 })

  local function Resolve(def, now)
    if #def.unresolved == 0 or now < def.retryAt then return end
    def.retryAt = now + 10
    for i = #def.unresolved, 1, -1 do
      local ok, name = pcall(SpellName, def.unresolved[i])
      if ok and SafeString(name) and name ~= "" then
        def.names[name] = true
        table.remove(def.unresolved, i)
      end
    end
  end

  local function OptionalAura(unit, id, now)
    local api = C_UnitAuras
    if not api then return end
    local aura
    if unit == "player" then
      if api.GetPlayerAuraBySpellID and not InCombatLockdown() then
        aura = X.QueryAura(api.GetPlayerAuraBySpellID, id)
      end
    elseif api.GetUnitAuraBySpellID then
      aura = X.QueryAura(api.GetUnitAuraBySpellID, unit, id)
    end
    -- An exact match can prove presence. Nil cannot prove absence: the unit
    -- may be out of sight or restricted. Let the bounded helpful scan decide.
    if not aura then return end
    local ok, spell, expiration, helpful, harmful = pcall(function()
      return aura.spellId, aura.expirationTime, aura.isHelpful, aura.isHarmful
    end)
    if not ok or not Readable(spell) or spell ~= id or not Readable(expiration)
      or type(expiration) ~= "number" or not (expiration == 0 or (expiration > now and expiration < math_huge)) then return end
    if type(helpful) ~= "nil" and (not Readable(helpful) or helpful ~= true) then return end
    if type(harmful) ~= "nil" and (not Readable(harmful) or harmful ~= false) then return end
    return helpful == true or harmful == false -- absence of both flags is not proof
  end

  local function Matches(def, id, name)
    if id and def.ids[id] then return true end
    if name and (def.names[name] or name == def.legacyName
      or (def.legacyFragment and name:find(def.legacyFragment, 1, true))) then return true end
    -- A known aura ID suffices for a defined ID catalogue, but neither an
    -- unreadable ID nor an untranslated name can prove absence on its own.
    if (id and next(def.ids)) or (name and (def.legacyName or def.legacyFragment
      or (next(def.names) and #def.unresolved == 0))) then return false end
  end

  function X.ObserveConsumables(unit, output, checkFood, checkDrink, optional)
    wipe(output)
    local now = GetTime()
    local remaining, unavailable = checkFood and #X.CONS_DEFS or 0, {}
    if checkFood then for _, def in ipairs(X.CONS_DEFS) do Resolve(def, now) end end
    if checkDrink then Resolve(drink, now); remaining = remaining + 1 end
    if optional then remaining = remaining + 1 end
    if optional and OptionalAura(unit, optional, now) then output.OPTIONAL, remaining = true, remaining - 1 end
    if remaining == 0 then return output end
    local drinkUnknown, optionalUnknown
    for i = 1, 40 do
      local done, name, expiry, complete, _, id = X.ReadBuff(unit, i, false, true)
      if done then
        if complete then
          if checkFood then
            for _, def in ipairs(X.CONS_DEFS) do
              if output[def.key] == nil and not unavailable[def.key]
                and (next(def.ids) or def.legacyName or def.legacyFragment) then output[def.key] = false end
            end
          end
          if checkDrink and not output.DRINK and not drinkUnknown then output.DRINK = false end
          if optional and not output.OPTIONAL and not optionalUnknown then output.OPTIONAL = false end
        end
        return output
      end
      if not expiry or expiry == 0 or expiry > now then
        if checkFood then
          for _, def in ipairs(X.CONS_DEFS) do
            local key = def.key
            if not output[key] then
              local match = Matches(def, id, name)
              if match then output[key] = true; remaining = remaining - 1
              elseif match == nil then unavailable[key] = true end
            end
          end
        end
        if checkDrink and not output.DRINK then
          local match = Matches(drink, id, name)
          if match then output.DRINK = true; remaining = remaining - 1
          elseif match == nil then drinkUnknown = true end
        end
        if optional and not output.OPTIONAL then
          if id == optional then output.OPTIONAL = true; remaining = remaining - 1
          elseif not id then optionalUnknown = true end
        end
      end
      if remaining == 0 then break end -- every requested category hit
    end
    return output
  end

  local observation = {}
  function X.ScanConsumables(unit)
    local checkFood = db.consumables
    local checkDrink = CLASSIC_FEATURES and db.drinkWatch
    if db.liteMode or not (checkFood or checkDrink) then return end
    X.ObserveConsumables(unit, observation, checkFood, checkDrink)
    if checkFood then
      for _, def in ipairs(X.CONS_DEFS) do
        local has, t = observation[def.key], X.consTally[def.key]
        if not t then t = { total = 0, miss = 0, unknown = 0 }; X.consTally[def.key] = t end
        if has == nil then t.unknown = t.unknown + 1
        else
          t.total = t.total + 1
          if not has then t.miss = t.miss + 1 end
        end
      end
    end
    return observation.DRINK
  end

  function X.WorldBuffsText()
    if not CLASSIC_FEATURES then return nil end
    local found, complete, now = {}, false, GetTime()
    Resolve(world, now)
    local unreadable = false
    for i = 1, 40 do
      local done, name, expiry, ended, _, id = X.ReadBuff("player", i, false, true)
      if done then complete = ended and not unreadable; break end
      if not expiry or expiry == 0 or expiry > now then
        local match = Matches(world, id, name)
        if match and name then
          local when, left = "", expiry and expiry > 0 and expiry - now
          if left then
            when = left >= 3600 and string_format(" ~%dh", math_floor(left / 3600))
              or string_format(" ~%dm", math_floor(left / 60))
          end
          found[#found + 1] = name .. when
        elseif match ~= false then unreadable = true end
      end
    end
    if not complete then found[#found + 1] = L["Some world buff information is unavailable."] end
    if #found > 0 then return L["World"] .. ": " .. table.concat(found, ", ") end
  end
end

do
  local current, spare = {}, {}
  local function Track(unit, now)
    if X.ReadUnitBool(UnitExists, unit) ~= true then return end
    local guid = X.UnitGUIDOf(unit)
    if not guid or current[guid] then return end
    current[guid] = true
    local dead = X.ReadUnitBool(UnitIsDeadOrGhost, unit)
    if dead == true then
      X.dead[guid], X.rezAt[guid] = now, nil
    elseif dead == false and X.dead[guid] then
      X.dead[guid], X.rezAt[guid] = nil, now
    end
  end

  function X.TrackDeaths(list)
    local now = GetTime()
    wipe(current)
    for i = 1, #list do Track(list[i], now) end
    Track("player", now)
    for guid, last in pairs(X.dead) do if not current[guid] or now - last >= 600 then X.dead[guid] = nil end end
    for guid, last in pairs(X.rezAt) do if not current[guid] or now - last >= 60 then X.rezAt[guid] = nil end end
    for guid, last in pairs(X.expiredAt) do if not current[guid] or now - last >= 10 then X.expiredAt[guid] = nil end end
    for guid, keys in pairs(X.missPrev) do
      if not current[guid] then
        X.missPrev[guid] = nil
        wipe(keys)
        spare[#spare + 1] = keys
      end
    end
  end

  function X.ResetMissingScan()
    for guid, keys in pairs(X.missNow) do
      wipe(keys)
      spare[#spare + 1] = keys
      X.missNow[guid] = nil
    end
  end

  function X.RecordMissing(guid, unit, spells, unknown)
    local previous = X.missPrev[guid]
    if unknown and not previous then return end
    local slot = #spare
    local keys = spare[slot] or {}
    spare[slot] = nil
    X.missNow[guid] = keys
    if unknown then
      for k in pairs(previous) do keys[k] = true end
      return
    end
    local expired, fall
    for _, spell in ipairs(spells) do
      local key = X.KeyOfName(spell)
      if key then
        keys[key] = true
        if previous and not previous[key] then
          local names
          for _, b in ipairs(myBuffs) do if b.name == spell then names = b.names; break end end
          local blessing = blessKeys[spell] and blessKnown[blessKeys[spell]:sub(7)]
          if HasAny(unit, names or (blessing and blessing.names) or { spell }, 0) == false then
            expired, fall = true, fall or not Single.spell[key]
          end
        end
      end
    end
    return expired, fall
  end
end

local function MeasureExpiry(unit, key, name, has, left, observe, blessing)
  if scanCtl.horizon and left and observe and X.SubgroupAllows(key, unit, true) then
    scanCtl.deadline.Add(left - 300)
    local boundary = X.Intel.Observe(unit, key, name, left, blessing)
    if boundary then scanCtl.deadline.Add(boundary) end
  end
  if has == true and left and left <= 300 then
    X.expiryTally[key] = (X.expiryTally[key] or 0) + 1
  end
end

local function Missing(unit, out, isGroup, isSelf, report, detail)
  wipe(out)
  if not report then X.remainTmp, X.auraUnknown, X.auraNeedsBuff = nil, nil, nil end
  local reviewing = report == "assignmentReview"
  local subgroupKey = detail and detail.subgroupKey
  local class = reviewing and detail.member.class
  if not reviewing then
    local ok, _, file = pcall(UnitClass, unit)
    class = ok and SafeString(file) or nil  -- class is used as a table key
  end
  if not class then
    if report == "why" then detail.rule = L["Rule unavailable"] end
    return 0, true, false
  end
  if not reviewing then X.scanUnit, X.blessingScanUnit = nil, nil end -- fresh index scans for aura readers
  local n = 0
  local unknown, checked
  local proposal, member
  if reviewing then proposal, member = detail.proposal, detail.member end
  local assignment, source, role, roleRead, manual = X.AssignmentForUnit(class, unit, isGroup, isSelf, proposal, member)
  if reviewing and not roleRead then role, roleRead = member.role, true end
  if report == "why" then
    detail.assignment = assignment ~= nil
    detail.rule = X.AssignmentRuleText(class, role, source, assignment, isGroup, manual)
  end
  for i = 1, #myBuffs do
    local b = myBuffs[i]
    local applies, outdoorThorns
    if b.self then
      applies = isSelf
    else
      outdoorThorns = assignment == nil and b.key == "THORNS" and not b.classes[class]
        and X.ThornsAnyClassOutdoors()
      applies = (b.classes[class] or outdoorThorns) and (not isSelf or db.includeSelf)
                and (isGroup or isSelf or not b.groupOnly)
      if applies and b.role then
        if not roleRead then role, roleRead = AssignedRole(unit), true end
        if role and role ~= b.role then applies = false end  -- e.g. a DPS death knight
      end
      if assignment ~= nil and not b.custom then
        applies = assignment and assignment[b.key] and (isGroup or not b.groupOnly)
          and (not b.single or applies)
      end
    end
    local eligible = (not subgroupKey or subgroupKey == b.key and not b.self)
      and applies and IsOn(b.key, b.default) and X.ContextOK(b.key)
    if report == "why" and eligible and outdoorThorns then
      detail.rule = detail.rule .. " · " .. L["Thorns: Any Class Outdoors"]
    end
    local coverage = b.key == "FORTITUDE" and X.FortitudeCoverage or HasAny
    if report == "evidence" then
      if detail.selfOnly then eligible = true end -- actual player auras, independent of tracking toggles
      local has,left
      if eligible and detail.observable then has,left=coverage(unit,b.names,0,3600000) end
      detail.record(b.key,eligible,has,left)
    elseif report == "raidCoverage" then
      if eligible and not b.self then
        local has
        if detail.observable then has = coverage(unit, b.names, 0) end
        detail.record(b.name, has)
      end
    elseif reviewing and eligible then
      out[#out + 1] = b.name
    elseif eligible then
      local thr = report and report ~= "why" and 0
        or (db.rebuffPer and db.rebuffPer[b.key]) or db.rebuff
      local has, left = coverage(unit, b.names, thr, not report and scanCtl.horizon)
      if report then
        checked = true
        if has == nil then unknown = true end
        if report == "why" and has == false and OnCooldown(b.name, detail.cooldowns) then
          detail.cooldown[#detail.cooldown + 1] = b.name
        elseif has == false then
          n = n + 1; out[n] = b.name
        end
        if report == "ready" then X.RecordReadyAura(detail, unit, b.name, b.names, has, b.key) end
      else
        if scanCtl.horizon and has ~= nil and left then scanCtl.deadline.Add(left); scanCtl.deadline.Add(left - thr) end
        if has == nil then X.auraUnknown = true
        elseif has == false then X.auraNeedsBuff = true end
        local t
        if isGroup and has ~= nil then
          t = X.tally[b.key]
          if not t then t = { total = 0, miss = 0 }; X.tally[b.key] = t end
          t.total = t.total + 1
          MeasureExpiry(unit, b.key, b.name, has, left, not b.single)
        end
        if has == false and not OnCooldown(b.name) then
          n = n + 1
          out[n] = b.name
          if t then t.miss = t.miss + 1 end
          if n == 1 and left and left > 0 then X.remainTmp = left end
        end
      end
    end
  end

  local bl, blessingSource
  local blessingDetail = report == "why" and {} or nil
  if CLASSIC_FEATURES then
    bl, blessingSource = X.BlessingForClass(class, (isGroup or isSelf) and unit, assignment, proposal, member, blessingDetail)
    if blessingDetail then
      blessingDetail.complementScope = not db.blessingComplement and "off" or isSelf and "self" or (assignment ~= nil or blessingSource) and "explicit" or "eligible"
      detail.blessingChoice = blessingDetail
    end
  end
  if report == "why" then
    if blessingSource == "exception" then detail.blessing = L["Blessing: player exception"]
    elseif blessingSource == "plan" then detail.blessing = L["Blessing: group plan"]
    elseif blessingSource == "other" then detail.blessing = L["Blessing assigned to another Paladin"] end
  end
  local blessingEligible = (not subgroupKey or subgroupKey == "BLESSINGS")
    and bl and IsOn("BLESSINGS", true) and (not isSelf or db.includeSelf)
    and X.ContextOK("BLESSINGS")
  if report == "evidence" then
    if detail.selfOnly then blessingEligible=bl~=nil end
    local has,left
    if blessingEligible and detail.observable then has,left=HasAny(unit,bl.names,0,3600000) end
    detail.record("BLESSINGS",blessingEligible,has,left)
  elseif report == "raidCoverage" then
    if blessingEligible then
      local has
      if detail.observable then has = HasAny(unit, bl.names, 0) end
      detail.record(bl.name, has)
    end
  elseif reviewing and blessingEligible then
    out[#out + 1] = bl.name
  elseif blessingEligible then
    local covered
    if db.blessingComplement and isSelf == false and assignment == nil and not blessingSource then
      local preferred = bl
      bl, covered = X.ComplementWorldBlessing(unit, class, preferred, blessingDetail)
      if report == "why" and bl ~= preferred then detail.blessing = L["Blessing: complement another Paladin"] end
    end
    local has, left = covered, nil
    local thr = report and report ~= "why" and 0 or db.rebuff
    if not has then
      has, left = HasAny(unit, bl.names, thr, not report and scanCtl.horizon)
    end
    if report then
      checked = true
      if has == nil then unknown = true end
      if report == "why" and has == false and OnCooldown(bl.name, detail.cooldowns) then
        detail.cooldown[#detail.cooldown + 1] = bl.name
      elseif has == false then n = n + 1; out[n] = bl.name end
      if report == "ready" then X.RecordReadyAura(detail, unit, bl.name, bl.names, has, "BLESSINGS") end
    else
      if scanCtl.horizon and has ~= nil and left then scanCtl.deadline.Add(left); scanCtl.deadline.Add(left - thr) end
      if has == nil then X.auraUnknown = true
      elseif has == false then X.auraNeedsBuff = true end
      local t
      if isGroup and has ~= nil then
        t = X.tally.BLESSINGS
        if not t then t = { total = 0, miss = 0 }; X.tally.BLESSINGS = t end
        t.total = t.total + 1
        MeasureExpiry(unit, "BLESSINGS", bl.name, has, left, true, bl.priorityKey)
      end
      if has == false and not OnCooldown(bl.name) then
        n = n + 1
        out[n] = bl.name
        if t then t.miss = t.miss + 1 end
        if n == 1 and left and left > 0 then X.remainTmp = left end
      end
    end
  end
  if report then return n, unknown, checked end
  if isGroup and not X.auraUnknown then
    X.tallyUnits = X.tallyUnits + 1
    if n > 0 then X.tallyMissingUnits = X.tallyMissingUnits + 1 end
  elseif isGroup then
    X.tallyUnknownUnits = X.tallyUnknownUnits + 1
  end
  return n
end

---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Publish this module's tables and accessors on the addon-private interface.
---------------------------------------------------------------------------
core.Buffs, core.BlessingsByClass, core.Ranks = myBuffs, myBlessing, ranks
core.Known, core.BlessKnown, core.BlessKeys = known, blessKnown, blessKeys
core.Missing, core.HasAny, core.Single = Missing, HasAny, Single
core.IsOn, core.OnCooldown, core.CooldownLeft = IsOn, OnCooldown, CooldownLeft
core.BuildBuffList = BuildBuffList
core.CdCache, core.CdLeftCache = cdCache, cdLeftCache
function X.ScanFaultCount() return bookState.scanFaults end
core.HasAnyBuff = function() return bookState.hasAnyBuff end
core.BookCount = function() return bookState.bookCount end
core.SessionShow = function() return bookState.sessionShow end
core.SetSessionShow = function(shown) bookState.sessionShow = shown end
core.LastError = function() return bookState.lastError end
