-- BuffRadar - click-to-buff list for World of Warcraft (Retail and Forever)
-- One source for both editions: the buff set and class tables are picked at
-- load from the client's interface version by Data.lua.
-- Copyright (C) 2026 Malikor
--
-- This program is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
-- GNU General Public License for more details.
--
-- You should have received a copy of the GNU General Public License
-- along with this program.  If not, see <https://www.gnu.org/licenses/>.
--
-- A small window listing nearby friendly players who are missing one of YOUR buffs.
-- Click a name to cast the next buff that player still needs. A player stays on the
-- list until every buff you can cast that suits their class has been applied.
--
-- Notes on how WoW works here:
--  * Casting from an addon requires secure buttons. Secure buttons cannot be created,
--    moved, re-pointed or shown/hidden during combat, so the list FREEZES while you
--    are in combat and catches up the moment combat ends.
--  * Players outside your party/raid are found through friendly nameplates (and your
--    target and mouseover). Turn friendly nameplates on (Shift+V, or /br plates)
--    to see strangers. There is no API that lists nearby players directly.

local ADDON, namespace = ...
local X = namespace.X

-- Cached globals: hot paths (scans and aura reads) use these locals
-- instead of a global-table lookup on every call.
local _G = _G
local pairs, ipairs, next, type, select, pcall = pairs, ipairs, next, type, select, pcall
local tostring, tonumber = tostring, tonumber
local math_min, math_max, math_floor, math_ceil, math_huge = math.min, math.max, math.floor, math.ceil, math.huge
local string_format = string.format
local table_sort = table.sort
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local UnitExists, UnitGUID, UnitIsUnit, UnitClass, UnitName, UnitLevel =
      UnitExists, UnitGUID, UnitIsUnit, UnitClass, UnitName, UnitLevel
local UnitIsPlayer, UnitIsDeadOrGhost, UnitIsConnected, UnitCanAssist, UnitIsPVP =
      UnitIsPlayer, UnitIsDeadOrGhost, UnitIsConnected, UnitCanAssist, UnitIsPVP
local SOON_DELAY = 0.1  -- event-driven refreshes are coalesced into one per 0.1s

-- Key Bindings menu labels (Bindings.xml defines the binding itself)
BINDING_HEADER_BUFFRADAR = "BuffRadar"
BINDING_CATEGORY_BUFFRADAR = "BuffRadar"
local NEXT_BINDING = "CLICK BuffRadarNextButton:LeftButton"
local MACRO_NAME = "BuffRadar"

local UPDATE_INTERVAL = 1.5  -- UI maintenance and cooldown sweep; player refreshes are event-driven
local SOUND_FILE = "Interface\\AddOns\\BuffRadar\\Media\\droplet.ogg"

-- Runtime state used across the feature modules, not SavedVariables.
do
  local shared = {
    session = {}, dead = {}, rezAt = {}, tally = {}, tallyUnits = 0,
    sessionCasts = 0, missPrev = {}, missNow = {}, expiredAt = {},
    handled = {}, asked = {}, applyFilter = true, failedTargets = {},
    prevHolder = {}, queueAt = 0, consTally = {}, assign = {}, blessPlan = {},
    peers = {}, cover = {}, myCover = false, expiryTally = {}, upTotal = 0, upFull = 0,
    search = "", offNow = {}, drinkSet = {}, buffedMe = {},
    hid = 0,  -- last unreadable aura data
  }
  for key, value in pairs(shared) do X[key] = value end
end

local CLASSIC_FEATURES = X.classic
local ALL, BUFF_DEFS = X.ALL, X.BUFF_DEFS
local BLESSINGS = X.BLESSINGS
-- (X.MANA / X.MELEE / X.TANKS / X.AURA_DEFS / X.BLESSING_PRIORITY are read
-- through X at their few use sites, to keep main-chunk locals freed.)
local db
X.OnDBLoaded(function(value) db = value end)

local function Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffBuffRadar|r: " .. tostring(msg))
end

