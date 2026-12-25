-- BuffRadar - settings shell, controls and keyboard navigation.
-- Owns the settings frame and publishes widget helpers as X.CfgUI for
-- Assignments.lua; feature panels remain owned by their respective modules.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, ns = ...
local X = ns.X
local core = X.Core
X.cfgReg = {}

local db  -- the live settings table; read fresh at each entry point (X.GetDB)
local L = X.L
local Print, Refresh, PlayAlert = X.Print, X.Refresh, core.PlayAlert
local ApplyAppearance, ApplyGeometry = X.ApplyAppearance, X.ApplyGeometry
local BuildBuffList, InvalidateRows, UpdateCounter = core.BuildBuffList, X.InvalidateRows, X.UpdateCounter
local IsOn = core.IsOn
local KeybindText, OpenKeybinds, MakeMacro = core.KeybindText, core.OpenKeybinds, core.MakeMacro
local RefreshMinimapButton = X.RefreshMinimapButton
local myBuffs = core.Buffs
local Ignore = X.Ignore
local DEFAULTS = X.Settings.Defaults
local SCALE_PRESETS = { 0.5, 0.75, 0.9, 1, 1.1, 1.25, 1.5, 1.75, 2 }
local CLASSIC_FEATURES = X.classic
local NEXT_BINDING = core.NextBinding
local pairs, ipairs, type, tonumber, tostring, pcall = pairs, ipairs, type, tonumber, tostring, pcall
local math_floor, math_min = math.floor, math.min
local table_sort = table.sort
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

local OpenConfig, RefreshConfig, ApplyConfigMode  -- assigned in the block below, published on X after it

do
local cfg
local wizardReturn
local appliedSimpleMode
local SelectTab
local CONFIG_WIDTH, CONFIG_HEIGHT = 776, 700
local CONTENT_LEFT = 184  -- original 600-unit shell plus a 176-unit sidebar
local K = {}  -- keyboard navigation and speech are opt-in for this settings session
local Actions = { definitions = {}, byID = {} }
local diagnosticActions = { why=true, nearby=true, firstcast=true, support=true, selftest=true }
local navigationHelp = L["Tab or Shift-Tab moves. Enter or Space selects. Arrows adjust. F1 toggles speech. Escape exits."]
local gamepadHelp = L["Controller: D-pad up/down moves, left/right adjusts, %s selects, %s goes back."]

-- Controller input reaches the hidden navigation box only while navigating.
-- EnableGamePadButton is protected, so it is never called in combat.
function K.Gamepad(on)
  local input = cfg.navInput
  if input and input.EnableGamePadButton and not InCombatLockdown() then
    pcall(input.EnableGamePadButton, input, on)
  end
end

function K.Register(widget, panel, label, role, value, adjust)
  if not cfg then return end
  local entry = { widget = widget, panel = panel, label = label, role = role, value = value, adjust = adjust }
  widget.navigation = entry
  entry.order = #cfg.navControls + 1
  cfg.navControls[entry.order] = entry
  widget:HookScript("OnMouseDown", function()
    if K.active then K.Stop() end
  end)
  return entry
end

function K.Available(entry)
  if not entry or not entry.widget:IsVisible() then return false end
  local role = entry.role
  return role == "tab" or not entry.widget.IsEnabled or entry.widget:IsEnabled()
end

function K.Modal()
  if cfg.rankPanel and cfg.rankPanel:IsVisible() then return cfg.rankPanel end
  if cfg.actionWhyPanel and cfg.actionWhyPanel:IsVisible() then return cfg.actionWhyPanel end
  if cfg.themePreviewPanel and cfg.themePreviewPanel:IsVisible() then return cfg.themePreviewPanel end
  if cfg.dailyOptions and cfg.dailyOptions:IsVisible() then return cfg.dailyOptions end
  if cfg.themePriorityPanel and cfg.themePriorityPanel:IsVisible() then return cfg.themePriorityPanel end
  local assignments = cfg.assignmentPanel
  local preview = assignments and assignments.preview
  local blockers = preview and preview.blockers
  return assignments and assignments:IsShown()
    and (assignments.subgroup and assignments.subgroup:IsVisible() and assignments.subgroup
      or assignments.coordination and assignments.coordination:IsVisible() and assignments.coordination
      or assignments.preparation and assignments.preparation:IsVisible() and assignments.preparation
      or assignments.coverage and assignments.coverage:IsVisible() and assignments.coverage
      or assignments.practice and assignments.practice:IsVisible()
        and (assignments.practice.review and assignments.practice.review:IsVisible() and assignments.practice.review or assignments.practice)
      or blockers and blockers.review and blockers.review:IsVisible() and blockers.review
      or assignments.picker:IsShown() and assignments.picker
      or preview and preview:IsShown()
        and (preview.roleEditor and preview.roleEditor:IsShown() and preview.roleEditor
          or blockers and blockers:IsShown() and (blockers.exceptionEditor
            and blockers.exceptionEditor:IsShown() and blockers.exceptionEditor or blockers) or preview)
      or assignments)
    or cfg.blessingPanel and cfg.blessingPanel:IsShown() and cfg.blessingPanel
    or cfg.displayPanel and cfg.displayPanel:IsShown() and cfg.displayPanel
end

function K.InScope(entry)
  if not K.Available(entry) then return false end
  local modal = K.Modal()
  return entry.panel == (modal or cfg.panels[cfg.curTab]) or (not modal and entry.panel == cfg)
end

