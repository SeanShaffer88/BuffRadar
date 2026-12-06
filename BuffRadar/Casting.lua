-- BuffRadar - casting decisions: rank selection, subgroup duties, group
-- blockers and offers, reagent estimates, and the secure cast click path.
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
local SafeString, SpellName = core.SafeString, core.SpellName
local AssignedRole = core.AssignedRole
local myBuffs, ranks, known, blessKnown, blessKeys = core.Buffs, core.Ranks, core.Known, core.BlessKnown, core.BlessKeys
local Missing, OnCooldown = core.Missing, core.OnCooldown
local Valid = core.Valid
local Ignore = X.Ignore
local SOUND_FILE = core.SoundFile
local UnitLevel, UnitClass, UnitGUID, UnitName = UnitLevel, UnitClass, UnitGUID, UnitName
-- Rank selection: highest rank you know that the target can receive.
-- Classic rule: a buff fails if its rank's required level is more than 10
-- above the target's level. If the client can't tell us spell levels, we
-- simply use the highest rank.
-- (Rank helpers are block-scoped; only Bind is used outside: 200-local limit.)
---------------------------------------------------------------------------
local Bind
do
local function LevelLearned(id)
  if not id then return nil end
  local fn = (C_Spell and C_Spell.GetSpellLevelLearned) or GetSpellLevelLearned
  if not fn then return nil end
  local lvl = X.ReadUnitNumber(fn, id)
  if lvl and lvl > 0 then return lvl end
end

local function RankRequirement(record, diagnostic)
  if diagnostic then return record.learned or LevelLearned(record.id) end
  if not record.learned then record.learned = LevelLearned(record.id) end
  return record.learned
end

-- Per-buff rank cap (/br rank KEY N): the highest rank a player chose to
-- cast, e.g. a cheaper Arcane Intellect while levelling. Keyed by buff key,
-- matched to the spell through the buffs you know. nil = no cap.
function X.RankCapFor(name)
  local caps = db and db.rankCap
  if not (CLASSIC_FEATURES and caps and next(caps)) then return nil end
  for _, b in ipairs(myBuffs) do
    if b.name == name then return caps[b.key] end
  end
  local key = blessKeys[name] -- normal blessings only; greater ranks have a different scale
  if key then return caps[key] end
end

-- Index of the highest rank at or below the cap (all ranks when uncapped).
local function TopRank(name, list)
  local cap, top = X.RankCapFor(name), #list
  if cap then
    top = 1
    for k = 1, #list do
      if list[k].rank <= cap then top = k end
    end
  end
  return top
end

-- Is the aura a unit already carries (identified by spell ID) a stronger
-- rank of `name` than this character can cast? A stronger rank cannot be
-- refreshed by a weaker cast -- the game answers "a more powerful spell is
-- already active" -- so flagging the holder as needing the buff is wrong at
-- any remaining duration. Two kinds of evidence, both conservative:
--   * the ID is one of the player's own rank records and its rank number
--     is above the highest rank the player may cast (rank cap included);
--   * the ID is not in the player's spellbook at all while the completed
--     book scan knows this spell: ranks are learned in ascending order, so
--     an unlearned rank of a known spell is higher than every learned one.
-- Anything unreadable or incomplete answers false (the old behaviour).
function X.StrongerAura(name, spellID)
  if not CLASSIC_FEATURES then return false end
  if not spellID or not X.Settings.PositiveID(spellID) then return false end
  local list = ranks[name]
  if not list or #list == 0 then return false end
  local allIDs = true
  for _, record in ipairs(list) do
    if record.id == spellID then
      local top = list[TopRank(name, list)]
      if record.rank and top and record.rank > 0 and top.rank and top.rank > 0 then
        return record.rank > top.rank
      end
      return false
    end
    if not record.id then allIDs = false end
  end
  return bookState.cacheReady == true and allIDs
end

local function PickRank(name, unit, targetLevel)
  local list = ranks[name]
  if not list or #list == 0 then return nil end
  if targetLevel == nil then targetLevel = unit and X.ReadUnitNumber(UnitLevel, unit) or 0 end
  local top = TopRank(name, list)
  local pick = list[top]
  if targetLevel and targetLevel > 0 then
    for k = top, 1, -1 do
      local req = RankRequirement(list[k])
      if not req or req - 10 <= targetLevel then pick = list[k]; break end
      pick = list[k]  -- keep falling back toward rank 1
    end
  end
  return pick
end

local function CastText(name, pick)
  if pick and pick.sub and pick.sub ~= "" and pick.rank > 0 then
    return name .. "(" .. pick.sub .. ")"
  end
  return name
end

function X.DefaultRank(spell, level, diagnostic)
  local list = ranks[spell]
  if not list or not level or level <= 0 then return nil end
  local top = TopRank(spell, list)
  for i = top, 1, -1 do
    local record = list[i]
    local requirement = RankRequirement(record, diagnostic)
    -- Unknown levels: cast by name (highest rank) unless a cap names a rank.
    if not requirement then return top < #list and list[top] or nil end
    if requirement - 10 <= level then return #list > 1 and record or nil end
  end
  return false
end

function X.RankTooLow(spell, level, method, diagnostic)
  return CLASSIC_FEATURES and method ~= "macro" and X.DefaultRank(spell, level, diagnostic) == false
end

function X.BindingRank(spell, unit, level, method)
  if X.RankTooLow(spell, level, method) then return false end
  if method == "target" then return X.DefaultRank(spell, level) end
  return PickRank(spell, unit, level)
end

-- Group version of a castable buff, for modifier clicks (1.14.0, Brief 3):
-- the def's groupCast (Prayer of Fortitude, Gift of the Wild, ...) or a
-- blessing's greater version; nil when the buff has none.
local function GroupSpellFor(spell)
  if not spell then return nil end
  for _, d in ipairs(X.BUFF_DEFS or {}) do
    if d.groupCast then
      local cn = d.id and SpellName(d.id, d.name) or d.name
      if cn == spell then return SpellName(d.groupCast[1], d.groupCast[2]), d.groupCast[1] end
    end
  end
  for _, b in pairs(X.BLESSINGS or {}) do
    if b.greater and SpellName(b.id, b.name) == spell then
      return SpellName(b.greater[1], b.greater[2]), b.greater[1], true
    end
  end
  local cg = db and db.customGroup and db.customGroup[spell]
  if cg then return cg end
  return nil
end
X.GroupSpellFor = GroupSpellFor

local reagents = {}
local function ReagentCount(item, cache)
  cache = cache or reagents
  local cached = cache[item]
  if cached ~= nil then return cached end
  local api = _G.C_Item and _G.C_Item.GetItemCount or _G.GetItemCount
  local count = X.ReadUnitNumber(api, item, false, false, false, false)
  cache[item] = count and count >= 0 and count or false
  return cache[item]
end

function X.InvalidateReagents()
  wipe(reagents)
end

local function UnitClassFile(unit)
  local ok, _, class = pcall(UnitClass, unit)
  return ok and SafeString(class)
end

-- A responsibility limits our queue. It is separate from the recipient's
-- saved assignment and from coverage, which always describes the whole group.
function X.SubgroupAllows(key, unit, isGroup)
  local groups = X.subgroupDuties and X.subgroupDuties[key]
  if not groups or not InRaid() then return true end
  local index = tonumber(unit:match("^raid(%d+)$"))
  if not index and _G.UnitInRaid then
    local ok, value = pcall(_G.UnitInRaid, unit)
    if not ok then return false end
    if type(value) == "nil" then return not isGroup end
    if not Readable(value) then return false end
    if type(value) == "number" and value >= 1 and value <= 40 and value == math_floor(value) then index = value end
  end
  local subgroup = index and X.RaidSubgroup(index)
  return subgroup ~= nil and groups[subgroup] == true
end

function X.SubgroupBuffKey(spell)
  for _, buff in ipairs(myBuffs) do
    if buff.name == spell and not buff.self then return buff.key end
  end
  for _, blessing in pairs(blessKnown) do
    if blessing.name == spell then return "BLESSINGS" end
  end
end

