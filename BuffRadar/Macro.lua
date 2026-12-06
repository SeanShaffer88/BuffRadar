-- BuffRadar - keybind actions and the managed cast macro. Owns the macro
-- state table (aliased from X.Core.Macro) and the keybind entry points.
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
local SafeString, SpellName, SpellIcon = core.SafeString, core.SpellName, core.SpellIcon
local NEXT_BINDING, MACRO_NAME, UPDATE_INTERVAL = core.NextBinding, core.MacroName, core.UpdateInterval
local IsOn, CooldownLeft, Single, Missing = core.IsOn, core.CooldownLeft, core.Single, core.Missing
local RAID, PARTY, PLATES, Valid, entries = core.RAID, core.PARTY, core.PLATES, core.Valid, core.Entries
local myBuffs, myBlessing, ranks = core.Buffs, core.BlessingsByClass, core.Ranks
local InInstanceNow, PlayAlert = core.InInstance, core.PlayAlert
local ScanConfirmsGroupBuffed, FocusLine, QueueRefresh, Bind = core.ScanConfirmsGroupBuffed, core.FocusLine, core.QueueRefresh, core.Bind
local Soon = core.Soon
-- Keybind actions (Bindings.xml calls these)
---------------------------------------------------------------------------
function BuffRadar_ToggleSound()
  if not db or X.PlayerSuspended() then return end
  db.playSound = not db.playSound
  Print(db.playSound and L["Sound |cff00ff00on|r"] or L["Sound |cffff4040muted|r"])
  if X.RefreshConfig then X.RefreshConfig() end
end

---------------------------------------------------------------------------
-- Keybind + macro helpers (block-scoped except the two below: 200-local limit)
---------------------------------------------------------------------------
local KeybindText, OpenKeybinds
local MakeMacro  -- defined below
do
local MACRO_HEADER = "# BuffRadar\n/stopmacro [combat][@player,dead]"
local MACRO_NOTE = "/click BuffRadarMacroButton"
local LEGACY_CLICK = "/click BuffRadarNextButton"

local function IsLegacyClick(body)
  return body == LEGACY_CLICK or body == LEGACY_CLICK .. " LeftButton 1"
end

