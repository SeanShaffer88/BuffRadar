-- BuffRadar - aggregate coverage summary and uptime presentation.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, addon = ...
local X = addon.X
local db
X.OnDBLoaded(function(value) db = value end)
local core = X.Core
local L, Ignore, myBuffs = X.L, X.Ignore, core.Buffs
local math_floor, math_ceil = math.floor, math.ceil
local string_format, table_sort = string.format, table.sort
local GetTime = GetTime

-- Widget writes only when the value actually changes (no redundant redraws).
local function SetTextIfChanged(fs, text)
  if fs.cText ~= text then fs.cText = text; fs:SetText(text) end
end
local function SetShownIfChanged(w, show)
  if (w:IsShown() and true or false) ~= show then
    if show then w:Show() else w:Hide() end
  end
end

-- Coverage-line parts (1.10.0): the line is assembled from parts, each
-- with its own switch in db.coverParts; absent means on.
local function CoverOn(part)
  local cp = db and db.coverParts
  return not cp or cp[part] ~= false
end

local function AppendBuffCoverage(parts)
  for _, b in ipairs(myBuffs) do
    local t = not b.self and X.tally[b.key] or nil
    if t and t.total > 0 then
      local nm = b.key:lower():gsub("_", " ")
      local seg = string_format("%s %d/%d", nm:sub(1, 1):upper() .. nm:sub(2),
        t.total - t.miss, t.total)
      -- A buff on a real cooldown is never counted as missing (you can't
      -- cast it anyway), so its count can look complete while people
      -- still need it -- flag the cooldown so the number isn't trusted
      -- blindly.
      local left = core.CooldownLeft(b.name)
      if left > 5 then
        seg = seg .. (left >= 60 and string_format(L[" (~%dm cd)"], math_floor(left / 60 + 0.5))
                      or string_format(L[" (~%ds cd)"], math_floor(left + 0.5)))
      end
      parts[#parts + 1] = seg
    end
  end
  local tb = X.tally.BLESSINGS
  if tb and tb.total > 0 then
    parts[#parts + 1] = string_format(L["Blessings %d/%d"], tb.total - tb.miss, tb.total)
  end
end

local function CoverageRoster()
  local nowC = GetTime()
  -- Assignment counts keyed by short name: holders are recorded as
  -- typed (often short), users are known by full name.
  local held = {}
  for _, who in pairs(X.assign) do
    local wk = Ignore.Key(who:match("^[^%-]+") or who)
    held[wk] = (held[wk] or 0) + 1
  end
  local duty = {}
  local meF = Ignore.UnitNames("player")
  if meF then
    local mk = Ignore.Key(meF:match("^[^%-]+") or meF)
    duty[#duty + 1] = (meF:match("^[^%-]+") or meF)
      .. (held[mk] and (" (" .. held[mk] .. ")") or "")
  end
  local peerNames = {}
  for k, p in pairs(X.peers) do
    if nowC - p.t < 90 then peerNames[#peerNames + 1] = k end
  end
  table_sort(peerNames)
  for _, k in ipairs(peerNames) do
    local p = X.peers[k]
    local short = (p.name:match("^[^%-]+") or p.name)
    for cname, exp in pairs(X.cover) do
      if exp > nowC and X.SameUser(p.name, cname) then
        short = short .. " (" .. L["Away"] .. ")" break
      end
    end
    local hk = Ignore.Key(p.name:match("^[^%-]+") or p.name)
    if held[hk] then short = short .. " (" .. held[hk] .. ")" end
    duty[#duty + 1] = short
  end
  if #duty > 1 then return "Radar: " .. table.concat(duty, ", ") end
end

local function ExpiringGroupBuffs()
  local worstKey, worstSoon, worstTotal = nil, 0, 0
  for key, soon in pairs(X.expiryTally) do
    local t = X.tally[key]
    if t and soon >= 3 and soon * 2 >= t.total and soon > worstSoon then
      worstKey, worstSoon, worstTotal = key, soon, t.total
    end
  end
  if worstKey then
    local nm = worstKey == "BLESSINGS" and L["Blessings"] or worstKey
    if worstKey ~= "BLESSINGS" then
      for _, def in ipairs(myBuffs) do
        if def.key == worstKey then nm = def.name break end
      end
    end
    return string_format(L["%s <5m on %d/%d"], nm, worstSoon, worstTotal)
  end
end

local function RenderCoverage(coverText, entries, n)
  if X.tallyUnits <= 1 and (X.tallyUnits == 0 or X.tallyUnknownUnits == 0) then
    SetShownIfChanged(coverText, false)
    return false
  end
  local parts = {}
  if CoverOn("progress") then
    parts[#parts + 1] = string_format(L["%d/%d fully buffed"], X.tallyUnits - X.tallyMissingUnits, X.tallyUnits)
  end
  if CoverOn("buffs") then AppendBuffCoverage(parts) end
  -- Consumable strictness (1.30.0): outside strict contexts (raid, combat,
  -- pull timer) the "context" mode leaves consumables off the coverage line;
  -- the scan keeps tallying either way. /br strict changes this.
  if db.consumables and X.ConsumStrictActive() then
    for _, cd in ipairs(X.CONS_DEFS) do
      local t = X.consTally[cd.key]
      if t then
        local text = t.total > 0 and string_format("%s %d/%d", L[cd.label], t.total - t.miss, t.total) or L[cd.label]
        parts[#parts + 1] = text .. (t.unknown > 0 and (" · " .. string_format(L["%d unknown"], t.unknown)) or "")
      end
    end
  end
  -- Coverage uptime (1.6.0): the share of grouped scans this run that
  -- found nobody missing anything. A scan-based score, reset when a
  -- Mythic+ run starts and when the group ends.
  if X.tallyUnknownUnits == 0 then
    X.upTotal = X.upTotal + 1
    if X.tallyMissingUnits == 0 then X.upFull = X.upFull + 1 end
  end
  if X.upTotal >= 10 and CoverOn("uptime") then
    parts[#parts + 1] = string_format(L["Uptime %d%%"],
      math_floor(100 * X.upFull / X.upTotal + 0.5))
  end
  if db.sync and CoverOn("roster") then parts[#parts + 1] = CoverageRoster() end
  if CoverOn("expiry") then parts[#parts + 1] = ExpiringGroupBuffs() end
  -- Weapon watch (1.7.0): when your own row isn't on the list to
  -- carry the tag, the coverage line carries the reminder instead.
  if db.weaponWatch and not db.liteMode and X.ConsumStrictActive() and X.WeaponEnchantMissing() then
    local selfListed = false
    for i = 1, n do
      if entries[i].isSelf then selfListed = true break end
    end
    if not selfListed then
      parts[#parts + 1] = L["Your weapon has no enchant"]
    end
  end
  -- World-buff watch (1.8.0): your active world buffs, with time left.
  if db.worldWatch and not db.liteMode and CoverOn("world") then
    local wb = X.WorldBuffsText()
    if wb then parts[#parts + 1] = wb end
  end
  -- Healer drinking (1.8.0): healers sitting down to drink between
  -- pulls — the group waits for them, not the other way round.
  if db.drinkWatch and not db.liteMode and CoverOn("drink") and (X.drinkHealers or 0) > 0 then
    parts[#parts + 1] = X.drinkHealers == 1 and L["Healer drinking"]
      or string_format(L["%d healers drinking"], X.drinkHealers)
  end
  -- Pull countdown (1.15.0): while a pull timer runs (Extras tracks it
  -- in X.pull), the coverage line itself counts down -- the part of the
  -- pull-timer feature 1.14.0 trimmed. The steady ticker rebuilds this
  -- line after each completed scan while the list is live, and Extras refreshes again
  -- the moment the timer ends, so the number never goes stale.
  if X.pull and X.pull.endsAt then
    local left = math_ceil(X.pull.endsAt - GetTime())
    if left > 0 then parts[#parts + 1] = string_format(L["Pull in %ds"], left) end
  end
  SetTextIfChanged(coverText, table.concat(parts, "  ·  "))
  SetShownIfChanged(coverText, #parts > 0)
  return #parts > 0
end

X.RenderWindowCoverage = RenderCoverage