---------------------------------------------------------------------------
-- Localization scaffolding: enUS strings are the keys. A translation file
-- can set the addon's private Locales["deDE"] before this file loads.
---------------------------------------------------------------------------
-- Every string the main window, its row tooltips and the minimap / addon-menu
-- tooltips show is listed here (the list doubles as the translator's checklist).
-- Strings with %d / %s are string.format patterns: keep the placeholders.
-- Any key a translation leaves out falls back to English.
local L = X.L
_G["BINDING_NAME_CLICK BuffRadarNextButton:LeftButton"] = L["Cast next buff"]
_G["BINDING_NAME_CLICK BuffRadarGroupButton:LeftButton"] = L["Cast next group buff"]
BINDING_NAME_BUFFRADAR_TOGGLE = L["Show / hide window"]
BINDING_NAME_BUFFRADAR_MUTE = L["Mute / unmute sound"]
BINDING_NAME_BUFFRADAR_ACTIONS = L["Open Actions"]
BINDING_NAME_BUFFRADAR_SELECT_NEXT = L["Select next player"]
BINDING_NAME_BUFFRADAR_SELECT_PREV = L["Select previous player"]

---------------------------------------------------------------------------
-- API helpers (tolerant of old and new client APIs)
---------------------------------------------------------------------------
local function SpellName(id, fallback)
  local n
  if C_Spell and C_Spell.GetSpellName then
    n = C_Spell.GetSpellName(id)
  elseif GetSpellInfo then
    n = GetSpellInfo(id)
  end
  return n or fallback
end

local iconCache = {}
local function SpellIcon(name)
  if iconCache[name] == nil then
    local tex
    if C_Spell and C_Spell.GetSpellTexture then tex = C_Spell.GetSpellTexture(name) end
    if not tex and GetSpellTexture then tex = GetSpellTexture(name) end
    iconCache[name] = tex or "Interface\\Icons\\INV_Misc_QuestionMark"
  end
  return iconCache[name]
end

local BookInfo  -- spellbook readers: block-scoped helpers (200-local limit)
do
local BANK = BOOKTYPE_SPELL or "spell"
local function BookName(i)
  if GetSpellBookItemName then
    return (GetSpellBookItemName(i, BANK))
  elseif C_SpellBook and C_SpellBook.GetSpellBookItemName and Enum and Enum.SpellBookSpellBank then
    return (C_SpellBook.GetSpellBookItemName(i, Enum.SpellBookSpellBank.Player))
  elseif GetSpellName then
    return (GetSpellName(i, BANK))
  end
end

-- name, rank text ("Rank 5" or ""), spell id
function BookInfo(i)
  local name, sub, id
  if C_SpellBook and C_SpellBook.GetSpellBookItemInfo and Enum and Enum.SpellBookSpellBank then
    local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, i, Enum.SpellBookSpellBank.Player)
    if ok and type(info) == "table" then
      name, sub, id = info.name, info.subName, info.spellID or info.actionID
    end
  end
  if not name and GetSpellBookItemName then
    name, sub = GetSpellBookItemName(i, BANK)
    if GetSpellBookItemInfo then
      local _, sid = GetSpellBookItemInfo(i, BANK)
      id = id or sid
    end
  end
  if not name then name = BookName(i) end
  return name, sub, id
end
end -- spellbook readers block

local function InRaid()
  local inRaid = X.ReadUnitBool(IsInRaid)
  if inRaid ~= nil then return inRaid end
  return (X.ReadUnitNumber(GetNumRaidMembers) or 0) > 0
end

local function InGroup()
  if X.ReadUnitBool(IsInGroup) == true or InRaid() then return true end
  return (X.ReadUnitNumber(GetNumGroupMembers) or 0) > 0
    or (X.ReadUnitNumber(GetNumPartyMembers) or 0) > 0
end

-- Non-group players are only visible to addons through friendly nameplates,
-- so this CVar decides whether strangers can be listed at all. Returns
-- true/false when the client answers, nil when it can't say.
function X.ReadBooleanCVar(name)
  local reader = (C_CVar and C_CVar.GetCVar) or GetCVar
  if not reader then return nil end
  local ok, value = pcall(reader, name)
  if not ok or not X.Readable(value) then return nil end
  if value == "1" or value == 1 or value == true then return true end
  if value == "0" or value == 0 or value == false then return false end
end

function X.FriendlyPlatesOn()
  for _, name in ipairs(X.friendlyPlateCVars) do
    local value = X.ReadBooleanCVar(name)
    if value ~= nil then return value, name end
  end
  if not ((C_CVar and C_CVar.GetCVar) or GetCVar) and GetCVarBool then
    -- A boolean-only client can establish an enabled CVar. False can also
    -- mean that the name is unsupported.
    for _, name in ipairs(X.friendlyPlateCVars) do
      local ok, value = pcall(GetCVarBool, name)
      if ok and X.Readable(value) and value == true then return true, name end
    end
  end