local function IsManagedMacro(body)
  if IsLegacyClick(body) or body == MACRO_HEADER then return true end
  if #body > 255 or body:sub(1, #MACRO_HEADER + 1) ~= MACRO_HEADER .. "\n" then return false end
  local text = body:sub(#MACRO_HEADER + 2)
  if IsLegacyClick(text) then return true end
  if text:sub(1, #MACRO_NOTE + 1) ~= MACRO_NOTE .. "\n" then return false end
  text = text:sub(#MACRO_NOTE + 2)
  -- The marker alone does not claim a user's edited macro at the next login.
  if text:match("^/cast %[[^\r\n]+$") then return true end
  local handBack = text:match("^/cleartarget\n/targetexact [^\r\n]+\n/cast %[[^\r\n]+\n(/[^\r\n]+)$")
  return handBack == "/targetlasttarget" or handBack == "/cleartarget"
end

-- The game hands stored macro text back with a trailing line break after a
-- relog (and may use CR LF). Compare on the text itself, or BuffRadar
-- refuses its own macro at login and leaves it frozen until it is remade.
local function MacroText(body)
  body = body:gsub("\r\n?", "\n")
  return (body:gsub("%s+$", ""))
end

local function ReadMacro()
  if not (GetMacroIndexByName and GetMacroBody) then return end
  local ok, id = pcall(GetMacroIndexByName, MACRO_NAME)
  if ok and type(id) == "number" and Readable(id) and id > 0 then
    local read, body = pcall(GetMacroBody, id)
    return id, read and type(body) == "string" and Readable(body) and MacroText(body) or nil
  end
end

local function MacroBody(disarmed)
  local nextBtn = X.GetNextButton()
  local entry = nextBtn and (nextBtn.entry or nextBtn.deliveryEntry)
  if disarmed or X.macroParked or X.PlayerSuspended() or InCombatLockdown() then return MACRO_HEADER, "disarmed" end
  if not entry then return MACRO_HEADER, "no_target" end
  if not X.RowTargetMatches(entry) then return MACRO_HEADER, "recipient" end
  if not nextBtn.entry then return MACRO_HEADER, "unsafe" end
  local action = nextBtn:GetAttribute("type")
  if action == "spell" then
    local down = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
    return MACRO_HEADER .. "\n" .. LEGACY_CLICK .. (down and " LeftButton 1" or ""), "ready"
  end
  if action ~= "macro" then return MACRO_HEADER, "unsafe" end
  -- WoW cannot /click a button that runs macrotext from an action-bar macro.
  -- Write the already prepared action as top-level commands instead. The
  -- only /click in this path is an ordinary button for cast bookkeeping.
  local text, shifted = nextBtn:GetAttribute("macrotext"), nextBtn:GetAttribute("shift-macrotext1")
  if db.castMethod ~= "target" and X.NeedsExactTarget(entry.unit, entry.isSelf, "target") then
    -- In other cast modes the button may carry a mutable nameplate or
    -- mouseover token. Never embed that token in a stored macro.
    text, shifted = X.ExactCastBody(entry.unit, nextBtn.bSpellText, shifted and nextBtn.bGroupText, X.UnitPresent("target"))
    if nextBtn:GetAttribute("shift-type1") and not shifted then return MACRO_HEADER, "unsafe" end
  end
  if not text then return MACRO_HEADER, "unsafe" end
  if shifted and shifted ~= text then
    local a, condition, spell, b = text:match("^(.-)/cast (%b[]) ([^\r\n]+)(.*)$")
    local sa, sc, ss, sb = shifted:match("^(.-)/cast (%b[]) ([^\r\n]+)(.*)$")
    if not condition or not sc or sa ~= a or sb ~= b then return MACRO_HEADER, "unsafe" end
    text = a .. "/cast [mod:shift,nomod:ctrl,nomod:alt," .. sc:sub(2) .. " " .. ss
      .. "; " .. condition .. " " .. spell .. b
  end
  local body = MACRO_HEADER .. "\n" .. MACRO_NOTE .. "\n" .. text
  if #body > 255 then return MACRO_HEADER, "overflow" end
  return body, "ready"
end

function X.InvalidateCastMacro()
  if macro.writing then return false end
  macro.checked = false
  return true
end

local function TrackMacro(index, body)
  -- A macro can be renumbered. A changed body, not a new slot number,
  -- is what makes us stop managing it for this session.
  if macro.body and body then
    macro.owned = macro.owned and macro.body == body
  else
    macro.owned = body and IsManagedMacro(body)
  end
  macro.index, macro.body, macro.checked = index, body, true
end

local function RunningMacro()
  if not GetRunningMacro then return end
  local ok, index = pcall(GetRunningMacro)
  if ok and type(index) == "number" and Readable(index) and index > 0 then return index end
end

local function MacroEditorOpen()
  local editor = _G.MacroFrame
  if not (editor and editor:IsShown()) then return false end
  -- UPDATE_MACROS makes the game reload the edit box from disk. Do not
  -- discard unsaved text in the macro editor while following the queue.
  if macro.editor ~= editor then
    macro.editor = editor
    editor:HookScript("OnHide", function()
      if not X.InvalidateCastMacro() then return end
      if not X.supported or X.PlayerSuspended() then X.SyncCastMacro(true) else Soon() end
    end)
  end
  return true
end

-- A diagnostic read uses the same body decision as synchronization. It never
-- creates or edits a macro, attaches editor hooks, or arms protected buttons.
function X.CastDelivery()
  local proposed, proposedReason = MacroBody()
  local nextBtn = X.GetNextButton()
  local entry = nextBtn and nextBtn.entry
  local action = nextBtn and nextBtn:GetAttribute("type")
  local directReason = "ready"
  if X.macroParked or X.PlayerSuspended() or InCombatLockdown() then directReason = "disarmed"
  elseif not nextBtn or not (entry or nextBtn.deliveryEntry) then directReason = "no_target"
  elseif not X.RowTargetMatches(entry or nextBtn.deliveryEntry) then directReason = "recipient"
  elseif not entry or nextBtn.bGuid ~= entry.guid or (action ~= "spell" and action ~= "macro") then directReason = "unsafe" end
  local result = { directReady = directReason == "ready", directReason = directReason,
    macroReady = false, macroState = "unavailable", reason = proposedReason,
    proposedReason = proposedReason }
  if not (GetMacroIndexByName and GetMacroBody and EditMacro) then result.reason = "api"; return result end
  local index, stored = ReadMacro()
  if not index then result.reason = "missing"; return result end
  if not stored then result.reason = "unreadable"; return result end
  local owned
  if macro.body then owned = macro.owned and macro.body == stored else owned = IsManagedMacro(stored) end
  if not owned then result.reason = "custom"; return result end
  if proposedReason ~= "ready" and not InCombatLockdown() then
    return result
  elseif proposed ~= stored then
    local editor = _G.MacroFrame
    if InCombatLockdown() then result.reason = "combat"
    elseif editor and editor:IsShown() then result.reason = "editor"
    elseif RunningMacro() then result.reason = "running"
    else result.reason = "sync" end
    result.macroState = "pending"
  elseif proposedReason == "ready" then
    result.reason, result.macroState, result.macroReady = "ready", "ready", true
  end
  return result
end

local deliveryReasons = {
  ready = "Ready", no_target = "No queued target.", disarmed = "Casting is intentionally disarmed.",
  recipient = "Recipient changed or is unreadable.", unsafe = "Cast cannot be represented safely.",
  overflow = "Cast exceeds 255 bytes.", api = "Macro controls are unavailable.",
  missing = "Create the managed macro with /br macro.", unreadable = "Stored macro could not be read.",
  custom = "The macro is custom or no longer managed.", combat = "Synchronization waits until combat ends.",
  editor = "Close the macro editor to synchronize.", running = "Synchronization waits for the running macro.",
  sync = "Waiting for synchronization.",
}

function X.DeliveryLines()
  local state = X.CastDelivery()
  return string_format(L["Cast next buff: %s"], L[deliveryReasons[state.directReason]]),
    string_format(L["Action-bar macro %s: %s"],
      state.macroState == "ready" and L["Ready"] or state.macroState == "pending" and L["Pending"] or L["Unavailable"],
      L[deliveryReasons[state.reason]])
end

local function SyncCastMacro(disarmed)
  if (not db and not disarmed) or InCombatLockdown() or macro.writing or not EditMacro then return end
  if not macro.checked then
    local index, body = ReadMacro()
    if index and not body then return end
    TrackMacro(index, body)
  end
  if not macro.owned then return end
  local body = MacroBody(disarmed)
  if body == macro.body or MacroEditorOpen() or RunningMacro() then return end
  -- Recheck immediately before a write. Never write to an old index or
  -- over a body edited since the last UPDATE_MACROS notification.
  local index, current = ReadMacro()
  if index and not current then return end
  TrackMacro(index, current)
  if not macro.owned or body == current then return end
  macro.writing = true
  pcall(EditMacro, index, nil, nil, body)
  macro.writing = false
  local id, saved = ReadMacro()
  if id == index and saved == body then macro.body = body end
end

function X.SyncCastMacro(disarmed)
  SyncCastMacro(disarmed)
  local state = X.CastDelivery()
  local nextBtn = X.GetNextButton()
  local entry = nextBtn and (nextBtn.entry or nextBtn.deliveryEntry)
  local signature = state.directReason .. ":" .. state.reason .. ":" .. state.macroState
    .. ":" .. tostring(entry and (entry.castGuid or entry.guid)) .. ":" .. tostring(nextBtn and nextBtn.bSpellText)
  if signature ~= macro.deliverySignature then
    macro.deliverySignature = signature
    if X.RefreshNextPreview then X.RefreshNextPreview() end
    if X.SupportChanged then pcall(X.SupportChanged) end
  end
end

function X.DisarmStaleCastMacro(unit, removed)
  local nextBtn = X.GetNextButton()
  local entry = macro.owned and nextBtn and nextBtn.entry
  if entry and (not unit or unit == entry.unit) and (removed or not X.RowTargetMatches(entry)) then
    X.SyncCastMacro(true)
  end
end

function X.RecordBarMacroClick()
  local nextBtn = X.GetNextButton()
  -- Observation only: this button cannot cancel the following /cast line.
  if not (macro.checked and macro.owned and macro.body:find(MACRO_NOTE, 1, true)
      and RunningMacro() == macro.index and macro.body == MacroBody()) then return end
  local id, body = ReadMacro()
  if id ~= macro.index or body ~= macro.body then return end
  X.BeginCastClick(nextBtn, "LeftButton", false, "bar macro", body)
  X.EndCastClick(nextBtn, "LeftButton", false, "bar macro")
end

-- Is a controller the device in use? GAME_PAD_ACTIVE_CHANGED decides once
-- it has fired; before that, the client's gamepad mode does.
function X.GamepadActive()
  if X.gamepadActive ~= nil then return X.gamepadActive end
  local pad = _G.C_GamePad
  return pad and X.ReadUnitBool(pad.IsEnabled) == true or false
end

-- Opt-in controller alert when a new player needs your buff: a short low
-- rumble and a brief light-bar color, at most every 2 seconds, only while a
-- controller is in use and never in combat. Every C_GamePad call is guarded.
function X.GamepadAlert()
  if not db or not db.gamepadAlert or InCombatLockdown() or X.PlayerSuspended()
      or not X.GamepadActive() then return false end
  local pad, now = _G.C_GamePad, GetTime()
  if not pad or (X.gamepadAlertAt and now - X.gamepadAlertAt < 2) then return false end
  X.gamepadAlertAt = now
  local later = C_Timer and C_Timer.After
  if type(later) ~= "function" then return false end
  if type(pad.SetVibration) == "function" and type(pad.StopVibration) == "function"
      and pcall(pad.SetVibration, "Low", 0.4) then
    if not pcall(later, 0.3, function() pcall(pad.StopVibration) end) then pcall(pad.StopVibration) end
  end
  if type(pad.SetLedColor) == "function" and type(pad.ClearLedColor) == "function"
      and type(_G.CreateColor) == "function" then
    local ok, color = pcall(_G.CreateColor, 0.2, 0.8, 1)
    if ok and color and pcall(pad.SetLedColor, color) then
      if not pcall(later, 1, function() pcall(pad.ClearLedColor) end) then pcall(pad.ClearLedColor) end
    end
  end
  return true
end

-- Bound keys for one binding: controller buttons while a gamepad is active,
-- keyboard keys otherwise, and whichever kind exists when only one is bound.
-- Controller keys end in a PAD* name (modifiers may precede it); NUMPAD is not one.
function KeybindText(binding)
  local pads, keys = {}, {}
  if GetBindingKey then
    for _, k in ipairs({ GetBindingKey(binding or NEXT_BINDING) }) do
      if type(k) == "string" and k ~= "" then
        local last = k:match("[^%-]+$") or k
        if last:sub(1, 3) == "PAD" then pads[#pads + 1] = k else keys[#keys + 1] = k end
      end
    end
  end
  local list = (X.GamepadActive() and #pads > 0) and pads or (#keys > 0 and keys or pads)
  if #list == 0 then return "|cff888888" .. L["not bound"] .. "|r" end
  local function nice(k) return (GetBindingText and GetBindingText(k)) or k end
  return "|cffffd100" .. nice(list[1]) .. (list[2] and (", " .. nice(list[2])) or "") .. "|r"
end

function OpenKeybinds()
  if X.PlayerSuspended() then return end
  if InCombatLockdown() then Print(L["Can't open key bindings during combat."]); return end
  local ok = false
  if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
    ok = pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID, BINDING_HEADER_BUFFRADAR)
  end
  if not ok then
    Print(L["Open Game Menu > Options > Keybindings and look for the BuffRadar section."])
  end
end

local function MacroIcon()
  for _, b in ipairs(core.Buffs) do
    local t = SpellIcon(b.name)
    if type(t) == "number" then return t end
  end
  return 134400 -- question mark
end

-- Create or update the owned macro and put it on the cursor. Background
-- refreshes never create one or touch a custom macro of the same name.
local function PrintDelivery()
  local direct, bar = X.DeliveryLines()
  Print(direct); Print(bar)
end

MakeMacro = function()
  if InCombatLockdown() then Print(L["Can't edit macros during combat."]); PrintDelivery(); return end
  if not (GetMacroIndexByName and GetMacroBody and CreateMacro and EditMacro) then
    Print(L["Macro controls are unavailable. core.Bind Cast next buff with /br key instead."])
    PrintDelivery()
    return
  end
  if MacroEditorOpen() then
    Print(L["Close the macro editor before creating the BuffRadar macro."])
    PrintDelivery()
    return
  end
  local idx, current = ReadMacro()
  if not idx or current then TrackMacro(idx, current) end
  local body = MacroBody()
  if idx and (not current or not macro.owned) then
    Print(L["Rename your custom BuffRadar macro first, or bind Cast next buff with /br key."])
    PrintDelivery()
    return
  end
  if not idx and GetNumMacros then
    local constants = _G.Constants and _G.Constants.MacroConsts
    local cap = (constants and constants.MAX_ACCOUNT_MACROS) or MAX_ACCOUNT_MACROS or 120
    if GetNumMacros() >= cap then
      Print(L["Your general macro slots are full. Make room or bind Cast next buff with /br key."])
      PrintDelivery()
      return
    end
  end
  macro.writing = true
  if not idx then
    pcall(CreateMacro, MACRO_NAME, MacroIcon(), body, nil)
  elseif current ~= body then
    pcall(EditMacro, idx, nil, nil, body)
  end
  macro.writing = false
  local id, saved = ReadMacro()
  if not id or saved ~= body then
    Print(L["Couldn't save the BuffRadar macro. core.Bind Cast next buff with /br key instead."])
    PrintDelivery()
    return
  end
  macro.index, macro.body, macro.owned, macro.checked = id, body, true, true
  if PickupMacro then pcall(PickupMacro, id) end
  Print(L["Place the BuffRadar macro on an action bar. It follows the next buff automatically."])
  PrintDelivery()
end
end -- keybind + macro block

-- Addon-private entry points. Consumers read the current queue counts and
-- session flags through accessors; the spell and entry tables are reused.

---------------------------------------------------------------------------
-- Publish this module's entry points on the addon-private interface.
---------------------------------------------------------------------------
core.KeybindText, core.OpenKeybinds, core.MakeMacro = KeybindText, OpenKeybinds, MakeMacro
