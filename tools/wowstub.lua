-- Minimal fake WoW client for a smoke run of BuffRadar.lua under Lua 5.1.
-- Not a game emulator: just enough API for the addon to load, handle
-- ADDON_LOADED / PLAYER_LOGIN, build its window and run slash commands, so
-- load-time and command-time runtime errors surface.
-- Usage (from the runner): local env = WOWSTUB(); run chunk with setfenv(chunk, env).

function WOWSTUB(chat, withTimer, noTemplates, forever, german)
  local env = { __noTemplates = noTemplates, __forever = forever, __german = german, __fontstrings = {} }
  -- noTemplates: a client without ButtonFrameTemplate / PanelTemplates, so
  -- frames lack the template's members and the addon's fallback UI is used.
  local templateOnly = { SetTitle = true, Inset = true, CloseButton = true, SetPortraitToAsset = true }
  -- C_Timer.After is available on supported clients; withTimer toggles only
  -- the optional ticker. Delayed callbacks are flushed explicitly by tests.
  env.__timers, env.__ticker = {}, false
  env.C_Timer = {
    After = function(_, f) env.__timers[#env.__timers + 1] = f end,
  }
  if withTimer then
    env.C_Timer.NewTicker = function(_, f) env.__ticker = f; return {} end
  end
  local noop = function() end

  local function newObject(kind, name)
    local o = { kind = kind, frameName = name, scripts = {}, attrs = {}, shown = true, text = "" }
    local methods = {}
    function methods.SetScript(self, ev, fn) self.scripts[ev] = fn end
    function methods.GetScript(self, ev) return self.scripts[ev] end
    function methods.HookScript(self, ev, fn)
      local old = self.scripts[ev]
      self.scripts[ev] = old and function(...) old(...); fn(...) end or fn
    end
    function methods.Show(self) local was = self.shown; self.shown = true
      if not was and self.scripts.OnShow then self.scripts.OnShow(self) end end
    function methods.Hide(self) local was = self.shown; self.shown = false
      if was and self.scripts.OnHide then self.scripts.OnHide(self) end end
    function methods.SetShown(self, v) if v then self:Show() else self:Hide() end end
    function methods.IsShown(self) return self.shown end
    function methods.IsVisible(self) return self.shown and (not self.parent or self.parent:IsVisible()) end
    function methods.GetParent(self) return self.parent end
    function methods.SetParent(self, parent) self.parent = parent end
    function methods.SetClipsChildren(self, value) self.clipsChildren = value end
    function methods.DoesClipChildren(self) return self.clipsChildren or false end
    function methods.SetScrollChild(self, child)
      assert(not env.__combat, "protected SetScrollChild in combat")
      self.scrollChild = child; child.parent = self
    end
    function methods.GetScrollChild(self) return self.scrollChild end
    function methods.GetVerticalScrollRange(self)
      local child = self.scrollChild
      return math.max(0, (child and (child.height or child.size and child.size[2]) or 0)
        - (self.height or self.size and self.size[2] or 120))
    end
    function methods.GetVerticalScroll(self) return self.verticalScroll or 0 end
    function methods.SetVerticalScroll(self, value)
      assert(not env.__combat, "protected SetVerticalScroll in combat")
      self.verticalScroll = math.max(0, math.min(self:GetVerticalScrollRange(), value))
      if self.scripts.OnVerticalScroll then self.scripts.OnVerticalScroll(self,self.verticalScroll) end
    end
    function methods.EnableKeyboard(self, value) self.keyboard = value end
    function methods.SetPropagateKeyboardInput(self, value)
      assert(not env.__combat, "ADDON_ACTION_BLOCKED: SetPropagateKeyboardInput is nocombat")
      self.propagate = value
    end
    function methods.SetAttribute(self, k, v) self.attrs[k] = v end
    function methods.GetAttribute(self, k) return self.attrs[k] end
    function methods.RegisterForClicks(self, ...) self.clickRegistration = { ... } end
    function methods.SetText(self, t) self.text = t end
    function methods.GetText(self) return self.text end
    function methods.SetAlpha(self, a) self.alpha = a end
    function methods.GetAlpha(self) return self.alpha or 1 end
    function methods.IsMouseOver(self) return env.__mouseOver or false end
    function methods.GetStringWidth() return 120 end
    function methods.GetWidth() return 210 end
    function methods.GetHeight(self)
      if self.kind == "ScrollFrame" then return self.height or self.size and self.size[2] or 120 end
      return 120
    end
    function methods.GetLeft() return 40 end
    function methods.GetTop() return 600 end
    function methods.GetBottom() return 480 end
    function methods.GetCenter() return 500, 400 end
    function methods.GetEffectiveScale() return 1 end
    function methods.SetScale(self, v) self.scaleV = v end
    function methods.GetScale(self) return self.scaleV or 1 end
    function methods.GetRight() return 250 end
    function methods.GetPoint() return "TOPLEFT", env.UIParent, "BOTTOMLEFT", 40, 600 end
    function methods.GetChecked(self) return self.checked or false end
    function methods.SetChecked(self, v) self.checked = v end
    function methods.GetValue(self) return self.value or 0 end
    function methods.SetValue(self, v) self.value = v
      if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end end
    function methods.IsEnabled(self) return not self.disabled end
    function methods.Enable(self) self.disabled = nil end
    function methods.SetEnabled(self, value) self.disabled = not value end
    function methods.Disable(self) self.disabled = true end
    function methods.Click(self)
      if self:IsEnabled() and self.scripts.OnClick then self.scripts.OnClick(self, "LeftButton") end
    end
    function methods.GetFrameLevel(self) return self.frameLevel or 1 end
    function methods.SetFrameLevel(self,value) self.frameLevel=value end
    function methods.HasFocus(self) return env.__editFocus == self end
    function methods.ClearFocus(self)
      if not self:HasFocus() then return end
      env.__editFocus = nil
      if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    function methods.SetFocus(self)
      if env.__editFocus then env.__editFocus:ClearFocus() end
      env.__editFocus = self
      if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    function methods.GetName(self) return self.frameName end
    function methods.SetID(self, id) self.id = id end
    function methods.GetID(self) return self.id or 0 end
    function methods.CreateTexture() return newObject("Texture") end
    function methods.CreateMaskTexture() return newObject("MaskTexture") end
    function methods.CreateFontString()
      local fs = newObject("FontString")
      env.__fontstrings[#env.__fontstrings + 1] = fs
      return fs
    end
    function methods.SetPoint(self, ...)
      self.points = self.points or {}
      self.points[#self.points + 1] = { ... }
    end
    function methods.ClearAllPoints(self) self.points = {} end
    function methods.SetWidth(self, w) self.width = w end
    function methods.SetSize(self, w, h) self.size = { w, h } end
    function methods.SetHeight(self, h) self.height = h end
    function methods.SetFrameStrata(self, s) self.strata = s end
    function methods.SetVertexColor(self, r, g, b, a) self.vcolor = { r, g, b, a } end
    function methods.SetHighlightTexture(self, file, blend)
      self.highlight = newObject("Texture")
      self.highlight.file, self.highlight.blend = file, blend
    end
    function methods.GetHighlightTexture(self) return self.highlight end
    function methods.SetNormalTexture(self, file) self.normalTexture = file end
    function methods.GetNormalTexture(self) return self.normalTexture end
    function methods.SetThumbTexture(self, file)
      local t = newObject("Texture")
      t.file = file
      self.thumbTexture = t
    end
    function methods.GetThumbTexture(self) return self.thumbTexture end
    function methods.SetOrientation(self, value) self.orientation = value end
    function methods.GetOrientation(self) return self.orientation or "HORIZONTAL" end
    function methods.EnableMouse(self, v) self.mouseEnabled = v end
    function methods.EnableMouseWheel(self, v) self.wheelEnabled = v end
    function methods.IsMouseWheelEnabled(self) return not not self.wheelEnabled end
    function methods.SetTextColor(self, r, g, b) self.color = { r, g, b } end
    function methods.SetJustifyH(self, h) self.justifyH = h end
    function methods.SetBackdropBorderColor(self, r, g, b, a) self.borderColor = { r, g, b, a } end
    function methods.RegisterEvent(self, ev) self.events[ev] = true end
    function methods.UnregisterEvent(self, ev) self.events[ev] = nil end
    function methods.UnregisterAllEvents(self) self.events = {} end
    function methods.RegisterUnitEvent(self, ev, ...) self.events[ev] = { ... } end
    -- DropdownButton (modern menu) API
    function methods.SetupMenu(self, gen) self.menuGen = gen end
    function methods.GenerateMenu(self)
      if self.menuGen then
        local root = { CreateRadio = function(_, text, isSel, setSel, data) isSel(data); return {} end }
        self.menuGen(self, root)
      end
    end
    o.events = {}
    -- Capitalized names are widget methods (any unknown one is a no-op);
    -- lowercase names are the addon's own data fields, nil until it sets them.
    return setmetatable(o, { __index = function(_, k)
      if noTemplates and templateOnly[k] then return nil end
      if type(k) == "string" and k:match("^%u") then return methods[k] or noop end
      return nil
    end })
  end
  env.__newObject = newObject

  local frames = {}
  function env.CreateFrame(kind, name, parent, template)
    if env.__rejectTemplate and env.__rejectTemplate(kind, name, template) then error("template refused: " .. tostring(template)) end
    local f = newObject(kind, name)
    f.template = template
    f.parent = parent
    if template == "ButtonFrameTemplate" and not noTemplates then
      f.CloseButton = newObject("Button")
      f.CloseButton.parent = f
      f.CloseButton:SetScript("OnClick", function() f:Hide() end)
    end
    if name then env[name] = f end
    frames[#frames + 1] = f
    return f
  end
  env.__frames = frames
  env.UIParent = newObject("Frame", "UIParent")
  env.UIParent.GetWidth = function() return 1280 end
  env.UIParent.GetHeight = function() return 720 end
  env.Minimap = newObject("Frame", "Minimap")
  env.GameTooltip = newObject("GameTooltip", "GameTooltip")
  env.ColorPickerFrame = newObject("Frame", "ColorPickerFrame")
  env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) chat[#chat + 1] = msg end }
  env.SlashCmdList = {}
  env.UISpecialFrames = {}
  env.RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1 } end })
  env.BackdropTemplateMixin = {}

  -- World / unit API: a level-80 shaman, solo, out of combat, outside cities.
  env.GetLocale = function() return type(german) == "string" and german or german and "deDE" or "enUS" end
  -- Aura lookups go through env.__over.Aura(unit, name, filter); default: no auras.
  env.C_UnitAuras = {
    GetAuraDataBySpellName = function(unit, name, filter)
      local f = env.__over.Aura
      if f then return f(unit, name, filter) end
      return nil
    end,
    -- Index-based reading, fed by env.__over.AuraList(unit) returning an
    -- array of { name = ..., expirationTime = ... }; default: no auras.
    GetBuffDataByIndex = function(unit, i)
      local f = env.__over.AuraList
      local list = f and f(unit)
      if list then return list[i] end
      return nil
    end,
  }
  env.UnitBuff = function(unit, i)
    local f = env.__over.AuraList
    local list = f and f(unit)
    local a = list and list[i]
    if a then return a.name, "", 0, nil, 0, a.expirationTime, a.sourceUnit, nil, nil, a.spellId end
    return nil
  end
  env.GetBuildInfo = function() return "12.1.5", "99999", "Oct 2026", 120105 end
  env.GetTime = function()
    local f = env.__over and env.__over.GetTime
    if f then return f() end
    return os.clock()
  end
  env.__combat = false
  env.InCombatLockdown = function() return env.__combat end
  env.IsMouseButtonDown = function(button)
    return env.__mouseButtonDown ~= nil and (button == nil or env.__mouseButtonDown == button)
  end
  -- The addon caches these functions at load, so tests change unit data
  -- through env.__over.<FunctionName> instead of replacing the functions.
  env.__over = {}
  local function over(name, default)
    return function(u, ...)
      local f = env.__over[name]
      if f then return f(u, ...) end
      return default(u, ...)
    end
  end
  env.UnitExists = over("UnitExists", function(u) return u == "player" end)
  env.UnitGUID = over("UnitGUID", function(u) return u == "player" and "Player-1-0001" or nil end)
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitClass = over("UnitClass", function(u) if u == "player" then return "Shaman", "SHAMAN" end end)
  env.UnitName = over("UnitName", function(u) if u == "player" then return "Testshaman" end end)
  env.UnitFullName = over("UnitFullName", function(u) if u == "player" then return "Testshaman", "TestRealm" end end)
  env.GetNormalizedRealmName = function() return "TestRealm" end
  env.UnitLevel = function() return 80 end
  env.UnitIsPlayer = over("UnitIsPlayer", function(u) return u == "player" end)
  env.UnitIsDeadOrGhost = over("UnitIsDeadOrGhost", function() return false end)
  env.UnitAffectingCombat = over("UnitAffectingCombat", function(u)
    return u == "player" and env.__combat or false
  end)
  env.UnitInRange = over("UnitInRange", function() return true, true end)
  env.__sent = {}
  env.SendChatMessage = function(msg, chattype) env.__sent[#env.__sent + 1] = { msg = msg, chattype = chattype } end
  env.__addonSent = {}
  env.SendAddonMessage = function(prefix, msg, channel)
    env.__addonSent[#env.__addonSent + 1] = { prefix = prefix, msg = msg, channel = channel }
  end
  env.UnitIsConnected = over("UnitIsConnected", function() return true end)
  env.UnitCanAssist = function() return true end
  -- 1.30.0 trials: assist on a row records the assisted unit.
  env.AssistUnit = over("AssistUnit", function(u) env.__assisted = u end)
  env.IsCtrlKeyDown = function() return env.__ctrlKey == true end
  env.IsShiftKeyDown = function() return env.__shiftKey == true end
  env.UnitIsPVP = function() return false end
  env.UnitGroupRolesAssigned = function() return "NONE" end
  env.IsInGroup = function() return false end
  env.IsInRaid = function() return false end
  env.IsInInstance = function() return false, "none" end
  -- Refresh() checks the zone once per run, so zone calls count refreshes.
  env.__zone, env.__zoneCalls = "Elwynn Forest", 0
  env.GetRealZoneText = function() env.__zoneCalls = env.__zoneCalls + 1; return env.__zone end
  env.GetCVarBool = function(k) return k == "nameplateShowFriends" end
  env.GetCVar = function() return "1" end
  env.SetCVar = noop
  env.IsPlayerSpell = function(id) return id == 462854 or id == 52127 or id == 974 end -- Skyfury, Water Shield, Earth Shield
  env.GetSpellBookItemName = function(i, bank) if i == 1 then return "Skyfury", "" end end
  env.GetNumSpellTabs = function() return 1 end
  env.GetSpellTabInfo = function() return "General", nil, 0, 3 end
  env.GetSpellTexture = function() return 136000 end
  env.PlaySound = noop
  env.PlaySoundFile = noop
  env.GetBindingKey = function() return nil end
  env.GetBindingText = function(k) return k end
  local macros = {}
  env.__macros, env.__macroWrites = macros, 0
  env.GetMacroIndexByName = function(name)
    for i, macro in pairs(macros) do if macro.name == name then return i end end
    return 0
  end
  env.GetMacroBody = function(i) return macros[i] and macros[i].body end
  env.GetNumMacros = function() return #macros, 0 end
  env.CreateMacro = function(name, icon, body)
    assert(not env.__combat, "macro created during combat")
    assert(#body <= 255, "macro body exceeds 255 bytes")
    macros[#macros + 1] = { name = name, icon = icon, body = body }
    env.__macroWrites = env.__macroWrites + 1
    return #macros
  end
  env.EditMacro = function(i, name, icon, body)
    assert(not env.__combat, "macro edited during combat")
    assert(#body <= 255, "macro body exceeds 255 bytes")
    local macro = assert(macros[i], "missing macro")
    macro.name, macro.icon, macro.body = name or macro.name, icon or macro.icon, body
    env.__macroWrites = env.__macroWrites + 1
    return i
  end
  env.GetRunningMacro = function() return env.__runningMacro end
  env.PickupMacro = function(i) env.__pickedMacro = i end
  env.GetCursorPosition = function() return 0, 0 end
  env.SetPortraitTexture = noop
  env.RegisterStateDriver = noop
  env.SecureHandlerWrapScript = noop
  env.hooksecurefunc = noop
  env.SOUNDKIT = { RAID_WARNING = 8959 }
  -- Options menu (Settings) and the minimap's addon compartment
  env.__settings = {}
  env.Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
      local c = { frame = frame, name = name, GetID = function() return 1 end }
      env.__settings.canvas = c
      return c
    end,
    RegisterAddOnCategory = function(c) env.__settings.registered = c end,
    OpenToCategory = noop,
    KEYBINDINGS_CATEGORY_ID = 2,
  }
  env.SettingsPanel = newObject("Frame", "SettingsPanel")
  env.HideUIPanel = function(f) f:Hide() end
  env.__compartment = false
  env.AddonCompartmentFrame = { RegisterAddon = function(_, info) env.__compartment = info end }
  -- Forever client: interface 16001, a level-60 priest with ranked spells.
  if forever then
    env.GetBuildInfo = function() return "1.60.1", "71309", "Dec 2026", 16001 end
    local book = {  -- name, rank text, spell id
      { "Power Word: Fortitude", "Rank 1", 1243 }, { "Power Word: Fortitude", "Rank 2", 1244 },
      { "Prayer of Fortitude", "Rank 1", 21562 }, { "Inner Fire", "Rank 1", 588 },
      { "Divine Spirit", "Rank 1", 14752 }, { "Shadowguard", "Rank 1", 18137 },
    }
    local knownIds = {}
    for _, b in ipairs(book) do knownIds[b[3]] = true end
    env.IsPlayerSpell = function(id) return knownIds[id] or false end
    env.GetSpellBookItemName = function(i) local b = book[i]; if b then return b[1], b[2] end end
    env.GetSpellBookItemInfo = function(i) local b = book[i]; if b then return "SPELL", b[3] end end
    env.GetSpellTabInfo = function() return "Holy", nil, 0, #book end
    env.__over.UnitClass = function(u) if u == "player" then return "Priest", "PRIEST" end end
    env.UnitLevel = function(unit)
      if env.__over.UnitLevel then return env.__over.UnitLevel(unit) end
      return 60
    end
    env.C_Item = { GetItemCount = function() return 10 end }
  end
  if noTemplates then return env end
  -- Bottom tabs (PanelTabButtonTemplate helpers)
  env.PanelTemplates_SetNumTabs = function(f, n) f.numTabs = n end
  env.PanelTemplates_SetTab = function(f, id)
    assert(type(id) == "number" and id >= 1 and id <= (f.numTabs or 0), "PanelTemplates_SetTab: bad tab id " .. tostring(id))
    f.selectedTab = id
  end
  env.PanelTemplates_TabResize = noop
  env.ButtonFrameTemplate_HideButtonBar = noop
  env.ButtonFrameTemplate_HidePortrait = noop
  return env
end