end

-- Major cities. Matched by map ID (both the classic-era and modern ID sets, since the
-- Forever client could use either) and by zone name as a fallback.
local CITY_MAP_IDS = {
  [1453]=true, [1454]=true, [1455]=true, [1456]=true, [1457]=true, [1458]=true, -- classic-era
  [1947]=true, [1954]=true, [1955]=true,                                        -- Exodar, Silvermoon, Shattrath
  [84]=true, [85]=true, [87]=true, [88]=true, [89]=true, [90]=true,             -- modern IDs
  [103]=true, [110]=true, [111]=true,
}
local CITY_NAMES = {
  ["Stormwind City"]=true, ["Stormwind"]=true, ["Ironforge"]=true, ["Darnassus"]=true,
  ["Orgrimmar"]=true, ["Thunder Bluff"]=true, ["Undercity"]=true,
  ["The Exodar"]=true, ["Exodar"]=true, ["Silvermoon City"]=true, ["Shattrath City"]=true,
  ["Dornogal"]=true,
}

-- Fixed AreaTable facts reviewed against AzerothCore's 3.3.5a reference:
-- https://github.com/azerothcore/wiki/blob/master/docs/cn/areatable.md
-- These are area-name lookup IDs, never UiMap IDs or proof of Forever boundaries.
-- Razor Hill Barracks is explicit; separate Booty Bay inn interiors remain unverified.
local InMajorCity
do
  local settlements = {
    {35,"Booty Bay"}, {362,"Razor Hill"}, {2337,"Razor Hill Barracks"},
    {87,"Goldshire"}, {42,"Darkshire"}, {69,"Lakeshire"}, {108,"Sentinel Hill"},
    {131,"Kharanos"}, {144,"Thelsamar"}, {150,"Menethil Harbor"}, {159,"Brill"},
    {186,"Dolanaar"}, {271,"Southshore"}, {272,"Tarren Mill"}, {367,"Sen'jin Village"},
    {378,"Camp Taurajo"}, {380,"The Crossroads"}, {392,"Ratchet"}, {415,"Astranaar"},
    {442,"Auberdine"}, {976,"Gadgetzan"}, {2255,"Everlook"},
  }
  local capitals = { {1519,"Stormwind City"}, {1637,"Orgrimmar"}, {1638,"Thunder Bluff"},
    {1537,"Ironforge"}, {1657,"Darnassus"}, {1497,"Undercity"} }
  local aliases, aliasLookup, aliasLocale
  local function Text(api, ...)
    if type(api) ~= "function" then return nil end
    local ok, value = pcall(api, ...)
    if ok and X.Readable(value) and type(value) == "string" and #value <= 128 then return value end
  end
  local function ID(value)
    if X.Readable(value) and type(value) == "number" and value > 0
        and value < 10000000 and value == math_floor(value) then return value end
  end
  local function Field(container, key)
    if not X.Readable(container) or type(container) ~= "table" then return nil end
    local ok, value = pcall(function() return container[key] end)
    if ok and X.Readable(value) then return value end
  end
  local function Names()
    local lookup = Field(_G.C_Map, "GetAreaInfo")
    if type(lookup) ~= "function" then lookup = _G.GetAreaInfo end
    local locale = Text(_G.GetLocale)
    if aliases and lookup == aliasLookup and locale == aliasLocale then return aliases end
    aliases, aliasLookup, aliasLocale = { towns = {}, cities = {} }, lookup, locale
    for _, pair in ipairs({{settlements,aliases.towns},{capitals,aliases.cities}}) do
      for _, entry in ipairs(pair[1]) do
        local name = Text(lookup, entry[1])
        if name and name ~= "" then pair[2][name] = true end
      end
    end
    return aliases
  end
  function X.InvalidateLocationNames() aliases = nil end
  function X.LocationContext()
    local zone, subzone, minimap = Text(_G.GetRealZoneText), Text(_G.GetSubZoneText), Text(_G.GetMinimapZoneText)
    local result = { kind = "unknown", evidence = "unreadable", zone = zone, subzone = subzone }
    local map = _G.C_Map
    local best = Field(map, "GetBestMapForUnit")
    if type(best) == "function" then
      local ok, value = pcall(best, "player")
      if ok then result.mapID = ID(value) end
    end
    local ok, inside = pcall(function() return _G.IsInInstance() end)
    if not ok or not X.Readable(inside) or type(inside) ~= "boolean" then return result end
    if inside then result.kind, result.evidence = "instance", "instance"; return result end
    local names = Names()
    if zone and (CITY_NAMES[zone] or names.cities[zone]) then
      result.kind, result.evidence = "city", "city_name"; return result
    end
    -- Preserve the existing supported UiMap city sets, with guarded bounded parents.
    local id, seen = result.mapID, {}
    for _ = 1, 3 do
      if not id or seen[id] then break end
      seen[id] = true
      if CITY_MAP_IDS[id] then result.kind, result.evidence = "city", "city_map"; return result end
      local read, parent = pcall(function()
        local lookup = Field(map, "GetMapInfo")
        local info = type(lookup) == "function" and lookup(id)
        return Field(info, "parentMapID")
      end)
      id = read and ID(parent) or nil
    end
    for _, current in ipairs({subzone or false, minimap or false, zone or false}) do
      if current and names.towns[current] then
        result.kind, result.evidence = "town", "town_area_name"; return result
      end
      for _, entry in ipairs(settlements) do
        if current == entry[2] then result.kind, result.evidence = "town", "town_name"; return result end
      end
    end
    if zone and zone ~= "" and (subzone ~= nil or minimap ~= nil) then result.kind, result.evidence = "other", "outdoor" end
    return result
  end
  InMajorCity = function()
    local location = X.LocationContext()
    return location.kind == "city", location.mapID, location.zone
  end
