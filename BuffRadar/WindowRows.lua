-- BuffRadar - row typography, visual state and tooltip content.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, addon = ...
local X = addon.X
local db
X.OnDBLoaded(function(value) db = value end)
local core = X.Core
local L, Readable = X.L, X.Readable
local SpellIcon, SpellName = core.SpellIcon, core.SpellName
local myBuffs, ALL, BUFF_DEFS, CLASSIC_FEATURES = core.Buffs, X.ALL, X.BUFF_DEFS, X.classic
local math_floor, math_min, math_max, math_huge = math.floor, math.min, math.max, math.huge
local string_format, table_sort = string.format, table.sort
local MAX_ICONS = 5
local ROW_H = X.UIStyle.Tokens.rowHeight
local function Minimal() return db and db.minimalChrome end
local function Grid() return db and db.layoutMode == "grid" end

local function SetShownIfChanged(w, show)
  if (w:IsShown() and true or false) ~= show then
    if show then w:Show() else w:Hide() end
  end
end

local function ClassColor(class)
  local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class])
         or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
  if c then return c.r, c.g, c.b end
  return 1, 1, 1
end

-- Compact badges must fit even a 38px portrait or a 16px compact row.
-- ASCII shapes work across supported client fonts. The full localized
-- meaning is always available on hover; normal list rows show that meaning.
local AVAILABILITY = {
  offline = { label = "Offline", symbol = "O" },
  dead = { label = "Dead", symbol = "X" },
  far = { label = "out of range", symbol = "R" },
  unknown = { label = "Unknown", symbol = "?" },
}