function K.Controls()
  if cfg.searchResultsPanel and cfg.searchResultsPanel:IsVisible() then
    local found = {}
    local function append(widget)
      if widget and K.Available(widget.navigation) then found[#found + 1] = widget.navigation end
    end
    append(cfg.searchBox)
    for _, button in ipairs(cfg.searchModes or {}) do append(button) end
    for _, row in ipairs(cfg.searchRows) do append(row) end
    append(cfg.searchPrev); append(cfg.searchNext); append(cfg.searchToggle); append(cfg.actionsToggle)
    return found
  end
  local modal = K.Modal()
  local panel = modal or cfg.panels[cfg.curTab]
  local entries, controls = {}, {}
  for _, entry in ipairs(cfg.navControls) do
    if K.Available(entry) then
      if entry.panel == panel then
        controls[#controls + 1] = entry
      elseif not modal and entry.role == "tab" then
        entries[#entries + 1] = entry
      end
    end
  end
  -- Main tabs first, then the visible controls in row order.
  table_sort(entries, function(a,b) return a.order < b.order end)
  table_sort(controls, function(a, b)
    local layout=cfg.settingsLayout
    local first,second=layout and layout.rows[a.widget],layout and layout.rows[b.widget]
    if first and second and first.top~=second.top then return first.top<second.top end
    local y1, y2 = math_floor((a.widget:GetTop() or 0) / 8), math_floor((b.widget:GetTop() or 0) / 8)
    if y1 ~= y2 then return y1 > y2 end
    local x1, x2 = a.widget:GetLeft() or 0, b.widget:GetLeft() or 0
    if x1 ~= x2 then return x1 < x2 end
    return a.order < b.order
  end)
  for _, entry in ipairs(controls) do entries[#entries + 1] = entry end
  if not modal then
    for _, widget in ipairs({ cfg.simpleModeBtn, cfg.searchToggle, cfg.actionsToggle, cfg.searchBox, cfg.closeButton }) do
      if K.Available(widget.navigation) then entries[#entries + 1] = widget.navigation end
    end
  end
  return entries
end

function K.Speak(text)
  K.sequence = (K.sequence or 0) + 1
  if not K.narrate then return end
  local sequence = K.sequence
  local function speak()
    if K.sequence ~= sequence or not K.active then return end
    -- Blizzard's Windows TTS accepts XML. Speak only plain setting labels and values.
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[<>&|%c]", " ")
    local ok, available = pcall(function()
      local voice = TextToSpeech_GetSelectedVoice(Enum.TtsVoiceType.Standard)
      if voice then
        C_VoiceChat.SpeakText(voice.voiceID, text, C_TTSSettings.GetSpeechRate(), C_TTSSettings.GetSpeechVolume(), false)
        return true
      end
    end)
    if not ok or not available then
      K.narrate = false
      Print(L["Settings narration is unavailable. Check the game's Text to Speech settings."])
    end
  end
  if C_Timer and C_Timer.After then C_Timer.After(0.18, speak) else speak() end
end

function K.Focus(entry)
  if not entry then
    K.current = nil
    cfg.navOutline.settingsRow = nil
    cfg.navOutline:Hide()
    cfg.navStatus:SetText("")
    K.sequence = (K.sequence or 0) + 1
    return
  end
  local widget = entry.widget
  if cfg.settingsLayout and cfg.settingsLayout.rows[widget]
    and not cfg.settingsLayout:Reveal(widget) then K.Focus(nil);return false end
  K.current = entry
  local label = entry.label
  if type(label) == "function" then label = label() end
  if type(label) ~= "string" or label == "" then label = L["Setting"] end
  local value = entry.value and entry.value()
  if entry.role == "check" then value = widget:GetChecked() and L["Checked"] or L["Not checked"]
  elseif entry.role == "tab" and entry.key == cfg.curTab then value = L["Selected tab"]
  elseif entry.role == "tab" then value = L["Tab"]
  elseif entry.role == "edit" then value = value or L["Edit field"]
  elseif entry.role == "button" then value = value or L["Button"] end
  local text = value and (label .. ", " .. value) or label
  cfg.navStatus:SetText(text)
  local border = cfg.navOutline
  border:ClearAllPoints()
  local layoutRow = cfg.settingsLayout and cfg.settingsLayout.rows[widget]
  border.settingsRow = layoutRow
  border:SetPoint("TOPLEFT", layoutRow and layoutRow.frame or widget, "TOPLEFT", -2, 2)
  if layoutRow then
    border:SetPoint("BOTTOMRIGHT", layoutRow.frame, "TOPLEFT", cfg.settingsLayout.contentWidth+2, -(layoutRow.focusHeight or layoutRow.height)-2)
  elseif entry.role == "check" then
    border:SetPoint("BOTTOMRIGHT", widget.label, "BOTTOMRIGHT", 2, -2)
  else
    border:SetPoint("BOTTOMRIGHT", widget, "BOTTOMRIGHT", 2, -2)
  end
  border:Show()
  K.Speak(text)
end

function K.Move(delta)
  local entries = K.Controls()
  if #entries == 0 then K.Focus(nil); return end
  local at = delta > 0 and 0 or 1
  for i, entry in ipairs(entries) do
    if entry == K.current then at = i; break end
  end
  K.Focus(entries[(at - 1 + delta) % #entries + 1])
end

function K.Stop(cancel)
  if not K.active then return end
  local edit = K.edit
  K.active, K.narrate, K.current, K.edit, K.transition = nil, nil, nil, nil, nil
  K.sequence = (K.sequence or 0) + 1
  if edit and edit:HasFocus() then
    local escape = cancel and edit:GetScript("OnEscapePressed")
    if escape then escape(edit) else edit:ClearFocus() end
  end
  K.Gamepad(false)
  cfg.navInput:ClearFocus()
  cfg.navInput:Hide()
  cfg.navOutline:Hide()
  cfg.navOutline.settingsRow = nil
  cfg.navStatus:Hide()
  cfg.navButton:SetText(L["Keyboard Navigation"])
end

function K.Edit(box)
  K.edit, K.transition = box, true
  cfg.navStatus:Hide()
  cfg.navInput:ClearFocus()
  box:SetFocus()
  K.transition = nil
  if not box:HasFocus() then K.Stop() end
end

function K.RegisterEdit(box, panel, label, value)
  K.Register(box, panel, label, "edit", value)
  box:HookScript("OnEditFocusLost", function(self)
    if K.edit == self and not K.transition then K.Stop() end
  end)
  for _, event in ipairs({ "OnEnterPressed", "OnEscapePressed", "OnTabPressed" }) do
    local original = box:GetScript(event)
    box:SetScript(event, function(self)
      if K.edit ~= self then
        if original then original(self) end
        return
      end
      K.transition = true
      if original then original(self) end
      if K.edit ~= self then return end
      if self:HasFocus() then self:ClearFocus() end
      if not K.active then return end
      K.edit = nil
      cfg.navInput:SetFocus()
      K.transition = nil
      if not cfg.navInput:HasFocus() then K.Stop(); return end
      if not cfg.searchFooter:IsShown() then cfg.navStatus:Show() end
      if event == "OnTabPressed" or not K.InScope(K.current) then
        K.Move(IsShiftKeyDown() and -1 or 1)
      else
        K.Focus(K.current)
      end
    end)
  end
end

function K.Act(delta)
  local entry = K.current
  if not K.InScope(entry) then K.Move(1); return end
  local widget = entry.widget
  if cfg.settingsLayout and cfg.settingsLayout.rows[widget]
    and not cfg.settingsLayout:Reveal(widget) then K.Focus(nil);return false end
  if delta and entry.adjust then
    entry.adjust(delta)
  elseif delta then
    return
  elseif entry.role == "edit" then
    K.Edit(widget)
    return
  elseif entry.adjust then
    if entry.role ~= "slider" then entry.adjust(1) end
  elseif entry.role == "tab" and entry.key == cfg.curTab then
    return
  elseif entry.role == "check" then
    widget:SetChecked(not widget:GetChecked())
    widget:GetScript("OnClick")(widget)
  else
    widget:Click()
  end
  if K.active and not K.edit and not cfg.navInput:HasFocus() then K.Stop(); return end
  if K.active and not K.edit then
    if not K.InScope(K.current) then K.Move(1)
    elseif K.current == entry then K.Focus(entry) end
  end
end

function K.Start(narrate)
  if not cfg or not cfg:IsShown() or (X.wizardFrame and X.wizardFrame:IsShown()) then return end
  if X.PlayerSuspended() or InCombatLockdown() then
    Print(L["Settings keyboard navigation is unavailable in combat or while dead."])
    return
  end
  if K.active then K.Stop() end
  K.active, K.narrate = true, narrate
  cfg.navButton:SetText(L["Exit Navigation"])
  cfg.navInput:Show()
  -- Leave a visible search query and result count intact when taking focus.
  if cfg.searchBox:HasFocus() then cfg.searchBox:ClearFocus() end
  cfg.navInput:SetFocus()
  if not cfg.navInput:HasFocus() then K.Stop(); return end
  if not cfg.searchFooter:IsShown() then cfg.navStatus:Show() end
  K.Gamepad(true)
  if X.GamepadActive and X.GamepadActive() then
    -- The game names the face buttons for the connected controller (A or Cross).
    local function name(key) return (GetBindingText and GetBindingText(key)) or key end
    local choose, back = name("PAD1"), name("PAD2")
    Print(string.format(gamepadHelp, choose, back))
  else
    Print(navigationHelp)
  end
  K.Move(1)
end

function K.Build()
  local button = X.PanelWidget("Button", nil, cfg, "UIPanelButtonTemplate")
  button:SetSize(166, 22)
  button:SetPoint("BOTTOMRIGHT", cfg, "BOTTOMRIGHT", -112, 9)
  button:SetText(L["Keyboard Navigation"])
  button:SetScript("OnClick", function()
    if K.active then K.Stop() else K.Start(false) end
  end)
  cfg.navButton = button
  local status = cfg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  status:SetPoint("BOTTOMLEFT", cfg, "BOTTOMLEFT", CONTENT_LEFT + 8, 12)
  status:SetPoint("RIGHT", button, "LEFT", -10, 0)
  status:SetJustifyH("LEFT")
  status:SetWordWrap(false)
  status:Hide()
  cfg.navStatus = status
  local border = X.PanelWidget("Frame", nil, cfg, BackdropTemplateMixin and "BackdropTemplate" or nil)
  X.UIStyle.Register(border,"section",{selected=true,alpha=0})
  border:SetFrameLevel(cfg:GetFrameLevel() + 20)
  border:Hide()
  cfg.navOutline = border
  local input = CreateFrame("EditBox", nil, cfg)
  input:SetSize(1, 1)
  input:SetPoint("CENTER", button)
  input:SetAlpha(0)
  input:EnableMouse(false)
  input:SetFontObject("GameFontHighlightSmall")
  input:SetAutoFocus(false)
  input:SetAltArrowKeyMode(false)
  input:SetMaxLetters(1)
  input:SetScript("OnChar", function(self) self:SetText("") end)
  input:SetScript("OnEditFocusLost", function() if not K.transition then K.Stop() end end)
  input:SetScript("OnTabPressed", function() K.Move(IsShiftKeyDown() and -1 or 1) end)
  input:SetScript("OnEnterPressed", function() K.Act() end)
  input:SetScript("OnSpacePressed", function() K.Act() end)
  input:SetScript("OnEscapePressed", function()
    local picker = cfg.assignmentPanel and cfg.assignmentPanel.picker
    local modal = K.Modal()
    if cfg.rankPanel and modal == cfg.rankPanel then modal:Hide()
    elseif cfg.actionWhyPanel and modal == cfg.actionWhyPanel then modal:Hide()
    elseif cfg.themePreviewPanel and modal == cfg.themePreviewPanel then modal.cancel:Click()
    elseif cfg.themePriorityPanel and modal == cfg.themePriorityPanel then modal.closeButton:Click()
    elseif picker and modal == picker then picker.closeButton:Click()
    else K.Stop() end
  end)
  input:SetScript("OnArrowPressed", function(_, key)
    if key == "LEFT" or key == "DOWN" then K.Act(-1)
    elseif key == "RIGHT" or key == "UP" then K.Act(1) end
  end)
  -- D-pad and face buttons: the same moves as Tab, the arrows, Enter and Escape.
  pcall(input.SetScript, input, "OnGamePadButtonDown", function(self, key)
    if key == "PADDUP" then K.Move(-1)
    elseif key == "PADDDOWN" then K.Move(1)
    elseif key == "PADDLEFT" then K.Act(-1)
    elseif key == "PADDRIGHT" then K.Act(1)
    elseif key == "PAD1" then K.Act()
    elseif key == "PAD2" then self:GetScript("OnEscapePressed")(self) end
  end)
  input:SetScript("OnKeyDown", function(_, key)
    if key == "F1" then
      K.narrate = not K.narrate
      Print(K.narrate   and   L["Settings narration on"]   or   L["Settings narration off"])
      K.Focus(K.current)
    end
  end)
  input:Hide()
  cfg.navInput = input
end

local function ApplyConfigScale()
  local scale = db.cfgScale or 1
  local width, height = UIParent:GetSize()
  if width and height and width > 12 and height > 12 then
    scale = math_min(scale, (width - 12) / CONFIG_WIDTH, (height - 12) / CONFIG_HEIGHT)
  end
  if cfg:GetScale() ~= scale then cfg:SetScale(scale) end
end

local function SearchKey(label)
  return (label:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " ")
    :gsub("^ ", ""):gsub(" $", "")):lower()
end

local function RegisterSearch(widget, panel, label)
  local owner, guard, path, blocked = panel, 0, {}, false
  while owner and owner ~= cfg and guard < 20 do
    if owner.searchBoundary and not owner.searchOpen then blocked = true end
    if owner.searchOpen then path[#path + 1] = owner end
    if owner.searchTab then break end
    owner, guard = owner:GetParent(), guard + 1
  end
  local entry = { w = widget, panel = panel, label = label, keys = SearchKey(label),
    tab = not blocked and owner and owner.searchTab, owner = owner, path = path, order = #X.cfgReg + 1 }
  X.cfgReg[#X.cfgReg + 1] = entry
  return entry
end

local function SearchAvailable(entry)
  if entry.kind == "action" then return true end
  if not entry.tab or entry.label == "" or not entry.w:IsShown() then return false end
  for _, panel in ipairs(entry.path) do
    if panel.searchFilter and not panel.searchFilter(entry.w) then return false end
  end
  return true
end

function X.CfgAlias(widget, aliases)
  for _, entry in ipairs(X.cfgReg) do
    if entry.w == widget then
      entry.aliases = {}
      for _, alias in ipairs(aliases) do
        if #entry.aliases < 16 and type(alias) == "string" and #alias <= 160 then
          entry.aliases[#entry.aliases + 1] = SearchKey(alias)
        end
      end
      return
    end
  end
end

function X.CfgSearch(query, mode)
  local results, scores, tokens = {}, {}, {}
  if query==nil then query="" end
  if type(query) ~= "string" or #query > 80 then return results end
  query = SearchKey(query or "")
  for token in query:gmatch("%S+") do
    if #tokens == 12 then return results end
    tokens[#tokens + 1] = token
  end
  local entries = {}
  if mode ~= "actions" then for _, entry in ipairs(X.cfgReg) do entries[#entries + 1] = entry end end
  if mode ~= "settings" then for _, entry in ipairs(Actions.definitions) do entries[#entries + 1] = entry end end
  for _, entry in ipairs(entries) do
    if SearchAvailable(entry) then
      local label = SearchKey(entry.label)
      local group = entry.kind == "action" and L[entry.category] or cfg.tabBtns[entry.tab]:GetText()
      local base = entry.keys .. " " .. SearchKey(group)
      local haystack = base .. " " .. table.concat(entry.aliases or {}, " ")
      local match, labelOnly = true, true
      for _, token in ipairs(tokens) do
        if not haystack:find(token, 1, true) then match = false; break end
        if not base:find(token, 1, true) then labelOnly = false end
      end
      if match then
        scores[entry] = label == query and 1 or label:sub(1, #query) == query and 2 or labelOnly and 3 or 4
        results[#results + 1] = entry
      end
    end
  end
  table_sort(results, function(a, b)
    local x, y = scores[a], scores[b]
    if x ~= y then return x < y end
    return a.order < b.order
  end)
  return results
end

local function MakeCheck(parent, label, getter, setter)
  local original=setter
  setter=function(value)
    if X.Preferences then return X.Preferences.Capture(function() original(value) end,"ui") end
    return original(value)
  end
  local cb = CreateFrame("CheckButton", nil, parent)
  cb:SetSize(24, 24)
  cb:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
  cb:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
  cb:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
  cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 1)
  cb.label:SetText(label)
  cb.FitLabel = function(self)  -- the label is part of the click target, not just the box
    local w = self.label:GetStringWidth()
    if self.label.maxWidth then w = math_min(w, self.label.maxWidth) end
    local height = self.label.maxWidth and self.label:GetStringHeight() or 24
    local extra = math.max(0, (height or 0) + 2 - 24)
    self:SetHitRectInsets(0, -(w + 4), 0, self.label.maxWidth and -extra or 0)
  end
  cb:FitLabel()
  X.UIStyle.Register(cb,"check")
  cb:SetScript("OnClick", function(self) setter(self:GetChecked() and true or false) end)
  cb.Update = function(self) self:SetChecked(getter() and true or false) end
  K.Register(cb, parent, function() return cb.label:GetText() end, "check")
  if label and label ~= "" then  -- settings search registry (1.8.0)
    RegisterSearch(cb, parent, label)
  end
  return cb
end

local function WrapCheckLabel(check)
  local label = check.label
  label:ClearAllPoints()
  label:SetPoint("TOPLEFT", check, "TOPRIGHT", 4, -2)
  label.maxWidth = 250
  label:SetWidth(label.maxWidth)
  label:SetJustifyH("LEFT")
  label:SetWordWrap(true)
  check:FitLabel()
end

-- Search only the visible controls in the active tab. Preserve any
-- alpha set by the widget itself so closing search restores it.
function X.CfgFilter(q)
  q = (q or ""):lower()
  local panel = cfg and cfg.panels and cfg.panels[cfg.curTab]
  local hits = 0
  for _, r in ipairs(X.cfgReg) do
    local inTab = panel and r.panel == panel and panel:IsShown() and r.w:IsShown()
    local matches = inTab and (q == "" or r.keys:find(q, 1, true) ~= nil)
    if matches then hits = hits + 1 end
    if inTab and q ~= "" and not matches then
      if r.alpha == nil then
        r.alpha = r.w:GetAlpha()
        r.w:SetAlpha(r.alpha * 0.25)
      end
    elseif r.alpha ~= nil then
      r.w:SetAlpha(r.alpha)
      r.alpha = nil
    end
  end
  return hits
end

local function UpdateSearch()
  local query = cfg.searchBox:GetText() or ""
  X.CfgFilter(query)
  cfg.searchResults = (query ~= "" or cfg.searchMode == "actions") and X.CfgSearch(query, cfg.searchMode) or {}
  local count, pageSize = #cfg.searchResults, #cfg.searchRows
  cfg.searchPage = math_min(cfg.searchPage or 1, math.max(1, math.ceil(count / pageSize)))
  for i, row in ipairs(cfg.searchRows) do
    local entry = cfg.searchResults[(cfg.searchPage - 1) * pageSize + i]
    row.entry = entry
    if entry then
      if entry.kind == "action" then
        local state = X.ActionState(entry.id)
        row.actionReason = state.available and L["Ready"] or state.reason
        row:SetText(L[entry.category] .. " > " .. entry.label .. "  " .. entry.command .. "\n" .. row.actionReason)
      else
        local enabled = not entry.w.IsEnabled or entry.w:IsEnabled()
        row:SetText(cfg.tabBtns[entry.tab]:GetText() .. " > " .. entry.label .. (enabled and "" or (" — " .. L["Unavailable"])))
        row.actionReason = nil
      end
    end
    row:SetShown(entry ~= nil)
  end
  cfg.searchHint:SetText(query == "" and cfg.searchMode ~= "actions" and L["Find settings and actions"]
      or count == 0 and L["No settings or actions match this search."] or string.format(L["Matches: %d"], count))
  cfg.searchResultsPanel:SetShown(query ~= "" or cfg.searchMode == "actions")
  for _, button in ipairs(cfg.searchModes or {}) do
    if button.mode == (cfg.searchMode or "all") then button:LockHighlight() else button:UnlockHighlight() end
  end
  if cfg.searchPage > 1 then cfg.searchPrev:Enable() else cfg.searchPrev:Disable() end
  if cfg.searchPage * pageSize < count then cfg.searchNext:Enable() else cfg.searchNext:Disable() end
end

local function CloseSearch()
  if not cfg.searchBox then return end
  cfg.searchBox:ClearFocus()
  cfg.searchBox:SetText("")
  cfg.searchPage = 1
  cfg.searchMode = "all"
  cfg.searchResultsPanel:Hide()
  X.CfgFilter("")
  cfg.searchHint:SetText(L["Find settings and actions"])
  cfg.searchFooter:Hide()
  if K.active and not K.edit then cfg.navStatus:Show() end
end

local function OpenSearch()
  cfg.searchFooter:Show()
  if K.active then
    K.Focus(cfg.searchBox.navigation)
    K.Edit(cfg.searchBox)
  else
    cfg.searchBox:SetFocus()
  end
end

-- Hover help for a settings control: a white title line plus wrapped detail.
-- heading/text may be functions, for help that depends on the current state.
local function Tip(widget, heading, text)
  widget.settingsHelp = text
  widget:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(type(heading) == "function"   and   heading()   or   heading, 1, 1, 1)
    local t = type(text) == "function" and text() or text
    if t then GameTooltip:AddLine(t, 0.85, 0.85, 0.85, true) end
    GameTooltip:Show()
  end)
  widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Seconds entry box (0-3600). Enter or clicking away saves, Esc cancels;
-- onCommit gets the number, or nil for an empty box. Shows getText() otherwise.
local function MakeSecondsBox(parent, getText, onCommit)
  local original=onCommit
  onCommit=function(value)
    if X.Preferences then return X.Preferences.Capture(function() original(value) end,"ui") end
    return original(value)
  end
  local eb = X.PanelWidget("EditBox", nil, parent, "InputBoxTemplate")
  eb:SetSize(40, 20)
  eb:SetAutoFocus(false)
  eb:SetNumeric(true)
  eb:SetMaxLetters(4)
  eb:SetJustifyH("CENTER")
  eb.Revert = function(self) self:SetText(getText()) end
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEscapePressed", function(self) self.cancel = true; self:ClearFocus() end)
  eb:SetScript("OnEditFocusLost", function(self)
    self:HighlightText(0, 0)
    if self.cancel then self.cancel = false; self:Revert(); return end
    local s = self:GetText()
    local n = tonumber(s)
    if s ~= "" and (not n or n > 3600) then
      Print(L["Rebuff time must be a whole number from 0 to 3600 seconds."])
    else
      onCommit(n)
    end
    self:Revert()
  end)
  return eb
end

local function RecordPreferenceButton(button)
  if not button then return end
  local callback=button:GetScript("OnClick")
  if not callback then return end
  button:SetScript("OnClick",function(self,...)
    local args={...}
    if X.Preferences then return X.Preferences.Capture(function() callback(self,unpack(args)) end,"ui") end
    return callback(self,unpack(args))
  end)
end

local function MakeButton(parent, text, width, onClick)
  local b = X.PanelWidget("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  if text and text ~= "" then  -- settings search registry (1.8.0)
    RegisterSearch(b, parent, text)
    K.Register(b, parent, function() return b:GetText() end, "button")
  end
  return b
end

local function MakeSlider(parent, x, y, width, minV, maxV, step, onChange, label, valueText)
  local slider = X.PanelWidget("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(width, 17)
  slider:SetPoint("TOPLEFT", x, y)
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  X.UIStyle.Register(slider,"slider")
  slider:SetMinMaxValues(minV, maxV)
  slider:SetValueStep(step)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  slider:EnableMouse(true)
  slider:EnableMouseWheel(true)
  local function adjust(delta)
    slider:SetValue(math.max(minV, math.min(maxV, slider:GetValue() + delta * step)))
  end
  slider:SetScript("OnMouseWheel", function(_, delta) adjust(delta) end)
  slider:SetScript("OnValueChanged", function(_, v)
    if cfg and cfg.syncingSliders then return end
    if X.Preferences then X.Preferences.Capture(function() onChange(v) end,"slider") else onChange(v) end
  end)
  slider:HookScript("OnMouseDown",function() if X.Preferences then X.Preferences.Begin("slider") end end)
  slider:HookScript("OnMouseUp",function() if X.Preferences then X.Preferences.Commit() end end)
  K.Register(slider, parent, label, "slider", valueText, adjust)
  return slider
end

local function OpenColorPicker()
  if InCombatLockdown() or X.Settings.SaveState()=="future" then return end
  if cfg.themePreviewPanel then cfg.themePreviewPanel:Hide() end
  X.CancelThemePreview()
  K.Stop()
  local picker=ColorPickerFrame
  if picker.buffRadarColorOwner then picker.buffRadarColorOwner.finish(true) end
  local source=X.GetDB()
  local previousTheme, previousColor=source.theme,{source.bgColor[1],source.bgColor[2],source.bgColor[3]}
  local owner={db=source,generation=X.Preferences.Generation(),theme=previousTheme,color=previousColor}
  picker.buffRadarColorOwner=owner
  local opening=true
  local function SameColor(a,c)
    return type(a)=="table" and a[1]==c[1] and a[2]==c[2] and a[3]==c[3]
  end
  local function Owns()
    return picker.buffRadarColorOwner==owner and X.GetDB()==source
      and X.Preferences.Generation()==owner.generation and not InCombatLockdown()
      and X.Settings.SaveState()~="future" and source.theme==owner.theme and SameColor(source.bgColor,owner.color)
  end
  local function RefreshAppearance()
    if not X.ResolveAutoTheme() then ApplyAppearance();RefreshConfig() end
  end
  owner.finish=function(cancel)
    if opening then return end
    local valid=Owns()
    if picker.buffRadarColorOwner==owner then picker.buffRadarColorOwner=nil end
    if not valid then return end
    local acceptedTheme,acceptedColor=owner.theme,owner.color
    source.theme,source.bgColor=previousTheme,{previousColor[1],previousColor[2],previousColor[3]}
    if not cancel then
      X.Preferences.Transaction({theme=acceptedTheme,bgColor=acceptedColor},"ui")
    end
    RefreshAppearance()
  end
  local function Apply()
    if opening or not Owns() then return end
    local r,g,b=picker:GetColorRGB()
    if type(r)~="number" or type(g)~="number" or type(b)~="number"
      or r~=r or g~=g or b~=b or r<0 or r>1 or g<0 or g>1 or b<0 or b>1 then return end
    owner.theme,owner.color="custom",{r,g,b}
    source.theme,source.bgColor=owner.theme,{r,g,b}
    RefreshAppearance()
  end
  local c=X.ThemeBackground()
  if picker.SetupColorPickerAndShow then
    picker:SetupColorPickerAndShow({swatchFunc=Apply,cancelFunc=function() owner.finish(true) end,
      hasOpacity=false,r=c[1],g=c[2],b=c[3]})
  else
    picker.func=Apply;picker.cancelFunc=function() owner.finish(true) end
    picker.hasOpacity=false;picker.previousValues={r=c[1],g=c[2],b=c[3]}
    picker:SetColorRGB(c[1],c[2],c[3]);picker:Hide();picker:Show()
  end
  opening=false
  if not picker.buffRadarColorHook then
    picker.buffRadarColorHook=true
    picker:HookScript("OnHide",function(self)
      local active=self.buffRadarColorOwner
      if active then active.finish(false) end
    end)
  end
end

local function PercentText(v) return math_floor(v * 100 + 0.5) .. "%" end

-- Scale picker: the game's menu dropdown, with one entry per SCALE_PRESETS value.
-- A scale set by /br scale that isn't a preset shows as "Custom (n%)". Clients
-- without the dropdown template get a button that steps through the presets.
local function MakeScaleDropdown(parent, getter, setter, label)
  local original=setter
  setter=function(value)
    if X.Preferences then return X.Preferences.Capture(function() original(value) end,"ui") end
    return original(value)
  end
  local function value()
    local current = getter()
    for _, preset in ipairs(SCALE_PRESETS) do
      if math.abs(preset - current) < 0.001 then return PercentText(preset) end
    end
    return string.format(L["Custom (%s)"], PercentText(current))
  end
  local function adjust(delta)
    local current = getter()
    local nextValue = delta > 0 and SCALE_PRESETS[1] or SCALE_PRESETS[#SCALE_PRESETS]
    if delta > 0 then
      for _, preset in ipairs(SCALE_PRESETS) do
        if preset > current + 0.001 then nextValue = preset; break end
      end
    else
      for i = #SCALE_PRESETS, 1, -1 do
        if SCALE_PRESETS[i] < current - 0.001 then nextValue = SCALE_PRESETS[i]; break end
      end
    end
    setter(nextValue)
  end
  local ok, dd = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
  if ok and dd and dd.SetupMenu then
    dd:SetSize(160,22)
    X.UIStyle.Register(dd,"button")
    dd:SetupMenu(function(_, root)
      for _, v in ipairs(SCALE_PRESETS) do
        root:CreateRadio(PercentText(v),
          function(x) return math.abs(getter() - x) < 0.001 end,
          function(x) setter(x) end, v)
      end
    end)
    dd.Update = function(self)
      if self.SetDefaultText then self:SetDefaultText(value()) end
      local text = self.Text
      local width = (type(text)=="table" or type(text)=="userdata") and text.GetStringWidth and text:GetStringWidth()
      self:SetWidth(math_min(230, math.max(160, (type(width)=="number" and width or 186) + 44)))
      if self.GenerateMenu then self:GenerateMenu() end
    end
    K.Register(dd, parent, label, "choice", value, adjust)
    return dd
  end
  local b = MakeButton(parent, "", 230, function(self)
    adjust(1)
    self:Update()
  end)
  b.Update = function(self) self:SetText(value()) end
  K.Register(b, parent, label, "choice", value, adjust)
  return b
end

SelectTab = function(key)
  CloseSearch()
  cfg.curTab = key
  if cfg.rankPanel then cfg.rankPanel:Hide() end
  if cfg.themePreviewPanel then cfg.themePreviewPanel:Hide() end
  if cfg.themePriorityPanel then cfg.themePriorityPanel:Hide() end
  if cfg.displayPanel then cfg.displayPanel:Hide() end
  if cfg.blessingPanel then cfg.blessingPanel:Hide() end
  if cfg.assignmentPanel then cfg.assignmentPanel:Hide() end
  if cfg.dailyOptions then cfg.dailyOptions:Hide() end
  if cfg.actionWhyPanel then cfg.actionWhyPanel:Hide() end
  local simple = db and db.simpleMode
  for k, panel in pairs(cfg.panels) do panel:SetShown(k == key) end
  for k, btn in pairs(cfg.tabBtns) do
    btn:SetShown(not simple or k == "look")
    X.UIStyle.Register(btn,"navigation",{selected=k==key})
  end
  if cfg.pageTitle then cfg.pageTitle:SetText(cfg.tabBtns[key]:GetText()) end
  if cfg.searchToggle then cfg.searchToggle:SetShown(not simple) end
  if cfg.actionsToggle then cfg.actionsToggle:SetShown(not simple) end
  if cfg.simpleModeBtn then
    cfg.simpleModeBtn:SetShown(true)
    cfg.simpleModeBtn:SetText(simple and L["Show all settings"] or L["Simple Mode"])
  end
  if cfg.searchToggle and cfg.panels[key] then
    cfg.searchToggle:ClearAllPoints()
    cfg.searchToggle:SetPoint("TOPRIGHT", cfg, "TOPRIGHT", -16, -48)
    cfg.searchToggle:SetShown(not simple)
    if cfg.actionsToggle then
      cfg.actionsToggle:ClearAllPoints()
      cfg.actionsToggle:SetPoint("RIGHT", cfg.searchToggle, "LEFT", -4, 0)
      cfg.actionsToggle:SetShown(not simple)
    end
  end
  if cfg.settingsLayout then cfg.settingsLayout:Select(key) end

end

-- Simple Mode keeps the common Window controls reachable while hiding
-- advanced tabs, actions and search from the settings surface. It never
-- deletes a setting or changes its value.
ApplyConfigMode = function()
  if not cfg then return end
  db = X.GetDB()
  local simple = db and db.simpleMode
  if simple and cfg.searchFooter and cfg.searchFooter:IsShown() then CloseSearch() end
  if appliedSimpleMode ~= simple or (simple and cfg.curTab ~= "look") then
    SelectTab(simple and "look" or (cfg.curTab or "look"))
  end
  appliedSimpleMode = simple
  if simple and cfg.rankPanel then cfg.rankPanel:Hide() end
  if cfg.simpleModeBtn then
    cfg.simpleModeBtn:SetShown(true)
    cfg.simpleModeBtn:SetText(simple and L["Show all settings"] or L["Simple Mode"])
  end
  if cfg.advancedPanels then
    for _, panel in ipairs(cfg.advancedPanels) do
      if simple and panel.Hide then panel:Hide() end
    end
  end
end
X.ApplyConfigMode = ApplyConfigMode

local function BlessingOptionLabel(option)
  if option.key ~= "DEFAULT" then return option.name end
  if option.name then return string.format(L["Default (%s)"], option.name) end
  return L["Default blessing"]
end

local function MakeBlessingSelector(parent, class, label)
  local function choose(key)
    if X.SetBlessingPreference(class, key) then RefreshConfig(); Refresh() end
  end
  local function value()
    local current = X.BlessingPreference(class)
    for _, option in ipairs(X.BlessingOptions(class)) do
      if option.key == current then return BlessingOptionLabel(option) end
    end
    return L["Previously selected blessing unavailable"]
  end
  local function adjust(delta)
    local current = X.BlessingPreference(class)
    local options = X.BlessingOptions(class)
    if #options == 0 then return end
    local index = delta > 0 and 0 or 1
    for i, option in ipairs(options) do
      if option.key == current then index = i; break end
    end
    choose(options[(index - 1 + delta) % #options + 1].key)
  end
  local ok, dd = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
  if ok and dd and dd.SetupMenu then
    dd:SetWidth(290)
    X.UIStyle.Register(dd,"button")
    dd:SetupMenu(function(_, root)
      for _, option in ipairs(X.BlessingOptions(class)) do
        root:CreateRadio(BlessingOptionLabel(option),
          function(key) return X.BlessingPreference(class) == key end, choose, option.key)
      end
    end)
    dd.Update = function(self)
      if self.SetDefaultText then self:SetDefaultText(L["Previously selected blessing unavailable"]) end
      if self.GenerateMenu then self:GenerateMenu() end
    end
    K.Register(dd, parent, label, "choice", value, adjust)
    return dd
  end
  local button = MakeButton(parent, "", 290, function() adjust(1) end)
  button.Update = function(self) self:SetText(value()) end
  K.Register(button, parent, label, "choice", value, adjust)
  return button
end

local function OpenBlessingPanel()
  if not cfg.blessingPanel then
    local panel = X.PanelWidget("Frame", "BuffRadarBlessingPreferences", cfg,
                              BackdropTemplateMixin and "BackdropTemplate" or nil)
    panel.searchTab = "buffs"
    panel.searchOpen = function() panel:Show() end
    cfg.blessingPanel, cfg.blessingSelectors = panel, {}
    panel:SetPoint("CENTER", cfg, "CENTER")
    panel:SetSize(490, 392)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel((cfg:GetFrameLevel() or 0) + 10)
    panel:EnableMouse(true)
    X.UIStyle.Register(panel,"panel")
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    X.UIStyle.Register(title,"section",{font="title"})
    title:SetPoint("TOPLEFT", 20, -18)
    title:SetText(L["Blessings by class"])
    local close = X.PanelWidget("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() panel:Hide() end)
    K.Register(close, panel, L["Close"], "button")
    for i, class in ipairs(X.BLESSING_CLASS_ORDER) do
      local y = -52 - (i - 1) * 30
      local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      label:SetPoint("TOPLEFT", 22, y - 5)
      local classNames = _G.LOCALIZED_CLASS_NAMES_MALE
      label:SetText((classNames and classNames[class])   or   class)
      local selector = MakeBlessingSelector(panel, class, label:GetText())
      selector:SetPoint("TOPLEFT", 158, y)
      cfg.blessingSelectors[i] = selector
    end
    panel.complement = MakeCheck(panel, L["Complement Nearby Blessings"],
      function() return db.blessingComplement end, X.SetBlessingComplement)
    panel.complement:SetPoint("TOPLEFT", 18, -321)
    Tip(panel.complement, L["Complement Nearby Blessings"],
      L["Offer a different known blessing if another Paladin already provides your preferred blessing. Explicit rules still take precedence."])
    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 22, -355)
    hint:SetWidth(442)
    hint:SetJustifyH("LEFT")
    hint:SetText(L["An active group blessing plan takes precedence."])
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarBlessingPreferences") end
  end
  CloseSearch()
  cfg.blessingPanel:Show()
  RefreshConfig()
end

local function BuildConfig()
  db = X.GetDB()
  -- Flat shell adds a sidebar without compressing existing page coordinates.
  cfg = X.PanelWidget("Frame", "BuffRadarConfig", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  X.UIStyle.SetNativeRoot(cfg)  -- 1.27.0: everything inside cfg paints with the native settings skin
  X.UIStyle.Register(cfg,"panel")
  cfg:SetSize(CONFIG_WIDTH, CONFIG_HEIGHT)
  cfg.navControls = {}
  cfg:SetPoint("CENTER")
  cfg:SetFrameStrata("DIALOG")
  cfg:SetClampedToScreen(true)
  cfg:SetMovable(true)
  cfg:EnableMouse(true)
  cfg:HookScript("OnMouseDown", function() K.Stop() end)
  if X.DailyAPI then cfg.configWorkflowHost=true;X.DailyAPI.RegisterHost(cfg) end
  cfg:RegisterForDrag("LeftButton")
  cfg:SetScript("OnDragStart", function(self) K.Stop();self:StartMoving() end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarConfig") end
  local settingsHeader = cfg:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  settingsHeader:SetPoint("TOP",cfg,"TOP",0,-9);settingsHeader:SetWidth(500);settingsHeader:SetHeight(24);settingsHeader:SetJustifyH("CENTER");settingsHeader:SetWordWrap(false);settingsHeader:SetText(L["BuffRadar Settings"])
  X.UIStyle.Register(settingsHeader,"section",{font="title",tone="gold",native=true})
  cfg.closeButton = X.PanelWidget("Button", nil, cfg, "UIPanelCloseButton")
  cfg.closeButton:SetPoint("TOPRIGHT", -2, -2)
  cfg.closeButton:SetScript("OnClick", function() cfg:Hide() end)
  K.Register(cfg.closeButton, cfg, L["Close settings"], "button")
  cfg.pageTitle=cfg:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
  cfg.pageTitle:SetPoint("TOPLEFT",CONTENT_LEFT,-42);cfg.pageTitle:SetWidth(360);cfg.pageTitle:SetJustifyH("LEFT")
  X.UIStyle.Register(cfg.pageTitle,"section",{font="title",native=true})
  cfg.panels, cfg.tabBtns = {}, {}
  cfg.nativeTabs = false
  local tabDefs = {
    { "look", L["Window"] }, { "alerts", L["Alerts"] }, { "buffs", L["Buffs"] },
    { "behavior", L["Behavior"] }, { "data", L["Ignore & Stats"] }, { "readiness", L["Readiness"] },
  }
  for i, td in ipairs(tabDefs) do
    local key,label=td[1],td[2]
    local btn=X.PanelWidget("Button","BuffRadarConfigTab"..i,cfg,"UIPanelButtonTemplate")
    btn:SetSize(152,28);btn:SetText(label);btn:SetPoint("TOPLEFT",12,-46-(i-1)*32)
    btn:SetScript("OnClick",function() SelectTab(key);RefreshConfig() end)
    local text=btn.GetFontString and btn:GetFontString()
    if text then text:SetWidth(136);text:SetWordWrap(true);text:SetJustifyH("LEFT") end
    X.UIStyle.Register(btn,"navigation",{selected=key=="look"})
    K.Register(btn,cfg,label,"tab").key=key
    cfg.tabBtns[key]=btn
    local panel=CreateFrame("Frame",nil,cfg)
    panel.searchTab=key
    X.SettingsLayout.PreparePage(panel)
    panel:SetPoint("TOPLEFT",CONTENT_LEFT,-70)
    panel:SetPoint("BOTTOMRIGHT",cfg,"BOTTOMRIGHT",-8,38)
    panel:Hide();cfg.panels[key]=panel
  end
  cfg.simpleModeBtn = MakeButton(cfg, "", 168, function()
    X.SetPreference("simpleMode", not (db and db.simpleMode))
    if X.RefreshConfig then X.RefreshConfig() end
  end)
  K.Register(cfg.simpleModeBtn, cfg, function() return cfg.simpleModeBtn:GetText() end, "button")
  cfg.simpleModeBtn.preferenceKey = "simpleMode"
  cfg.simpleModeBtn:SetPoint("TOPRIGHT", cfg.closeButton, "TOPLEFT", -6, 0)
  cfg.advancedPanels = { cfg.themePreviewPanel, cfg.themePriorityPanel, cfg.displayPanel,
    cfg.blessingPanel, cfg.assignmentPanel, cfg.dailyOptions, cfg.actionWhyPanel }

  cfg.readiness = X.AssignmentUI.BuildReadinessSettings(cfg.panels.readiness)

  local function section(panel, text, x, y)
    local fs = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    X.UIStyle.Register(fs,"section",{font="body"})
    return fs
  end

  ------------------------------------------------------------------
  -- Tab: Window (look)
  ------------------------------------------------------------------
  local look = cfg.panels.look
  section(look, L["Appearance"], 10, -6)

  local colorLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  colorLabel:SetPoint("TOPLEFT", 14, -34)
  colorLabel:SetText(L["Background color"])
  local swatch = X.PanelWidget("Button", nil, look, BackdropTemplateMixin and "BackdropTemplate" or nil)
  swatch:SetSize(40, 18)
  swatch:SetPoint("LEFT", colorLabel, "RIGHT", 10, 0)
  if swatch.SetBackdrop then
    swatch:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
                         edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    swatch:SetBackdropBorderColor(0.55, 0.42, 0.18, 1)  -- gold-brown, like the native frame edge
  end
  swatch:SetScript("OnClick", OpenColorPicker)
  cfg.swatch = swatch
  K.Register(swatch, look, L["Background color"], "button")

  local alphaLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  alphaLabel:SetPoint("TOPLEFT", 14, -64)
  alphaLabel:SetText(L["Background opacity"])
  local alphaValue = look:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  alphaValue:SetPoint("LEFT", alphaLabel, "RIGHT", 8, 0)
  cfg.alphaValue = alphaValue
  cfg.slider = MakeSlider(look, 16, -84, 250, 0, 100, 5, function(v)
    v = math.floor(v + 0.5)
    db.bgAlpha = v / 100
    alphaValue:SetText(v .. "%")
    ApplyAppearance()
  end, L["Background opacity"], function() return cfg.alphaValue:GetText() end)

  cfg.titleCheck = MakeCheck(look, L["Show BuffRadar title"],
    function() return db.showTitle end,
    function(v) db.showTitle = v; ApplyAppearance(); Refresh() end)
  cfg.titleCheck:SetPoint("TOPLEFT", 10, -116)

  cfg.borderCheck = MakeCheck(look, L["Show border"],
    function() return db.showBorder end,
    function(v) db.showBorder = v; ApplyAppearance() end)
  cfg.borderCheck:SetPoint("TOPLEFT", 10, -142)

  cfg.compactCheck = MakeCheck(look, L["Compact rows (no portraits)"],
    function() return db.compact end,
    function(v) db.compact = v; X.ApplyRowLayout(); Refresh() end)
  cfg.compactCheck:SetPoint("TOPLEFT", 250, -124)

  cfg.charPointCheck = MakeCheck(look, L["Per-character window position"],
    function() return db.charPoint end,
    function(v)
      db.charPoint = v
      if v then
        local k = X.CharKey()
        if db.point then X.SaveCharacterPoint(k) end
      end
    end)
  cfg.charPointCheck:SetPoint("TOPLEFT", 250, -150)

  cfg.stripCheck = MakeCheck(look, L["Buff toggle strip on the window"],
    function() return db.showStrip end,
    function(v) db.showStrip = v; X.ApplyRowLayout(); Refresh() end)
  cfg.stripCheck:SetPoint("TOPLEFT", 250, -186)

  local gapLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  gapLabel:SetPoint("TOPLEFT", 274, -24)
  gapLabel:SetText(L["Row spacing"])
  local gapValue = look:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  gapValue:SetPoint("LEFT", gapLabel, "RIGHT", 8, 0)
  cfg.gapValue = gapValue
  cfg.gapSlider = MakeSlider(look, 276, -46, 200, 0, 8, 1, function(v)
    v = math.floor(v + 0.5)
    db.rowGap = v
    gapValue:SetText(tostring(v))
    X.ApplyRowLayout()
    Refresh()
  end, L["Row spacing"], function() return cfg.gapValue:GetText() end)

  local iconLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  iconLabel:SetPoint("TOPLEFT", 274, -82)
  iconLabel:SetText(L["Buff icon size"])
  local iconValue = look:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  iconValue:SetPoint("LEFT", iconLabel, "RIGHT", 8, 0)
  cfg.iconValue = iconValue
  cfg.iconSlider = MakeSlider(look, 276, -104, 200, 0, 24, 1, function(v)
    v = math.floor(v + 0.5)
    db.iconSize = v
    iconValue:SetText(v == 0   and   L["auto"]   or   tostring(v))
    X.ApplyRowLayout()
    InvalidateRows()
    Refresh()
  end, L["Buff icon size"], function() return cfg.iconValue:GetText() end)

  local fadeLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fadeLabel:SetPoint("TOPLEFT", 304, -240)
  fadeLabel:SetText(L["Idle fade (mouse away)"])
  local fadeValue = look:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fadeValue:SetPoint("LEFT", fadeLabel, "RIGHT", 8, 0)
  cfg.fadeValue = fadeValue
  cfg.fadeSlider = MakeSlider(look, 306, -260, 170, 0, 90, 5, function(v)
    v = math.floor(v + 0.5)
    db.idleFade = v
    fadeValue:SetText(v .. "%")
  end, L["Idle fade (mouse away)"], function() return cfg.fadeValue:GetText() end)

  local scaleLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  scaleLabel:SetPoint("TOPLEFT", 14, -178)
  scaleLabel:SetText(L["Window scale"])
  cfg.scaleDrop = MakeScaleDropdown(look,
    function() return db.scale or 1 end,
    function(v)
      if InCombatLockdown() then Print(L["Can't rescale the window during combat."]); return end
      db.scale = v
      ApplyGeometry()
      RefreshConfig()
    end, L["Window scale"])
  cfg.scaleDrop:SetPoint("TOPLEFT", 14, -198)
  local widthHint = look:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  widthHint:SetPoint("TOPLEFT", 14, -224)
  widthHint:SetWidth(540)
  widthHint:SetText(L["Drag either bottom corner to scale the window. Width: /br width <180-400>."])

  local resetLook = MakeButton(look, L["Reset look"], 110, function()
    if db.theme == X.AUTO_THEME_ID then db.theme = DEFAULTS.theme end
    db.bgColor = { DEFAULTS.bgColor[1], DEFAULTS.bgColor[2], DEFAULTS.bgColor[3] }
    db.bgAlpha = DEFAULTS.bgAlpha
    db.showTitle, db.showBorder, db.scale = true, true, 1
    db.width = DEFAULTS.width
    ApplyGeometry()  -- in combat this lands when combat ends
    if not X.ResolveAutoTheme() then
      ApplyAppearance()
      RefreshConfig()
    end
  end)
  resetLook:SetPoint("TOPLEFT", 14, -244)

  cfg.pillCheck = MakeCheck(look, L["Collapse to a pill while everyone is buffed"],
    function() return db.pill end,
    function(v) db.pill = v; Refresh() end)
  cfg.pillCheck:SetPoint("TOPLEFT", 10, -372)
  WrapCheckLabel(cfg.pillCheck)

  -- Keep long left-column checkbox labels clear of right-column controls.
  cfg.growCheck = MakeCheck(look, L["Grow the list upward"],
    function() return db.growUp end,
    function(v) db.growUp = v; X.ApplyAnchor(); Refresh() end)
  cfg.growCheck:SetPoint("TOPLEFT", 300, -296)

  cfg.twoColCheck = MakeCheck(look, L["Two columns when the list is long"],
    function() return db.twoCol end,
    function(v) db.twoCol = v; Refresh() end)
  cfg.twoColCheck:SetPoint("TOPLEFT", 10, -396)

  cfg.minimalCheck = MakeCheck(look, L["Minimal chrome (no bars or background)"],
    function() return db.minimalChrome end,
    function(v) db.minimalChrome = v; ApplyAppearance(); X.ApplyRowLayout(); Refresh() end)
  cfg.minimalCheck:SetPoint("TOPLEFT", 10, -490)

  cfg.gridCheck = MakeCheck(look, L["Portrait grid instead of rows"],
    function() return db.layoutMode == "grid" end,
    function(v) db.layoutMode = v and "grid" or "list"; X.ApplyRowLayout(); Refresh() end)
  cfg.gridCheck:SetPoint("TOPLEFT", 300, -490)

  -- Show at most N players (list and grid) and grid alignment.
  local maxLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  maxLabel:SetPoint("TOPLEFT", 14, -522)
  maxLabel:SetText(L["Show at most"])
  local maxValue = look:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  maxValue:SetPoint("LEFT", maxLabel, "RIGHT", 8, 0)
  cfg.maxValue = maxValue
  cfg.maxSlider = MakeSlider(look, 16, -544, 200, 0, 15, 1, function(v)
    v = math.floor(v + 0.5)
    maxValue:SetText(v == 0 and L["all that fit"] or tostring(v))
    if v ~= (db.maxShown or 0) then X.SetMaxShown(v) end
  end, L["Show at most"], function() return cfg.maxValue:GetText() end)
  cfg.alignBtn = MakeButton(look, L["Grid icons: left"], 170, function()
    X.SetGridAlign(db.gridAlign == "left" and "center" or db.gridAlign == "center" and "right" or "left")
  end)
  cfg.alignBtn:SetPoint("TOPLEFT", 300, -522)

  cfg.wizardBtn = MakeButton(look, L["Quick Setup"], 150, function()
    X.OpenWizard()
  end)
  cfg.wizardBtn:SetPoint("TOPLEFT", 134, -244)

  cfg.themeBtn = MakeButton(look, L["Theme: Midnight"], 170, function()
    X.OpenThemePreview()
  end)
  cfg.themeBtn:SetPoint("TOPLEFT", 250, -344)
  cfg.themeBtn.navigation.label = L["Theme"]
  cfg.themeBtn.navigation.value = function()
    if db.theme == X.AUTO_THEME_ID then return X.ThemeLabel(true) end
    local theme = X.ThemeDef(db.theme)
    return theme and not X.SavedTheme(db.theme) and theme.label or L["Custom theme"]
  end
  cfg.themePriorityBtn = MakeButton(look, L["Auto Theme Priority…"], 196, X.OpenAutoThemePriority)
  cfg.themePriorityBtn:SetPoint("TOPLEFT", 14, -344)

  cfg.saveThemeBtn = MakeButton(look, L["Save as theme"], 150, function()
    local n = 1
    while X.SavedTheme("Custom " .. n) do n = n + 1 end
    local saved = X.SaveTheme("Custom " .. n)
    if saved then
      X.ApplyTheme(saved)
      Print(string.format(L["Theme saved as '%s'. Give it a better name any time: /br theme save <name> (saves the current look under it)."], saved))
    else
      Print(L["You already have 4 saved themes — /br theme delete <name> one first."])
    end
  end)
  cfg.saveThemeBtn:SetPoint("TOPLEFT", 428, -344)

  cfg.findCheck = MakeCheck(look, L["Show a name finder on the window"],
    function() return db.findBox end,
    function(v) db.findBox = v; X.ApplyRowLayout(); Refresh() end)
  cfg.findCheck:SetPoint("TOPLEFT", 300, -388)
  -- Show on window (1.29.0): a check for each part without one elsewhere on
  -- this page. The settings layout files them in the "parts" section.
  cfg.partChecks = {}
  for i, name in ipairs({ "count", "tabs", "icons", "marks", "rowboxes", "next", "counter", "tip", "buttons" }) do
    local part = X.WindowPart(name)
    local check = MakeCheck(look, L[part.label],
      function() return X.WindowPartOn(name) end,
      function(v) X.SetWindowPart(name, v) end)
    check:SetPoint("TOPLEFT", 10, -600 - i * 26)
    Tip(check, L[part.label], string.format(L["Same as /br part %s on|off."], name))
    cfg.partChecks[name] = check
    cfg["part_" .. name] = check
  end
  cfg.partsSimpleBtn = MakeButton(look, L["Simple look: hide all optional parts"], 250, function()
    if X.SetAllWindowParts(false) then
      Print(string.format(L["All window parts: %s"], L["Off"]))
      Print(L["The window is now just the list of names. /br part all on brings everything back."])
    else
      Print(L["Can't change this during combat."])
    end
  end)
  Tip(cfg.partsSimpleBtn, L["Simple look: hide all optional parts"], L["Same as /br part all off."])
  cfg.partsAllBtn = MakeButton(look, L["Show all window parts"], 180, function()
    if X.SetAllWindowParts(true) then
      Print(string.format(L["All window parts: %s"], L["On"]))
    else
      Print(L["Can't change this during combat."])
    end
  end)
  Tip(cfg.partsAllBtn, L["Show all window parts"], L["Same as /br part all on."])
  WrapCheckLabel(cfg.findCheck)

  cfg.displayBtn = MakeButton(look, L["More display options…"], 170, function()
    local p = cfg.displayPanel
    if not p then return end
    if p:IsShown() then
      p:Hide()
      SelectTab(cfg.curTab or "look")
      return
    end
    for _, chk in pairs(cfg.coverChecks or {}) do chk:Update() end
    for rule, b in pairs(cfg.colorBtns or {}) do b:SetText(L[X.RowColorName(rule)]) end
    if cfg.tooltipBtn then
      cfg.tooltipBtn:SetText(L[({minimal="Minimal",standard="Standard",full="Full"})[db.tooltipLevel] or "Standard"])
    end
    if cfg.trimBtn then
      cfg.trimBtn:SetText((db.nameTrim or 0) == 0   and   L["full length"]   or   (string.format(L["max %s"], db.nameTrim)))
    if cfg.viewCheck then cfg.viewCheck:Update() end
    end
    for _, panel in pairs(cfg.panels) do panel:Hide() end
    CloseSearch()
    if cfg.searchToggle then cfg.searchToggle:Hide() end
    p:Show()
  end)
  cfg.displayBtn:SetPoint("TOPLEFT", 300, -428)

  cfg.panelPointCheck = MakeCheck(look, L["Remember Settings and Ready Check positions"],
    function() return db.rememberPanelPositions end,
    function(v) X.PanelPositions(v and "on" or "off") end)
  cfg.panelPointCheck:SetPoint("TOPLEFT", 10, -428)
  WrapCheckLabel(cfg.panelPointCheck)
  local resetPanels = MakeButton(look, L["Reset panel positions"], 170, function() X.PanelPositions("reset") end)
  resetPanels:SetPoint("TOPLEFT", 14, -465)
  cfg.dailyBtn=MakeButton(look,L["Daily Tasks"],260,function() K.Stop(); X.Daily.Open() end)
  cfg.dailyBtn:SetPoint("TOPLEFT",300,-465)
  X.CfgAlias(cfg.dailyBtn,{"/br daily","/br plates","/br nearby",L["find nearby players"],L["can't see players"]})

  cfg.minimapCheck = MakeCheck(look, L["Minimap button"],
    function() return db.showMinimap end,
    function(v) db.showMinimap = v; if RefreshMinimapButton then RefreshMinimapButton() end end)
  cfg.minimapCheck:SetPoint("TOPLEFT", 10, -268)
  WrapCheckLabel(cfg.minimapCheck)
  X.CfgAlias(cfg.minimapCheck,{L["Minimap button (drag it around the minimap)"]})
  cfg.minimapCheck.navigation.label = L["Minimap button (drag it around the minimap)"]

  local cfgScaleLabel = look:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  cfgScaleLabel:SetPoint("TOPLEFT", 14, -296)
  cfgScaleLabel:SetText(L["Settings window scale"])
  cfg.cfgScaleDrop = MakeScaleDropdown(look,
    function() return db.cfgScale or 1 end,
    function(v)
      db.cfgScale = v
      RefreshConfig()
    end, L["Settings window scale"])
  cfg.cfgScaleDrop:SetPoint("TOPLEFT", 14, -316)

  ------------------------------------------------------------------
  -- Tab: Alerts
  ------------------------------------------------------------------
  local alerts = cfg.panels.alerts
  section(alerts, L["New name alert"], 10, -6)

  cfg.soundCheck = MakeCheck(alerts, L["Play a sound when a name appears"],
    function() return db.playSound end,
    function(v) db.playSound = v; if v then PlayAlert() end end)
  cfg.soundCheck:SetPoint("TOPLEFT", 10, -30)

  cfg.soundBtn = MakeButton(alerts, L["Sound: droplet"], 150, function()
    db.alertSound = X.NextAlertSound(db.alertSound)
    RefreshConfig()
    if db.playSound then PlayAlert() end
  end)
  cfg.soundBtn:SetPoint("TOPLEFT", 34, -58)

  local test = MakeButton(alerts, L["Test"], 60, PlayAlert)
  test:SetPoint("LEFT", cfg.soundBtn, "RIGHT", 10, 0)

  -- a sound per kind of alert (1.10.0); a kind without its own uses the
  -- main Sound choice above
  cfg.soundBtns = {}
  local kindNames = { new = "New name", drop = "Buff drop", ask = "Buff request", fall = "Buff fell off" }
  local kindY = { new = -58, drop = -84, ask = -110, fall = -136 }
  for _, kind in ipairs({ "new", "drop", "ask", "fall" }) do
    local k = kind
    local kb = MakeButton(alerts, string.format(L["%s: droplet"], L[kindNames[k]]), 170, function()
      db.alertSounds[k] = X.NextAlertSound(db.alertSounds[k] or db.alertSound)
      RefreshConfig()
      PlayAlert(k)
    end)
    kb:SetPoint("TOPLEFT", 296, kindY[k])
    cfg.soundBtns[k] = kb
    Tip(kb, string.format(L["%s sound"], L[kindNames[k]]),
      L["The sound for this kind of alert only. Click to try the next one: the water droplet, six game sounds, the raid warning or no sound. Any kind without its own uses the main Sound choice."])
  end

  cfg.muteInstCheck = MakeCheck(alerts, L["No alert sound in dungeons, raids or battlegrounds"],
    function() return db.muteInInstance end,
    function(v) db.muteInInstance = v end)
  cfg.muteInstCheck:SetPoint("TOPLEFT", 10, -92)
  cfg.soundOfferCheck = MakeCheck(alerts, L["Offer to turn off the alert sound when it plays often"],
    function() return db.soundOffer ~= false end,
    function(v) X.SetPreference("soundOffer", v) end)
  cfg.soundOfferCheck:SetPoint("TOPLEFT", 10, -186)
  Tip(cfg.soundOfferCheck, L["Offer to turn off the alert sound when it plays often"],
    L["If the alert sound plays six times within two minutes, BuffRadar asks once whether to turn it off. Never during combat. Same as /br soundoffer on|off."])
  WrapCheckLabel(cfg.muteInstCheck)

  section(alerts, L["Buff drops"], 302, -6)
  cfg.watchCheck = MakeCheck(alerts, L["Alert when a watched buff drops"],
    function() return db.watchDrop end,
    function(v) db.watchDrop = v end)
  cfg.watchCheck:SetPoint("TOPLEFT", 296, -30)

  cfg.fallCheck = MakeCheck(alerts, L["Sound when a buff falls off in combat"],
    function() return db.fallSound end,
    function(v) db.fallSound = v end)
  cfg.fallCheck:SetPoint("TOPLEFT", 296, -166)
  Tip(cfg.fallCheck, L["Buff falls off in combat"],
    L["Play the 'Buff fell off' alert sound when a watched group buff that was up at the start of a fight is gone at the first scan after it. Single-target buffs keep their own drop alert above."])

  if X.classic then
    cfg.petChatCheck = MakeCheck(alerts, L["Pet readiness reminders in chat"],
      function() return db.petChat ~= false end,
      function(v) X.SetPreference("petChat", v, "ui") end)
    cfg.petChatCheck:SetPoint("TOPLEFT", 296, -200)
    WrapCheckLabel(cfg.petChatCheck)
  end

  section(alerts, L["Cast counter"], 10, -136)
  cfg.counterCheck = MakeCheck(alerts, L["Show cast counter in the window"],
    function() return db.showCounter end,
    function(v) db.showCounter = v; UpdateCounter(); Refresh() end)
  cfg.counterCheck:SetPoint("TOPLEFT", 10, -160)

  local resetCount = MakeButton(alerts, L["Reset counts"], 110, function()
    X.sessionCasts, db.castsTotal = 0, 0
    db.history = {}
    UpdateCounter()
    Print(L["Cast counts reset."])
  end)
  resetCount:SetPoint("TOPLEFT", 34, -190)

  cfg.milestoneCheck = MakeCheck(alerts, L["Milestone note"],
    function() return (db.milestone or 0) > 0 end,
    function(v)
      if v then
        if (db.milestone or 0) <= 0 then db.milestone = 50 end
      else
        db.milestone = 0
      end
      Refresh()
    end)
  cfg.milestoneCheck:SetPoint("TOPLEFT", 34, -218)

  cfg.restrictChecklistCheck = MakeCheck(alerts, L["Checklist while data is hidden"],
    function() return db.restrictChecklist end,
    function(v) db.restrictChecklist = v; Refresh() end)
  cfg.restrictChecklistCheck:SetPoint("TOPLEFT", 34, -244)

  section(alerts, L["Keybinds"], 10, -278)
  local keyText = alerts:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  keyText:SetPoint("TOPLEFT", 14, -302)
  local keyText2 = alerts:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  keyText2:SetPoint("TOPLEFT", 14, -318)
  cfg.keyText, cfg.keyText2 = keyText, keyText2

  local setKey = MakeButton(alerts, L["Set keybind"], 120, function()
    K.Stop()
    OpenKeybinds()
  end)
  setKey:SetPoint("TOPLEFT", 14, -336)
  local makeMacro = MakeButton(alerts, L["Create macro"], 120, function() MakeMacro() end)
  makeMacro:SetPoint("LEFT", setKey, "RIGHT", 10, 0)

  local hint = alerts:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", 14, -364)
  hint:SetWidth(420)
  hint:SetJustifyH("LEFT")
  hint:SetText(L["Cast next buff works with a keyboard or controller and does not fire in combat."])

  ------------------------------------------------------------------
  -- Tab: Buffs
  ------------------------------------------------------------------
  local buffs = cfg.panels.buffs
  section(buffs, L["Buffs to offer (only ones you know are listed)"], 10, -6)

  -- Each buff row: checkbox + label, then a rebuff-time box. Empty box = use
  -- the all-buffs time below; a number overrides it for that buff only.
  cfg.buffChecks = {}
  local cols = { 10, 302 }
  local rebuffTip = L["Offer this buff again when less than this many seconds of it remain. Leave empty to use the all-buffs time below. Press Enter to save, Esc to cancel."]
  for i = 1, 16 do
    local cb = MakeCheck(buffs, "", function() return false end, function() end)
    local col = (i <= 8) and 1 or 2
    local row = (i - 1) % 8
    cb:SetPoint("TOPLEFT", cols[col], -34 - row * 26)
    cb.label:SetWidth(196)
    cb.label:SetJustifyH("LEFT")
    if cb.label.SetWordWrap then cb.label:SetWordWrap(false) end
    cb.label.maxWidth = 196
    Tip(cb, function() return cb.itemLabel   or   "" end,
      function() return string.format(L["Offered to: %s. Untick to stop offering it."],cb.itemWho or "?") end)
    cb.rebuffBox = MakeSecondsBox(buffs,
      function() return (cb.itemKey and db.rebuffPer[cb.itemKey]) and tostring(db.rebuffPer[cb.itemKey]) or "" end,
      function(n)
        if not cb.itemKey then return end
        db.rebuffPer[cb.itemKey] = n  -- nil (empty box) = back to the all-buffs time
        Refresh()
      end)
    cb.rebuffBox:SetPoint("LEFT", buffs, "TOPLEFT", cols[col] + 236, -46 - row * 26)
    K.RegisterEdit(cb.rebuffBox, buffs, function()
      return string.format(L["Rebuff time for %s"], cb.itemLabel or L["Buff"])
    end, function()
      return cb.rebuffBox:GetText() ~= "" and cb.rebuffBox:GetText() or L["Use all-buff setting"]
    end)
    Tip(cb.rebuffBox, L["Rebuff time (seconds)"], rebuffTip)
    cb:Hide()
    cb.rebuffBox:Hide()
    cb.searchEntry = RegisterSearch(cb, buffs, "")
    cfg.buffChecks[i] = cb
  end
  local prioReset = MakeButton(buffs, L["Reset buff order"], 150, function()
    db.buffPrio = {}
    X.prioDirty = true
    Print(L["Buff order reset - your buffs are back in their normal order."])
    Refresh()
  end)
  prioReset:SetPoint("TOPLEFT", 14, -346)
  Tip(prioReset, L["Buff order"],
    L["Rows offer your buffs in the addon's normal order until you set your own: /br prio lists your buffs, /br prio <short name> <place> moves one. This button clears your order."])
  local prioHint = buffs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  prioHint:SetPoint("TOPLEFT", 14, -414)
  prioHint:SetText(L["Your own buff order: /br prio"])
  -- Custom watched spells (1.33.0): the settings home for /br custom, so
  -- add-by-ID and the self-only flag are reachable without the slash help.
  section(buffs, L["Custom watched spells"], 14, -444)
  cfg.customLabel = buffs:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  cfg.customLabel:SetPoint("TOPLEFT", 14, -470)
  cfg.customLabel:SetText(L["Custom spell ID"])
  cfg.customSelfOnly = false
  cfg.customBox = X.PanelWidget("EditBox", nil, buffs, "InputBoxTemplate")
  cfg.customBox:SetSize(80, 20)
  cfg.customBox:SetPoint("TOPLEFT", 126, -468)
  cfg.customBox:SetAutoFocus(false)
  cfg.customBox:SetMaxLetters(7)
  cfg.customBox:SetNumeric(true)
  cfg.customBox:SetScript("OnEnterPressed", function(box)
    local id = tonumber(box:GetText())
    if id then
      local msg, changed = X.AddCustomSpell(id, cfg.customSelfOnly)
      if changed then box:SetText("") end
      Print(msg)
      if changed then Refresh() end
    end
    box:ClearFocus()
    RefreshConfig()
  end)
  cfg.customBox:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
  K.RegisterEdit(cfg.customBox, buffs, L["Custom spell ID"], function() return cfg.customBox:GetText() end)
  RegisterSearch(cfg.customBox, buffs, L["Custom spell ID"])
  X.CfgAlias(cfg.customBox, { "/br custom", "custom buff", "spell id", "tracking", "find herbs" })
  Tip(cfg.customBox, L["Custom spell ID"],
    L["Type the numeric spell ID of any buff spell you know, then press Enter or Add. Find Herbs is 2580 and Find Minerals is 2583. Same as /br custom add <spell ID>."])
  cfg.customSelfCheck = MakeCheck(buffs, L["Self only"],
    function() return cfg.customSelfOnly end,
    function(v) cfg.customSelfOnly = v end)
  cfg.customSelfCheck:SetPoint("TOPLEFT", 216, -467)
  Tip(cfg.customSelfCheck, L["Self only"],
    L["Watch this buff only on your own row -- right for gathering trackings you want back after a death. It applies to the next Add. Same as /br custom add <spell ID> self."])
  cfg.customAddBtn = MakeButton(buffs, L["Add custom buff"], 120, function()
    local msg, changed = X.AddCustomSpell(tonumber(cfg.customBox:GetText()), cfg.customSelfOnly)
    if changed then cfg.customBox:SetText("") end
    Print(msg)
    if changed then Refresh() end
    RefreshConfig()
  end)
  cfg.customAddBtn:SetPoint("TOPLEFT", 320, -467)
  cfg.customRemoveBtn = MakeButton(buffs, L["Remove"], 80, function()
    local id = tonumber(cfg.customBox:GetText())
    if id then
      local msg, changed = X.RemoveCustomSpell(id)
      if changed then cfg.customBox:SetText("") end
      Print(msg)
      if changed then Refresh() end
      RefreshConfig()
    else
      Print(L["Usage: /br custom add|remove|list <spell ID> [self]"])
    end
  end)
  cfg.customRemoveBtn:SetPoint("TOPLEFT", 448, -467)
  Tip(cfg.customRemoveBtn, L["Remove"],
    L["Takes the numeric spell ID in the field off the custom watch list. Same as /br custom remove <spell ID>."])
  cfg.customListText = buffs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  cfg.customListText:SetPoint("TOPLEFT", 14, -496)
  cfg.customListText:SetWidth(550)
  cfg.customListText:SetJustifyH("LEFT")
  cfg.customListText:SetText(X.CustomSpellsStatus())
  cfg.blessingButton = MakeButton(buffs, L["Blessings by class"], 190, OpenBlessingPanel)
  cfg.blessingButton:SetPoint("TOPRIGHT", -15, -346)
  if CLASSIC_FEATURES then
    cfg.rankButton=MakeButton(buffs,L["Spell Ranks…"],190,X.OpenRankCapSettings)
    cfg.rankButton:SetPoint("TOPLEFT",174,-346)
    X.CfgAlias(cfg.rankButton,{"rank","spell rank","cap","highest","cheaper","/br rank"})
    Tip(cfg.rankButton,L["Spell Ranks"],L["Choose the highest rank BuffRadar may cast for each buff."])
  end
  if CLASSIC_FEATURES then
    cfg.assignmentButton = MakeButton(buffs, L["Class & Role Assignments"], 275, function() X.OpenAssignments() end)
    cfg.assignmentButton:SetPoint("TOPLEFT", 14, -379)
    cfg.thornsOutdoors = MakeCheck(buffs, L["Thorns: Any Class Outdoors"],
      function() return db.thornsAnyClassOutdoors end,
      X.SetThornsAnyClassOutdoors)
    cfg.thornsOutdoors:SetPoint("TOPLEFT", 310, -378)
    Tip(cfg.thornsOutdoors, L["Thorns: Any Class Outdoors"],
      L["Offer Thorns to any class in the open world. Explicit class and role assignments take precedence."])
    cfg.thornsOutdoors:Hide()
  end

  cfg.rebuffHeads = {}
  for c = 1, 2 do
    local head = buffs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    head:SetPoint("BOTTOM", buffs, "TOPLEFT", cols[c] + 256, -32)
    head:SetText(L["Rebuff (s)"])
    head:Hide()
    cfg.rebuffHeads[c] = head
  end
  cfg.noBuffs = buffs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  cfg.noBuffs:SetPoint("TOPLEFT", 14, -36)
  cfg.noBuffs:SetText(L["You don't know any supported buffs yet."])

  cfg.selfCheck = MakeCheck(buffs, L["Buff myself first (all buffs that suit me)"],
    function() return db.includeSelf end,
    function(v) db.includeSelf = v; Refresh() end)
  cfg.selfCheck:SetPoint("TOPLEFT", 10, -252)
  Tip(cfg.selfCheck, L["Buff myself first"],
    string.format(L["Check your own character for every buff that suits your class and list yourself at the top. Self-only buffs (like a shaman's shield) are always checked."]))

  local rebuffLabel = buffs:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  rebuffLabel:SetPoint("TOPLEFT", 14, -290)
  rebuffLabel:SetText(L["Offer a buff again when less than"])
  cfg.rebuffDefault = MakeSecondsBox(buffs,
    function() return tostring(db.rebuff or 30) end,
    function(n)
      if not n then return end  -- the all-buffs time can't be empty
      db.rebuff = n
      Refresh()
    end)
  cfg.rebuffDefault:SetPoint("LEFT", rebuffLabel, "RIGHT", 10, 0)
  K.RegisterEdit(cfg.rebuffDefault, buffs, L["Rebuff time for all buffs (seconds)"],
    function() return cfg.rebuffDefault:GetText() end)
  local rebuffUnit = buffs:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  rebuffUnit:SetPoint("LEFT", cfg.rebuffDefault, "RIGHT", 6, 0)
  rebuffUnit:SetText(L["seconds remain (all buffs)"])
  Tip(cfg.rebuffDefault, L["Rebuff time for all buffs (seconds)"],
    string.format(L["A buff that runs out sooner than this is offered again. 0 = only when it's gone. Per-buff boxes above override it. Same as /br rebuff <seconds>."]))

  local rebuffHint = buffs:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  rebuffHint:SetPoint("TOPLEFT", 14, -314)
  rebuffHint:SetWidth(540)
  rebuffHint:SetJustifyH("LEFT")
  rebuffHint:SetText(L["Whole seconds, 0 to 3600. Press Enter to save, Esc to cancel."])

  ------------------------------------------------------------------
  -- Tab: Behavior
  ------------------------------------------------------------------
  local beh = cfg.panels.behavior
  section(beh, L["When to show & scan"], 10, -6)

  cfg.groupCheck = MakeCheck(beh, L["Only show in a party or raid"],
    function() return db.groupOnly end,
    function(v) db.groupOnly = v; Refresh() end)
  cfg.groupCheck:SetPoint("TOPLEFT", 10, -30)

  local function PauseChoice(widget,key)
    local ok=not InCombatLockdown() and not X.PlayerSuspended()
      and X.SetPreference(key,widget:GetChecked() and true or false,"ui")
    if not ok then Print(L["Pause setting could not be changed."]) end
    widget:Update()
    if ok then RefreshConfig() end
  end
  cfg.cityCheck = MakeCheck(beh, L["Pause scanning in major cities"],
    function() return db.pauseInCities end, function() end)
  cfg.cityCheck:SetPoint("TOPLEFT", 10, -56)
  cfg.cityCheck:SetScript("OnClick",function(self) PauseChoice(self,"pauseInCities") end)
  WrapCheckLabel(cfg.cityCheck)
  cfg.townCheck = MakeCheck(beh,L["Pause in towns"],
    function() return db.pauseInTowns end,function() end)
  cfg.townCheck:SetPoint("TOPLEFT",10,-88)
  cfg.townCheck:SetScript("OnClick",function(self) PauseChoice(self,"pauseInTowns") end)
  WrapCheckLabel(cfg.townCheck)
  X.CfgAlias(cfg.cityCheck,{"city","capital","/br cities"})
  X.CfgAlias(cfg.townCheck,{"town","settlement","Razor Hill","Booty Bay","/br towns"})

  cfg.bgCheck = MakeCheck(beh, L["Pause in battlegrounds and arenas"],
    function() return db.pauseInBG end,
    function(v) db.pauseInBG = v; Refresh() end)
  cfg.bgCheck:SetPoint("TOPLEFT", 10, -120)

  cfg.taxiCheck = MakeCheck(beh, L["Pause on flight paths"],
    function() return db.pauseTaxi end,
    function(v) db.pauseTaxi = v; Refresh() end)
  cfg.taxiCheck:SetPoint("TOPLEFT", 10, -152)

  cfg.consCheck = MakeCheck(beh, L["Track flasks, food and runes (coverage line)"],
    function() return db.consumables end,
    function(v) db.consumables = v; Refresh() end)
  cfg.consCheck:SetPoint("TOPLEFT", 10, -184)
  WrapCheckLabel(cfg.consCheck)

  section(beh, L["Casting & order"], 302, -6)

  cfg.groupCastCheck = MakeCheck(beh, L["Offer group buffs in a party or raid"],
    function() return db.groupCast end,
    function(v) db.groupCast = v; Refresh() end)
  cfg.groupCastCheck:SetPoint("TOPLEFT", 296, -30)

  local gcLabel = beh:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  gcLabel:SetPoint("TOPLEFT", 320, -62)
  gcLabel:SetText(L["...when at least this many need it:"])
  local gcValue = beh:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  gcValue:SetPoint("LEFT", gcLabel, "RIGHT", 6, 0)
  cfg.gcValue = gcValue
  cfg.gcSlider = MakeSlider(beh, 322, -80, 150, 2, 40, 1, function(v)
    db.groupCastMin = math.floor(v + 0.5)
    gcValue:SetText(tostring(db.groupCastMin))
    Refresh()
  end, L["Group buff threshold"], function() return cfg.gcValue:GetText() end)
  -- Group-cast offers need group versions of buffs (Classic only): hide the
  -- controls here and move the rest of the column up into their space.
  local castY = 0
  if not CLASSIC_FEATURES then
    cfg.groupCastCheck:Hide()
    gcLabel:Hide()
    gcValue:Hide()
    cfg.gcSlider:Hide()
    castY = 82
  end

  cfg.sortBtn = MakeButton(beh, L["Sort: name"], 130, function()
    if db.sortMode == "name" then db.sortMode = "role"
    elseif db.sortMode == "role" then db.sortMode = "distance"
    elseif db.sortMode == "distance" then db.sortMode = "need"
    elseif db.sortMode == "need" then db.sortMode = "urgent"
    else db.sortMode = "name" end
    RefreshConfig()
    Refresh()
  end)
  cfg.sortBtn:SetPoint("TOPLEFT", 320, -112 + castY)
  local sortHint = beh:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  sortHint:SetPoint("TOPLEFT", 320, -140 + castY)
  sortHint:SetWidth(250)
  sortHint:SetJustifyH("LEFT")
  sortHint:SetText(L["role = tanks & leaders · distance = nearest · need = most missing · urgent = soonest to expire"])


  -- Every option on a settings page (1.29.1): these used to be /br-only.
  do
    local lookPage, behPage, buffPage = cfg.panels.look, beh, cfg.panels.buffs
    local function PrefCheck(page, name, key, label, tip, after)
      local check = MakeCheck(page, L[label],
        function() return db[key] and true or false end,
        function(v)
          if X.SetPreference(key, v) and after then after(v) end
          Refresh()
        end)
      check:SetPoint("TOPLEFT", 10, -900)
      Tip(check, L[label], L[tip])
      cfg[name] = check
      return check
    end
    -- A button needs a starting label to join the settings layout and search.
    local function Cycle(page, name, width, values, key, labelOf, apply, title)
      local button = MakeButton(page, L[title], width, function()
        if InCombatLockdown() then Print(L["Can't change this during combat."]); return end
        local list = type(values) == "function" and values() or values
        local next = list[1]
        for i, v in ipairs(list) do if db[key] == v then next = list[i % #list + 1] end end
        if X.SetPreference(key, next) and apply then apply(next) end
        RefreshConfig()
        Refresh()
      end)
      button:SetPoint("TOPLEFT", 300, -900)
      button.labelOf, button.prefKey = labelOf, key
      cfg[name] = button
      return button
    end

    PrefCheck(lookPage, "lockCheck", "locked", "Lock the window (no moving or resizing)",
      "Stops the window being dragged or resized. Same as /br lock.",
      function() ApplyAppearance(); X.ApplyClickThrough() end)
    PrefCheck(lookPage, "snapCheck", "gripSnap", "Shift-snap the scale grips",
      "Hold Shift while dragging a corner to snap the scale to 75, 100, 125 or 150%. Same as /br snap.")
    PrefCheck(lookPage, "specScaleCheck", "scalePerSpec", "Remember the window scale for each specialization",
      "Each specialization keeps its own window scale. Same as /br specscale.",
      function(on) if on and X.spec then db.specScales[X.spec] = db.scale end end)
    PrefCheck(lookPage, "tagSymbolsCheck", "tagSymbols", "Symbols instead of words for row tags",
      "Row tags show short symbols instead of words. Same as /br tagsymbols.",
      function() if X.InvalidateTags then X.InvalidateTags() end end)
    PrefCheck(lookPage, "motionCheck", "reduceMotion", "Reduce motion",
      "No idle fade and no border flash. Same as /br motion.")
    PrefCheck(lookPage, "autoHideCheck", "autoHide", "Hide the window when nobody needs a buff",
      "The window disappears while the list is empty and comes back when someone needs a buff. Same as /br autohide.")
    PrefCheck(behPage, "pvpCheck", "avoidPvP", "Skip PvP-flagged players",
      "Never list players flagged for PvP, so buffing them can't flag you. Same as /br pvp.")
    PrefCheck(behPage, "rangeWatchCheck", "rangeWatch", "Range watch",
      "Says in chat when a listed player who was out of range comes into range and still needs a buff. Same as /br rangewatch.")
    PrefCheck(behPage, "assumeRangeCheck", "assumeRange", "List players the game can't place",
      "Also lists players whose range the game won't report; their range is shown as estimated. Same as /br assumerange.",
      function() if QueueRefresh then QueueRefresh() end end)

    local textLabel = lookPage:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    textLabel:SetPoint("TOPLEFT", 14, -940)
    textLabel:SetText(L["Text size"])
    local textValue = lookPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    textValue:SetPoint("LEFT", textLabel, "RIGHT", 8, 0)
    cfg.textValue = textValue
    cfg.textSlider = MakeSlider(lookPage, 16, -962, 200, 80, 150, 5, function(v)
      v = math.floor(v / 5 + 0.5) * 5
      textValue:SetText(v .. "%")
      if cfg.syncingSliders then return end  -- a repaint, not the player
      if v / 100 ~= (db.textScale or 1) and X.SetPreference("textScale", v / 100) then X.ApplyRowLayout(); Refresh() end
    end, L["Text size"], function() return cfg.textValue:GetText() end)
    Tip(cfg.textSlider, L["Text size"], L["The size of the names and tags in the list, 80 to 150%. Same as /br text <0.8-1.5>."])

    local manaLabel = behPage:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    manaLabel:SetPoint("TOPLEFT", 14, -940)
    manaLabel:SetText(L["Pause buffing below this much mana"])
    local manaValue = behPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    manaValue:SetPoint("LEFT", manaLabel, "RIGHT", 8, 0)
    cfg.manaValue = manaValue
    cfg.manaSlider = MakeSlider(behPage, 16, -962, 200, 0, 100, 5, function(v)
      v = math.floor(v / 5 + 0.5) * 5
      manaValue:SetText(v == 0 and L["off"] or (v .. "%"))
      if cfg.syncingSliders then return end  -- a repaint, not the player
      if v ~= (db.lowMana or 0) and X.SetPreference("lowMana", v) then Refresh() end
    end, L["Pause buffing below this much mana"], function() return cfg.manaValue:GetText() end)
    Tip(cfg.manaSlider, L["Pause buffing below this much mana"],
      L["Below this much mana the list pauses so you keep mana for healing or fighting. 0 is off. Same as /br mana <0-100>."])

    local roleNames = { ALL = "All", TANK = "Tank", HEALER = "Heal", DAMAGER = "DPS" }
    Cycle(lookPage, "roleFilterBtn", 170, { "ALL", "TANK", "HEALER", "DAMAGER" }, "roleFilter",
      function(v) return string.format(L["Role filter: %s"], L[roleNames[v] or "All"]) end,
      function() X.RefreshChips() end, "Role filter")
    Tip(cfg.roleFilterBtn, L["Role filter"], L["In a group, list only one role. Same as the All / Tank / Heal / DPS tabs and /br filter."])
    -- Short names so the button keeps one line (1.29.2); the tooltip explains them.
    local castNames = { target = "Target first", macro = "By name", id = "Rank by ID", rank = "Rank by name" }
    Cycle(behPage, "castMethodBtn", 230, function()
      return X.classic and { "target", "macro", "id", "rank" } or { "target", "macro" }
    end, "castMethod", function(v) return string.format(L["Cast method: %s"], L[castNames[v] or castNames.target]) end,
      nil, "Cast method")
    Tip(cfg.castMethodBtn, L["Cast method"], L["How a click casts: target the player and restore your target, cast by name, or cast your chosen rank. Same as /br mode."])
    local clickNames = { both = "Press or release", down = "Press", up = "Release" }
    Cycle(behPage, "clickRegBtn", 230, { "both", "down", "up" }, "clickReg",
      function(v) return string.format(L["Clicks cast on: %s"], L[clickNames[v] or clickNames.both]) end,
      function() X.ApplyRowClickRegistration() end, "Clicks cast on")
    Tip(cfg.clickRegBtn, L["Clicks cast on"], L["Whether a row casts when the mouse button goes down, comes up, or either. Same as /br clickreg."])

    -- Where each buff is offered (per-buff context): pick a buff, then where.
    cfg.contextKey = nil
    local function ContextKeys()
      local list = {}
      for _, b in ipairs(myBuffs) do list[#list + 1] = { key = b.key, name = b.name } end
      if X.classic and next(core.Blessing or {}) then list[#list + 1] = { key = "BLESSINGS", name = L["Blessings"] } end
      return list
    end
    cfg.contextBuffBtn = MakeButton(buffPage, L["Where to offer a buff"], 200, function()
      local list = ContextKeys()
      if #list == 0 then return end
      local pick = list[1]
      for i, b in ipairs(list) do if b.key == cfg.contextKey then pick = list[i % #list + 1] end end
      cfg.contextKey = pick.key
      RefreshConfig()
    end)
    cfg.contextBuffBtn:SetPoint("TOPLEFT", 10, -900)
    Tip(cfg.contextBuffBtn, L["Where to offer a buff"], L["Pick a buff here, then choose where it is offered with the button beside it. Same as /br context."])
    cfg.contextModeBtn = MakeButton(buffPage, L["Everywhere, only in dungeons and raids, or only in raids."], 200, function()
      local key = cfg.contextKey
      if not key or InCombatLockdown() then return end
      local now = db.buffContext[key]
      local nextMode = now == nil and "instance" or now == "instance" and "raid" or nil
      local copy = {}
      for k, v in pairs(db.buffContext) do copy[k] = v end
      copy[key] = nextMode
      X.SetPreference("buffContext", copy)
      RefreshConfig()
      Refresh()
    end)
    cfg.contextModeBtn:SetPoint("TOPLEFT", 220, -900)
    Tip(cfg.contextModeBtn, L["Where to offer a buff"], L["Everywhere, only in dungeons and raids, or only in raids."])
  end

  section(beh, L["Coordination"], 302, -174 + castY)

  cfg.syncCheck = MakeCheck(beh, L["Sync casts with other BuffRadar users"],
    function() return db.sync end,
    function(v) X.SetPreference("sync", v) end)
  cfg.syncCheck:SetPoint("TOPLEFT", 296, -200 + castY)
  WrapCheckLabel(cfg.syncCheck)

  cfg.requestsCheck = MakeCheck(beh, L["Mark players who ask for a buff in chat"],
    function() return db.requests end,
    function(v) db.requests = v end)
  cfg.requestsCheck:SetPoint("TOPLEFT", 296, -226 + castY)
  WrapCheckLabel(cfg.requestsCheck)

  cfg.digestCheck = MakeCheck(beh, L["Print a summary when joining a group"],
    function() return db.joinDigest end,
    function(v) db.joinDigest = v end)
  cfg.digestCheck:SetPoint("TOPLEFT", 296, -256 + castY)
  WrapCheckLabel(cfg.digestCheck)

  cfg.queueCheck = MakeCheck(beh, L["Tag the next row after a cast"],
    function() return db.queueTag end,
    function(v) db.queueTag = v end)
  cfg.queueCheck:SetPoint("TOPLEFT", 296, -282 + castY)

  cfg.buddyCheck = MakeCheck(beh, L["Split the list with other BuffRadar users"],
    function() return db.buddySplit end,
    function(v) db.buddySplit = v; Refresh() end)
  cfg.buddyCheck:SetPoint("TOPLEFT", 296, -308 + castY)
  WrapCheckLabel(cfg.buddyCheck)

  cfg.readyPostCheck = MakeCheck(beh, L["Post the ready-check summary to group chat"],
    function() return db.readyPost end,
    function(v) db.readyPost = v end)
  cfg.readyPostCheck:SetPoint("TOPLEFT", 296, -338 + castY)
  WrapCheckLabel(cfg.readyPostCheck)

  cfg.weaponCheck = MakeCheck(beh, L["Watch my weapon enchant"],
    function() return db.weaponWatch end,
    function(v) db.weaponWatch = v; Refresh() end)
  cfg.weaponCheck:SetPoint("TOPLEFT", 296, -370 + castY)

  cfg.enterCheck = MakeCheck(beh, L["Remind me when entering an instance unbuffed"],
    function() return db.enterFlash end,
    function(v) db.enterFlash = v end)
  cfg.enterCheck:SetPoint("TOPLEFT", 296, -396 + castY)
  WrapCheckLabel(cfg.enterCheck)

  cfg.clickThroughCheck = MakeCheck(beh, L["Clicks pass through while locked"],
    function() return db.clickThrough end,
    function(v) db.clickThrough = v; X.ApplyClickThrough() end)
  cfg.clickThroughCheck:SetPoint("TOPLEFT", 296, -428 + castY)
  cfg.modClickCheck = MakeCheck(beh, L["Shift-click a row casts the group version of its buff"],
    function() return db.modClick end,
    function(v) db.modClick = v; Refresh() end)
  cfg.modClickCheck:SetPoint("TOPLEFT", 296, -454 + castY)
  WrapCheckLabel(cfg.modClickCheck)
  Tip(cfg.modClickCheck, L["Modifier clicks"], L["Shift-click a row to cast the group version of its buff (Prayer of Fortitude, Gift of the Wild, greater blessings) instead of the single-target version. Plain clicks are unchanged. Same as /br modclick."])
  Tip(cfg.clickThroughCheck, L["Click-through while locked"],
    L["While the window is locked, it and its rows stop catching mouse clicks, so clicks land on the game world behind them. Unlock with /br lock to move or use the window again."])

  -- Keep wrapped coordination labels top-aligned, with their whole hit target in each row.
  do
    local y = -198 + castY
    for _, check in ipairs({ cfg.syncCheck, cfg.requestsCheck, cfg.digestCheck, cfg.queueCheck,
        cfg.buddyCheck, cfg.readyPostCheck, cfg.weaponCheck, cfg.enterCheck,
        cfg.clickThroughCheck, cfg.modClickCheck }) do
      WrapCheckLabel(check)
      check:ClearAllPoints()
      check:SetPoint("TOPLEFT", 296, y)
      y = y - math.max(24, (check.label:GetStringHeight() or 0) + 2) - 2
    end
  end

  cfg.throttleCheck = MakeCheck(beh, L["Adaptive scan throttle"],
    function() return db.scanThrottle end,
    function(v) X.SetPreference("scanThrottle", v); RefreshConfig() end)
  cfg.throttleCheck:SetPoint("TOPLEFT", 10, -230)
  cfg.fastAuraCheck = MakeCheck(beh, L["Skip rescans for aura changes that touch no watched buff"],
    function() return db.fastAura end,
    function(v) db.fastAura = v end)
  cfg.fastAuraCheck:SetPoint("TOPLEFT", 10, -256)
  WrapCheckLabel(cfg.fastAuraCheck)
  cfg.pullFlashCheck = MakeCheck(beh, L["Flash when a pull timer starts"],
    function() return db.pullFlash end,
    function(v) X.SetPreference("pullFlash", v) end)
  cfg.pullFlashCheck:SetPoint("TOPLEFT", 10, -292)

  section(beh, L["More watches"], 10, -320)

  cfg.petsCheck = MakeCheck(beh, L["Watch group pets"],
    function() return db.pets end,
    function(v) db.pets = v; Refresh() end)
  cfg.petsCheck:SetPoint("TOPLEFT", 10, -344)

  cfg.auraCheck = MakeCheck(beh, L["Watch my aura or aspect"],
    function() return db.auraWatch end,
    function(v) db.auraWatch = v; pcall(BuildBuffList); Refresh() end)
  cfg.auraCheck:SetPoint("TOPLEFT", 10, -370)

  cfg.worldCheck = MakeCheck(beh, L["Watch my world buffs"],
    function() return db.worldWatch end,
    function(v) db.worldWatch = v; Refresh() end)
  cfg.worldCheck:SetPoint("TOPLEFT", 10, -396)

  cfg.drinkCheck = MakeCheck(beh, L["Mark healers who are drinking"],
    function() return db.drinkWatch end,
    function(v) db.drinkWatch = v; Refresh() end)
  cfg.drinkCheck:SetPoint("TOPLEFT", 10, -422)

  cfg.deathCheck = MakeCheck(beh, L["Print a recap when I die"],
    function() return db.deathRecap end,
    function(v) db.deathRecap = v end)
  cfg.deathCheck:SetPoint("TOPLEFT", 10, -448)

  cfg.wipeCheck = MakeCheck(beh, L["Print a report after a wipe"],
    function() return db.wipeReport end,
    function(v) db.wipeReport = v end)
  cfg.wipeCheck:SetPoint("TOPLEFT", 10, -474)

  if not CLASSIC_FEATURES then
    -- Aura, world-buff and drinking watches are Forever-only concepts.
    cfg.auraCheck:Hide()
    cfg.worldCheck:Hide()
    cfg.drinkCheck:Hide()
  end


  ------------------------------------------------------------------
  -- Tab: Ignore & Stats
  ------------------------------------------------------------------
  local data = cfg.panels.data
  section(data, L["Ignored players"], 10, -6)
  cfg.ignoreText = data:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cfg.ignoreText:SetPoint("TOPLEFT", 14, -32)
  cfg.ignoreText:SetWidth(540)
  cfg.ignoreText:SetJustifyH("LEFT")

  -- One cell per ignored name (3 columns x 4 rows), each with a remove button.
  -- RefreshConfig fills them; names past the 12th are counted in ignoreText.
  cfg.ignoreCells = {}
  for i = 1, 12 do
    local col, row = (i - 1) % 3, math_floor((i - 1) / 3)
    local cell = CreateFrame("Frame", nil, data)
    cell:SetSize(176, 20)
    cell:SetPoint("TOPLEFT", 14 + col * 182, -50 - row * 20)
    local x = CreateFrame("Button", nil, cell)
    x:SetSize(14, 14)
    x:SetPoint("LEFT", 0, 0)
    x:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
    x:SetHighlightTexture("Interface\\Buttons\\UI-StopButton", "ADD")
    x:SetScript("OnClick", function()
      if not cell.ignored then return end
      local removed = Ignore.Remove(cell.ignored, true)  -- just this entry
      Print(string.format(L["No longer ignoring %s."], table.concat(removed, ", ")))
      RefreshConfig()
      Refresh()
    end)
    x:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(string.format(L["Stop ignoring %s"], tostring(cell.ignored)))
      if cell.ignored and not cell.ignored:find("-", 1, true) then
        GameTooltip:AddLine(L["(this name on every realm)"], 0.6, 0.6, 0.6)
      end
      GameTooltip:Show()
    end)
    x:SetScript("OnLeave", function() GameTooltip:Hide() end)
    K.Register(x, data, string.format(L["Remove ignored player %d"], i), "button")
    cell.text = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cell.text:SetPoint("LEFT", x, "RIGHT", 4, 0)
    cell.text:SetPoint("RIGHT", cell, "RIGHT", -2, 0)
    cell.text:SetJustifyH("LEFT")
    if cell.text.SetWordWrap then cell.text:SetWordWrap(false) end
    cell:Hide()
    cfg.ignoreCells[i] = cell
  end

  local clearIgnores = MakeButton(data, L["Clear ignore list"], 140, function()
    wipe(db.ignored)
    wipe(Ignore.index)
    Print(L["Ignore list cleared."])
    RefreshConfig()
    Refresh()
  end)
  clearIgnores:SetPoint("TOPLEFT", 14, -138)

  section(data, L["Casts by spell (all-time)"], 10, -178)
  cfg.statsText = data:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cfg.statsText:SetPoint("TOPLEFT", 14, -204)
  cfg.statsText:SetWidth(540)
  cfg.statsText:SetJustifyH("LEFT")
  local resetStats = MakeButton(data, L["Reset stats"], 110, function()
    wipe(db.stats)
    Print(L["Cast statistics reset."])
    RefreshConfig()
  end)
  resetStats:SetPoint("TOPLEFT", 14, -290)

  section(data, L["Settings profiles"], 10, -330)
  local profHint = data:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  profHint:SetPoint("TOPLEFT", 14, -352)
  profHint:SetText(L["Save window, alert and buff preferences to load here or with /br profile."])
  cfg.profileBox = X.PanelWidget("EditBox", nil, data, "InputBoxTemplate")
  cfg.profileBox:SetSize(170, 20)
  cfg.profileBox:SetPoint("TOPLEFT", 18, -374)
  cfg.profileBox:SetAutoFocus(false)
  cfg.profileBox:SetMaxLetters(40)
  cfg.profileBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  cfg.profileBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  K.RegisterEdit(cfg.profileBox, data, L["Profile name"])
  local function profName()
    return (cfg.profileBox:GetText() or ""):match("^%s*(.-)%s*$")
  end
  local profSave = MakeButton(data, L["Save"], 62, function()
    K.Stop()
    X.RequestProfileSave(profName())
  end)
  profSave:SetPoint("LEFT", cfg.profileBox, "RIGHT", 10, 0)
  local profLoad = MakeButton(data, L["Load"], 62, function()
    local name = profName()
    local ok, err = X.LoadProfile(name)
    if ok then
      Print(string.format(L["Profile loaded: %s"], name))
      ApplyGeometry()
      ApplyAppearance()
      X.ApplyRowLayout()
      RefreshConfig()
      Refresh()
    else Print(err   or   string.format(L["No profile named '%s'."], name)) end
  end)
  profLoad:SetPoint("LEFT", profSave, "RIGHT", 6, 0)
  local profDel = MakeButton(data, L["Delete"], 62, function()
    local name = profName()
    if X.DeleteProfile(name) then Print(string.format(L["Profile deleted: %s"], name))
    else Print(string.format(L["No profile named '%s'."], name)) end
    RefreshConfig()
  end)
  profDel:SetPoint("LEFT", profLoad, "RIGHT", 6, 0)
  local profShare = MakeButton(data, L["Share BR2"], 86, function()
    local name = profName()
    K.Stop()
    X.Daily.Share("preferences",name)
  end)
  profShare:SetPoint("LEFT", profDel, "RIGHT", 6, 0)
  Tip(profShare, L["Share BR2"], L["Use a named BR2 profile to share newer preferences."])
  local profImport = MakeButton(data, L["Import"], 112, function()
    K.Stop()
    X.ShowExport("", true, L["Paste a shared profile, then review."], "profile")
  end)
  profImport:SetPoint("TOPRIGHT", -14, -422)
  cfg.profileText = data:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cfg.profileText:SetPoint("TOPLEFT", 14, -402)
  cfg.profileText:SetWidth(540)
  cfg.profileText:SetJustifyH("LEFT")

  local presetHint = data:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  presetHint:SetPoint("TOPLEFT", 14, -452)
  presetHint:SetText(L["Presets set window and behavior only (buff toggles are kept):"])
  local presetX = 14
  for _, pname in ipairs({ "raid", "dungeon", "solo" }) do
    local pb = MakeButton(data, pname:sub(1, 1):upper() .. pname:sub(2), 76, function()
      local ok, why = X.ApplyPreset(pname)
      if ok then
        Print(string.format(L["Preset applied: %s"], pname))
        ApplyGeometry()
        ApplyAppearance()
        X.ApplyRowLayout()
        RefreshConfig()
        Refresh()
      elseif why then
        Print(why)
      end
    end)
    pb:SetPoint("TOPLEFT", presetX, -470)
    presetX = presetX + 84
  end

  -- Reset all settings (two clicks): the first arms the button, the second
  -- confirms. The armed label reverts on its own so a stale click can't fire
  -- later. /br resetsettings is the command path.
  local resetSettings = MakeButton(data, L["Reset settings"], 132, function(self)
    local b = self
    if not b then return end
    if not b.armed then
      b.armed = true
      b:SetText(L["Confirm reset?"])
      if C_Timer and C_Timer.After then
        C_Timer.After(12, function()
          if b.armed then
            b.armed = nil
            b:SetText(L["Reset settings"])
          end
        end)
      end
      return
    end
    b.armed = nil
    b:SetText(L["Reset settings"])
    K.Stop()
    local count = X.Settings.ResetAll()
    ApplyGeometry()
    ApplyAppearance()
    X.ApplyRowLayout()
    RefreshConfig()
    Refresh()
    Print(string.format(L["Settings reset: %d preferences restored to defaults."], count))
  end)
  resetSettings:SetPoint("TOPLEFT", presetX, -470)
  Tip(resetSettings, L["Reset settings"],
    L["Restores every window, alert and behavior setting to its default. Profiles, ignored players, cast counts, cast history and plans are kept."])

  ------------------------------------------------------------------
  -- Hover help (the Buffs tab sets its own above)
  ------------------------------------------------------------------
  -- Window
  Tip(swatch, L["Background color"], L["Click to pick the BuffRadar window's background color."])
  Tip(cfg.slider, L["Background opacity"], L["0% = fully see-through background (text and icons stay visible). Scroll the mouse wheel to adjust in steps."])
  Tip(cfg.titleCheck, L["Show BuffRadar title"], L["The \"BuffRadar\" name in the window's top-left corner."])
  Tip(cfg.borderCheck, L["Show border"], L["The thin blue edge around the window."])
  Tip(cfg.compactCheck, L["Compact rows"], L["Half-height rows without portraits, for long raid lists. The list text size is /br text <0.8-1.5>."])
  Tip(cfg.charPointCheck, L["Per-character window position"], L["Each character keeps its own window spot. Off: one position shared by all characters."])
  Tip(cfg.scaleDrop, L["Window scale"], L["Makes everything in the list window bigger or smaller. Can't be changed during combat. /br scale accepts any value from 0.5 to 2."])
  Tip(resetLook, L["Reset look"], L["Restores the default color, opacity, title, border, scale and width. Your position and other settings are kept."])
  Tip(cfg.minimapCheck, L["Minimap button"], L["Left-click it to show or hide the window, right-click for settings, drag it around the minimap. The addon compartment (minimap menu) works either way."])
  Tip(cfg.growCheck, L["Grow the list upward"], L["The window stands on its bottom edge and the list grows upward instead of down — handy when the window sits low on the screen. The saved position remembers the form. Same as /br growup."])
  Tip(cfg.twoColCheck, L["Two columns when the list is long"], L["With more than 8 people on the list, the rows split into two side-by-side columns and the window widens, instead of growing one tall column. Same as /br twocol."])
  Tip(cfg.minimalCheck, L["Minimal chrome (no bars or background)"], L["Hides the title, the toggle strip and the bottom bars, and removes the window background and border. While nobody needs a buff the window hides completely; listed players show as plain rows or portraits. Same as /br minimal."])
  Tip(cfg.gridCheck, L["Portrait grid instead of rows"], L["Each player who needs a buff becomes a portrait button in a wrapping grid. Click a portrait to buff that player, exactly like clicking their row. Same as /br layout grid."])
  Tip(cfg.themeBtn, function()
    return db.theme == X.AUTO_THEME_ID   and   X.ThemeLabel(true)   or   L["Color theme"]
  end, L["Preview built-in, saved, and Auto themes. Apply saves the choice; Cancel keeps your current theme. /br theme preview opens this panel."])
  Tip(cfg.saveThemeBtn, L["Save as theme"], L["Saves the window's current background and border colors as your own theme, so it joins the theme cycle. It is named automatically; /br theme save <name> saves under your own name, /br theme delete <name> removes one. Up to 4 saved themes."])
  Tip(cfg.maxSlider, L["Show at most"], L["Show no more than this many players, in the list or the portrait grid, so the window never floods the screen. 0 shows as many as fit. Same as /br max <0-15>."])
  Tip(cfg.alignBtn, L["Grid alignment"], L["Line the portrait grid up on the left, in the centre or on the right. With minimal chrome the grid grows from that side as more players need a buff. Same as /br align left|center|right."])
  Tip(cfg.gapSlider, L["Row spacing"], L["Extra empty space between the rows, 0 to 8. The window grows to fit. Same as /br rowgap <0-8>."])
  Tip(cfg.iconSlider, L["Buff icon size"], L["How big the missing-buff icons on each row are, 10 to 24. At 0 the size is automatic (16, or 12 in compact rows). Same as /br iconsize <0|10-24>."])
  Tip(cfg.displayBtn, L["More display options"], L["Opens a panel with the finer display choices: which parts the coverage line shows, colored edge marks on rows (your assignments, tanks, expiring soon, your buddy's rows), how much detail row tooltips carry, class-colored names, realm names and shortened names."])
  Tip(cfg.wizardBtn, L["Quick Setup"], L["Choose your activity and role, then review the suggested settings. /br wizard"])
  Tip(cfg.findCheck, L["Name finder"], L["A small Find box on the window: while it holds text, only players whose name matches are listed. Same as /br findbox; /br find <text> sets the text without the box."])
  Tip(cfg.cfgScaleDrop, L["Settings window scale"], L["Makes this settings window bigger or smaller."])
  -- Alerts
  Tip(cfg.soundCheck, L["New name alert"], L["Play a sound when a player appears on the list. Mute it any time with your Mute / unmute key or /br sound."])
  Tip(cfg.soundBtn, L["Alert sound"], L["Click to try the next sound: the water droplet, six game sounds, the raid warning or no sound. Plays the new choice."])
  Tip(test, L["Test"], L["Play the alert sound now."])
  Tip(cfg.muteInstCheck, L["Quiet in instances"], L["No alert sound in dungeons, raids, battlegrounds or arenas. The list still updates."])
  Tip(cfg.watchCheck, L["Buff drop alert"], L["When a single-target buff of yours (like Earth Shield) disappears from the player who had it -- expired, dispelled or used up -- you get a message, the alert sound and a border flash, so you know to recast it. Moving it to another player doesn't trigger this. Same as /br watch."])
  Tip(cfg.counterCheck, L["Cast counter"], L["Shows casts made through BuffRadar this session and all-time at the bottom of the window."])
  Tip(resetCount, L["Reset counts"], L["Sets this session's and the all-time cast counts to zero. Per-spell stats (Ignore & Stats tab) are kept."])
  Tip(cfg.milestoneCheck, L["Milestone note"],
    L["Every n casts made through BuffRadar, print a small note in chat that only you see. /br milestone <n> chooses the count. Off by default."])
  Tip(cfg.restrictChecklistCheck, L["Checklist while data is hidden"],
    L["During PvP matches and boss fights the game hides buff data from addons. With this on, the window shows one clearly labeled line listing your enabled buffs, instead of a stale list you might trust. Same as /br checklist."])
  Tip(setKey, L["Set keybind"], L["Open the BuffRadar section of the game's key bindings."])
  Tip(makeMacro, L["Create macro"], L["Puts a BuffRadar macro on your cursor. Drop it on an action bar; pressing it casts the next buff."])
  -- Behavior
  Tip(cfg.groupCheck, L["Only show in a party or raid"], L["Hide the window while you're solo. The Cast next buff key still works."] .. "\n" .. L["Right-click any name in the BuffRadar window to ignore that player; manage the list on the Ignore & Stats tab."])
  Tip(cfg.townCheck,L["Pause in towns"],function()
    local help=L["Pauses only in supported settlements, including Razor Hill and Booty Bay. Unknown locations and arbitrary inns are not treated as towns."]
    local location=X.LocationContext and X.LocationContext()
    if location then
      local kinds={city=L["Major City"],town=L["Town"],other=L["Outside Supported Settlements"],unknown=L["Unknown"],instance=L["Instance"]}
      local name=location.subzone and location.subzone~="" and location.subzone or location.zone or L["Unknown"]
      help=help.."\n"..string.format(L["Current Location: %s — %s"],name,kinds[location.kind] or L["Unknown"])
    end
    return help
  end)
  Tip(cfg.cityCheck, L["Pause in major cities"], L["No scanning in capital cities, where crowds would fill the list. /br debug shows whether your zone counts as a city."])
  Tip(cfg.bgCheck, L["Pause in battlegrounds and arenas"], L["No scanning in PvP instances."])
  Tip(cfg.taxiCheck, L["Pause on flight paths"], L["While you're on a flight path you can't cast anyway, so the list pauses (like the city pause) instead of showing buffs you can't hand out. Same as /br taxi."])
  Tip(cfg.groupCastCheck, L["Offer group buffs"], L["When enough group members need a buff, offer its group version (one cast covers the party)."])
  Tip(cfg.gcSlider, L["Group buff threshold"], L["How many group members must need the buff before the group version is offered."])
  Tip(cfg.sortBtn, L["List order"], L["Click to switch: name = alphabetical; role = you, then tanks, then group leaders; distance = nearest first; need = whoever is missing the most castable buffs first; urgent = whoever's listed buff runs out soonest first."])
  Tip(cfg.syncCheck, L["Cast sync"], L["When you or another BuffRadar user in your group casts a buff, everyone's list marks that player as being buffed for a few seconds, so two of you don't cast the same buff on the same player."])
  Tip(cfg.requestsCheck, L["Chat buff requests"], L["A player on your list who whispers you (or says nearby) asking for a buff gets an 'asked for a buff' marker on their row."])
  Tip(cfg.digestCheck, L["Group join summary"], L["One line in chat when you join a group: how many people are missing buffs and how many casts that is. Also prints when a Mythic+ run starts."])
  Tip(cfg.readyPostCheck, L["Ready-check auto-post"], L["When a ready check runs, the summary is also posted to group chat — only when you're the leader or an assistant. Off: it only prints for you. Dead or AFK BuffRadar users hand their duties to the others automatically (cover-me, no setting)."])
  Tip(cfg.weaponCheck, L["Weapon enchant watch"], L["Your own row gets a 'weapon enchant missing' tag when an equipped weapon has no temporary enchant — a shaman imbue, a rogue poison, an oil or a sharpening stone. When your row isn't on the list, the coverage line says it instead."])
  Tip(cfg.enterCheck, L["Instance-entry reminder"], L["One chat line when you step into a dungeon, raid or battleground while buffs are still missing: how many people still need buffs, and how many casts that is."])
  Tip(cfg.pullFlashCheck, L["Pull-timer flash"], L["When a group pull timer starts (the game's /countdown, or a boss-mod pull timer from a trusted sender), the border flashes and chat shows the seconds and how many casts are still needed. Same as /br pullflash."])
  Tip(cfg.fastAuraCheck, L["Fast aura updates"], L["Aura changes that touch no buff you can cast skip the rescan; the steady refresh still runs, and any doubtful payload rescans as before. Same as /br fastaura."])
  Tip(cfg.throttleCheck, L["Adaptive scan throttle"], L["Back off the non-critical UI sweep at rest or with high latency. Event refreshes stay responsive."])
  Tip(cfg.petsCheck, L["Group pets"], L["Pets in your group get their own rows when they miss Fortitude, Mark of the Wild or Arcane Intellect — click the row to buff the pet. Pets never count in the coverage numbers. Same as /br pets."])
  Tip(cfg.auraCheck, L["Aura / aspect watch"], L["Forever only: your own row flags it when no hunter aspect or paladin aura is up. Same as /br aura."])
  Tip(cfg.worldCheck, L["World-buff watch"], L["Forever only: the coverage line lists your active world buffs (Dragonslayer, Warchief's Blessing, Songflower, ...) with the time left. Same as /br worldbuff."])
  Tip(cfg.drinkCheck, L["Drinking healers"], L["Forever only: a player who is drinking gets a 'drinking' tag on their row, and healers who are drinking are counted on the coverage line. Same as /br drink."])
  Tip(cfg.deathCheck, L["Death recap"], L["When you die, BuffRadar prints who in your group was missing which buffs at that moment — the rebuff list for after the rez. /br death shows the last recap again. Same as /br death."])
  Tip(cfg.wipeCheck, L["Post-wipe report"], L["When a fight of 8 seconds or more ends with at least 3 dead (or 2 in a small party), BuffRadar prints who still needs buffs, and posts a one-line summary to group chat if you lead or assist. Same as /br wipe."])
  -- Ignore & Stats
  Tip(clearIgnores, L["Clear ignore list"], L["Stops ignoring everyone on the list."])
  Tip(resetStats, L["Reset stats"], L["Clears the casts-by-spell statistics. The cast counter is kept."])

  -- More display options (1.10.0): a small panel of its own — the tabs
  -- are full. Coverage-line parts, row color marks, tooltip detail and
  -- the row-name options live here.
  local dpanel = X.PanelWidget("Frame", nil, cfg, BackdropTemplateMixin and "BackdropTemplate" or nil)
  dpanel.searchTab = "look"
  dpanel.searchOpen = function() cfg.displayBtn:Click() end
  dpanel:SetSize(470, 524)
  dpanel:SetPoint("CENTER", cfg, "CENTER", 0, 0)
  X.UIStyle.Register(dpanel,"panel")
  dpanel:EnableMouse(true)
  dpanel:Hide()
  cfg.displayPanel = dpanel
  local dtitle = dpanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  X.UIStyle.Register(dtitle,"section",{font="body"})
  dtitle:SetPoint("TOPLEFT", 18, -14)
  dtitle:SetText(L["Display options"])
  local dclose = MakeButton(dpanel, L["Close"], 70, function() dpanel:Hide(); SelectTab(cfg.curTab or "look") end)
  dclose:SetPoint("TOPRIGHT", -14, -10)
  section(dpanel, L["Coverage line shows"], 16, -44)
  cfg.coverChecks = {}
  local coverDefs = {
    { "progress", "Buffed count (15/15)" }, { "buffs", "Per-buff counts" },
    { "uptime", "Coverage uptime %" }, { "roster", "Radar roster" },
    { "expiry", "Expiry warnings" }, { "world", "World buffs" },
    { "drink", "Healers drinking" },
  }
  for i, cd in ipairs(coverDefs) do
    local part = cd[1]
    local chk = MakeCheck(dpanel, cd[2],
      function() return (db.coverParts or {})[part] ~= false end,
      function(v)
        db.coverParts = db.coverParts or {}
        if v then db.coverParts[part] = nil else db.coverParts[part] = false end
        Refresh()
      end)
    chk:SetPoint("TOPLEFT", 16 + ((i - 1) % 2) * 230, -68 - math.floor((i - 1) / 2) * 26)
    cfg.coverChecks[part] = chk
  end
  section(dpanel, L["Row color marks"], 16, -182)
  cfg.colorBtns = {}
  local ruleDefs = {
    { "mine", "Your assignments" }, { "tank", "Tanks" },
    { "expiring", "Expiring soon" }, { "buddy", "Buddy's rows" },
  }
  for i, rd in ipairs(ruleDefs) do
    local rule = rd[1]
    local lab = dpanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    lab:SetPoint("TOPLEFT", 18, -210 - (i - 1) * 26)
    lab:SetText(L[rd[2]])
    local btn
    btn = MakeButton(dpanel, L["off"], 130, function()
      local order = { "off", "gold", "sky", "red", "green", "violet" }
      local idx = 1
      for j, nm in ipairs(order) do if nm == X.RowColorName(rule) then idx = j end end
      local nxt = order[idx % #order + 1]
      if nxt == "off" then X.SetRowColor(rule, nil)
      else X.SetRowColor(rule, X.ROW_PALETTE[nxt]) end
      btn:SetText(L[X.RowColorName(rule)])
    end)
    btn:SetPoint("TOPLEFT", 170, -208 - (i - 1) * 26)
    btn.navigation.label = L[rd[2]]
    btn.navigation.value = function() return btn:GetText() end
    cfg.colorBtns[rule] = btn
  end
  cfg.classColorCheck = MakeCheck(dpanel, L["Class-colored names"],
    function() return db.classColors end,
    function(v) db.classColors = v; InvalidateRows(); Refresh() end)
  cfg.classColorCheck:SetPoint("TOPLEFT", 16, -424)
  cfg.realmCheck = MakeCheck(dpanel, L["Show realm names"],
    function() return db.showRealm end,
    function(v) db.showRealm = v; InvalidateRows(); Refresh() end)
  cfg.realmCheck:SetPoint("TOPLEFT", 246, -424)
  section(dpanel, L["Row extras"], 16, -318)
  cfg.barsCheck = MakeCheck(dpanel, L["Duration bars on rows"],
    function() return db.durationBars end,
    function(v) db.durationBars = v; InvalidateRows(); Refresh() end)
  cfg.barsCheck:SetPoint("TOPLEFT", 16, -342)
  cfg.markersCheck = MakeCheck(dpanel, L["Raid markers on rows"],
    function() return db.raidMarkers end,
    function(v) db.raidMarkers = v; InvalidateRows(); Refresh() end)
  cfg.markersCheck:SetPoint("TOPLEFT", 246, -342)
  cfg.focusCheck = MakeCheck(dpanel, L["Focus target watch line"],
    function() return db.focusWatch end,
    function(v) db.focusWatch = v; Refresh() end)
  cfg.focusCheck:SetPoint("TOPLEFT", 246, -368)

  Tip(cfg.barsCheck, L["Duration bars"], L["A thin bar along each row's bottom edge: how much of a 30-minute span the expiring buff has left. Green over 15 minutes, yellow under it, red under 5. Same as /br bars."])
  Tip(cfg.markersCheck, L["Raid markers"], L["Show each player's raid target icon (star, circle, ...) on their row, over the portrait. Same as /br markers."])
  Tip(cfg.focusCheck, L["Focus watch"], L["A line above the coverage line about your focus target: what they still need, or that they're buffed. Same as /br focus."])
  cfg.viewCheck = MakeCheck(dpanel, L["Group rows by buff (one row per buff still needed)"],
    function() return db.viewMode == "buffs" end,
    function(v) db.viewMode = v and "buffs" or "people"; Refresh() end)
  cfg.viewCheck:SetPoint("TOPLEFT", 16, -398)
  Tip(cfg.viewCheck, L["List view"],
    L["Unticked: one row per player, the classic list. Ticked: one row per buff still needed, showing how many players need it; click a row to cast that buff on an in-range player who needs it."])
  local tipLab = dpanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  tipLab:SetPoint("TOPLEFT", 18, -450)
  tipLab:SetText(L["Row tooltips"])
  cfg.tooltipBtn = MakeButton(dpanel, L["Standard"], 120, function()
    local order = { "minimal", "standard", "full" }
    local idx = 2
    for j, nm in ipairs(order) do if nm == db.tooltipLevel then idx = j end end
    db.tooltipLevel = order[idx % #order + 1]
    cfg.tooltipBtn:SetText(L[({minimal="Minimal",standard="Standard",full="Full"})[db.tooltipLevel] or "Standard"])
  end)
  cfg.tooltipBtn:SetPoint("TOPLEFT", 110, -446)
  cfg.tooltipBtn.navigation.label = L["Row tooltips"]
  cfg.tooltipBtn.navigation.value = function() return cfg.tooltipBtn:GetText() end
  local trimLab = dpanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  trimLab:SetPoint("TOPLEFT", 250, -450)
  trimLab:SetText(L["Name length"])
  cfg.trimBtn = MakeButton(dpanel, L["full length"], 110, function()
    local order = { 0, 8, 10, 12, 14, 18 }
    local idx = 1
    for j, nm in ipairs(order) do if nm == (db.nameTrim or 0) then idx = j end end
    db.nameTrim = order[idx % #order + 1]
    cfg.trimBtn:SetText(db.nameTrim == 0   and   L["full length"]   or   (string.format(L["max %s"], db.nameTrim)))
    InvalidateRows()
    Refresh()
  end)
  cfg.trimBtn:SetPoint("TOPLEFT", 336, -446)
  cfg.trimBtn.navigation.label = L["Name length"]
  cfg.trimBtn.navigation.value = function() return cfg.trimBtn:GetText() end

  -- Competitor-derived extras (1.30.0): caster attribution, the greyed
  -- show-everyone diagnostic, and consumable strictness.
  cfg.casterCheck = MakeCheck(dpanel, L["Tooltips name who cast a held buff"],
    function() return db.tooltipCasters end,
    function(v) db.tooltipCasters = v end)
  cfg.casterCheck:SetPoint("TOPLEFT", 16, -482)
  Tip(cfg.casterCheck, L["Tooltips name who cast a held buff"],
    L["When a listed player still has one of your buffs cast by someone else, the row tooltip names that caster — so you know whether it's yours to refresh."])

  cfg.everyoneCheck = MakeCheck(dpanel, L["Show everyone (diagnostic)"],
    function() return db.showEveryone end,
    function(v) db.showEveryone = v; Refresh() end)
  cfg.everyoneCheck:SetPoint("TOPLEFT", 250, -482)
  Tip(cfg.everyoneCheck, L["Show everyone (diagnostic)"],
    L["Dead, offline and out-of-range group members get greyed rows marked not castable instead of vanishing from the list. Same as /br everyone."])

  local strictLab = dpanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  strictLab:SetPoint("TOPLEFT", 18, -510)
  strictLab:SetText(L["Consumable reminders"])
  cfg.strictBtn = MakeButton(dpanel, L["context"], 120, function()
    local order = { "context", "always", "lenient" }
    local idx = 1
    for j, nm in ipairs(order) do if nm == (db.consumStrict or "context") then idx = j end end
    db.consumStrict = order[idx % #order + 1]
    cfg.strictBtn:SetText(L[db.consumStrict])
    Refresh()
  end)
  cfg.strictBtn:SetPoint("TOPLEFT", 150, -506)
  cfg.strictBtn.navigation.label = L["Consumable reminders"]
  cfg.strictBtn.navigation.value = function() return cfg.strictBtn:GetText() end
  Tip(cfg.strictBtn, L["Consumable reminders"],
    L["context: on the coverage line during raids, combat and pull timers only. always: the old behavior. lenient: never on the coverage line. The scan keeps counting either way. Same as /br strict."])

  -- Keep search in a separate footer below the tab content.
  local footer = CreateFrame("Frame", nil, cfg)
  footer:SetSize(390, 22)
  footer:SetPoint("TOPLEFT", cfg, "TOPLEFT", CONTENT_LEFT + 8, -48)
  cfg.searchFooter = footer
  local searchBox = X.PanelWidget("EditBox", nil, footer, "InputBoxTemplate")
  searchBox:SetSize(180, 20)
  searchBox:SetPoint("LEFT")
  searchBox:SetAutoFocus(false)
  searchBox:SetMaxLetters(80)
  local searchHint = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  searchHint:SetPoint("LEFT", searchBox, "RIGHT", 8, 0)
  cfg.searchHint = searchHint
  searchBox:SetScript("OnTextChanged", function() cfg.searchPage = 1; UpdateSearch() end)
  searchBox:SetScript("OnEnterPressed", function()
    if cfg.searchRows[1].entry then cfg.searchRows[1]:Click() end
  end)
  searchBox:SetScript("OnTabPressed", function()
    K.Start(K.narrate)
    K.Focus(cfg.searchRows[1].entry and cfg.searchRows[1].navigation or cfg.searchBox.navigation)
  end)
  searchBox:SetScript("OnEscapePressed", CloseSearch)
  K.RegisterEdit(searchBox, cfg, L["Find settings and actions"], function()
    return cfg.searchHint:GetText()
  end)
  cfg.searchBox = searchBox
  local searchToggle = X.PanelWidget("Button", nil, cfg, "UIPanelButtonTemplate")
  searchToggle:SetSize(70, 22)
  searchToggle:SetText(L["Find"])
  searchToggle:SetScript("OnClick", function()
    if cfg.searchFooter:IsShown() then
      CloseSearch()
    else
      OpenSearch()
    end
  end)
  cfg.searchToggle = searchToggle
  K.Register(searchToggle, cfg, L["Find settings and actions"], "button")
  Tip(cfg.searchToggle, L["Find"], L["Find settings and actions"])
  cfg.actionsToggle = MakeButton(cfg, L["Actions"], 80, function() X.OpenActions() end)
  cfg.actionsToggle.navigation.panel = cfg
  searchToggle:HookScript("OnHide", function() cfg.actionsToggle:Hide() end)
  searchToggle:HookScript("OnShow", function() cfg.actionsToggle:Show() end)
  local results = X.PanelWidget("Frame", nil, cfg, BackdropTemplateMixin and "BackdropTemplate" or nil)
  results:SetPoint("BOTTOMLEFT", cfg, "BOTTOMLEFT", 14, 38)
  results:SetSize(572, 342)
  results:SetFrameLevel(cfg:GetFrameLevel() + 25)
  X.UIStyle.Register(results,"panel")
  cfg.searchResultsPanel, cfg.searchRows = results, {}
  cfg.searchModes = {}
  for index, mode in ipairs({ { "all", L["All"] }, { "settings", L["Settings"] }, { "actions", L["Actions"] } }) do
    local button = MakeButton(results, mode[2], 104, function()
      cfg.searchMode, cfg.searchPage = mode[1], 1
      UpdateSearch()
    end)
    button:SetPoint("TOPLEFT", 14 + (index - 1) * 110, -10)
    button.mode, button.navigation.panel = mode[1], cfg
    cfg.searchModes[#cfg.searchModes + 1] = button
  end
  for i = 1, 5 do
    local row = MakeButton(results, "", 544, function()
      local entry = cfg.searchRows[i].entry
      if not entry then return end
      if entry.kind == "action" then X.RunAction(entry.id); return end
      if InCombatLockdown() or X.PlayerSuspended() then return end
      local narrate = K.narrate
      SelectTab(entry.tab)
      RefreshConfig()
      for index = #entry.path, 1, -1 do entry.path[index].searchOpen() end
      if entry.w:IsVisible() and entry.w.navigation then K.Start(narrate); K.Focus(entry.w.navigation) end
    end)
    row:SetSize(544, 52)
    row:SetPoint("TOPLEFT", 14, -42 - (i - 1) * 52)
    local text = row:GetFontString()
    if text then text:SetWordWrap(true); text:SetWidth(532) end
    K.Register(row, cfg, function() return row:GetText() end, "button", function() return row.actionReason end)
    row:Hide()
    cfg.searchRows[i] = row
  end
  cfg.searchPrev = MakeButton(results, L["Previous"], 100, function()
    cfg.searchPage = math.max(1, cfg.searchPage - 1); UpdateSearch()
  end)
  cfg.searchPrev:SetPoint("BOTTOMLEFT", 14, 10)
  cfg.searchPrev.navigation.panel = cfg
  cfg.searchNext = MakeButton(results, L["Next"], 100, function()
    cfg.searchPage = cfg.searchPage + 1; UpdateSearch()
  end)
  cfg.searchNext:SetPoint("BOTTOMRIGHT", -14, 10)
  cfg.searchNext.navigation.panel = cfg
  results:Hide()
  RegisterSearch(cfg.slider, look, "background opacity " .. L["Background opacity"])
  RegisterSearch(cfg.fadeSlider, look, "idle fade " .. L["Idle fade (mouse away)"])
  RegisterSearch(cfg.gcSlider, beh, "group buff threshold " .. L["Group buff threshold"])
  RegisterSearch(cfg.scaleDrop, look, "window scale " .. L["Window scale"])
  RegisterSearch(cfg.cfgScaleDrop, look, "settings window scale " .. L["Settings window scale"])
  X.CfgAlias(cfg.scaleDrop,{"/br scale",L["change window size"]})
  X.CfgAlias(cfg.readiness.firstCast,{"/br firstcast",L["find nearby players"],L["can't see players"]})

  cfg:SetScript("OnShow", function()
    CloseSearch()
    if cfg.searchToggle then cfg.searchToggle:Show() end
    RefreshConfig()
    -- With a controller in use, start navigation so the D-pad works at once.
    if X.GamepadActive and X.GamepadActive() and not K.active and not InCombatLockdown()
        and not X.PlayerSuspended() then
      K.Start(false)
    end
  end)
  X.BindPanelPosition(cfg, "settings", 0)
  K.Build()
  Tip(cfg.navButton, L["Keyboard Navigation"], navigationHelp)
  -- Native-style Close button at the bottom-right, mirroring the game's
  -- Options window; it does exactly what the X button does.
  cfg.closeBottomBtn = MakeButton(cfg, L["Close"], 90, function() cfg:Hide() end)
  cfg.closeBottomBtn:SetPoint("BOTTOMRIGHT", cfg, "BOTTOMRIGHT", -16, 9)
  cfg:HookScript("OnHide", function()
    K.Stop(true)
    CloseSearch()
    if cfg.themePreviewPanel then cfg.themePreviewPanel:Hide() end
    if cfg.themePriorityPanel then cfg.themePriorityPanel:Hide() end
    if cfg.assignmentPanel then cfg.assignmentPanel:Hide() end
    if cfg.rankPanel then cfg.rankPanel:Hide() end
    if cfg.actionWhyPanel then cfg.actionWhyPanel:Hide() end
  end)
  cfg:RegisterEvent("DISPLAY_SIZE_CHANGED")
  cfg:RegisterEvent("UI_SCALE_CHANGED")
  cfg:RegisterEvent("PLAYER_REGEN_DISABLED")
  cfg:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      K.Stop(true)
      CloseSearch()
      if cfg.themePreviewPanel then cfg.themePreviewPanel:Hide() end
      if cfg.themePriorityPanel then cfg.themePriorityPanel:Hide() end
      if cfg.assignmentPanel then cfg.assignmentPanel:Hide() end
      if cfg.rankPanel then cfg.rankPanel:Hide() end
      if cfg.actionWhyPanel then cfg.actionWhyPanel:Hide() end
    elseif cfg:IsShown() then ApplyConfigScale() end
  end)
  for _,button in ipairs({resetLook,prioReset,cfg.themeBtn,cfg.soundBtn,cfg.sortBtn,cfg.tooltipBtn,cfg.trimBtn}) do
    RecordPreferenceButton(button)
  end
  for _,button in pairs(cfg.soundBtns or {}) do RecordPreferenceButton(button) end
  for _,button in pairs(cfg.colorBtns or {}) do RecordPreferenceButton(button) end
  cfg.settingsLayoutOptions={register=K.Register,select=function(key) SelectTab(key);RefreshConfig() end}
  cfg.settingsLayout,cfg.settingsLayoutDeferred=X.SettingsLayout.Attach(cfg,cfg.settingsLayoutOptions)
  SelectTab("look")
  ApplyConfigMode()
  cfg:Hide()
end

local function FillConfig()
  db = X.GetDB()
  if not cfg or not cfg:IsShown() then return end
  -- Refreshing values must not reselect the current tab: that would close
  -- active modal subpanels such as assignments and theme priority. Mode changes
  -- apply their presentation explicitly through X.ApplyConfigMode.
  ApplyConfigScale()
  local c = X.ThemeBackground()
  if cfg.swatch.SetBackdropColor then cfg.swatch:SetBackdropColor(c[1], c[2], c[3], 1) end
  cfg.slider:SetValue(math.floor((db.bgAlpha or 0.92) * 100 + 0.5))
  cfg.alphaValue:SetText(math.floor((db.bgAlpha or 0.92) * 100 + 0.5) .. "%")
  cfg.scaleDrop:Update()
  cfg.cfgScaleDrop:Update()
  cfg.titleCheck:Update()
  cfg.borderCheck:Update()
  if cfg.compactCheck then cfg.compactCheck:Update() end
  if cfg.charPointCheck then cfg.charPointCheck:Update() end
  cfg.panelPointCheck:Update()
  if cfg.stripCheck then cfg.stripCheck:Update() end
  for _, check in pairs(cfg.partChecks or {}) do check:Update() end
  if cfg.findCheck then cfg.findCheck:Update() end
  if cfg.counterCheck then cfg.counterCheck:Update() end
  if cfg.clickThroughCheck then cfg.clickThroughCheck:Update() end
  for _, chk in pairs(cfg.coverChecks or {}) do chk:Update() end
  for rule, b in pairs(cfg.colorBtns or {}) do b:SetText(L[X.RowColorName(rule)]) end
  if cfg.tooltipBtn then
    cfg.tooltipBtn:SetText(L[({minimal="Minimal",standard="Standard",full="Full"})[db.tooltipLevel] or "Standard"])
  end
  if cfg.trimBtn then
    cfg.trimBtn:SetText((db.nameTrim or 0) == 0   and   L["full length"]   or   (string.format(L["max %s"], db.nameTrim)))
  end
  if cfg.gapSlider then
    cfg.gapSlider:SetValue(db.rowGap or 0)
    cfg.gapValue:SetText(tostring(db.rowGap or 0))
  end
  if cfg.maxSlider then
    cfg.maxSlider:SetValue(db.maxShown or 0)
    cfg.maxValue:SetText((db.maxShown or 0) == 0 and L["all that fit"] or tostring(db.maxShown))
  end
  if cfg.alignBtn then
    cfg.alignBtn:SetText(db.gridAlign == "center" and L["Grid icons: centre"]
      or db.gridAlign == "right" and L["Grid icons: right"] or L["Grid icons: left"])
  end
  if cfg.iconSlider then
    cfg.iconSlider:SetValue(db.iconSize or 0)
    cfg.iconValue:SetText((db.iconSize or 0) == 0   and   L["auto"]   or   tostring(db.iconSize))
  end
  if cfg.fadeSlider then
    cfg.fadeSlider:SetValue(db.idleFade or 0)
    cfg.fadeValue:SetText((db.idleFade   or   0) .. "%")
  end
  cfg.minimapCheck:Update()
  cfg.soundCheck:Update()
  cfg.soundBtn:SetText(string.format(L["Sound: %s"], X.AlertSoundName(db.alertSound)))
  if cfg.soundOfferCheck then cfg.soundOfferCheck:Update() end
  for k, b in pairs(cfg.soundBtns or {}) do
    local nm = ({ new = "New name", drop = "Buff drop", ask = "Buff request", fall = "Buff fell off" })[k] or k
    b:SetText(L[nm] .. ": " .. X.AlertSoundName(db.alertSounds[k] or db.alertSound))
  end
  cfg.muteInstCheck:Update()
  if cfg.watchCheck then cfg.watchCheck:Update() end
  if cfg.petChatCheck then cfg.petChatCheck:Update() end
  cfg.counterCheck:Update()
  if cfg.milestoneCheck then cfg.milestoneCheck:Update() end
  if cfg.restrictChecklistCheck then cfg.restrictChecklistCheck:Update() end
  cfg.keyText:SetText(L["Cast next buff"] .. ": " .. KeybindText(NEXT_BINDING) .. "    " .. L["Cast next group buff"] .. ": " .. KeybindText("CLICK BuffRadarGroupButton:LeftButton"))
  cfg.keyText2:SetText(L["Show / hide window"] .. ": " .. KeybindText("BUFFRADAR_TOGGLE") .. "    " .. L["Mute / unmute sound"] .. ": " .. KeybindText("BUFFRADAR_MUTE"))
  cfg.groupCheck:Update()
  cfg.cityCheck:Update()
  if cfg.townCheck then cfg.townCheck:Update() end
  cfg.bgCheck:Update()
  if cfg.taxiCheck then cfg.taxiCheck:Update() end
  cfg.groupCastCheck:Update()
  cfg.gcSlider:SetValue(db.groupCastMin or 3)
  cfg.gcValue:SetText(tostring(db.groupCastMin or 3))
  cfg.sortBtn:SetText(string.format(L["Sort: %s"], tostring(db.sortMode)))
  for _, name in ipairs({ "lockCheck", "snapCheck", "specScaleCheck", "tagSymbolsCheck", "motionCheck", "autoHideCheck",
      "pvpCheck", "rangeWatchCheck", "assumeRangeCheck" }) do
    if cfg[name] then cfg[name]:Update() end
  end
  for _, name in ipairs({ "roleFilterBtn", "castMethodBtn", "clickRegBtn" }) do
    local b = cfg[name]
    if b then b:SetText(b.labelOf(db[b.prefKey])) end
  end
  -- Show values set with /br (mana 33, text 1.23) without rounding them to
  -- the slider step and writing them back. The whole fill is guarded below.
  if cfg.textSlider then cfg.textSlider:SetValue(math.floor((db.textScale or 1) * 100 + 0.5)) end
  if cfg.manaSlider then cfg.manaSlider:SetValue(db.lowMana or 0) end
  if cfg.contextBuffBtn then
    if not cfg.contextKey and myBuffs[1] then cfg.contextKey = myBuffs[1].key end
    local key, name = cfg.contextKey, cfg.contextKey
    for _, b in ipairs(myBuffs) do if b.key == key then name = b.name end end
    if key == "BLESSINGS" then name = L["Blessings"] end
    cfg.contextBuffBtn:SetText(string.format(L["Buff: %s"], name or L["none"]))
    local mode = key and db.buffContext[key]
    cfg.contextModeBtn:SetText(string.format(L["Offer: %s"], L[mode == "raid" and "only in raids"
      or mode == "instance" and "only in dungeons and raids" or "everywhere"]))
  end
  if cfg.syncCheck then cfg.syncCheck:Update() end
  if cfg.requestsCheck then cfg.requestsCheck:Update() end
  if cfg.digestCheck then cfg.digestCheck:Update() end
  if cfg.pillCheck then cfg.pillCheck:Update() end
  if cfg.queueCheck then cfg.queueCheck:Update() end
  if cfg.consCheck then cfg.consCheck:Update() end
  if cfg.buddyCheck then cfg.buddyCheck:Update() end
  if cfg.readyPostCheck then cfg.readyPostCheck:Update() end
  if cfg.weaponCheck then cfg.weaponCheck:Update() end
  if cfg.enterCheck then cfg.enterCheck:Update() end
  if cfg.throttleCheck then cfg.throttleCheck:Update() end
  if cfg.readiness and cfg.panels.readiness:IsShown() then cfg.readiness.Update() end
  if cfg.growCheck then cfg.growCheck:Update() end
  if cfg.twoColCheck then cfg.twoColCheck:Update() end
  if cfg.minimalCheck then cfg.minimalCheck:Update() end
  if cfg.gridCheck then cfg.gridCheck:Update() end
  if cfg.themeBtn then
    cfg.themeBtn:SetText(string.format(L["Theme: %s"], X.ThemeLabel()))
  end
  X.RefreshAutoThemePriority()
  X.RefreshThemePreview()
  if cfg.petsCheck then cfg.petsCheck:Update() end
  if cfg.auraCheck then cfg.auraCheck:Update() end
  if cfg.worldCheck then cfg.worldCheck:Update() end
  if cfg.drinkCheck then cfg.drinkCheck:Update() end
  if cfg.deathCheck then cfg.deathCheck:Update() end
  if cfg.wipeCheck then cfg.wipeCheck:Update() end
  if cfg.findCheck then cfg.findCheck:Update() end
  if cfg.barsCheck then cfg.barsCheck:Update() end
  if cfg.markersCheck then cfg.markersCheck:Update() end
  if cfg.focusCheck then cfg.focusCheck:Update() end

  -- Ignore list: one removable cell per name, the overflow counted in the summary
  local names = Ignore.Sorted()
  local cells = cfg.ignoreCells
  if #names == 0 then
    cfg.ignoreText:SetText(L["Nobody is ignored. Right-click a name in the window to ignore that player."])
  elseif #names > #cells then
    cfg.ignoreText:SetText(string.format(L["Ignored (%d) — %d more not shown; /br ignorelist lists all, /br unignore <name> removes one."],
      #names, #names - #cells))
  else
    cfg.ignoreText:SetText(string.format(L["Ignored (%d) — click the red button to stop ignoring a player. A name without a realm covers every realm."],
      #names))
  end
  for i, cell in ipairs(cells) do
    cell.ignored = names[i]
    if names[i] then
      cell.text:SetText(names[i])
      cell:Show()
    else
      cell:Hide()
    end
  end

  -- Stats summary: top 8 spells by count
  local statRows = {}
  for name, n in pairs(db.stats or {}) do statRows[#statRows + 1] = { name = name, n = n } end
  table.sort(statRows, function(a, b) return a.n > b.n end)
  if #statRows == 0 then
    cfg.statsText:SetText(L["No casts recorded yet. Statistics count casts made through BuffRadar."])
  else
    local parts = {}
    for i = 1, math.min(8, #statRows) do
      parts[#parts + 1] = string.format("%s: %d", statRows[i].name, statRows[i].n)
    end
    cfg.statsText:SetText(table.concat(parts, "   ·   "))
  end

  if cfg.profileText then
    local pnames = X.ProfileNames()
    local txt = #pnames > 0 and ("Saved profiles: " .. table.concat(pnames, ", "))
      or "No saved profiles yet."
    local autos = {}
    for ac, an in pairs(db.autoProfile) do autos[#autos + 1] = ac .. " -> " .. an end
    if #autos > 0 then
      table_sort(autos)
      txt = txt .. "\nAuto profiles: " .. table.concat(autos, ", ")
    end
    cfg.profileText:SetText(txt)
  end

  local items, knowsThorns = {}, false
  for _, b in ipairs(myBuffs) do
    items[#items + 1] = { key = b.key, default = b.default, label = b.name, who = b.who }
    if b.key == "THORNS" and not b.custom then knowsThorns = true end
  end
  if cfg.thornsOutdoors then
    cfg.thornsOutdoors:SetShown(knowsThorns)
    cfg.thornsOutdoors:Update()
  end
  cfg.blessingButton:SetShown(X.HasKnownBlessings())
  if cfg.blessingPanel and cfg.blessingPanel:IsShown() then
    if X.HasKnownBlessings() then
      for _, selector in ipairs(cfg.blessingSelectors) do selector:Update() end
      cfg.blessingPanel.complement:Update()
    else
      cfg.blessingPanel:Hide()
    end
  end
  if X.HasKnownBlessings() then
    items[#items + 1] = { key = "BLESSINGS", default = true, label = "Blessings", who = "one per class" }
  end
  for i, cb in ipairs(cfg.buffChecks) do
    local it = items[i]
    if it then
      cb.itemKey, cb.itemLabel, cb.itemWho = it.key, it.label, it.who
      cb.searchEntry.keys = SearchKey(it.label .. " " .. (it.who or ""))
      cb.searchEntry.label = it.label
      cb.label:SetText(string.format(L["%s  |cff888888%s|r"], it.label, (it.who  or  "")))
      cb:FitLabel()
      cb:SetChecked(IsOn(it.key, it.default) and true or false)
      cb:SetScript("OnClick", function(self)
        db.enabled[it.key] = self:GetChecked() and true or false
        Refresh()
      end)
      cb:Show()
      -- Blessings have no per-buff time (Missing() uses the all-buffs one)
      local showBox = it.key ~= "BLESSINGS"
      cb.rebuffBox:SetShown(showBox)
      if showBox and not cb.rebuffBox:HasFocus() then cb.rebuffBox:Revert() end
    else
      cb.itemKey = nil
      cb:Hide()
      cb.rebuffBox:Hide()
    end
  end
  cfg.rebuffHeads[1]:SetShown(#items > 0)
  cfg.rebuffHeads[2]:SetShown(#items > 8)
  if not cfg.rebuffDefault:HasFocus() then cfg.rebuffDefault:Revert() end
  cfg.noBuffs:SetShown(#items == 0)
  cfg.customListText:SetText(X.CustomSpellsStatus())
  cfg.selfCheck:Update()
  X.AssignmentUI.Update()
  if X.RefreshRankCapSettings then X.RefreshRankCapSettings() end
  if cfg.searchFooter:IsShown() then UpdateSearch() end
  if cfg.settingsLayoutDeferred and not cfg.settingsLayout then
    cfg.settingsLayout,cfg.settingsLayoutDeferred=X.SettingsLayout.Attach(cfg,cfg.settingsLayoutOptions)
  end
  if cfg.settingsLayout then cfg.settingsLayout:Reflow() end
  X.UIStyle.Refresh()
  if K.active and not K.edit and not K.InScope(K.current) then K.Move(1) end
end

-- Programmatic SetValue calls must never become preference edits. Preserve an
-- outer refresh guard, and restore it even when a host widget raises an error.
RefreshConfig = function()
  if not cfg then return end
  local previous = cfg.syncingSliders
  cfg.syncingSliders = true
  local ok, err = pcall(FillConfig)
  cfg.syncingSliders = previous
  if not ok then error(err, 0) end
end

-- Quick Setup is a separate dialog, not a child of the settings shell.
-- Hide settings instead of stacking interactive siblings: its existing
-- OnHide releases search/edit and navigation focus. The one-use token
-- records the original keyboard owner, not any saved preference.
function X.SuspendSettingsForWizard()
  if not cfg or not cfg:IsShown() or wizardReturn then return end
  wizardReturn = { frame = cfg, db = X.GetDB(), active = K.active, narrate = K.narrate, entry = K.current }
  cfg:Hide()
  return wizardReturn
end

function X.EndSettingsWizard(token, resume)
  if not token or token ~= wizardReturn then return false end
  wizardReturn = nil
  if not resume or token.frame ~= cfg or cfg:IsShown() or InCombatLockdown()
      or X.combatLatch or X.PlayerSuspended() then return false end
  db = X.GetDB()
  ApplyConfigMode()
  cfg:Show()
  if token.active and token.db == db then
    K.Start(token.narrate)
    if K.active then
      if K.InScope(token.entry) then K.Focus(token.entry)
      elseif K.InScope(cfg.wizardBtn.navigation) then K.Focus(cfg.wizardBtn.navigation) end
    end
  end
  return true
end

-- Toggles the settings window; forceShow opens it without toggling it closed.
OpenConfig = function(forceShow)
  if X.PlayerSuspended() then return end
  -- An explicit request to open Settings replaces (and cancels) its
  -- wizard, rather than reopening an interactive window behind it.
  if X.CancelWizardForSettings then X.CancelWizardForSettings() end
  db = X.GetDB()
  if not cfg then BuildConfig() end
  ApplyConfigMode()
  if cfg:IsShown() and not forceShow then cfg:Hide() else cfg:Show() end
end

function X.OpenSettingsSearch()
  if X.PlayerSuspended() or X.AdvancedHidden() then return end
  OpenConfig(true)
  if K.Modal() then
    SelectTab(cfg.curTab or "look")
  end
  cfg.searchMode = "all"
  OpenSearch()
end

function X.OpenActions()
  if X.PlayerSuspended() or InCombatLockdown() or X.AdvancedHidden() then return false end
  X.OpenSettingsSearch()
  cfg.searchMode, cfg.searchPage = "actions", 1
  cfg.searchBox:SetText("")
  UpdateSearch()
  OpenSearch()
  return true
end

function BuffRadar_OpenActions() return X.OpenActions() end  -- optional Bindings.xml launcher

function X.OpenSettingsNavigation(narrate)
  if X.PlayerSuspended() or InCombatLockdown() then
    Print(L["Settings keyboard navigation is unavailable in combat or while dead."])
    return
  end
  OpenConfig(true)
  K.Start(narrate)
end

function X.HideConfig()
  if cfg and cfg:IsShown() then cfg:Hide() end
end

-- Esc > Options > AddOns > BuffRadar: a short page with a button that opens
-- the full settings window (which has more room than the options page).
if X.supported and Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
  local page = CreateFrame("Frame")
  local head = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  head:SetPoint("TOPLEFT", 16, -16)
  head:SetText(L["|cff33ccffBuff|rRadar"])
  local about = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  about:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -10)
  about:SetWidth(520)
  about:SetJustifyH("LEFT")
  about:SetText(string.format(L["BuffRadar's settings have their own window. You can also open it with the gear icon in the BuffRadar window, by right-clicking the minimap button or the addon menu entry, or with /br config."]))
  local open = MakeButton(page, L["Open BuffRadar settings"], 200, function()
    if X.PlayerSuspended() then return end
    if X.SecureActionAllowed and not X.SecureActionAllowed() then return end
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then pcall(HideUIPanel, SettingsPanel) end
    OpenConfig(true)
  end)
  open:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -14)
  local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, page, "BuffRadar")
  if ok and category then pcall(Settings.RegisterAddOnCategory, category) end
end
-- Private helper surface for Assignments.lua (loaded after this file):
-- the settings frame handle plus the widget and navigation helpers its
-- sub-panels reuse. Closures keep the late-bound locals reachable.
X.CfgUI = {
  K = K, Actions = Actions, diagnosticActions = diagnosticActions,
  GetCfg = function() return cfg end,
  SelectTab = function(key) SelectTab(key) end,
  RefreshConfig = function(...) RefreshConfig(...) end,
  OpenConfig = function(...) OpenConfig(...) end,
  ApplyConfigMode = function() ApplyConfigMode() end,
  MakeCheck = MakeCheck, MakeButton = MakeButton, Tip = Tip, WrapCheckLabel = WrapCheckLabel,
  SearchKey = SearchKey, RegisterSearch = RegisterSearch,
  UpdateSearch = UpdateSearch, CloseSearch = CloseSearch, OpenSearch = OpenSearch,
}
end -- config window block
X.RefreshConfig, X.OpenConfig = RefreshConfig, OpenConfig