end

-- The Forever engine can hand addons "secret" values that throw when compared or used
-- as table keys. These helpers turn anything unreadable into nil instead of an error.
local function Readable(v)
  if type(v) == "nil" then return false end
  if issecretvalue then
    local ok, secret = pcall(issecretvalue, v)
    if not ok or secret then return false end
  end
  if canaccessvalue then
    local ok, can = pcall(canaccessvalue, v)
    if not ok or not can then return false end
  end
  return true
end

X.Readable = Readable  -- Extras.lua classifies API results with this

function X.IsSelf(unit)
  if not Readable(unit) or type(unit) ~= "string" then return nil end
  if unit == "player" then return true end
  local ok, same = pcall(UnitIsUnit, unit, "player")
  if ok and Readable(same) and type(same) == "boolean" then return same end
end

do
  local function RangeResult(value)
    if not Readable(value) then return nil end
    if value == true or value == 1 then return true end
    if value == false or value == 0 then return false end
  end

  local function QueryRange(api, first, second)
    local ok, value = pcall(api, first, second)
    if ok then return RangeResult(value) end
  end

  local function InRange(spell, unit, diagnostic)
    local modern = C_Spell and C_Spell.IsSpellInRange
    local legacy = IsSpellInRange
    if modern then
      local result = QueryRange(modern, spell, unit)
      if result ~= nil then return result end
    end
    if legacy then
      local result = QueryRange(legacy, spell, unit)
      if result ~= nil then return result end
    end
    -- Some Forever clients expose spell range without a readable answer.
    -- Use a checked group/interaction distance only when neither API answered.
    if UnitInRange then
      local ok, inRange, checked = pcall(UnitInRange, unit)
      if ok and RangeResult(checked) == true then
        local result = RangeResult(inRange)
        if result ~= nil then return result, true end
      end
    end
    -- CheckInteractDistance can be protected in combat, and a blocked call
    -- cannot be caught, so the fallback only runs outside lockdown.
    if CheckInteractDistance and not InCombatLockdown() then
      local result = QueryRange(CheckInteractDistance, unit, 4)
      if result ~= nil then return result, true end
    end
    -- Nothing answered. The default stays strict: an unknown range is not
    -- replaced with a guess. On a client that never answers that empties the
    -- window completely, so db.assumeRange opts into the other trade. A unit
    -- only reaches this line as a tracked nameplate or a group member, and the
    -- client has already filtered both by proximity, so the guess is a narrow
    -- one; the row is flagged estimated and a cast that is really too far just
    -- fails with the game's own out-of-range error.
    if not diagnostic then X.rangeSilent = true end
    if db.assumeRange then return true, true, true end
    return false, nil, true
  end

  function X.GroupSpellInRange(spell, unit, isSelf)
    if isSelf then return true end
    local inRange, _, unknown = InRange(spell, unit, true)
    return inRange and not unknown
  end

  function X.FilterInRange(unit, source, out, isSelf, diagnostic)
    wipe(out)
    if isSelf == nil then isSelf = X.IsSelf(unit) end
    if isSelf == nil then return 0 end
    local n, approximate, unknown, rankLimited = 0, false, false, false
    local level = CLASSIC_FEATURES and X.ReadUnitNumber(UnitLevel, unit)
    for i = 1, #source do
      local inRange, estimated, unreadable
      if X.RankTooLow(source[i], level, db.castMethod, diagnostic) then
        rankLimited = true
      elseif isSelf then
        inRange = true
      else
        inRange, estimated, unreadable = InRange(source[i], unit, diagnostic)
      end
      if unreadable then unknown = true end
      if inRange then
        n = n + 1
        out[n] = source[i]
        if n == 1 then approximate = estimated or false end
      end
    end
    return n, approximate, unknown, rankLimited
  end
