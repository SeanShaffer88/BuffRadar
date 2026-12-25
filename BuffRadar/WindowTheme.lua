-- BuffRadar - theme selection, automatic resolution and preview ownership.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, addon = ...
local X = addon.X
local db
X.OnDBLoaded(function(value) db = value end)
local L, Readable = X.L, X.Readable
local string_format = string.format
local InCombatLockdown = InCombatLockdown

local themePreview

local function OwnsThemePreview(owner)
  return owner and owner == themePreview and db == owner.db
    and X.Preferences.Generation() == owner.generation
    and not InCombatLockdown() and not X.PlayerSuspended() and X.Settings.SaveState() ~= "future"
    and db.theme == owner.theme and db.autoThemePriority == owner.priority
    and db.bgColor[1] == owner.color[1] and db.bgColor[2] == owner.color[2] and db.bgColor[3] == owner.color[3]
end


-- Color themes (1.8.0): a theme is a background color + border color pair.
-- Picking one sets both; picking a custom background color afterwards
-- switches the theme back to "custom" (border returns to the default).

-- Saved themes (1.10.0): your own background + border pairs, kept in
-- db.customThemes, usable anywhere a built-in theme is.
function X.SavedTheme(name)
  if not db or not name then return nil end
  local id = name:lower()
  if X.THEMES[id] or id == "custom" then return nil end
  for _, t in ipairs(db.customThemes or {}) do
    if t.name:lower() == id then
      return { label = t.name, bg = t.bg, border = t.border }
    end
  end
  return nil
end

function X.ThemeDef(name)
  if not name then return nil end
  return X.THEMES[name:lower()] or X.SavedTheme(name)
end

