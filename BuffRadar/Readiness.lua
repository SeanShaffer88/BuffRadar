-- BuffRadar - optional personal checks for the Raid Preparation panel.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, ns = ...
local X = ns.X
local R, L, Print = {}, X.L, X.Print
X.Readiness = R

-- Ranked classic stones, including the Improved Healthstone variants.
local stones = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009,
  5510, 19010, 19011, 9421, 19012, 19013 }
local gearSlots = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
local chargeAuras = {
  { key = "INNER_FIRE", class = "PRIEST", ids = { 588, 7128, 602, 1006, 10951, 10952 } },
  { key = "LIGHTNING_SHIELD", class = "SHAMAN", ids = { 324, 325, 905, 945, 8134, 10431, 10432, 25469 } },
  { key = "EARTH_SHIELD", class = "SHAMAN", ids = { 974, 32593, 32594, 49283, 49284 } },
}
local chargeByID, lastCharges = {}, {}
for _, def in ipairs(chargeAuras) do
  for _, id in ipairs(def.ids) do chargeByID[id] = def end
end

local function Healthstone()
  local modern = C_Item and C_Item.GetItemCount
  local read = modern or GetItemCount
  local incomplete = false
  for _, id in ipairs(stones) do
    local count
    if modern then count = X.ReadUnitNumber(read, id, false, false, false, false)
    else count = X.ReadUnitNumber(read, id, false, false) end
    if count and count > 0 then return true end
    if not count or count < 0 then incomplete = true end
  end
  if not incomplete then return false end
end

local function Tuple(...) return select("#", ...), ... end
local function Durability(slot) return Tuple(GetInventoryItemDurability(slot)) end

local function Repairs()
  if type(GetInventoryItemDurability) ~= "function" then return L["Unknown"] end
  local lowest, broken, incomplete = nil, 0, false
  for _, slot in ipairs(gearSlots) do
    local ok, n, current, maximum = pcall(Durability, slot)
    if not ok or n == 0 then
      incomplete = true
    elseif type(current) ~= "nil" or type(maximum) ~= "nil" then
      if X.Readable(current) and X.Readable(maximum) and type(current) == "number" and type(maximum) == "number"
        and maximum > 0 and maximum < math.huge and current >= 0 and current <= maximum then
        local percent = math.floor(current / maximum * 100)
        lowest = math.min(lowest or 100, percent)
        if current == 0 then broken = broken + 1 end
      else
        incomplete = true
      end
    end
  end
  if not lowest then return L[incomplete and "Unknown" or "No durable equipment"] end
  local reading = broken > 0 and string.format(L["%d broken · Lowest %d%%"], broken, lowest)
    or string.format(L["Lowest %d%%"], lowest)
  if lowest <= 30 then reading = reading .. " · " .. L["Repair recommended"] end
  return incomplete and (reading .. " · " .. L["Some slots unknown"]) or reading
end

local function Presence(value)
  if value == nil then return L["Unknown"] end
  return L[value and "Present" or "Missing"]
end

local function AuraField(aura, key)
  return aura[key]
end

local function AuraStacks(aura)
  local ok, value = pcall(AuraField, aura, "applications")
  if ok and X.Readable(value) and type(value) == "number" and value >= 0
    and value < math.huge and value == math.floor(value) then return value end
end

local function PetHappiness()
  local api = C_PetInfo and C_PetInfo.GetPetHappiness
  local value = X.ReadUnitNumber(api)
  if value and value >= 1 and value <= 3 and value == math.floor(value) then return value end
end

local function SealState()
  local fragment, unreadable = L["Seal"]:lower(), false
  for i = 1, 40 do
    local done, name, expiry, complete = X.ReadBuff("player", i)
    if done then
      if complete and not unreadable then return false end
      return nil
    end
    if not name then
      unreadable = true
    elseif (not expiry or expiry == 0 or expiry > GetTime())
      and name:lower():find(fragment, 1, true) then
      return true
    end
  end
end