end

function X.ReadRaidMarker(unit)
  local api = _G.GetRaidTargetIndex
  if not db.raidMarkers or type(api) ~= "function" then return nil end
  local ok, marker = pcall(api, unit)
  if ok and Readable(marker) and type(marker) == "number"
    and marker >= 1 and marker <= 8 and marker == math_floor(marker) then
    return marker
  end
end

local function SafeString(v)
  if not Readable(v) then return nil end
  local ok, s = pcall(tostring, v)
  return ok and s or nil
end

-- A unit flag the client may refuse to answer: true or false when it answers,
-- nil when the value is restricted. Callers decide what an unknown means,
-- because a refusal must never silently empty the whole list.
function X.ReadUnitBool(api, ...)
  if type(api) ~= "function" then return nil end
  local ok, value = pcall(api, ...)
  if not ok then return nil end
  local t = type(value)                     -- type() is safe on a restricted value
  if t == "nil" then return false end        -- the classic "1 or nil" false case
  if not Readable(value) then return nil end
  if t == "boolean" then return value end
  if t == "number" then return value ~= 0 end
end

-- Guarded unit identity reads for the scan path. A client that raises,
-- refuses or returns a protected value makes the unit absent for this scan
-- instead of aborting the whole refresh.
function X.UnitPresent(unit)
  return X.ReadUnitBool(UnitExists, unit) == true
end

function X.UnitGUIDOf(unit)
  local ok, guid = pcall(UnitGUID, unit)
  if not ok then return nil end
  guid = SafeString(guid)
  if guid and guid ~= "" then return guid end
end

function X.UnitClassToken(unit)
  local ok, _, class = pcall(UnitClass, unit)
  if ok then return SafeString(class) end
end

function X.UnitNameOf(unit)
  local ok, name = pcall(UnitName, unit)
  if ok then return SafeString(name) end
end

function X.PlayerSuspended()
  return X.playerDead == true or X.ReadUnitBool(_G.UnitIsDeadOrGhost, "player") == true
end

-- One authoritative combat gate. InCombatLockdown() can lag the first edge
-- event, so a latch is set from those events and released only after combat
-- ends. UnitAffectingCombat covers the client race where the event arrives
-- before lockdown. Every protected write and cast refresh consults this gate.
local function CombatLocked()
  local ok, locked = pcall(InCombatLockdown)
  if not ok then return true end  -- unreadable combat state is treated as unsafe
  return locked == true or locked == 1
end
function X.NoteCombatEdge(force)
  if force or CombatLocked() or X.ReadUnitBool(_G.UnitAffectingCombat, "player") == true then
    if not X.combatLatch then
      X.combatLatch = true
      if X.ClearKeybindCasts then pcall(X.ClearKeybindCasts) end
      if X.SyncCastMacro then pcall(X.SyncCastMacro, true) end
    end
    if X.Status and X.Status.Unavailable then pcall(X.Status.Unavailable, "combat") end
    return true
  end
  return false
end
function X.ReleaseCombatGate()
  if X.combatLatch and not CombatLocked()
      and X.ReadUnitBool(_G.UnitAffectingCombat, "player") ~= true then
    X.combatLatch = false
    return true
  end
  return false
end
function X.CombatSafe()
  -- Unsupported-package mode still needs a read-only queue and diagnostics;
  -- support only gates secure casting, never the observation/UI refresh path.
  if not db then return false end
  if CombatLocked()
      or X.ReadUnitBool(_G.UnitAffectingCombat, "player") == true
      or X.PlayerSuspended() then return false end
  return true
end
function X.SecureWriteAllowed()
  if not db or X.combatLatch or CombatLocked() then return false end
  local state = X.Settings and X.Settings.SaveState and X.Settings.SaveState()
  return not state