-- The cycle order: built-in themes followed by your saved themes.
function X.ThemeOrder()
  local order = {}
  for _, k in ipairs(X.THEME_ORDER) do order[#order + 1] = k end
  if db then
    for _, t in ipairs(db.customThemes or {}) do
      local id = t.name:lower()
      if not X.THEMES[id] and id ~= "custom" then order[#order + 1] = t.name end
    end
  end
  return order
end

function X.EffectiveTheme()
  if OwnsThemePreview(themePreview) then return X.ThemeCandidate(themePreview.selected) end
  if db and db.theme == X.AUTO_THEME_ID then
    return X.THEMES[X.autoThemeResolved or "midnight"]
  end
  return db and X.ThemeDef(db.theme)
end

function X.ThemeBorder()
  local t = X.EffectiveTheme()
  if t then return t.border end
  return { 0.35, 0.55, 0.8 }
end

function X.ThemeBackground()
  local candidate = OwnsThemePreview(themePreview) and X.ThemeCandidate(themePreview.selected)
  if candidate then return candidate.bg end
  if db and db.theme == X.AUTO_THEME_ID then
    return X.EffectiveTheme().bg
  end
  return db and db.bgColor or X.Settings.Defaults.bgColor
end

function X.ThemeLabel(detail)
  if db and db.theme == X.AUTO_THEME_ID then
    if detail then
      return string_format(L["Auto (%s)"], X.THEMES[X.autoThemeResolved or "midnight"].label)
    end
    return L["Auto"]
  end
  local t = db and X.ThemeDef(db.theme)
  return t and t.label or "Custom"
end

function X.AutoThemePriority()
  return X.Settings.AutoThemeOrder(db and db.autoThemePriority)
end

function X.MoveAutoThemePriority(palette, offset)
  if not db or (offset ~= -1 and offset ~= 1) then return false end
  local order = X.AutoThemePriority()
  for i, entry in ipairs(order) do
    if entry[2] == palette then
      local nextIndex = i + offset
      if not order[nextIndex] then return false end
      order[i], order[nextIndex] = order[nextIndex], entry
      db.autoThemePriority = X.Settings.EncodeAutoThemeOrder(order)
      X.ResolveAutoTheme()
      return true
    end
  end
  return false
end

function X.ResetAutoThemePriority()
  if not db then return false end
  local changed = db.autoThemePriority ~= ""
  db.autoThemePriority = ""
  X.ResolveAutoTheme()
  return changed
end

function X.AutoThemeStatus()
  if not db or db.theme ~= X.AUTO_THEME_ID then
    return string_format(L["Auto is off. Current theme: %s."], X.ThemeLabel())
  end
  if not X.autoThemeAddon then return L["No supported UI addon is loaded. Using Midnight."] end
  return string_format(L["Selected: %s (%s)"], X.THEMES[X.autoThemeResolved or "midnight"].label, X.autoThemeAddon)
end

local function Initialize(ApplyAppearance)
  local function LoadFinished(ok, loaded, ...)
    if not ok or not Readable(loaded) then return false end
    -- The two-result API can report loaded while the addon's load is
    -- still in progress. A legacy one-result API has no separate flag.
    if select("#", ...) == 0 then return loaded == true or loaded == 1 end
    local finished = ...
    return loaded == true and Readable(finished) and finished == true
  end

  function X.ThemeCandidate(name)
    if name == "custom" and db then return { label = L["Custom theme"], bg = db.bgColor, border = { 0.35, 0.55, 0.8 } } end
    if name ~= X.AUTO_THEME_ID then return X.ThemeDef(name) end
    local resolved, selectedAddon
    if db then
      resolved = "midnight"
      local isLoaded = _G.C_AddOns and _G.C_AddOns.IsAddOnLoaded
      if type(isLoaded) ~= "function" then isLoaded = _G.IsAddOnLoaded end
      if type(isLoaded) == "function" then
        for _, entry in ipairs(X.AutoThemePriority()) do
          if LoadFinished(pcall(isLoaded, entry[1])) then
            resolved, selectedAddon = entry[2], entry[1]
            break
          end
        end
      end
    end
    return X.THEMES[resolved or "midnight"], selectedAddon
  end

  function X.ResolveAutoTheme()
    local resolved, selectedAddon
    if db and db.theme == X.AUTO_THEME_ID then
      local candidate
      candidate, selectedAddon = X.ThemeCandidate(X.AUTO_THEME_ID)
      for id, definition in pairs(X.THEMES) do if definition == candidate then resolved = id; break end end
    end
    if X.autoThemeResolved == resolved and X.autoThemeAddon == selectedAddon then
      if X.RefreshAutoThemePriority then X.RefreshAutoThemePriority() end
      if themePreview then
        ApplyAppearance()
        if X.RefreshThemePreview then X.RefreshThemePreview() end
      end
      return false
    end
    X.autoThemeResolved, X.autoThemeAddon = resolved, selectedAddon
    ApplyAppearance()
    if X.RefreshConfig then X.RefreshConfig() end
    if X.RefreshAutoThemePriority then X.RefreshAutoThemePriority() end
    return true
  end

  function X.CancelThemePreview(owner)
    if not themePreview or (owner and owner ~= themePreview) then return false end
    themePreview = nil
    ApplyAppearance()
    return true
  end

  function X.BeginThemePreview()
    X.CancelThemePreview()
    if not db or not X.SecureWriteAllowed() or X.PlayerSuspended() then return end
    themePreview = { db = db, generation = X.Preferences.Generation(), theme = db.theme,
      priority = db.autoThemePriority, color = { db.bgColor[1], db.bgColor[2], db.bgColor[3] }, selected = db.theme }
    return themePreview
  end

  function X.ThemePreviewState(owner)
    owner = owner or themePreview
    if not OwnsThemePreview(owner) then X.CancelThemePreview(owner); return end
    local candidate, selectedAddon = X.ThemeCandidate(owner.selected)
    if not candidate then X.CancelThemePreview(owner); return end
    return { id = owner.selected, label = candidate.label, bg = candidate.bg, border = candidate.border, addon = selectedAddon }
  end

  function X.PreviewTheme(owner, name)
    if not OwnsThemePreview(owner) or type(name) ~= "string" or not X.ThemeCandidate(name) then return false end
    owner.selected = name
    ApplyAppearance()
    return true
  end

  function X.ApplyThemePreview(owner)
    if not owner then return false end
    local candidate = X.ThemePreviewState(owner)
    if not candidate then return false end
    local changes = { theme = candidate.id }
    if candidate.id ~= X.AUTO_THEME_ID then changes.bgColor = { candidate.bg[1], candidate.bg[2], candidate.bg[3] } end
    themePreview = nil
    local ok = X.Preferences.Transaction(changes, "ui")
    X.ResolveAutoTheme()
    ApplyAppearance()
    if X.RefreshConfig then X.RefreshConfig() end
    return ok
  end

  X.OnDBLoaded(function() X.CancelThemePreview() end)
end

X.InitializeWindowTheme = Initialize