local function Row_OnEnter(self, nextBtn)
  if not self.entry then return end
  local e = self.entry
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local liveRecipient = X.UnitPresent(e.unit) and X.UnitGUIDOf(e.unit) == e.guid
  if liveRecipient then
    GameTooltip:SetUnit(e.unit)
  else
    GameTooltip:AddLine(e.name)
  end
  GameTooltip:AddLine(" ")
  local unavailable = self.brAvailability or e.everyone
  if unavailable then
    local state = AVAILABILITY[unavailable] or AVAILABILITY.unknown
    GameTooltip:AddLine(L[state.label], 1, 1, 1, true)
    if e.everyone and unavailable ~= "unknown" then
      GameTooltip:AddLine(L["Greyed: dead, offline or out of range -- nothing to cast right now."], 0.7, 0.7, 0.7, true)
    end
  else
    GameTooltip:AddLine(string_format(L["Click to cast: %s"], "|cff00ff00" .. (self.bSpellText or e.missing[1]) .. "|r"))
  end
  if not unavailable and nextBtn and nextBtn.entry == e and core.KeybindText then
    GameTooltip:AddLine(string_format(L["Cast next buff: %s"], core.KeybindText()))
  end
  if not unavailable and db.modClick and CLASSIC_FEATURES then
    local gs = self.bGroupText or self.bGroupSpell
    if gs then
      GameTooltip:AddLine(string_format(L["Shift-click to cast: %s"], "|cff00ff00" .. gs .. "|r"))
    end
    if self.bOfferReason then GameTooltip:AddLine(self.bOfferReason, 1, 0.7, 0.3, true) end
  end
  if not unavailable and e.groupCast then
    GameTooltip:AddLine(L["Group version — one cast buffs the whole party."], 0.4, 0.8, 1)
  end
  -- Tooltip detail (1.10.0): minimal stops at the cast line.
  if db.tooltipLevel == "minimal" then GameTooltip:Show() return end
  GameTooltip:AddLine(L["Right-click to ignore this player."], 0.6, 0.6, 0.6)
  GameTooltip:AddLine(L["Shift-right-click to ignore for this session only."], 0.6, 0.6, 0.6)
  GameTooltip:AddLine(L["Alt-right-click to see why they're listed."], 0.6, 0.6, 0.6)
  GameTooltip:AddLine(L["Ctrl-right-click to assist them (target their target)."], 0.6, 0.6, 0.6)
  if e.buffedYou and X.buffedMe then
    local record = X.buffedMe[e.fullName] or X.buffedMe[e.sortName]
    if record and record.names and next(record.names) then
      local list = {}
      for spell in pairs(record.names) do list[#list + 1] = spell end
      table_sort(list)
      GameTooltip:AddLine(string_format(L["Buffed you recently: %s"], table.concat(list, ", ")), 0.4, 0.9, 0.4, true)
    end
  end
  -- Buff locks (1.30.0): say why the row is listed despite the buff.
  if e.locked and e.lockList then
    GameTooltip:AddLine(string_format(L["Always listed: %s (buff lock — /br unhold releases it)"],
      table.concat(e.lockList, ", ")), 1, 0.8, 0.4, true)
  end
  if not unavailable and #e.missing > 1 then
    local rest = {}
    for i = 2, #e.missing do rest[#rest + 1] = e.missing[i] end
    GameTooltip:AddLine(string_format(L["Still needs: %s"], table.concat(rest, ", ")), 0.8, 0.8, 0.8, true)
  end
  -- The full picture (1.7.0): buffs this player HAS from your set, with
  -- the time left on each, soonest first — so a hover answers "what do
  -- they still need, and what's about to run out?" in one look.
  if unavailable ~= "unknown" and liveRecipient then
    local missSet = {}
    for _, m in ipairs(e.missing) do missSet[m] = true end
    -- Caster attribution (1.30.0): when a held buff was cast by someone
    -- else, the tooltip says who -- so you know whether it's yours to
    -- refresh or a teammate's.
    local casters = (db.tooltipCasters ~= false and X.ReadHeldCasters)
      and X.ReadHeldCasters(e.unit) or nil
    local have, seenHave = {}, {}
    for _, def in ipairs(myBuffs) do
      local nm = def.name
      if nm and not seenHave[nm] and not missSet[nm] then
        seenHave[nm] = true
        local left = X.Remaining(e.unit, nm)
        if left and left < math_huge and left > 0 then
          have[#have + 1] = { name = nm, left = left }
        end
      end
    end
    table_sort(have, function(x, y) return x.left < y.left end)
    for i = 1, math_min(6, #have) do
      local h = have[i]
      local t = h.left >= 90 and string_format(L["~%dm left"], math_floor(h.left / 60))
        or string_format(L["~%ds left"], math_floor(h.left))
      local hc = casters and casters[h.name]
      if hc and hc.by then
        t = t .. " · " .. string_format(L["cast by %s"], hc.by)
      end
      GameTooltip:AddLine(h.name .. " — " .. t, 0.55, 0.85, 0.55)
    end
  end
  -- Full tooltips (1.10.0) add the context lines: class and group, the
  -- range in words, and which other classes could cast the first buff.
  if db.tooltipLevel == "full" then
    local bits = {}
    if e.class then bits[#bits + 1] = e.class:sub(1, 1) .. e.class:sub(2):lower() end
    bits[#bits + 1] = e.group and "In your group" or "Nearby, not in your group"
    if not unavailable then bits[#bits + 1] = e.approximateRange and L["Estimated range"] or "in cast range" end
    GameTooltip:AddLine(table.concat(bits, " · "), 0.7, 0.7, 0.7)
    -- Which other classes could cast the first missing buff: scanned
    -- from the definitions on the spot (a hover is rare; no state kept).
    local _, myClass = UnitClass("player")
    local names, seenCls = {}, {}
    for _, d in ipairs(BUFF_DEFS) do
      local dn
      if d.choices then dn = SpellName(d.choices[1][1], d.choices[1][2])
      else dn = SpellName(d.id, d.name) end
      if not unavailable and dn == e.missing[1] then
        for c in pairs(d.classes or ALL) do
          if c ~= myClass and not seenCls[c] then
            seenCls[c] = true
            names[#names + 1] = c:sub(1, 1) .. c:sub(2):lower()
          end
        end
      end
    end
    table_sort(names)
    if #names > 0 then
      GameTooltip:AddLine(string.format(L["Also castable by: %s"], table.concat(names, ", ")), 0.7, 0.7, 0.7, true)
    end
  end
  GameTooltip:Show()
end

-- The name field stops this far short of the row's right edge to leave
-- room for the buff icons; it follows the icon size (1.10.0).
local function IconInset()
  local isz = (db.iconSize or 0) > 0 and db.iconSize or (db.compact and 12 or 16)
  return MAX_ICONS * (isz + 2) + 4
end


-- The name shown on a row (1.10.0): optionally with the realm, and
-- optionally shortened.
local function DispName(e)
  local nm = (db.showRealm and e.fullName) or e.name or ""
  local trim = db.nameTrim or 0
  if trim > 0 and Readable(nm) and type(nm) == "string" and #nm > trim then
    local count = 0
    -- Skip UTF-8 continuation bytes when looking for the first character
    -- beyond the display limit. Keep the engine's original text if unreadable.
    for offset in nm:gmatch("()[^\128-\191]") do
      if count == trim then return nm:sub(1, offset - 1) .. "…" end
      count = count + 1
    end
  end
  return nm
end


-- Label and symbol are keyed by the same status, not translated text.
-- Earlier entries win when more than one status applies.
local ROW_TAGS = {
  { "locked", "missing by your lock", "L" },
  { "expired", "a buff just expired", "!" },
  { "rezzed", "recently rezzed", "+" },
  { "buffedYou", "buffed you recently", "b" },
  { "queued", "up next", ">" },
  { "handled", "being buffed", "~" },
  { "mine", "your assignment", "#" },
  { "theirs", "assigned elsewhere", "x" },
  { "buddy", "buddy's watch", "&" },
  { "pinned", "pinned", "^" },
  { "weapon", "weapon enchant missing", "/" },
  { "drinking", "drinking", "o" },
  { "asked", "asked for a buff", "?" },
  { "pet", "pet", "p" },
}

local function RowTag(entry, symbols)
  for _, tag in ipairs(ROW_TAGS) do
    if entry[tag[1]] then return symbols and (tag[3] .. " " .. L[tag[2]]) or L[tag[2]] end
  end
  local left = entry.remain1
  if left then
    return left >= 90 and string_format(L["~%dm left"], math_floor(left / 60))
      or string_format(L["~%ds left"], math_floor(left))
  end
end

local function SetNameOffset(row, y)
  row.name:ClearAllPoints()
  row.name:SetPoint("LEFT", row.portrait, "RIGHT", 6, y)
  row.name:SetPoint("RIGHT", row, "RIGHT", -IconInset(), y)
end

local function RenderRowName(row, e)
  if row.cGuid == e.guid and row.cUnit == e.unit then return end
  if SetPortraitTexture then pcall(SetPortraitTexture, row.portrait, e.unit) end
  row.name:SetText(DispName(e))
  row.cGuid, row.cUnit = e.guid, e.unit
  if db.classColors then row.name:SetTextColor(ClassColor(e.class))
  else
    local theme = X.EffectiveTheme and X.EffectiveTheme()
    local c = theme and theme.text or { 0.92, 0.92, 0.92 }
    row.name:SetTextColor(c[1], c[2], c[3])
  end
end

-- Ordinary optional tags and essential availability use the same normal
-- list slot, but the essential label never depends on the cosmetic toggle.
-- Compact/grid rows have a separate contrast-backed, non-color symbol.
local function RenderRowTag(row, entry, state)
  local grid = Grid()
  local badge = state and (grid or db.compact)
  -- The list's status slot is only one small line. At enlarged text or
  -- when the localized string cannot fit the column, use the same badge
  -- rather than clipping an essential reason or covering another column.
  if state and not badge then
    local label = L[state.label]
    if row.tag:GetText() ~= label then row.tag:SetText(label) end
    local width = row.tag.GetUnboundedStringWidth and X.ReadUnitNumber(row.tag.GetUnboundedStringWidth, row.tag)
      or X.ReadUnitNumber(row.tag.GetStringWidth, row.tag)
    local room = (db.width or X.Settings.Defaults.width) - 12 - (ROW_H - 2 + 7) - 4
    badge = (db.textScale or 1) > 1 or not width or width <= 0 or width > room
  end
  local essential = state ~= nil and not grid and not badge
  local tag
  if essential then tag = L[state.label]
  elseif not state and db.showRowTags ~= false then tag = RowTag(entry, db.tagSymbols) end
  if grid then
    row.cTag = false -- force list re-anchoring even when the tag text matches
    row.tag:Hide()
  else
    if row.cTag ~= tag or row.cEssentialTag ~= essential then
      row.cTag, row.cEssentialTag = tag, essential
      if tag then
        row.tag:SetText(tag)
        if essential then row.tag:SetTextColor(1, 1, 1)
        else row.tag:SetTextColor(1, 0.85, 0.4) end
      end
      SetNameOffset(row, tag and 5 or 0)
    end
    SetShownIfChanged(row.tag, tag ~= nil)
  end
  SetShownIfChanged(row.tagBacking, essential and true or false)
  if badge and row.statusSymbol:GetText() ~= state.symbol then row.statusSymbol:SetText(state.symbol) end
  SetShownIfChanged(row.statusSymbol, badge and true or false)
  SetShownIfChanged(row.statusBacking, badge and true or false)
end

local function RenderDurationBar(row, e)
  -- Duration bar (1.8.0): the expiring buff's remaining time as a share
  -- of 30 minutes; the color band shifts green -> yellow -> red.
  local barKey
  if not Grid() and db.durationBars and e.remain1 and e.remain1 < math_huge then
    local frac = math_min(1, e.remain1 / 1800)
    local band = e.remain1 < 300 and 1 or (e.remain1 < 900 and 2 or 3)
    barKey = math_floor(frac * 40) .. ":" .. band
    if row.cBar ~= barKey then
      row.cBar = barKey
      row.bar:SetWidth(math_max(2, (row:GetWidth() - 4) * frac))
      if band == 1 then row.bar:SetVertexColor(1, 0.3, 0.3)
      elseif band == 2 then row.bar:SetVertexColor(1, 0.85, 0.4)
      else row.bar:SetVertexColor(0.4, 0.9, 0.4) end
      row.bar:Show()
    end
  end
  if not barKey then
    -- Unconditional: InvalidateRows clears the cache without touching
    -- the texture, so the hide can't ride on the cache alone.
    row.cBar = nil
    row.bar:Hide()
  end
end

local function RenderRaidMarker(row, e)
  -- Raid marker badge (1.8.0).
  local mk = (db.raidMarkers and e.marker) or nil
  if row.cMarker ~= mk then
    row.cMarker = mk
    if mk then
      row.marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. mk)
      row.marker:Show()
    else
      row.marker:Hide()
    end
  end
  if not mk then row.marker:Hide() end
end

local function RenderRowTint(row, e)
  -- Row color mark (1.10.0): a colored strip on the row's left edge for
  -- the first matching rule you switched on — yours, tanks, expiring
  -- soon, your split partner's half.
  local tint
  local rc = db.rowColors
  if rc then
    if rc.mine and e.mine then tint = rc.mine
    elseif rc.tank and e.role == 1 then tint = rc.tank
    elseif rc.expiring and (e.expired or (e.remain1 and e.remain1 < 300)) then tint = rc.expiring
    elseif rc.buddy and e.buddy then tint = rc.buddy end
  end
  if row.cTint ~= tint then
    row.cTint = tint
    if tint then
      row.tint:SetVertexColor(tint[1], tint[2], tint[3])
      row.tint:Show()
    else
      row.tint:Hide()
    end
  end
  if not tint then row.tint:Hide() end
end

local function RenderRowIcons(row, m)
  if Grid() or db.showRowIcons == false then
    for j = 1, MAX_ICONS do row.icons[j]:Hide(); row.cMissing[j] = nil end
    return
  end
  local cm, changed = row.cMissing, false
  for j = 1, MAX_ICONS do
    if cm[j] ~= m[j] then changed = true; break end
  end
  if changed then
    for j = 1, MAX_ICONS do
      local t, spell = row.icons[j], m[j]
      if spell then
        t:SetTexture(SpellIcon(spell))
        t:Show()
      else
        t:Hide()
      end
      cm[j] = spell
    end
  end
end

local function Paint(row, e)
  row.entry, row.guid = e, e.guid
  RenderRowName(row, e)
  RenderDurationBar(row, e)
  RenderRaidMarker(row, e)
  RenderRowTint(row, e)
  local selected = X.selectedGuid ~= nil and e.guid == X.selectedGuid
  SetShownIfChanged(row.selection, selected)
  SetShownIfChanged(row.selectedSymbol, selected)
  SetShownIfChanged(row.selectedBacking, selected)
  X.UIStyle.Apply(row, "row", (Minimal() or db.showRowBoxes == false) and { alpha = 0, border = false }
    or { alpha = 0.97, border = true })
  RenderRowIcons(row, e.missing)
end

-- Only the frame owner decides whether a row is castable. Paint the
-- reason it supplies without dimming the whole protected button (which
-- used to make the name and essential status unreadable).
local function PaintAvailability(row, entry, reason, dim)
  row.brAvailability = reason
  local state = reason and (AVAILABILITY[reason] or AVAILABILITY.unknown)
  RenderRowTag(row, entry, state)
  if row.portrait:GetAlpha() ~= dim then row.portrait:SetAlpha(dim) end
  for j = 1, MAX_ICONS do
    local icon = row.icons[j]
    local alpha = (j == 1 and 1 or 0.5) * dim
    if icon:IsShown() and icon:GetAlpha() ~= alpha then icon:SetAlpha(alpha) end
  end
end

local function ClearMarkers(row)
  row.brAvailability = nil
  SetShownIfChanged(row.selection, false)
  SetShownIfChanged(row.selectedSymbol, false)
  SetShownIfChanged(row.selectedBacking, false)
  SetShownIfChanged(row.statusSymbol, false)
  SetShownIfChanged(row.statusBacking, false)
  SetShownIfChanged(row.tagBacking, false)
end

local function MakeBadge(row, point, x, y, label)
  local backing = row:CreateTexture(nil, "OVERLAY", nil, 1)
  backing:SetTexture("Interface\\Buttons\\WHITE8X8")
  backing:SetVertexColor(0.04, 0.04, 0.04, 1)
  backing:SetSize(14, 14)
  backing:SetPoint(point, row, point, x, y)
  backing:Hide()
  local symbol = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall", 2)
  symbol:SetPoint("CENTER", backing, "CENTER", 0, 0)
  symbol:SetTextColor(1, 1, 1)
  symbol:SetText(label)
  symbol:Hide()
  return symbol, backing
end

local function BuildRowVisuals(b)
  b.portrait = b:CreateTexture(nil, "ARTWORK")
  b.portrait:SetSize(ROW_H - 2, ROW_H - 2)
  b.portrait:SetPoint("LEFT", 1, 0)
  if b.CreateMaskTexture and b.portrait.AddMaskTexture then
    local m = b:CreateMaskTexture()
    m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask",
                 "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(b.portrait)
    b.portrait:AddMaskTexture(m)
  end

  b.cMissing = {}  -- render cache: icons currently drawn
  b.icons = {}
  for j = 1, MAX_ICONS do
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetSize(16, 16)
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if j == 1 then
      t:SetPoint("RIGHT", b, "RIGHT", -2, 0)
    else
      t:SetPoint("RIGHT", b.icons[j - 1], "LEFT", -2, 0)
    end
    b.icons[j] = t
  end

  b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  b.name:SetPoint("LEFT", b.portrait, "RIGHT", 6, 0)
  b.name:SetPoint("RIGHT", b, "RIGHT", -(IconInset()), 0)
  b.name:SetJustifyH("LEFT")
  if b.name.SetWordWrap then b.name:SetWordWrap(false) end
  -- "out of range" under the name of a greyed row, so the state doesn't rest
  -- on color alone (RenderRow moves the name up to make room).
  -- Duration bar (1.8.0): a thin bar along the row's bottom edge showing
  -- how much of a 30-minute span the expiring buff has left.
  -- Selected player (gamepad D-pad / Select next or previous player).
  b.selection = b:CreateTexture(nil, "BACKGROUND")
  b.selection:SetTexture("Interface\\Buttons\\WHITE8X8")
  b.selection:SetAllPoints(b)
  b.selection:SetVertexColor(1, 0.82, 0, 0.22)
  b.selection:Hide()
  b.tint = b:CreateTexture(nil, "OVERLAY")
  b.tint:SetTexture("Interface\\Buttons\\WHITE8X8")
  b.tint:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -1)
  b.tint:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 1)
  b.tint:SetWidth(3)
  b.tint:Hide()
  b.bar = b:CreateTexture(nil, "ARTWORK")
  b.bar:SetTexture("Interface\\Buttons\\WHITE8X8")
  b.bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 2, 1)
  b.bar:SetHeight(3)
  b.bar:SetWidth(10)
  b.bar:Hide()
  -- Raid marker badge (1.8.0): the player's raid target icon, drawn over
  -- the portrait's top-left corner.
  b.marker = b:CreateTexture(nil, "OVERLAY")
  b.marker:SetSize(12, 12)
  b.marker:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  b.marker:Hide()

  -- Short status tag under the name ("recently rezzed"); shares the slot
  -- with the out-of-range label, which wins when both would apply.
  b.tag = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.tag:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -1)
  b.tag:SetTextColor(1, 0.85, 0.4)
  if b.tag.SetWordWrap then b.tag:SetWordWrap(false) end
  b.tag:Hide()
  -- Opaque backplate only for essential status text; optional tags retain
  -- the existing cosmetics. Badges are regions without mouse handlers.
  b.tagBacking = b:CreateTexture(nil, "ARTWORK")
  b.tagBacking:SetTexture("Interface\\Buttons\\WHITE8X8")
  b.tagBacking:SetVertexColor(0.04, 0.04, 0.04, 1)
  b.tagBacking:SetPoint("TOPLEFT", b.tag, "TOPLEFT", -1, 1)
  b.tagBacking:SetPoint("BOTTOMRIGHT", b.tag, "BOTTOMRIGHT", 1, -1)
  b.tagBacking:Hide()
  b.statusSymbol, b.statusBacking = MakeBadge(b, "BOTTOMRIGHT", -1, 1, "?")
  b.selectedSymbol, b.selectedBacking = MakeBadge(b, "BOTTOMLEFT", 1, 1, ">")
end

X.WindowRows = { Paint = Paint, PaintAvailability = PaintAvailability, Build = BuildRowVisuals,
  ClearMarkers = ClearMarkers, OnEnter = Row_OnEnter, IconCount = MAX_ICONS }