end
function X.SecureActionAllowed()
  if X.supported == false or X.macroParked or X.PlayerSuspended() then return false end
  return X.CombatSafe() and X.SecureWriteAllowed()
end

function X.ReadUnitNumber(api, ...)
  if type(api) ~= "function" then return nil end
  local ok, value = pcall(api, ...)
  if ok and Readable(value) and type(value) == "number" and value == value
      and value > -math_huge and value < math_huge then return value end
end

function X.LowMana()
  local power = X.ReadUnitNumber(_G.UnitPower, "player", 0)
  local maximum = X.ReadUnitNumber(_G.UnitPowerMax, "player", 0)
  return power ~= nil and maximum ~= nil and maximum > 0 and power / maximum * 100 < db.lowMana
end

-- Group role the player picked (dungeon finder / role check): "TANK", "HEALER"
-- or "DAMAGER"; nil for strangers, unassigned players or an unreadable answer.
local function AssignedRole(unit)
  if not UnitGroupRolesAssigned then return nil, true end
  local ok, r = pcall(UnitGroupRolesAssigned, unit)
  if not ok or (type(r) ~= "nil" and not Readable(r)) then return nil, false end
  if r == "TANK" or r == "HEALER" or r == "DAMAGER" then return r, true end
  return nil, true
end

local function GetField(t, k) return t[k] end  -- shared pcall target (no per-call closures)

do
  -- A restricted aura lookup can return zero values. An explicit nil is
  -- the normal result when the requested aura is absent.
  local function FirstResult(...)
    return select("#", ...), ...
  end
  local function Call(lookup, ...)
    return FirstResult(lookup(...))
  end
  function X.QueryAura(lookup, ...)
    local ok, count, aura = pcall(Call, lookup, ...)
    if ok and count > 0 then
      if type(aura) == "nil" then return nil, true end
      if Readable(aura) and type(aura) == "table" then return aura, true end
    end
    return nil, false
  end
  X.QueryNamedAura = X.QueryAura
end