function X.FilterSubgroupDuties(unit, isGroup, spells, out)
  wipe(out)
  for _, spell in ipairs(spells) do
    local key = X.SubgroupBuffKey(spell)
    if not key or X.SubgroupAllows(key, unit, isGroup) then
      out[#out + 1] = spell
    end
  end
  return out
end

function X.SubgroupDutyOptions()
  local options = {}
  if not CLASSIC_FEATURES then return options end
  for _, buff in ipairs(myBuffs) do
    if not buff.self then options[#options + 1] = { key = buff.key, name = buff.name } end
  end
  if X.HasKnownBlessings() then options[#options + 1] = { key = "BLESSINGS", name = L["Blessings"] } end
  table_sort(options, function(a, b)
    if a.name == b.name then return a.key < b.key end
    return a.name < b.name
  end)
  return options
end

function X.GetSubgroupDuty(key)
  local groups = type(key) == "string" and Readable(key) and X.subgroupDuties and X.subgroupDuties[key]
  if not groups then return nil end
  local copy = {}
  for id in pairs(groups) do copy[id] = true end
  return copy
end

do
  local function KnownSubgroupKey(key)
    if type(key) ~= "string" or not Readable(key) then return false end
    if key == "BLESSINGS" then return X.HasKnownBlessings() end
    for _, buff in ipairs(myBuffs) do
      if buff.key == key and not buff.self then return true end
    end
    return false
  end

  function X.CanEditSubgroupDuty(key, groups)
    if not CLASSIC_FEATURES or not db or not InRaid() or InCombatLockdown() or X.PlayerSuspended()
      or not KnownSubgroupKey(key) then return false end
    if type(groups) == "nil" then return true end
    if type(groups) ~= "table" or not Readable(groups) then return false end
    for id, selected in pairs(groups) do
      if type(id) ~= "number" or not Readable(id) or id < 1 or id > 8 or id ~= math_floor(id)
        or type(selected) ~= "boolean" or not Readable(selected) or not selected then return false end
    end
    return true
  end

  function X.SetSubgroupDuty(key, groups)
    if not X.CanEditSubgroupDuty(key, groups) then return false end
    local copy
    if groups then
      copy = {}
      for id in pairs(groups) do copy[id] = true end
    end
    X.subgroupDuties = X.subgroupDuties or {}
    X.subgroupDuties[key] = copy
    X.assignmentGroupConflicts = nil
    X.Refresh()
    if X.QueueSubgroupDutyRefresh then X.QueueSubgroupDutyRefresh(key) end
    return true
  end

  X.KnownSubgroupKey = KnownSubgroupKey
end

function X.SubgroupDutyCommand(input)
  if not CLASSIC_FEATURES then return end
  if InCombatLockdown() or X.PlayerSuspended() then return end
  local key, selection = input:upper():match("^%s*(%S+)%s+(%S+)%s*$")
  if input:match("^%s*$") then
    local lines = {}
    for buffKey, groups in pairs(X.subgroupDuties or {}) do
      local selected = {}
      for i = 1, 8 do if groups[i] then selected[#selected + 1] = i end end
      lines[#lines + 1] = buffKey .. " · " .. (#selected > 0 and table.concat(selected, ", ") or L["None"])
    end
    table_sort(lines)
    if #lines == 0 then Print(L["No subgroup responsibilities."]) end
    for _, line in ipairs(lines) do Print(line) end
    local keys = {}
    for _, buff in ipairs(myBuffs) do if not buff.self then keys[#keys + 1] = buff.key end end
    if X.HasKnownBlessings() then keys[#keys + 1] = "BLESSINGS" end
    table_sort(keys)
    if #keys > 0 then Print(string_format(L["Available Buff Keys: %s"], table.concat(keys, ", "))) end
    return
  end
  if not X.KnownSubgroupKey(key) or not selection or not InRaid() then
    Print(L["In a raid, use /br subgroup BUFF 1,2,3 or ALL or NONE."])
    return
  end
  local groups, valid = X.Settings.ParseSubgroups(selection)
  if not valid then Print(L["Use subgroup numbers 1 to 8, separated by commas."]); return end
  if X.SetSubgroupDuty(key, groups) then Print(string_format(L["Subgroup responsibility updated for %s."], key)) end
end

local function AddGroupBlocker(report, member, blocker)
  if not report.first then report.first = blocker end
  local ok, guid = pcall(UnitGUID, member)
  local key = ok and Readable(guid) and type(guid) == "string" and guid ~= "" and guid or member
  if report.seen[key] then return end
  report.seen[key] = true
  report.members[#report.members + 1] = blocker
  blocker.memberKey = key
  if key ~= member then blocker.guid = key end
end

-- Broad spells use single-target fallback if the observed affected roster
-- includes someone excluded by an assignment.
local function GroupAssignmentConflict(spell, groupSpell, unit, greater, baseID, cache)
  if not X.AssignmentEnabled() or not next(db.buffAssignments) then return false end
  if not baseID or not (X.IsSelf(unit) or unit:match("^party%d+$") or unit:match("^raid%d+$")) then
    return { first = { kind = "scope", spell = groupSpell, single = spell }, members = {} }
  end
  local targetClass = greater and UnitClassFile(unit)
  if greater and not targetClass then
    return { first = { kind = "roster", spell = groupSpell, single = spell }, members = {}, incomplete = true }
  end
  local scope = targetClass and spell .. ":" .. targetClass or spell
  cache = cache or X.assignmentGroupConflicts
  if cache and cache[scope] ~= nil then return cache[scope] end
  local buffKey
  if not greater then
    for _, buff in ipairs(myBuffs) do
      if buff.name == spell and not buff.custom then buffKey = buff.key; break end
    end
    if not buffKey then return { first = { kind = "scope", spell = groupSpell, single = spell }, members = {} } end
  end
  local report = { members = {}, seen = {} }
  local rosterCount = 0
  X.ForReportRoster(function(member, exists)
    rosterCount = rosterCount + 1
    if exists and X.IsSelf(member) then return end
    local class = exists and UnitClassFile(member)
    if not class then
      report.incomplete = true
      if not report.first then report.first = { kind = "roster", spell = groupSpell, single = spell } end
      return
    end
    if greater and class ~= targetClass then return end
    local assignment, source, role, _, manual = X.AssignmentForUnit(class, member, true, false)
    if assignment == nil then return end
    local kind, blessing
    if greater then
      local selected, owner = X.BlessingForClass(class, member, assignment)
      if selected and selected.name == spell then return end
      kind, blessing = owner, selected and selected.name
    elseif assignment and assignment[buffKey] then
      return
    end
    AddGroupBlocker(report, member, { kind = kind or "rule", spell = groupSpell, single = spell,
      name = Ignore.UnitNames(member), rule = X.AssignmentRuleText(class, role, source, assignment, true, manual),
      blessing = blessing, class = class, slot = source })
  end)
  local conflict = false
  if report.first then
    local size = X.ReadUnitNumber(GetNumGroupMembers)
    if size and rosterCount < size then report.incomplete = true end
    conflict = report
  end
  if cache then cache[scope] = conflict end
  return conflict
end

function X.GroupBlockersFor(spell, name, unit, greater, baseID, preview)
  local draft = preview and preview.subgroupDuty
  if InRaid() and (draft or X.subgroupDuties and next(X.subgroupDuties)) then
    local key = X.SubgroupBuffKey(spell)
    local groups = key and X.subgroupDuties and X.subgroupDuties[key]
    if draft and draft.key == key then groups = draft.groups end
    if groups then
      local targetClass = greater and UnitClassFile(unit)
      local cache = draft and draft.key == key and draft.scopes
      local scope = targetClass or (greater and "unknown" or "raid")
      local cached = cache and cache[scope]
      local blocked, unknown
      if cached then
        blocked, unknown = cached.blocked, cached.unknown
      else
        unknown = greater and not targetClass
        local count = 0
        X.ForReportRoster(function(member, exists)
          if not exists then unknown = true; return end
          count = count + 1
          local class = greater and UnitClassFile(member)
          if not greater or not class or class == targetClass then
            local subgroup = X.RaidSubgroup(tonumber(member:match("^raid(%d+)$")))
            if not subgroup then unknown = true
            elseif not groups[subgroup] then blocked = true end
          end
        end)
        if count ~= X.ReadUnitNumber(GetNumGroupMembers) then unknown = true end
        if cache then cache[scope] = { blocked = blocked, unknown = unknown } end
      end
      if blocked or unknown then
        local kind = blocked and "subgroup" or "roster"
        return { first = { kind = kind, spell = name, single = spell }, members = {}, incomplete = unknown }, "subgroup"
      end
    end
  end
  local blocker = GroupAssignmentConflict(spell, name, unit, greater, baseID, preview and preview.conflicts)
  if greater and X.blessingExceptions and next(X.blessingExceptions) then
    local class = UnitClassFile(unit)
    local report = { first = blocker and blocker.first, members = {}, seen = {}, incomplete = blocker and blocker.incomplete }
    local rosterCount = 0
    if blocker then
      for _, member in ipairs(blocker.members) do
        report.members[#report.members + 1] = member
        report.seen[member.memberKey] = true
      end
    end
    X.ForReportRoster(function(member, exists)
      rosterCount = rosterCount + 1
      local memberClass = exists and UnitClassFile(member)
      if not memberClass then report.incomplete = true end
      if not exists or memberClass ~= class then return end
      local ok, guid = pcall(UnitGUID, member)
      local key = ok and SafeString(guid)
      if not key or key == "" then report.incomplete = true end
      local exception = key and X.blessingExceptions[key]
      local blessing = exception and blessKnown[exception]
      if blessing and (member == unit or blessing.name ~= spell) then
        AddGroupBlocker(report, member, { kind = "exception", spell = name, single = spell,
          name = Ignore.UnitNames(member), blessing = blessing.name, class = memberClass })
      end
    end)
    if report.first then
      local size = X.ReadUnitNumber(GetNumGroupMembers)
      if size and rosterCount < size then report.incomplete = true end
      return report, blocker and "assignment" or "exception"
    end
  end
  if blocker then return blocker, "assignment" end
end

-- Reapplied per roster/scan, shared by automatic, modifier and keybind offers.
function X.GroupOffer(spell, unit, preview)
  if not CLASSIC_FEATURES then return nil end
  local name, baseID, greater = GroupSpellFor(spell)
  if not name then return nil end
  local raid = InRaid()
  local valid, isSelf = Valid(unit)
  if not valid or not X.UnitGUIDOf(unit) or (not isSelf and not (InGroup()
      and (raid and unit:match("^raid%d+$") or not raid and unit:match("^party[1-4]$")))) then
    return nil, nil, nil, "target"
  end
  local list = ranks[name]
  local pick = X.BindingRank(name, unit, X.ReadUnitNumber(UnitLevel, unit), db.castMethod)
  if pick == false or (not known[name] and not (baseID and (X.ReadUnitBool(_G.IsPlayerSpell, baseID)
      or X.ReadUnitBool(_G.IsSpellKnown, baseID)))) then return nil end
  if not preview and OnCooldown(name) then return nil end
  if not preview and not X.GroupSpellInRange(name, unit, isSelf) then
    return nil, nil, nil, "range"
  end
  local blocker, reason = X.GroupBlockersFor(spell, name, unit, greater, baseID, preview)
  if blocker then return nil, nil, nil, reason, nil, blocker end
  local exact = db.castMethod ~= "macro" and pick
  local item = X.groupReagents[(exact and exact.id) or (list and list[#list].id) or baseID]
  local count = item and ReagentCount(item, preview and preview.reagents)
  if count == false or count == 0 then return nil, item, count, "reagent" end
  return name, item, count, nil, greater
end

local function ReagentName(item)
  local api = (_G.C_Item and _G.C_Item.GetItemNameByID) or _G.GetItemInfo
  if api then
    local ok, name = pcall(api, item)
    if ok and type(name) == "string" and Readable(name) and name ~= "" then return name end
  end
  return tostring(item)
end

local function GroupBlockerText(blocker)
  local name = blocker.name and blocker.name ~= "" and blocker.name or L["A group member"]
  if blocker.kind == "subgroup" then
    return string_format(L["%s could reach a subgroup outside your responsibility."], blocker.spell)
  elseif blocker.kind == "roster" then
    return string_format(L["%s could not be verified because roster information is unavailable."], blocker.spell)
  elseif blocker.kind == "scope" then
    return string_format(L["%s could not be verified because its group coverage is unknown."], blocker.spell)
  elseif blocker.kind == "exception" then
    return string_format(L["%s conflicts with %s's individual blessing exception (%s)."],
      blocker.spell, name, blocker.blessing or blocker.single)
  elseif blocker.kind == "other" then
    return string_format(L["%s is blocked because %s's blessing is assigned to another Paladin."], blocker.spell, name)
  elseif blocker.kind == "plan" then
    return string_format(L["%s is blocked because %s has a different group-plan blessing (%s)."],
      blocker.spell, name, blocker.blessing or L["Rule unavailable"])
  else
    return string_format(L["%s would reach %s, whose assignment excludes %s (%s)."],
      blocker.spell, name, blocker.single, blocker.rule)
  end
end

function X.GroupOfferReason(item, count, reason, blockers, compact)
  if reason == "target" then return L["No eligible group target."] end
  if reason == "range" then return L["Group spell range could not be confirmed."] end
  if blockers then
    local first, total = blockers.first, #blockers.members
    local text
    if compact and total > 0 then
      local template = total == 1 and L["%s is blocked by %d group member."]
        or L["%s is blocked by %d group members."]
      text = string_format(template, first.spell, total)
      if blockers.incomplete then
        text = text .. " " .. L["The blocker list may be incomplete because some roster information is unavailable."]
      end
      if first.kind == "scope" then text = text .. " " .. GroupBlockerText(first) end
    else
      text = GroupBlockerText(first)
    end
    return text .. " " .. string_format(L["Using %s on one player instead."], first.single)
  end
  if reason == "assignment" then return L["Group buff would conflict with an assignment."] end
  if reason == "exception" then return L["Group blessing would conflict with a player exception."] end
  if reason == "reagent" then
    return string_format(count == false and L["Could not check reagent: %s."] or L["Missing reagent: %s."],
      ReagentName(item))
  end
end

-- Evaluate the draft with the same range, rank and group checks as the queue.
-- The draft is passed by value for this query, never installed in session state.
function X.PreviewSubgroupDuty(key, groups)
  if not X.CanEditSubgroupDuty(key, groups) then return nil end
  local report = { members = {}, incomplete = false }
  local context = { conflicts = {}, reagents = {}, subgroupDuty = { key = key, groups = groups, scopes = {} } }
  local size = X.ReadUnitNumber(GetNumGroupMembers)
  local seenGUIDs, count, cooldowns = {}, 0, {}
  X.ForReportRoster(function(unit, exists)
    if not exists then report.incomplete = true; return end
    local guid, full, short = X.ReadyIdentity(unit)
    if not guid or guid == "" or seenGUIDs[guid] then report.incomplete = true; return end
    seenGUIDs[guid], count = true, count + 1
    local subgroup = X.RaidSubgroup(tonumber(unit:match("^raid(%d+)$"))) or 0
    local row = { name = full or short or L["Player details unavailable"], subgroup = subgroup }
    if not full or subgroup == 0 then report.incomplete = true end
    if not full or subgroup == 0 and groups then
      row.status = "unknown"
    elseif groups and not groups[subgroup] then
      row.status = "excluded"
    else
      row.status = "eligible"
    end
    report.members[#report.members + 1] = row
    if row.status ~= "eligible" then return end
    local valid, isSelf = Valid(unit)
    if not valid then row.detail = L["Currently ineligible"]; return end
    if Ignore.Has(full, short) or X.SessionHas(full, short) then row.detail = L["Ignored"]; return end
    if X.failedTargets[guid] and X.failedTargets[guid] > GetTime() then
      row.detail = L["Temporarily skipped after a failed cast"]
      return
    end
    local missing, available = {}, {}
    local detail = { subgroupKey = key, cooldown = {}, cooldowns = cooldowns }
    local _, unknown, checked = Missing(unit, missing, true, isSelf, "why", detail)
    local _, _, rangeUnknown, rankLimited = X.FilterInRange(unit, missing, available, isSelf, true)
    if unknown then row.detail = L["Buff information unavailable"]
    elseif rangeUnknown then row.detail = L["Range could not be confirmed"]
    elseif rankLimited then row.detail = L["No eligible rank or range"]
    elseif #missing > #available then row.detail = L["Out of cast range"]
    elseif #detail.cooldown > 0 then row.detail = string_format(L["On cooldown: %s"], table.concat(detail.cooldown, ", "))
    elseif #available == 0 then row.detail = checked and L["No buffs due"] or L["No applicable buffs"] end
    local spell = available[1]
    if spell then
      row.spell = spell
      local offer, item, quantity, reason, _, blockers = X.GroupOffer(spell, unit, context)
      row.group = offer
      row.fallback = X.GroupOfferReason(item, quantity, reason, blockers)
      if not offer and not row.fallback then row.fallback = L["No available group version for this target."] end
    end
  end)
  X.scanUnit = nil
  if count ~= size then report.incomplete = true end
  table_sort(report.members, function(a, b)
    if a.subgroup == b.subgroup then return a.name < b.name end
    if a.subgroup == 0 then return false end
    if b.subgroup == 0 then return true end
    return a.subgroup < b.subgroup
  end)
  return report
end

local function GroupBlockerDetails(blockers, lines, actions, origin)
  local first = blockers.first
  if #blockers.members == 0 or first.kind == "scope" then
    lines[#lines + 1] = GroupBlockerText(first)
  end
  for _, blocker in ipairs(blockers.members) do
    lines[#lines + 1] = GroupBlockerText(blocker)
    if blocker.guid and blocker.name and blocker.name ~= "" then
      if blocker.kind == "rule" and X.ValidAssignmentCell(blocker.class, blocker.slot) then
        actions[#lines] = { kind = "rule", class = blocker.class, slot = blocker.slot, guid = blocker.guid,
          origin = origin, single = blocker.single, baseline = X.GetAssignment(blocker.class, blocker.slot),
          profileRevision = X.blockerProfileRevision }
      elseif blocker.kind == "exception" then
        actions[#lines] = { kind = "exception", guid = blocker.guid, name = blocker.name, class = blocker.class,
          origin = origin, single = blocker.single, baseline = X.blessingExceptions[blocker.guid],
          profileRevision = X.blockerProfileRevision }
      end
    end
  end
  if blockers.incomplete and (#blockers.members > 0 or first.kind ~= "roster") then
    lines[#lines + 1] = L["The blocker list may be incomplete because some roster information is unavailable."]
  end
  lines[#lines + 1] = string_format(L["Using %s on one player instead."], first.single)
end

do
local function SameSnapshot(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for key, value in pairs(a) do
    if not SameSnapshot(value, b[key]) then return false end
  end
  for key in pairs(b) do
    if a[key] == nil then return false end
  end
  return true
end

local function ReviewRoster()
  local raid = InRaid()
  local size = X.ReadUnitNumber(GetNumGroupMembers)
  local incomplete = not size or size < 2 or size > (raid and 40 or 5) or size ~= math_floor(size)
  local roster, count = {}, 0
  X.ForReportRoster(function(unit, exists)
    if not exists then incomplete = true; return end
    local ok, guid = pcall(UnitGUID, unit)
    local class, isSelf = UnitClassFile(unit), X.IsSelf(unit)
    local full, short = Ignore.UnitNames(unit)
    local role, roleReadable = AssignedRole(unit)
    if not ok or not Readable(guid) or type(guid) ~= "string" or guid == "" or roster[guid]
      or not class or isSelf == nil or not full or full == "" then
      incomplete = true
      return
    end
    if not roleReadable then incomplete = true end
    local eligible = Valid(unit) and not Ignore.Has(full, short) and not X.SessionHas(full, short)
    roster[guid] = { unit = unit, guid = guid, name = full, class = class, isSelf = isSelf, role = role,
      manual = X.assignmentRoleOverrides and X.assignmentRoleOverrides[guid], eligible = eligible }
    count = count + 1
  end)
  return roster, incomplete or count ~= size, raid
end

local function StillBlocks(action, origin)
  if not origin.eligible then return false end
  local offers, offered = {}, false
  Missing(origin.unit, offers, true, origin.isSelf, "assignmentReview", { member = origin })
  for _, spell in ipairs(offers) do
    if spell == action.single then offered = true; break end
  end
  if not offered then return false end
  local name, baseID, greater = GroupSpellFor(action.single)
  if not name or (baseID and not known[name] and not X.ReadUnitBool(_G.IsPlayerSpell, baseID)
    and not X.ReadUnitBool(_G.IsSpellKnown, baseID)) then return false end
  local report = X.GroupBlockersFor(action.single, name, origin.unit, greater, baseID, { conflicts = {} })
  for _, blocker in ipairs(report and report.members or {}) do
    if blocker.kind == action.kind and blocker.guid == action.guid and blocker.class == action.class
      and (action.kind ~= "rule" or blocker.slot == action.slot) then return true end
  end
  return false
end

local function AddedOffers(before, after)
  local prior, added = {}, {}
  for _, spell in ipairs(before) do prior[spell] = true end
  for _, spell in ipairs(after) do
    if not prior[spell] then
      added[#added + 1] = spell
      prior[spell] = true
    end
  end
  return added
end

-- Compare assignment offers before aura, range, and cooldown checks so those
-- transient states cannot be mistaken for a buff gained or lost by an edit.
function X.ReviewBlockerEdit(action, value)
  if not CLASSIC_FEATURES or not db or not InGroup() or InCombatLockdown() or X.PlayerSuspended()
    or type(action) ~= "table" or action.profileRevision ~= X.blockerProfileRevision
    or type(action.guid) ~= "string" or not Readable(action.guid) or action.guid == ""
    or type(action.origin) ~= "string" or not Readable(action.origin) or action.origin == ""
    or type(action.single) ~= "string" or not Readable(action.single) or action.single == ""
    or type(action.class) ~= "string" or not Readable(action.class) then return nil end
  local proposal = { kind = action.kind, class = action.class, slot = action.slot, guid = action.guid }
  if action.kind == "rule" then
    if not X.AssignmentEnabled() or type(action.slot) ~= "string" or not Readable(action.slot)
      or not X.ValidAssignmentCell(action.class, action.slot)
      or not SameSnapshot(action.baseline, X.GetAssignment(action.class, action.slot)) then return nil end
    proposal.value = X.CopyAssignment(value)
    if type(value) ~= "nil" and proposal.value == nil then return nil end
  elseif action.kind == "exception" then
    local key = X.blessingExceptions and X.blessingExceptions[action.guid]
    local plan = X.blessPlan[action.class]
    if not key or action.baseline ~= key or not Readable(value) or type(value) ~= "string"
      or (value ~= "DEFAULT" and (not blessKnown[value] or (plan and not plan.mine))) then return nil end
    if value ~= "DEFAULT" then proposal.value = value end
  else
    return nil
  end

  local roster, incomplete, raid = ReviewRoster()
  local target, origin = roster[action.guid], roster[action.origin]
  if target and target.class ~= action.class then return nil end
  if not incomplete and (not target or not origin or not StillBlocks(action, origin)) then return nil end
  local review = { action = action, proposal = proposal, incomplete = incomplete, rows = {},
    state = { raid = raid, spec = X.spec, members = {} } }
  for guid, member in pairs(roster) do
    local before, after = {}, {}
    if member.eligible then
      Missing(member.unit, before, true, member.isSelf, "assignmentReview", { member = member })
      Missing(member.unit, after, true, member.isSelf, "assignmentReview", { member = member, proposal = proposal })
    end
    local assignment, source = X.AssignmentForUnit(member.class, member.unit, true, member.isSelf, nil, member)
    local plan = X.blessPlan[member.class]
    review.state.members[guid] = { class = member.class, name = member.name, isSelf = member.isSelf,
      role = member.role, manual = member.manual, eligible = member.eligible, source = source,
      assignment = X.CopyAssignment(assignment), plan = plan and { key = plan.key, name = plan.name, mine = plan.mine },
      exception = X.blessingExceptions and X.blessingExceptions[guid], before = before, after = after }
    local gains, losses = AddedOffers(before, after), AddedOffers(after, before)
    if #gains > 0 or #losses > 0 then
      review.rows[#review.rows + 1] = { name = member.name, gains = gains, losses = losses }
    end
  end
  table_sort(review.rows, function(a, b) return a.name < b.name end)
  return review
end

-- Configured-rule copies have their own bounded review, never blocker undo.
do
  local A, serial, pending = {}, 0, nil
  X.AssignmentCopy=A
  local function Ready()
    if not CLASSIC_FEATURES or not db then return false,"unavailable" end
    local state=X.Settings.SaveState();if state then return false,state end
    if InCombatLockdown() or X.PlayerSuspended() then return false,"combat" end
    return true
  end
  local function Selector(kind,value)
    local copy=X.Recovery.Copy(value)
    if type(copy)~="table" or type(copy.class)~="string" or not X.ValidAssignmentCell(copy.class,"ALL") then return end
    for key in pairs(copy) do if key~="class" and (kind~="cell" or key~="slot") then return end end
    if kind=="cell" and not X.ValidAssignmentCell(copy.class,copy.slot) then return end
    return {class=copy.class,slot=copy.slot}
  end
  local function Row(class)
    local row=db.buffAssignments[class] or {}
    local copied=X.Recovery.Copy(row)
    if not copied then return end
    for slot,value in pairs(copied) do
      if not X.ValidAssignmentCell(class,slot) or not SameSnapshot(value,X.CopyAssignment(value)) then return end
    end
    return copied
  end
  local function ValueKind(value) return value==nil and "default" or value==false and "none" or "custom" end
  local function Build(kind,source,dest)
    local sourceRow,destRow=Row(source.class),Row(dest.class)
    if not sourceRow or not destRow then return nil,"invalid" end
    local changes={}
    local slots=kind=="cell" and {dest.slot} or X.ASSIGNMENT_SLOTS
    for _,slot in ipairs(slots) do
      local before=destRow[slot]
      local after
      if kind=="cell" then after=sourceRow[source.slot] else after=sourceRow[slot] end
      if not SameSnapshot(before,after) then
        changes[#changes+1]={class=dest.class,slot=slot,before=X.CopyAssignment(before),after=X.CopyAssignment(after),
          beforeKind=ValueKind(before),afterKind=ValueKind(after)}
      end
    end
    local proposal
    if kind=="cell" then proposal={kind="rule",class=dest.class,slot=dest.slot,value=sourceRow[source.slot]}
    else proposal={kind="row",class=dest.class,values=sourceRow} end
    local roster,incomplete,raid={},false,false
    if InGroup() then roster,incomplete,raid=ReviewRoster() end
    local rows,state={}, {group=InGroup(),raid=raid,spec=X.spec,enabled=db.assignmentEnabled,
      revision=X.blockerProfileRevision,members={}}
    for guid,member in pairs(roster) do
      local before,after={},{}
      if member.eligible then
        Missing(member.unit,before,true,member.isSelf,"assignmentReview",{member=member})
        Missing(member.unit,after,true,member.isSelf,"assignmentReview",{member=member,proposal=proposal})
      end
      state.members[guid]={unit=member.unit,name=member.name,class=member.class,role=member.role,
        manual=member.manual,eligible=member.eligible,isSelf=member.isSelf,before=before,after=after,
        plan=X.blessPlan[member.class],exception=X.blessingExceptions and X.blessingExceptions[guid]}
      local gains,losses=AddedOffers(before,after),AddedOffers(after,before)
      if #gains>0 or #losses>0 then rows[#rows+1]={name=member.name,gains=gains,losses=losses} end
    end
    table_sort(rows,function(a,b) return a.name<b.name end)
    local model={kind=kind,source=source,dest=dest,changes=changes,rows=rows,incomplete=incomplete}
    local copied=X.Recovery.Copy({sourceRow=sourceRow,destRow=destRow,state=state,model=model})
    if not copied then return nil,"limit" end
    return copied
  end
  function A.Stage(kind,source,dest)
    local ready,why=Ready();if not ready then return nil,why end
    if kind~="cell" and kind~="row" then return nil,"invalid" end
    source,dest=Selector(kind,source),Selector(kind,dest)
    if not source or not dest then return nil,"invalid" end
    local owned,reason=Build(kind,source,dest)
    if not owned then return nil,reason end
    serial=serial+1;owned.model.id=serial
    owned.db,owned.generation=db,X.Preferences.Generation()
    pending=owned
    return X.Recovery.Copy(owned.model)
  end
  function A.Review(draft)
    local ready,why=Ready();if not ready then return nil,why end
    if type(draft)~="table" or not pending or not Readable(draft.id) or draft.id~=pending.model.id then return nil,"invalid" end
    if pending.db~=db or pending.generation~=X.Preferences.Generation() then return nil,"generation" end
    local old=pending.model
    local current,reason=Build(old.kind,old.source,old.dest)
    if not current then return nil,reason end
    if current.model.incomplete then return nil,"unavailable" end
    if not SameSnapshot(current.sourceRow,pending.sourceRow) or not SameSnapshot(current.destRow,pending.destRow)
      or not SameSnapshot(current.state,pending.state) then return nil,"conflict" end
    return X.Recovery.Copy(old)
  end
  function A.Apply(draft)
    local reviewed,why=A.Review(draft);if not reviewed then return false,why end
    local model=pending.model
    local nextMap=X.Recovery.Copy(db.buffAssignments)
    if not nextMap then return false,"limit" end
    local row=nextMap[model.dest.class] or {}
    for _,change in ipairs(model.changes) do row[change.slot]=X.CopyAssignment(change.after) end
    nextMap[model.dest.class]=next(row) and row or nil
    if not SameSnapshot(nextMap,X.CopyAssignments(nextMap)) then return false,"invalid" end
    if #model.changes==0 then pending=nil;return true end
    local oldMap,oldUndo,oldRevision,oldConflicts=db.buffAssignments,X.blockerUndo,X.blockerProfileRevision,X.assignmentGroupConflicts
    db.buffAssignments=nextMap
    X.blockerUndo,X.assignmentGroupConflicts=nil,nil
    X.blockerProfileRevision=(X.blockerProfileRevision or 0)+1
    local ok=pcall(X.SettingsChanged,{buffAssignments=true,profile=true})
    if not ok then
      db.buffAssignments,X.blockerUndo,X.blockerProfileRevision,X.assignmentGroupConflicts=oldMap,oldUndo,oldRevision,oldConflicts
      pcall(X.SettingsChanged,{profile=true});return false,"invalid"
    end
    pending=nil;return true
  end
  X.OnDBLoaded(function() pending=nil end)
end

function X.ApplyBlockerEdit(action, value, previous)
  if not previous or previous.action ~= action or previous.incomplete then return false end
  local fresh = X.ReviewBlockerEdit(action, value)
  if not fresh then return false end
  if fresh.incomplete or not SameSnapshot(previous.proposal, fresh.proposal)
    or not SameSnapshot(previous.state, fresh.state) then return false, fresh end
  if InCombatLockdown() or X.PlayerSuspended() then return false end
  local prior, applied = action.baseline
  local after = fresh.proposal.value
  if SameSnapshot(prior, after) then return true end
  if action.kind == "rule" then applied = X.SetAssignment(action.class, action.slot, after)
  else applied = X.SetBlessingExceptionForGUID(action.guid, after or "DEFAULT") ~= nil end
  if applied then
    X.blockerUndo = { kind = action.kind, guid = action.guid, class = action.class, slot = action.slot,
      revision = X.blockerProfileRevision, prior = prior, after = after }
  end
  return applied
end

function X.UndoBlockerEdit()
  if not CLASSIC_FEATURES or not db or InCombatLockdown() or X.PlayerSuspended() then return end
  local undo = X.blockerUndo
  if not undo then return false, "There is no blocker edit to undo." end
  local function expired()
    X.blockerUndo = nil
    return false, "The blocker edit can no longer be undone."
  end
  if not InGroup() or undo.revision ~= X.blockerProfileRevision then return expired() end
  local roster, incomplete = ReviewRoster()
  if incomplete then return false, "The group could not be checked. Try Undo again when roster information is available." end
  local member = roster[undo.guid]
  if not member or member.class ~= undo.class then return expired() end
  local applied
  if undo.kind == "rule" then
    if not X.AssignmentEnabled() or not SameSnapshot(undo.after, X.GetAssignment(undo.class, undo.slot)) then
      return expired()
    end
    applied = X.SetAssignment(undo.class, undo.slot, undo.prior)
  else
    local current = X.blessingExceptions and X.blessingExceptions[undo.guid]
    if current ~= undo.after then return expired() end
    applied = X.SetBlessingExceptionForGUID(undo.guid, undo.prior or "DEFAULT", true) ~= nil
  end
  if not applied then return expired() end
  X.blockerUndo = nil
  return true, "The last blocker edit was undone."
end

function X.PruneBlockerUndo()
  local undo = X.blockerUndo
  if not undo or InCombatLockdown() or X.PlayerSuspended() then return end
  if not InGroup() then X.blockerUndo = nil; return end
  local roster, incomplete = ReviewRoster()
  if not incomplete and not roster[undo.guid] then X.blockerUndo = nil end
end
end

-- Out-of-combat snapshot, separate from the live queue and secure cast rows.
function X.AssignmentPreview()
  local members = {}
  if not CLASSIC_FEATURES or not db or not InGroup() or InCombatLockdown() or X.PlayerSuspended() then return members end
  local cooldowns, groupPreview = {}, { conflicts = {}, reagents = {} }
  local size = X.ReadUnitNumber(GetNumGroupMembers)
  local limit = size and size > 0 and math_floor(size) - (InRaid() and 0 or 1) or nil
  X.ForReportRoster(function(unit, exists)
    local guid, full, short
    if exists then guid, full, short = X.ReadyIdentity(unit) end
    local row = { name = full or short or L["Player details unavailable"], identity = guid,
      buffs = {}, available = {} }
    if full then
      row.unit = unit
      row.guid, row.roleOverride, row.roleEditable, row.roleCanSet = X.AssignmentRoleEditorState(unit, exists)
    end
    members[#members + 1] = row
    local valid, isSelf = Valid(unit)
    if not exists or not guid or not full then
      row.rule, row.status = L["Rule unavailable"], L["Player details unavailable"]
    elseif not valid or Ignore.Has(full, short) or X.SessionHas(full, short) then
      local class = UnitClassFile(unit)
      local assignment, source, role, _, manual = X.AssignmentForUnit(class, unit, true, X.IsSelf(unit))
      row.rule = X.AssignmentRuleText(class, role, source, assignment, true, manual)
      row.status = valid and L["Ignored"] or L["Currently ineligible"]
    else
      local detail = { cooldown = {}, cooldowns = cooldowns }
      local _, unknown = Missing(unit, row.buffs, true, isSelf, "why", detail)
      row.evaluated, row.unknown = true, unknown
      row.rule = detail.rule
      local _, _, rangeUnknown, rankLimited = X.FilterInRange(unit, row.buffs, row.available, isSelf, true)
      if X.failedTargets[guid] and X.failedTargets[guid] > GetTime() then
        row.status = L["Temporarily skipped after a failed cast"]
        wipe(row.available)
      elseif unknown then row.status = L["Buff information unavailable"]
      elseif rangeUnknown then row.status = L["Range could not be confirmed"]
      elseif rankLimited then row.status = L["No eligible rank or range"]
      elseif #row.buffs > #row.available then row.status = L["Out of cast range"] end
      if #detail.cooldown > 0 then
        local note = string_format(L["On cooldown: %s"], table.concat(detail.cooldown, ", "))
        row.status = row.status and row.status .. " · " .. note or note
        for _, spell in ipairs(detail.cooldown) do row.buffs[#row.buffs + 1] = spell end
      end
      if detail.blessing then row.rule = row.rule .. " · " .. detail.blessing end
      local group, details, actions = {}, {}, {}
      for _, spell in ipairs(row.available) do
        local offer, item, count, reason, _, blocker = X.GroupOffer(spell, unit, groupPreview)
        local text = X.GroupOfferReason(item, count, reason, blocker, true)
        if blocker then GroupBlockerDetails(blocker, details, actions, guid) end
        if offer then group[#group + 1] = string_format(L["Group option: %s"], offer)
        elseif text then group[#group + 1] = blocker and text or spell .. " · " .. text end
      end
      if #group > 0 then row.group = table.concat(group, " · ") end
      if #details > 0 then row.groupDetails, row.groupActions = details, actions end
    end
  end, limit)
  -- The index fallback is a one-unit scratch buffer. Invalidate it after
  -- reading a roster so later live scans rebuild it for their own unit.
  X.scanUnit = nil
  return members
end

-- Estimate reagent use for eligible group spells independently of the automatic
-- group-cast minimum. Ordinary group versions share a spell scope; Greater
-- Blessings consume a reagent per spell and recipient class.
function X.ReagentEstimate(report)
  if not CLASSIC_FEATURES or not report then return {}, false end
  local preview = { conflicts = {}, reagents = {} }
  local needed, scopes, unclassified = {}, {}, false
  for _, person in ipairs(report.people) do
    for _, spell in ipairs(person.buffs) do
      local name, _, greater = GroupSpellFor(spell)
      if name then
        local offer, item, _, reason, _, blocker = X.GroupOffer(spell, person.unit, preview)
        local class = not greater and "" or UnitClassFile(person.unit)
        if item and class then
          local scope = name .. ":" .. class
          if scopes[scope] == nil then scopes[scope] = item
          elseif scopes[scope] ~= item then scopes[scope] = false; unclassified = true end
        elseif offer or (blocker and blocker.incomplete) or (not class and reason ~= "exception") then
          unclassified = true
        end
      end
    end
  end
  for _, item in pairs(scopes) do
    if item then needed[item] = (needed[item] or 0) + 1 end
  end
  local rows = {}
  for item, amount in pairs(needed) do
    local count = ReagentCount(item, preview.reagents)
    rows[#rows + 1] = { name = ReagentName(item), item = item,
      carried = count ~= false and count or nil, needed = amount }
  end
  table_sort(rows, function(a, b)
    if a.name == b.name then return a.item < b.item end
    return a.name < b.name
  end)
  return rows, unclassified or report.unknown > 0
end

function X.ReagentSummary(report)
  local rows, incomplete = X.ReagentEstimate(report)
  if #rows == 0 and not incomplete then return nil end
  local parts = {}
  for _, row in ipairs(rows) do
    parts[#parts + 1] = string_format("%s %s/%d", row.name, row.carried or "?", row.needed)
  end
  table_sort(parts)
  if incomplete then parts[#parts + 1] = L["some needs unknown"] end
  return string_format(L["Estimated group reagents (carried/needed): %s"], table.concat(parts, ", "))
end

local function MacroArgument(value)
  return type(value) == "string" and Readable(value) and value:find("%S") and not value:find("[%c;%[%]|]")
end

local function ExactCastName(unit)
  if CLASSIC_FEATURES then
    -- On Forever the second return is a surname, not a realm. Use the
    -- unmodified name for targeting, not a shortened name from the list.
    local ok, first, surname = pcall(_G.UnitNameUnmodified or UnitName, unit)
    if not ok or not MacroArgument(first) then return nil end
    if type(surname) == "nil" then return first end
    if not Readable(surname) then return nil end
    if surname == "" then return first end
    local constants = _G.Constants and _G.Constants.CharacterNameSeparatorConsts
    local separator = constants and constants.CHARACTERNAME_SURNAME_SEPARATOR or " "
    if MacroArgument(surname) then return first .. separator .. surname end
    return nil
  end
  local ok, full = pcall(GetUnitName or UnitName, unit, true)
  if ok and MacroArgument(full) then return full end
end

function X.NeedsExactTarget(unit, isSelf, method)
  return method == "target" and not isSelf and unit ~= "pet" and not unit:match("^party[1-4]$")
    and not unit:match("^raid%d+$") and not unit:match("^partypet[1-4]$") and not unit:match("^raidpet%d+$")
end

local function ExactCastMacro(name, text, hadTarget)
  if not MacroArgument(text) then return nil end
  -- A failed /targetexact must not leave a friendly previous target (or
  -- auto-self-cast) eligible. Restore the target, or the lack of one.
  local macro = "/cleartarget\n/targetexact " .. name .. "\n/cast [help,nodead] " .. text
    .. (hadTarget and "\n/targetlasttarget" or "\n/cleartarget")
  if #macro <= 255 then return macro end
end

function X.ExactCastBody(unit, text, shifted, hadTarget)
  local name = ExactCastName(unit)
  if name then
    return ExactCastMacro(name, text, hadTarget), shifted and ExactCastMacro(name, shifted, hadTarget)
  end
end

local function UnitCastMacro(unit, text)
  if MacroArgument(text) then
    local macro = "/cast [@" .. unit .. ",help,nodead] " .. text
    if #macro <= 255 then return macro end
  end
end

function Bind(btn, unit, spell, isSelf, pick, gspell, gpick, hadTarget)
  if not X.SecureActionAllowed() then return end
  btn:SetAttribute("shift-type1", nil)
  btn:SetAttribute("shift-spell1", nil)
  btn:SetAttribute("shift-unit1", nil)
  btn:SetAttribute("shift-macrotext1", nil)
  local method = db.castMethod
  if method == "target" then
    -- Self, party/raid and pet casts use their unit tokens directly, so
    -- your target never changes and a pet does not need a unique name.
    -- Anyone else -- nameplate, target or mouseover units, which can point at
    -- a different player by the time you click -- uses BuffYou's approach
    -- (MIT, by datdata): target them by exact name, cast the buff,
    -- then restore your previous target.
    -- PreClick checks the live GUID before acting on a reused unit token.
    btn:SetAttribute("type", nil)
    btn:SetAttribute("unit", nil)
    btn:SetAttribute("spell", nil)
    btn:SetAttribute("macrotext", nil)
    if isSelf then
      btn:SetAttribute("type", "spell")
      btn:SetAttribute("spell", (pick and pick.id) or spell)
      btn:SetAttribute("unit", "player")
      if gspell then
        btn:SetAttribute("shift-type1", "spell")
        btn:SetAttribute("shift-spell1", (gpick and gpick.id) or gspell)
        btn:SetAttribute("shift-unit1", "player")
      end
      return
    end
    if not X.NeedsExactTarget(unit, isSelf, method) then
      btn:SetAttribute("type", "spell")
      btn:SetAttribute("spell", (pick and pick.id) or spell)
      btn:SetAttribute("unit", unit)
      if gspell then
        btn:SetAttribute("shift-type1", "spell")
        btn:SetAttribute("shift-spell1", (gpick and gpick.id) or gspell)
        btn:SetAttribute("shift-unit1", unit)
      end
      return
    end
    local macro, shifted = X.ExactCastBody(unit, CastText(spell, pick), gspell and CastText(gspell, gpick), hadTarget)
    if macro then
      btn:SetAttribute("type", "macro")
      btn:SetAttribute("macrotext", macro)
      if shifted then
        btn:SetAttribute("shift-type1", "macro")
        btn:SetAttribute("shift-macrotext1", shifted)
      end
    end
  elseif method == "id" and pick and pick.id then
    btn:SetAttribute("type", "spell")
    btn:SetAttribute("unit", unit)
    btn:SetAttribute("spell", pick.id)
    btn:SetAttribute("macrotext", nil)
    if gspell then
      btn:SetAttribute("shift-type1", "spell")
      btn:SetAttribute("shift-unit1", unit)
      btn:SetAttribute("shift-spell1", (gpick and gpick.id) or gspell)
    end
  else
    -- By plain name the game casts its highest rank, so a capped buff names its rank.
    local named = method == "rank" or X.RankCapFor(spell)
    local text = UnitCastMacro(unit, named and CastText(spell, pick) or spell)
    btn:SetAttribute("type", text and "macro" or nil)
    btn:SetAttribute("unit", nil)
    btn:SetAttribute("spell", nil)
    btn:SetAttribute("macrotext", text)
    local shifted = gspell and UnitCastMacro(unit, method == "rank" and CastText(gspell, gpick) or gspell)
    if text and shifted then
      btn:SetAttribute("shift-type1", "macro")
      btn:SetAttribute("shift-macrotext1", shifted)
    end
  end
end
X.PickRank, X.CastText = PickRank, CastText

-- /br rank [KEY 1-20|max]: cap one buff at a cheaper rank (Forever).
X.ext.rank = function(rest)
  if not CLASSIC_FEATURES then Print(L["Rank caps are only available in the Forever edition."]); return true end
  if rest:lower() == "settings" then
    if X.OpenRankCapSettings then X.OpenRankCapSettings() end
    return true
  end
  local usage = L["Usage: /br rank <BUFF_KEY> <1-20|max>   (/br buffs lists keys)"]
  if rest == "" then
    local keys = {}
    for key, rank in pairs(db.rankCap or {}) do keys[#keys + 1] = key .. " " .. rank end
    table_sort(keys)
    Print(#keys > 0 and string_format(L["Rank caps: %s"], table.concat(keys, ", ")) or L["No rank caps set."])
    Print(usage)
    return true
  end
  local key, value = rest:match("^([%w_]+)%s+(%S+)$")
  if not key then Print(usage); return true end
  key = key:upper()
  local def
  for _, d in ipairs(X.BUFF_DEFS or {}) do if d.key == key then def = d; break end end
  if not def then
    local blessing = key:match("^BLESS_(%u+)$")
    def = blessing and blessKnown[blessing]
  end
  if not def then Print(L["Unknown buff key. Use /br buffs to see keys."]); return true end
  local label = def.name or key
  for _, b in ipairs(myBuffs) do if b.key == key then label = b.name; break end end
  if not X.CombatSafe() or X.combatLatch then
    Print(L["The rank limit could not be changed."]); return true
  end
  value = value:lower()
  local rank = value:match("^%d%d?$") and tonumber(value)
  if value == "max" then
    if not X.SetPreference("rankCap." .. key, nil) then
      Print(L["The rank limit could not be changed."]); return true
    end
    Print(string_format(L["%s casts its highest known rank again."], label))
  elseif rank and rank >= 1 and rank <= 20 then
    if not X.SetPreference("rankCap." .. key, rank) then
      Print(L["The rank limit could not be changed."]); return true
    end
    Print(string_format(L["%s is capped at Rank %d."], label, rank))
  else
    Print(usage)
    return true
  end
  if X.RefreshConfig then X.RefreshConfig() end
  if X.Core.QueueRefresh then X.Core.QueueRefresh() end
  return true
end
end -- Bind block

X.lastSoundAt = 0  -- shared with Coordination.lua

local function InInstanceNow()
  if IsInInstance then
    local ok, inInst, t = pcall(IsInInstance)
    if ok and inInst then return t end
  end
  return nil
end

-- live is true only for a real event (not a preview or the Test button);
-- live sounds feed the busy-sound offer (1.29.0).
local function PlayAlert(kind, live)
  if not db or not db.playSound then return end
  -- a sound chosen for this kind of alert wins; otherwise the main choice
  local choice = (kind and db.alertSounds and db.alertSounds[kind]) or db.alertSound
  if choice == "none" then return end
  if db.muteInInstance and InInstanceNow() then return end
  local sound, played = X.ALERT_SOUND[choice], false
  if sound and sound.id and PlaySound then
    local kit = SOUNDKIT and SOUNDKIT[sound.kit]
    local ok, willPlay = pcall(PlaySound, type(kit) == "number" and kit or sound.id, "Master")
    played = ok and willPlay ~= false
  end
  -- The droplet, or the fallback when a game sound is missing or refused.
  if not played and PlaySoundFile then pcall(PlaySoundFile, SOUND_FILE, "Master") end
  -- == true: a button's OnClick passes its mouse button here, which is no live event.
  if live == true and X.SoundOffer then X.SoundOffer.Note() end
end

do
local castTargetFailureGlobals = {
  "SPELL_FAILED_LINE_OF_SIGHT", "ERR_SPELL_FAILED_LINE_OF_SIGHT",
  "SPELL_FAILED_OUT_OF_RANGE", "ERR_OUT_OF_RANGE", "ERR_SPELL_OUT_OF_RANGE",
  "SPELL_FAILED_BAD_TARGETS", "ERR_INVALID_TARGET", "ERR_BADATTACKTARGET",
  "SPELL_FAILED_TARGETS_DEAD", "ERR_TARGET_DEAD",
}
local function IsTargetCastFailure(message)
  if type(message) ~= "string" then return false end
  local lower = message:lower()
  if lower:find("line of sight", 1, true) or lower:find("out of range", 1, true)
    or lower:find("too far away", 1, true) or lower:find("invalid target", 1, true)
    or lower:find("bad target", 1, true) or lower:find("target is dead", 1, true)
    or lower:find("target no longer exists", 1, true) then return true end
  for _, key in ipairs(castTargetFailureGlobals) do
    local token = _G[key]
    if Readable(token) and type(token) == "string" and token ~= "" and message == token then return true end
  end
  return false
end

local seenCastGUIDs = {}
local dispatch, awaitingSent, rowPress, recentFailure
local traceSequence = 0

local function Trace(label, ...)
  if not db or not db.clickDebug then return end
  traceSequence = traceSequence + 1
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = SafeString((select(i, ...))) or "?" end
  Print(string_format("|cffaaaaaa#%d %.3f %s: %s|r", traceSequence, GetTime(), label, table.concat(parts, ", ")))
end

local function StringField(value)
  if Readable(value) and type(value) == "string" and value ~= "" then return value end
end

local function SpellID(value)
  if Readable(value) and type(value) == "number" and value > 0
      and value < math_huge and value == math_floor(value) then return value end
end

local function CastTargetNames(unit, macro)
  local exact = macro and (macro:match("^/targetexact ([^\r\n]+)") or macro:match("\n/targetexact ([^\r\n]+)"))
  if exact then return exact, exact:lower() end
  -- Forever's NameUtil combines the two character-name fields using the
  -- client's surname separator. Treat the resulting name as an exact alias.
  local nameUtil = _G.NameUtil
  if CLASSIC_FEATURES and nameUtil and nameUtil.FormatUnitNameForDisplay then
    local ok, value = pcall(nameUtil.FormatUnitNameForDisplay, unit, true)
    local display = ok and StringField(value)
    if display then return display, display:lower() end
    return
  end
  local name, realm
  if UnitFullName then
    local ok, short, unitRealm = pcall(UnitFullName, unit)
    if not ok or (type(short) ~= "nil" and not Readable(short))
      or (type(unitRealm) ~= "nil" and not Readable(unitRealm)) then return end
    name, realm = StringField(short), StringField(unitRealm)
  end
  if not name then
    local ok, short = pcall(UnitName, unit)
    if ok then name = StringField(short) end
  end
  if not name then return end
  local localRealm = GetNormalizedRealmName and StringField(GetNormalizedRealmName())
  local full = realm or localRealm
  local preferred
  if GetUnitName then
    local ok, value = pcall(GetUnitName, unit, true)
    if ok then preferred = StringField(value) end
  end
  local localTarget = not realm or (localRealm and realm:lower() == localRealm:lower())
  if preferred and not localTarget and preferred:sub(-#realm - 1):lower() ~= "-" .. realm:lower() then
    preferred = nil
  end
  return preferred or name, full and (name .. "-" .. full):lower() or nil,
    localTarget and name:lower() or nil, preferred and preferred:lower() or nil
end

local successSerial, successObserver, successEpoch = 0, nil, 0
function X.BeginCastClick(btn, button, down, label, barBody)
  local entry = btn.entry
  Trace(label .. " pre", button, down and "down" or "up", entry and entry.missing and entry.missing[1])
  recentFailure = nil
  if dispatch then dispatch.ambiguous = true; return end
  if button ~= "LeftButton" or not db or InCombatLockdown() or X.PlayerSuspended() then
    awaitingSent, rowPress = nil, nil
    return
  end
  local now, isRow = GetTime(), label == "click"
  local previous = isRow and not down and rowPress and rowPress.button == btn and rowPress
  local waiting = awaitingSent and awaitingSent.expires > now and awaitingSent
  rowPress, awaitingSent = nil, nil
  if not entry or not entry.unit or not entry.missing or not entry.missing[1] then return end
  local shift = _G.IsShiftKeyDown and _G.IsShiftKeyDown()
    and not (_G.IsControlKeyDown and _G.IsControlKeyDown())
    and not (_G.IsAltKeyDown and _G.IsAltKeyDown()) and btn:GetAttribute("shift-type1")
  local action = shift or btn:GetAttribute("type")
  if action ~= "spell" and action ~= "macro" then return end
  local guid = entry.castGuid or entry.guid -- folded rows borrow a real recipient
  local ok, currentGUID = pcall(UnitGUID, entry.unit)
  if not guid or not ok or StringField(currentGUID) ~= guid then return end
  local macro = action == "macro" and (barBody or StringField(btn:GetAttribute(shift and "shift-macrotext1" or "macrotext")))
  if action == "macro" and not macro then return end
  local nameOfTarget, full, short, preferred = CastTargetNames(entry.unit, macro)
  if not nameOfTarget then return end
  local name = (shift and btn.bGroupSpell) or btn.bSpell or entry.missing[1]
  local id = SpellID(btn:GetAttribute(shift and "shift-spell1" or "spell"))
  if not id then
    if shift then id = SpellID(btn.bGroupID) else id = SpellID(btn.bActionID) end
  end
  local list = ranks[name]
  if not id and list and list[1] then
    local pick = (db.castMethod == "rank" or X.RankCapFor(name)) and X.PickRank(name, entry.unit) or list[#list]
    id = pick and SpellID(pick.id)
  end
  if not id and C_Spell and C_Spell.GetSpellIDForSpellIdentifier then
    local resolved, value = pcall(C_Spell.GetSpellIDForSpellIdentifier, name)
    if resolved then id = SpellID(value) end
  end
  local press = previous
  if isRow and down then
    press = { button = btn, guid = guid, id = id, spell = name }
    rowPress = press
  end
  local samePress = previous and previous.guid == guid and previous.id == id and previous.spell == name
  -- A rapid retry for the same recipient and spell is still one identifiable
  -- intent: Forever may emit SENT after PostClick, even after another click.
  local sameIntent = waiting and waiting.guid == guid and waiting.expectedID == id and waiting.spell == name
  local ambiguous = (previous and not samePress)
    or (waiting and not (samePress and waiting.press == previous) and not sameIntent)
  local keyDown = not isRow and GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
  dispatch = { button = btn, spell = name, expectedID = id, guid = guid, who = nameOfTarget,
    source = label == "click" and "row" or label == "bar macro" and "macro" or "binding",
    supportEpoch = successEpoch,
    full = full, short = short, preferred = preferred, terminals = {}, ambiguous = ambiguous,
    press = press, deferred = (isRow or label == "bar macro" or (not not down) == (not not keyDown)) and not entry.pet }
  Trace("expected", name, id, nameOfTarget, guid)
end

local function IsFailedCast(event)
  return event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_FAILED_QUIET"
end

function X.ObserveCastSuccess(observer)
  successEpoch = successEpoch + 1
  successObserver = type(observer) == "function" and observer or nil
  return successSerial
end
function X.CastSuccessSerial() return successSerial end

-- The milestone note (1.26.0): an optional, self-only chat line every n
-- casts made through BuffRadar. Off by default; /br milestone <n> chooses n.
function X.MaybeMilestone()
  local every = db and db.milestone or 0
  local total = db and db.castsTotal or 0
  if every <= 0 or total <= 0 or total % every ~= 0 then return end
  Print(string_format(L["BuffRadar milestone: %d buffs cast!"], total))
end

local function ApplyCast(cast, terminal, targetError)
  if terminal == "UNIT_SPELLCAST_SUCCEEDED" then
    local name = cast.spell
    X.failedTargets[cast.guid] = nil
    X.lastTargetCastProblem = nil
    X.sessionCasts = X.sessionCasts + 1
    db.castsTotal = (db.castsTotal or 0) + 1
    X.MaybeMilestone()
    db.stats = db.stats or {}
    if X.Settings.PlainString(name, 128) then
      if X.Settings.CanAdd(db.stats, "stats", name) then db.stats[name] = (db.stats[name] or 0) + 1 end
      if X.Settings.PlainString(cast.who, 128) then
        if #db.history >= 50 then table.remove(db.history, 1) end
        db.history[#db.history + 1] = { t = (time and time()) or 0, spell = name, who = cast.who }
      end
    end
    X.UpdateCounter()
    local key = X.KeyOfName(name)
    if key then X.SyncSend(key, cast.guid) end
    X.queueAt = GetTime()
    Trace("attributed", terminal, cast.sentGUID)
    successSerial = successSerial + 1
    if db and not db.wizardSeen then
      db.wizardSeen = true
      if X.Core.QueueRefresh then X.Core.QueueRefresh() end
    end
    if successObserver and cast.supportEpoch == successEpoch then pcall(successObserver, successSerial, cast.source, cast.sentID) end
  elseif targetError and IsFailedCast(terminal) then
    local expires = GetTime() + 30
    X.failedTargets[cast.guid] = expires
    X.lastTargetCastProblem = { guid = cast.guid, expires = expires, message = targetError }
    Print(cast.who .. ": " .. targetError)
    Trace("target skipped", cast.sentGUID)
    if X.Core.QueueRefresh then X.Core.QueueRefresh() end
  end
end

local function ConfirmCast(cast)
  local now = GetTime()
  for i = #seenCastGUIDs, 1, -1 do
    local seenCast = seenCastGUIDs[i]
    if seenCast.expires <= now then
      table.remove(seenCastGUIDs, i)
    elseif seenCast.guid == cast.sentGUID then
      return
    end
  end
  if #seenCastGUIDs == 16 then table.remove(seenCastGUIDs, 1) end
  seenCastGUIDs[#seenCastGUIDs + 1] = { guid = cast.sentGUID, expires = now + 15 }
  local terminal
  for _, outcome in ipairs(cast.terminals) do
    if outcome.guid == cast.sentGUID and outcome.id == cast.sentID then
      terminal = outcome
      break
    end
  end
  if terminal then
    ApplyCast(cast, terminal.event, cast.targetError)
    if terminal.event == "UNIT_SPELLCAST_FAILED" and not cast.hadError and terminal == cast.latestEvent then
      recentFailure = { cast = cast, event = terminal.event, time = terminal.time }
    end
    if terminal.event == "UNIT_SPELLCAST_SUCCEEDED" and X.Core.QueueRefresh then X.Core.QueueRefresh() end
    return
  end
  cast.button, cast.terminals = nil, nil
  cast.expires = now + 15
  if #pending == 8 then table.remove(pending, 1) end
  pending[#pending + 1] = cast
end

function X.EndCastClick(btn, button, down, label)
  local cast = dispatch
  Trace(label .. " post", button, down and "down" or "up", cast and cast.sentGUID)
  if not cast or cast.button ~= btn then return end
  dispatch = nil
  if cast.press and (cast.sawSent or cast.hadError or cast.ambiguous) then cast.press.settled = true end
  if cast.sentGUID and not cast.ambiguous and not cast.repeated then
    ConfirmCast(cast)
  elseif cast.deferred and cast.expectedID and not cast.sawSent and not cast.ambiguous and not cast.hadError
      and not (cast.press and cast.press.settled) then
    -- The Forever field trace showed SENT arriving after PostClick. A short
    -- window plus exact spell ID and target bounds the fallback. The client
    -- exposes no origin token for an identical manual cast in this window.
    cast.button, cast.expires = nil, GetTime() + 0.250
    awaitingSent = cast
  end
  if cast.refresh and X.Core.QueueRefresh then X.Core.QueueRefresh() end
end

function X.CastEvent(event, unit, ...)
  if event == "UI_ERROR_MESSAGE" then
    Trace(event, unit, ...)
    local message = StringField((...)) or StringField(unit)
    local failure = recentFailure
    recentFailure = nil
    if failure and failure.time == GetTime() and message and IsTargetCastFailure(message) then
      ApplyCast(failure.cast, failure.event, message)
    elseif failure then
      Trace("failure reason ignored", failure.cast.sentGUID)
    end
    if dispatch then
      dispatch.hadError = true
      if not failure and message and IsTargetCastFailure(message) then dispatch.targetError = message end
    else
      if awaitingSent and awaitingSent.press then awaitingSent.press.settled = true end
      awaitingSent = nil
    end
    return false
  end
  if StringField(unit) ~= "player" then return false end
  recentFailure = nil
  Trace(event, unit, ...)
  local cast = dispatch
  if cast then cast.latestEvent = nil end
  if event == "UNIT_SPELLCAST_SENT" then
    local deferred = not cast
    if deferred then
      cast, awaitingSent = awaitingSent, nil
      if cast and cast.expires <= GetTime() then return false end
    elseif awaitingSent then
      awaitingSent = nil -- an intervening player cast invalidates the older intent
      cast.deferred = false
    end
    if not cast then return false end
    cast.repeated = cast.press and cast.press.settled
    if cast.press then cast.press.settled = true end
    if cast.sawSent then cast.ambiguous = true; return false end
    cast.sawSent = true
    local target, guid, id = ...
    target, guid, id = StringField(target), StringField(guid), SpellID(id)
    if not target or not guid or not id then return false end
    local key = target:lower()
    if key ~= cast.full and key ~= cast.short and key ~= cast.preferred then
      Trace("target did not match", target, cast.who)
      return false
    end
    if cast.expectedID then
      if id ~= cast.expectedID then return false end
    else
      local ok, name = pcall(SpellName, id, nil)
      if not ok or StringField(name) ~= cast.spell then return false end
    end
    cast.sentGUID, cast.sentID = guid, id
    if deferred and not cast.repeated then ConfirmCast(cast) end
    return false
  end

  local guid, id = ...
  guid, id = StringField(guid), SpellID(id)
  if guid and id then
    local now = GetTime()
    for i = #pending, 1, -1 do
      local prior = pending[i]
      if prior.expires <= now then
        table.remove(pending, i)
      elseif prior.sentGUID == guid and prior.sentID == id then
        table.remove(pending, i)
        if event == "UNIT_SPELLCAST_FAILED" then
          recentFailure = { cast = prior, event = event, time = now }
        else
          ApplyCast(prior, event)
        end
        if cast and event == "UNIT_SPELLCAST_SUCCEEDED" then cast.refresh = true; return false end
        return event == "UNIT_SPELLCAST_SUCCEEDED"
      end
    end
    if cast and #cast.terminals < 8 then
      local terminal = { guid = guid, id = id, event = event, time = now }
      cast.latestEvent = terminal
      cast.terminals[#cast.terminals + 1] = terminal
    elseif cast then
      cast.ambiguous = true
    end
  end
  -- A manual buff still changes the aura list. Defer refresh during dispatch
  -- so the bookkeeping operates on the original click rather than a new row.
  if cast and event == "UNIT_SPELLCAST_SUCCEEDED" then cast.refresh = true end
  return not cast and event == "UNIT_SPELLCAST_SUCCEEDED"
end

function X.ResetCastTracking()
  dispatch, awaitingSent, rowPress, recentFailure, pending, seenCastGUIDs = nil, nil, nil, nil, {}, {}
  X.lastTargetCastProblem = nil
end

function X.ClearCastIntent()
  dispatch, awaitingSent, rowPress, recentFailure = nil, nil, nil, nil
end
end -- cast tracking

function X.RowTargetMatches(e)
  local guid = e and (e.castGuid or e.guid)
  if not guid or not e.unit then return false end
  local ok, current = pcall(UnitGUID, e.unit)
  return ok and SafeString(current) == guid
end

---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Publish this module's entry points on the addon-private interface.
---------------------------------------------------------------------------
core.Bind = Bind
core.InInstance = InInstanceNow
core.PlayAlert = PlayAlert