local function CheckChargeAuras()
  local class = X.UnitClassToken("player")
  local applicable = {}
  for _, def in ipairs(chargeAuras) do
    if def.class == class then applicable[#applicable + 1] = def end
  end
  if #applicable == 0 then return end

  local found = {}
  local auraAPI = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  if type(auraAPI) == "function" then
    for _, def in ipairs(applicable) do
      for _, id in ipairs(def.ids) do
        local aura, definitive = X.QueryAura(auraAPI, id)
        if not definitive then break end
        if aura then
          local stacks, name = AuraStacks(aura)
          local read, auraName = pcall(AuraField, aura, "name")
          if read and X.Readable(auraName) and type(auraName) == "string" and auraName ~= "" then name = auraName end
          if stacks then found[def.key] = { stacks = stacks, name = name }; break end
        end
      end
    end
  end

  local readableNames, complete = true, false
  for i = 1, 40 do
    local done, name, _, ended, _, id, stacks = X.ReadBuff("player", i, false, true)
    if done then
      complete = ended and readableNames
      break
    end
    if not name then
      readableNames = false
    elseif id and chargeByID[id] and chargeByID[id].class == class and not found[chargeByID[id].key] then
      found[chargeByID[id].key] = { stacks = stacks, name = name }
    end
  end

  for _, def in ipairs(applicable) do
    local aura = found[def.key]
    local stacks = aura and aura.stacks
    if stacks and stacks >= 0 and stacks < 3 then
      local previous = lastCharges[def.key]
      if stacks > 0 and (previous == nil or previous > 2 or stacks < previous) then
        local name = aura.name
        if not name then
          local ok, resolved = pcall(X.Core.SpellName, def.ids[1])
          if ok and X.Readable(resolved) and type(resolved) == "string" then name = resolved end
        end
        if name then Print(string.format(L["Low charges: %s (%d remaining)."], name, stacks)) end
      end
      lastCharges[def.key] = stacks
    elseif aura and stacks and stacks >= 3 then
      lastCharges[def.key] = stacks
    elseif complete then
      lastCharges[def.key] = nil
    end
  end
end

function R.OnAuraUpdate()
  local db = X.GetDB()
  if not X.classic or not db or db.liteMode or InCombatLockdown() or X.PlayerSuspended() then return end
  CheckChargeAuras()
end

local wasInDungeonOrRaid
function R.Check(trigger)
  local db = X.GetDB()
  if not X.classic or not db then return end
  local entry = trigger == "entry"
  local checkpoint = trigger == "ready" or entry
  if not checkpoint and (trigger ~= "pet" or db.petChat == false) then return end
  if entry then
    local context = X.Context()
    local inside = context == "dungeon" or context == "raid"
    if not inside then
      if context == "solo" or context == "world" or context == "pvp" then wasInDungeonOrRaid = false end
      return
    end
    if wasInDungeonOrRaid then return end
    -- Track this visit independently of whether its notification is allowed.
    wasInDungeonOrRaid = true
  end
  if db.liteMode or InCombatLockdown() or X.PlayerSuspended() then return end
  if entry and not db.enterFlash then return end

  local warnings = {}
  local function AddMissing(label)
    warnings[#warnings + 1] = string.format(L["%s missing"], label)
  end
  local class = X.UnitClassToken("player")
  if checkpoint and db.consumables then
    local observed = X.ObserveConsumables("player", {}, true, false)
    for _, def in ipairs(X.CONS_DEFS) do
      if observed[def.key] == false then AddMissing(L[def.label]) end
    end
  end
  if checkpoint and db.weaponWatch and X.WeaponCoatingState() == "missing" then
    AddMissing(L["Temporary weapon coating"])
  end
  if class == "PALADIN" and checkpoint and SealState() == false then
    AddMissing(L["Paladin seal"])
  end
  if db.petChat ~= false and (class == "HUNTER" or class == "WARLOCK") then
    local pet = X.ReadUnitBool(UnitExists, "pet")
    if pet == false then
      AddMissing(L["Active pet"])
    elseif class == "HUNTER" and pet == true then
      local happiness = PetHappiness()
      if happiness and happiness < 3 then
        warnings[#warnings + 1] = L["Pet happiness"] .. ": " .. L["Not happy"]
      end
    end
  end

  if #warnings > 0 then Print(string.format(L["Readiness alert: %s"], table.concat(warnings, ", "))) end
  if checkpoint then CheckChargeAuras() end
end

function R.Personal()
  local db = X.GetDB()
  if not X.classic or not db or db.liteMode or X.PlayerSuspended() or InCombatLockdown() then return end
  local lines = {}
  local results = X.ObserveConsumables("player", {}, true, false, db.readinessAura > 0 and db.readinessAura or nil)
  for _, def in ipairs(X.CONS_DEFS) do
    lines[#lines + 1] = { text = L[def.label], hint = Presence(results[def.key]) }
  end
  if db.readinessAura > 0 then
    local ok, name = pcall(X.Core.SpellName, db.readinessAura)
    local label = ok and X.Readable(name) and type(name) == "string" and name or "#" .. db.readinessAura
    lines[#lines + 1] = { text = L["Optional consumable"] .. " · " .. label, hint = Presence(results.OPTIONAL) }
  else
    lines[#lines + 1] = { text = L["Optional consumable"], hint = L["No aura configured"] }
  end
  lines[#lines + 1] = { text = L["Healthstone in bags"], hint = Presence(Healthstone()) }
  lines[#lines + 1] = { text = L["Equipment durability"], hint = Repairs() }
  local coating = X.WeaponCoatingState()
  lines[#lines + 1] = { text = L["Temporary weapon coating"], hint = L[coating == "present" and "Present"
    or coating == "missing" and "Missing" or coating == "na" and "Not applicable" or "Applicability unknown"] }
  local class = X.UnitClassToken("player")
  if class == "HUNTER" or class == "WARLOCK" then
    local pet = X.ReadUnitBool(UnitExists, "pet")
    lines[#lines + 1] = { text = L["Active pet"], hint = Presence(pet) }
    if class == "HUNTER" and pet == true then
      local happiness = PetHappiness()
      lines[#lines + 1] = { text = L["Pet happiness"],
        hint = happiness and (happiness == 3 and L["Happy"] or L["Not happy"]) or L["Unknown"] }
    end
  elseif class == "PALADIN" then
    lines[#lines + 1] = { text = L["Paladin seal"], hint = Presence(SealState()) }
  end
  return { members = {}, reagents = {}, personal = lines }
end

function R.SetAura(id)
  if id ~= 0 and not X.Settings.PositiveID(id) then
    Print(L["Enter a consumable aura spell ID, or 0 to clear it."])
    return false
  end
  local ok, why = X.SetPreference("readinessAura", id)
  if not ok then
    local reason = L[why == "future" and "Unavailable with settings from a newer addon version." or "Unavailable"]
    Print(reason)
    return false, reason
  end
  return true
end

function X.ShowFeedback()
  X.ShowExport("https://github.com/SeanShaffer88/BuffRadar/issues/new?template=feature_request.md", false,
    L["Copy the feedback link and open it in your browser."])
end

X.ext.feedback = function() X.ShowFeedback(); return true end
X.ext.readiness = function(rest)
  if not X.classic then X.RaidPreparationCommand("personal"); return true end
  local input = rest:lower()
  local id = input:match("^aura%s+(%S+)$")
  if id then
    if R.SetAura(id == "off" and 0 or tonumber(id)) then
      Print(string.format(L["Personal consumable aura ID: %d (0 = off)."], X.GetDB().readinessAura))
      if X.RefreshConfig then X.RefreshConfig() end
    end
  elseif input == "" or input == "personal" then
    X.RaidPreparationCommand("personal")
  elseif input == "show" or input == "hide" or input == "next" or input == "prev" then
    X.RaidPreparationCommand(input)
  else
    Print(L["Use /br readiness [personal|show|hide|next|prev] or aura <spell ID|off>."])
  end
  return true
end