do
  local function AuraExpiration(a)
    local ok, expiry = pcall(GetField, a, "expirationTime")
    if ok and Readable(expiry) and type(expiry) == "number" and expiry >= 0 and expiry < math_huge then
      return expiry
    end
  end

  local function SourceOwner(source)
    if not Readable(source) or type(source) ~= "string" or source == "" then return "unknown" end
    if source == "player" or source == "pet" then return "mine" end
    -- Use readable identities rather than assuming UnitIsUnit's false
    -- means a different caster on a restricted unit.
    local caster, player = X.UnitGUIDOf(source), X.UnitGUIDOf("player")
    if caster and player then return caster == player and "mine" or "other" end
    return "unknown"
  end

  local function AuraOwner(aura)
    local ok, mine = pcall(GetField, aura, "isFromPlayerOrPlayerPet")
    if ok and Readable(mine) and type(mine) == "boolean" then return mine and "mine" or "other" end
    local sourceOK, source = pcall(GetField, aura, "sourceUnit")
    return sourceOK and SourceOwner(source) or "unknown"
  end

  local function BuffTuple(...) return select("#", ...), ... end
  local function ReadLegacyBuff(unit, i) return BuffTuple(UnitBuff(unit, i)) end

  -- Forever hides aura values from addons during PvP matches and boss
  -- fights. The first unreadable name explains itself once per session, so
  -- the paused window never looks like a bug; the title shows (data hidden).
  local hiddenNoteShown
  function X.NoteHiddenData()
    X.hid = GetTime()
    if hiddenNoteShown then return end
    hiddenNoteShown = true
    Print(L["The game is hiding buff data from addons (it does this in PvP matches and boss fights). BuffRadar pauses and the title shows (data hidden) until data is readable again."])
  end

  function X.ReadBuff(unit, i, withOwner, withID, withSource)
    -- done, name, expirationTime, complete (when done), optional owner/ID/stacks/source token
    local name, expiry, owner, id, stacks, source
    local lookup = C_UnitAuras and (C_UnitAuras.GetBuffDataByIndex or C_UnitAuras.GetAuraDataByIndex)
    if lookup then
      local aura, definitive = X.QueryAura(lookup, unit, i, "HELPFUL")
      if not definitive then return true, nil, nil, false end
      if not aura then return true, nil, nil, true end
      local nameOK, value = pcall(GetField, aura, "name")
      if nameOK then name = value end
      expiry = AuraExpiration(aura)
      local stackOK, applications = pcall(GetField, aura, "applications")
      if stackOK and Readable(applications) and type(applications) == "number"
        and applications >= 0 and applications < math_huge and applications == math_floor(applications) then
        stacks = applications
      end
      if withOwner then owner = AuraOwner(aura) end
      if withID then
        local read, spell = pcall(GetField, aura, "spellId")
        if read then id = spell end
      end
      if withSource then
        local srcOK, src = pcall(GetField, aura, "sourceUnit")
        if srcOK and Readable(src) and type(src) == "string" and src ~= "" then source = src end
      end
    elseif UnitBuff then
      -- UnitBuff's rank-less return list: expirationTime, then source.
      local ok, count, value, _, stacksValue, _, _, expiration, src, _, _, spell = pcall(ReadLegacyBuff, unit, i)
      if not ok or count == 0 then return true, nil, nil, false end
      if type(value) == "nil" then return true, nil, nil, true end
      name, expiry, id = value, expiration, spell
      if Readable(stacksValue) and type(stacksValue) == "number" and stacksValue >= 0
        and stacksValue < math_huge and stacksValue == math_floor(stacksValue) then stacks = stacksValue end
      if withOwner then owner = SourceOwner(src) end
      if withSource and Readable(src) and type(src) == "string" and src ~= "" then source = src end
    else
      return true, nil, nil, false
    end
    if not Readable(name) or type(name) ~= "string" or name == "" then
      X.NoteHiddenData()
      name = nil
    end
    if withID and not (Readable(id) and X.Settings.PositiveID(id)) then id = nil end
    if not Readable(expiry) or type(expiry) ~= "number" or not (expiry >= 0 and expiry < math_huge) then expiry = nil end
    return false, name, expiry, nil, owner, id, stacks, source
  end

  local function SecondsLeft(expiry, now)
    if expiry == nil then return nil end
    if expiry == 0 then return math_huge end
    return expiry - now
  end

  -- Index fallback reuses its cache for one unit during a single scan.
  local scanCache, scanID, uncertainExpiry, complete = {}, {}, {}, false
  local function ScanInto(unit)
    wipe(scanCache)
    wipe(scanID)
    wipe(uncertainExpiry)
    X.scanUnit, complete = unit, false
    local now, namesReadable = GetTime(), true
    for i = 1, 40 do
      local done, name, expiry, ended, _, id = X.ReadBuff(unit, i, false, true)
      if done then
        complete = ended and namesReadable
        break
      elseif name then
        local seconds = SecondsLeft(expiry, now)
        local cached = scanCache[name]
        if seconds and (not cached or seconds > cached) then scanCache[name] = seconds; scanID[name] = id end
        if seconds == nil then uncertainExpiry[name] = true end
      else
        namesReadable = false
      end
    end
  end

  function X.Remaining(unit, name)
    -- Seconds left (math.huge = permanent), presence, unknown alternate
    -- timer, and the aura's spell ID when the client reports one.
    local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    if lookup then
      local aura, definitive = X.QueryNamedAura(lookup, unit, name, "HELPFUL")
      if definitive then
        if not aura then return nil, "absent" end
        local id
        local read, spell = pcall(GetField, aura, "spellId")
        if read and Readable(spell) and X.Settings.PositiveID(spell) then id = spell end
        return SecondsLeft(AuraExpiration(aura), GetTime()), "present", nil, id
      end
    end
    if X.scanUnit ~= unit then ScanInto(unit) end
    if scanCache[name] or uncertainExpiry[name] then
      return scanCache[name], "present", uncertainExpiry[name] or not complete, scanID[name]
    end
    return nil, complete and "absent" or "unknown"
  end

  -- Only used when the nearby complement option is on. The index fallback
  -- shares one walk across all the blessing families for this recipient.
  local owners, ownersComplete = {}, false
  local function MergeOwner(a, b)
    if a == "mine" or b == "mine" then return "mine" end
    if a == "unknown" or b == "unknown" then return "unknown" end
    if a == "other" or b == "other" then return "other" end
    return "absent"
  end

  local function IndexedOwner(unit, name)
    if X.blessingScanUnit ~= unit then
      wipe(owners)
      X.blessingScanUnit, ownersComplete = unit, false
      local now, readableNames = GetTime(), true
      for i = 1, 40 do
        local done, auraName, expiry, ended, owner = X.ReadBuff(unit, i, true)
        if done then ownersComplete = ended and readableNames; break end
        if not auraName then
          readableNames = false
        elseif not expiry or expiry == 0 or expiry > now then
          owners[auraName] = MergeOwner(owners[auraName], owner)
        end
      end
    end
    if owners[name] == "mine" then return "mine" end
    if not ownersComplete then return "unknown" end
    return owners[name] or "absent"
  end

  local function NamedOwner(unit, name)
    local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    if lookup then
      local aura, definitive = X.QueryNamedAura(lookup, unit, name, "HELPFUL")
      if definitive then
        if not aura then return "absent" end
        local expiry = AuraExpiration(aura)
        if expiry and expiry ~= 0 and expiry <= GetTime() then return "absent" end
        local owner = AuraOwner(aura)
        if owner ~= "unknown" then return owner end
        local indexed = IndexedOwner(unit, name)
        return indexed ~= "absent" and indexed or "unknown"
      end
    end
    return IndexedOwner(unit, name)
  end

  function X.BlessingOwner(unit, names)
    return MergeOwner(NamedOwner(unit, names[1]), NamedOwner(unit, names[2]))
  end

  -- Diagnostics get private scratch caches, then restore the scan's exact state.
  -- Restoring only the unit markers would pair old markers with diagnostic data.
  function X.WithDiagnosticReads(work, ...)
    local oldScan, oldID, oldExpiry, oldComplete = scanCache, scanID, uncertainExpiry, complete
    local oldOwners, oldOwnersComplete = owners, ownersComplete
    local oldUnit, oldBlessingUnit, oldHidden = X.scanUnit, X.blessingScanUnit, X.hid
    local oldRealm = X.Ignore.realm
    scanCache, scanID, uncertainExpiry, complete, owners, ownersComplete = {}, {}, {}, false, {}, false
    X.scanUnit, X.blessingScanUnit = nil, nil
    local function finish(ok, ...)
      scanCache, scanID, uncertainExpiry, complete = oldScan, oldID, oldExpiry, oldComplete
      owners, ownersComplete = oldOwners, oldOwnersComplete
      X.scanUnit, X.blessingScanUnit, X.hid = oldUnit, oldBlessingUnit, oldHidden
      X.Ignore.realm = oldRealm
      if not ok then error((...), 0) end
      return ...
    end
    return finish(pcall(work, ...))
  end
end

---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Shared core state, owned here and published on X.Core so the feature
-- modules (Spellbook, Scan, Casting, Events, Macro) alias them at load.
---------------------------------------------------------------------------
local seen = {}      -- scan scratch: unit keys seen in the current pass
local pending = {}   -- cast-trace scratch shared by casting/events/macro
local macro = {}     -- managed cast-macro state, owned by Macro.lua
local bookState = {  -- spellbook/session scalars, owned by Spellbook.lua
  hasAnyBuff = false, bookCount = 0, cacheReady = false,
  sessionShow = false, lastError = nil, scanFaults = 0,
}
local scanCtl = { horizon = nil, deadline = {} }  -- per-scan horizon + deadline scheduler
local scanDeadline = scanCtl.deadline
function scanDeadline.Add(delay)
  if type(delay) ~= "number" or delay <= 0 or delay >= math_huge then return end
  local at = GetTime() + delay + 0.05
  if not scanDeadline.candidate or at < scanDeadline.candidate then scanDeadline.candidate = at end
end

-- Addon-private entry points. Consumers read the current queue counts and
-- session flags through accessors; the spell and entry tables are reused.
X.Print, X.L = Print, L
X.InGroup, X.InRaid = InGroup, InRaid
X.Core = {
  Addon = ADDON,
  Readable = Readable,
  SafeString = SafeString,
  GetField = GetField,
  AssignedRole = AssignedRole,
  CombatLocked = CombatLocked,
  SpellName = SpellName,
  SpellIcon = SpellIcon,
  BookName = BookName,
  BookInfo = BookInfo,
  IconCache = iconCache,
  InMajorCity = InMajorCity,
  Seen = seen,
  Pending = pending,
  Macro = macro,
  BookState = bookState,
  ScanCtl = scanCtl,
  ScanDeadline = scanDeadline,
  NextBinding = NEXT_BINDING,
  MacroName = MACRO_NAME,
  UpdateInterval = UPDATE_INTERVAL,
  SoundFile = SOUND_FILE,
  SoonDelay = SOON_DELAY,
}
