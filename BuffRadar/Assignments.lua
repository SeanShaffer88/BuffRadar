-- BuffRadar - settings sub-panels for assignments, coverage, raid preparation
-- and coordination. Consumes the settings window's widget helpers through
-- X.CfgUI (published by Config.lua) and its own panels through X.AssignmentUI.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local addonName, ns = ...
local X = ns.X
local core = X.Core
local C = X.CfgUI

local db
X.OnDBLoaded(function(value) db = value end)

local L, Print = X.L, X.Print
local Refresh, PlayAlert = X.Refresh, core.PlayAlert
local IsOn = core.IsOn
local myBuffs = core.Buffs
local Ignore = X.Ignore
local DEFAULTS = X.Settings.Defaults
local CLASSIC_FEATURES = X.classic
local pairs, ipairs, type, tonumber, tostring, pcall = pairs, ipairs, type, tonumber, tostring, pcall
local math_floor, math_min, math_max = math.floor, math.min, math.max
local string_format, table_sort = string.format, table.sort
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
local GetTime, InCombatLockdown = GetTime, InCombatLockdown

local AssignmentUI = {
  labels = { ALL = L["All Roles"], WORLD = L["World"], TANK = L["Tank"],
    HEALER = L["Heal"], DAMAGER = L["DPS"] },
}

function AssignmentUI.CellLabel(class, slot)
  local names = _G.LOCALIZED_CLASS_NAMES_MALE
  return (names and names[class] or class) .. ", " .. AssignmentUI.labels[slot]
end

function AssignmentUI.CellText(class, slot, options)
  local rule = X.GetAssignment(class, slot)
  if rule == nil then return L["Default"] end
  if rule == false then return L["None"] end
  local names, known = {}, {}
  local count = 0
  for _, option in ipairs(options) do
    if rule[option.key] then names[#names + 1] = option.name end
    known[option.key] = true
  end
  local unavailable = 0
  for key in pairs(rule) do
    count = count + 1
    if not known[key] then unavailable = unavailable + 1 end
  end
  if unavailable > 0 then names[#names + 1] = string.format(L["%d unavailable"], unavailable) end
  return string.format(L["%d selected"], count), table.concat(names, ", ")
end

function AssignmentUI.Update()
  local panel = C.GetCfg().assignmentPanel
  if not panel or not panel:IsShown() then return end
  panel.enabled:Update()
  local options = X.AssignmentOptions()
  for class, row in pairs(panel.cells) do
    for slot, button in pairs(row) do
      local count, descriptions = AssignmentUI.CellText(class, slot, options)
      button:SetText(count)
      button.assignmentText = descriptions or count
    end
  end
  local picker = panel.picker
  if not picker:IsShown() then return end
  local rule = picker.draft
  if not picker.action then rule = X.GetAssignment(picker.class, picker.slot) end
  picker.state:SetText(rule == nil   and   L["Default"]   or   rule == false   and   L["None"]   or   L["Custom"])
  picker.noSpells:SetShown(#options == 0)
  for index, button in ipairs(picker.options) do
    local option = options[index]
    button.option = option
    if option then
      button.label:SetText(option.name)
      button:SetChecked(type(rule) == "table" and rule[option.key] == true)
      button.icon:SetTexture(option.icon)
      button.icon:SetShown(option.icon ~= nil)
      button:FitLabel()
    end
    button:SetShown(option ~= nil)
  end
end

function AssignmentUI.Save(picker, value)
  if InCombatLockdown() or X.PlayerSuspended() then return false end
  if picker.action then
    picker.draft = value
    AssignmentUI.Update()
    return false
  end
  if X.SetAssignment(picker.class, picker.slot, value) then
    AssignmentUI.Update()
    Refresh()
    return true
  end
  AssignmentUI.Update()
  return false
end

function AssignmentUI.ToggleOption(picker, key, checked)
  local current = picker.draft
  if not picker.action then current = X.GetAssignment(picker.class, picker.slot) end
  local nextRule = {}
  if type(current) == "table" then
    for selected in pairs(current) do nextRule[selected] = true end
  end
  if checked and key:match("^BLESS_") then
    for selected in pairs(nextRule) do
      if selected:match("^BLESS_") then nextRule[selected] = nil end
    end
  elseif checked and key == "DAMPEN_MAGIC" then nextRule.AMPLIFY_MAGIC = nil
  elseif checked and key == "AMPLIFY_MAGIC" then nextRule.DAMPEN_MAGIC = nil end
  nextRule[key] = checked and true or nil
  if next(nextRule) then AssignmentUI.Save(picker, nextRule)
  else AssignmentUI.Save(picker, false) end
end

function AssignmentUI.CreatePanel(parent, name, width, height, level)
  local panel = CreateFrame("Frame", name, parent)
  -- Modal children are searchable only with an explicit, context-free opener.
  -- Drafts, member pickers and review actions must keep their selected context.
  panel.searchBoundary = true
  panel.configWorkflowHost=true
  panel:SetSize(width, height)
  panel:SetPoint("CENTER")
  panel:SetFrameLevel(level)
  panel:EnableMouse(true)
  X.UIStyle.Register(panel,"panel")
  if X.DailyAPI then X.DailyAPI.RegisterHost(panel) end
  panel:Hide()
  return panel
end

function AssignmentUI.CloseButton(panel, onClose)
  local close = X.PanelWidget("Button", nil, panel, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -4, -4)
  close:SetScript("OnClick", onClose)
  C.K.Register(close, panel, L["Close"], "button")
  return close
end

-- Bounded rank editor; core alone supplies observed ranks and cast policy.
do
  local function Reason()
    if InCombatLockdown() then return L["Settings keyboard navigation is unavailable in combat or while dead."] end
    if X.PlayerSuspended() then return L["Unavailable while dead or disconnected."] end
    if X.Settings.SaveState()=="future" then return L["Unavailable with settings from a newer addon version."] end
    if X.SimpleMode() then return L["Simple Mode hides advanced raid, assignment and diagnostic controls."] end
    local model=X.RankCapSettingsModel and X.RankCapSettingsModel()
    if not model or not model.available then
      return model and model.reason=="unsupported" and L["Rank caps are only available in the Forever edition."]
        or L["Spell information is not ready yet."]
    end
    return nil,model
  end
  local function Limit(buff)
    if not buff.savedCap then return L["Highest Known"] end
    for _,rank in ipairs(buff.learnedRanks) do
      if rank==buff.savedCap then return string.format(L["Rank %d"],rank) end
    end
    return string.format(L["Saved Limit: Rank %d"],buff.savedCap)
  end
  local function Learned(buff)
    if not buff.rankEvidenceComplete then return L["Learned rank information is incomplete. Highest Known remains available."] end
    return buff.highestKnown and string.format(L["Currently learned: Rank %d"],buff.highestKnown) or L["No learned rank could be confirmed."]
  end
  local function Commit(panel,row,key,value,token)
    local why,model=Reason()
    if why then panel.notice:SetText(why);return false end
    if not panel:IsVisible() or row.key~=key or row.token~=token then return false end
    local found
    for _,buff in ipairs(model.buffs) do if buff.key==key then found=buff;break end end
    if not found then return false end
    local allowed=value==nil
    for _,rank in ipairs(found.learnedRanks) do if rank==value then allowed=true end end
    if not allowed then return false end
    local ok=X.SetPreference("rankCap."..key,value,"ui")
    panel.notice:SetText(ok and L["Changes save immediately. Undo restores your last change."] or L["The rank limit could not be changed."])
    X.RefreshRankCapSettings()
    return ok
  end
  function X.RefreshRankCapSettings()
    local panel=C.GetCfg() and C.GetCfg().rankPanel
    if not panel or not panel:IsVisible() then return end
    local why,model=Reason()
    if why then panel.notice:SetText(why) end
    local buffs=model and model.buffs or {}
    local pages=math.max(1,math.ceil(#buffs/5))
    panel.page=math_min(panel.page or 1,pages)
    panel.pageText:SetText(string.format(L["Page %d of %d"],panel.page,pages))
    panel.previous:SetEnabled(panel.page>1);panel.next:SetEnabled(panel.page<pages)
    panel.reset:SetEnabled(not why);panel.undo:SetEnabled(not why)
    panel.empty:SetShown(#buffs==0)
    for i,row in ipairs(panel.rows) do
      local buff=buffs[(panel.page-1)*5+i]
      row.token=(row.token or 0)+1;row.key=buff and buff.key or nil;row.buff=buff
      row.choice:SetShown(buff~=nil);row.heading:SetShown(buff~=nil);row.detail:SetShown(buff~=nil)
      if buff then
        row.heading:SetText(buff.name);row.detail:SetText(Learned(buff))
        row.choice.rankLabel=Limit(buff)
        if row.choice.SetDefaultText then row.choice:SetDefaultText(row.choice.rankLabel) else row.choice:SetText(row.choice.rankLabel) end
        row.choice:SetEnabled(not why)
        row.searchEntry.label=buff.name.." "..L["Spell Ranks"]
        row.searchEntry.keys=C.SearchKey(row.searchEntry.label)
        if row.choice.GenerateMenu then row.choice:GenerateMenu() end
      else
        row.searchEntry.label="";row.searchEntry.keys=""
      end
    end
    if C.K.active and not C.K.InScope(C.K.current) then C.K.Move(1)
    elseif C.K.active and C.K.current then C.K.Focus(C.K.current) end
  end
  local function BuildRanks()
    local panel=AssignmentUI.CreatePanel(C.GetCfg(),"BuffRadarSpellRanks",574,480,C.GetCfg():GetFrameLevel()+8)
    panel.searchTab="buffs";panel.searchOpen=X.OpenRankCapSettings;panel.page=1;panel.rows={}
    local function Text(text,x,y,width,height,font)
      local fs=panel:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
      fs:SetPoint("TOPLEFT",x,y);fs:SetWidth(width);fs:SetHeight(height);fs:SetJustifyH("LEFT");fs:SetWordWrap(true);fs:SetText(text)
      return fs
    end
    Text(L["Spell Ranks"],16,-15,490,28,"GameFontNormalLarge")
    Text(L["Choose the highest rank BuffRadar may cast. Account settings and profiles keep these limits."],16,-48,540,32)
    Text(L["Target level may require a lower rank. Limits affect single buffs, not greater or group versions; your cast method is unchanged."],16,-82,540,36)
    panel.closeButton=AssignmentUI.CloseButton(panel,function() panel:Hide() end)
    for i=1,5 do
      local row={};panel.rows[i]=row
      row.heading=Text("",18,-124-(i-1)*48,255,20,"GameFontHighlight")
      row.heading:SetWordWrap(false)
      row.detail=Text("",18,-144-(i-1)*48,536,28)
      local function adjust(delta)
        local buff=row.buff;if not buff then return end
        local index=0
        for n,rank in ipairs(buff.learnedRanks) do if rank==buff.savedCap then index=n end end
        local at=(index+delta)%(#buff.learnedRanks+1)
        Commit(panel,row,row.key,at>0 and buff.learnedRanks[at] or nil,row.token)
      end
      local ok,choice=pcall(CreateFrame,"DropdownButton",nil,panel,"WowStyle1DropdownTemplate")
      if ok and choice and choice.SetupMenu then
        choice:SetSize(274,22)
        X.UIStyle.Register(choice,"button")
        choice:SetupMenu(function(_,root)
          local buff,key,token=row.buff,row.key,row.token
          if not buff then return end
          root:CreateRadio(L["Highest Known"],function() return not buff.savedCap end,
            function() Commit(panel,row,key,nil,token) end)
          for _,rank in ipairs(buff.learnedRanks) do
            root:CreateRadio(string.format(L["Rank %d"],rank),function(value) return buff.savedCap==value end,
              function(value) Commit(panel,row,key,value,token) end,rank)
          end
        end)
      else
        if ok and choice then choice:Hide() end
        choice=C.MakeButton(panel,"",274,function() adjust(1) end)
      end
      row.choice=choice;choice:SetPoint("TOPRIGHT",-16,-122-(i-1)*48)
      C.K.Register(choice,panel,function() return row.buff and row.buff.name or L["Spell Ranks"] end,"choice",
        function() return row.buff and (Limit(row.buff)..", "..Learned(row.buff)) or "" end,adjust)
      row.searchEntry=C.RegisterSearch(choice,panel,"")
      C.Tip(choice,function() return row.buff and row.buff.name or "" end,
        function() return row.buff and (Limit(row.buff).."\n"..Learned(row.buff)) end)
    end
    panel.empty=Text(L["You don't know any supported buffs yet."],18,-166,536,44)
    panel.previous=C.MakeButton(panel,L["Previous"],125,function() panel.page=math.max(1,panel.page-1);X.RefreshRankCapSettings() end)
    panel.previous:SetPoint("BOTTOMLEFT",16,83)
    panel.next=C.MakeButton(panel,L["Next"],125,function() panel.page=panel.page+1;X.RefreshRankCapSettings() end)
    panel.next:SetPoint("BOTTOMRIGHT",-16,83)
    panel.pageText=Text("",155,-375,264,24);panel.pageText:SetJustifyH("CENTER")
    panel.reset=C.MakeButton(panel,L["Use Highest Known for All Buffs"],330,function()
      if not panel:IsVisible() then return end
      local why=Reason()
      if why then panel.notice:SetText(why);return end
      local ok=X.SetPreference("rankCap",{},"ui")
      panel.notice:SetText(ok and L["Changes save immediately. Undo restores your last change."] or L["The rank limit could not be changed."])
      X.RefreshRankCapSettings()
    end)
    panel.reset:SetPoint("BOTTOMLEFT",16,49)
    C.Tip(panel.reset,L["Use Highest Known for All Buffs"],L["Clears every saved rank limit on this account, including other classes. Undo restores the whole map."])
    panel.undo=C.MakeButton(panel,L["Undo Last Change"],194,function()
      if not panel:IsVisible() then return end
      local why=Reason();if why then panel.notice:SetText(why);return end
      local ok=X.Preferences.Undo()
      panel.notice:SetText(L[ok and "Preference change undone." or "Undo refused. The current values or session changed."])
      X.RefreshRankCapSettings()
    end)
    panel.undo:SetPoint("BOTTOMRIGHT",-16,49)
    panel.notice=Text(L["Changes save immediately. Undo restores your last change."],16,-438,540,34)
    panel:RegisterEvent("PLAYER_REGEN_DISABLED");panel:RegisterEvent("PLAYER_DEAD")
    panel:SetScript("OnEvent",function(self) self:Hide() end)
    panel:SetScript("OnShow",function(self)
      self:EnableKeyboard(not InCombatLockdown() and not X.PlayerSuspended())
      if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
    end)
    panel:SetScript("OnKeyDown",function(self,key)
      if key=="ESCAPE" and not C.K.active and not InCombatLockdown() then self:SetPropagateKeyboardInput(false);self:Hide() end
    end)
    panel:SetScript("OnHide",function(self)
      self:EnableKeyboard(false)
      for _,row in ipairs(self.rows) do row.token=(row.token or 0)+1 end
      if not C.GetCfg():IsVisible() or C.GetCfg().curTab~="buffs" then return end
      C.GetCfg().searchToggle:Show()
      if C.K.active and C.GetCfg().rankButton and C.K.InScope(C.GetCfg().rankButton.navigation) then C.K.Focus(C.GetCfg().rankButton.navigation) end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"BuffRadarSpellRanks") end
    return panel
  end
  function X.OpenRankCapSettings()
    local why=Reason();if why then Print(why);return false end
    C.OpenConfig(true);C.SelectTab("buffs")
    C.GetCfg().rankPanel=C.GetCfg().rankPanel or BuildRanks()
    C.GetCfg().searchToggle:Hide();C.GetCfg().rankPanel:Show();X.RefreshRankCapSettings()
    if C.K.active then C.K.Move(1) end
    return true
  end
end

function X.OpenDailyOptions()
  if InCombatLockdown() or X.PlayerSuspended() then return end
  C.OpenConfig(true); C.SelectTab("look")
  local p=C.GetCfg().dailyOptions
  if not p then
    p=AssignmentUI.CreatePanel(C.GetCfg(),"BuffRadarDailyOptions",540,300,C.GetCfg():GetFrameLevel()+8)
    p.searchTab="look"; p.searchOpen=X.OpenDailyOptions
    C.GetCfg().dailyOptions=p
    local title=p:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    X.UIStyle.Register(title,"section",{font="title"})
    title:SetPoint("TOPLEFT",18,-18); title:SetText(L["Optional Views"])
    p.matrix=C.MakeCheck(p,L["Enable Coverage Matrix"],function() return X.GetDB().matrixView end,function(v)
      X.SetPreference("matrixView",v); if X.Views then X.Views.Refresh() end
    end)
    p.matrix:SetPoint("TOPLEFT",16,-60)
    p.selfStrip=C.MakeCheck(p,L["Enable Self Buff Status"],function() return X.GetDB().selfStatusStrip end,function(v)
      X.SetPreference("selfStatusStrip",v); if X.Views then X.Views.Refresh() end
    end)
    p.selfStrip:SetPoint("TOPLEFT",16,-96)
    X.CfgAlias(p.matrix,{"/br matrix",L["Coverage Matrix"]})
    X.CfgAlias(p.selfStrip,{"/br selfstrip",L["Self Buff Status"]})
    local supply=C.MakeButton(p,L["Supplies"],230,function() if X.Supplies then X.Supplies.Show() end end)
    supply:SetPoint("TOPLEFT",18,-145)
    X.CfgAlias(supply,{"/br supplies",L["restock reagents"]})
    local recent=C.MakeButton(p,L["Recent Changes"],230,function() X.Daily.Recent() end)
    recent:SetPoint("TOPLEFT",270,-145)
    X.CfgAlias(recent,{"/br prefs",L["undo a preference"]})
    local share=C.MakeButton(p,L["Share Preferences"],230,function() X.Daily.Share() end)
    share:SetPoint("TOPLEFT",18,-185)
    X.CfgAlias(share,{"/br export",L["share without names"]})
    local close=C.MakeButton(p,L["Close"],230,function() C.SelectTab("look") end)
    close:SetPoint("TOPLEFT",270,-185)
    p.recovery=C.MakeButton(p,L["Local Preference Restore Point"],230,function() X.Workflow.Recovery(p,p.recovery) end)
    p.recovery:SetPoint("TOPLEFT",18,-225)
    X.CfgAlias(p.recovery,{"/br recovery"})
    p.whatsnew=C.MakeButton(p,L["What's New"],230,function() X.Workflow.WhatsNew(true,p,p.whatsnew) end)
    p.whatsnew:SetPoint("TOPLEFT",270,-225)
    X.CfgAlias(p.whatsnew,{"/br whatsnew"})
  end
  C.GetCfg().panels.look:Hide(); C.GetCfg().searchToggle:Hide()
  p.matrix:Update(); p.selfStrip:Update(); p:Show()
  if C.K.active then C.K.Move(1) end
end

function X.HostWorkflow(parent,child,origin)
  if not parent or not child or not X.DailyAPI or not parent.configWorkflowHost then return false end
  X.DailyAPI.RegisterHost(parent,function(enabled)
    if not enabled then
      if C.K.active and parent:IsVisible() and not parent.dailyNavigationReturn then
        parent.dailyNavigationReturn={entry=origin and origin.navigation or C.K.current,narrate=C.K.narrate}
        C.K.Stop()
      end
    else
      local back=parent.dailyNavigationReturn;parent.dailyNavigationReturn=nil
      if back and parent:IsVisible() and C.GetCfg():IsVisible() and not InCombatLockdown() and not X.PlayerSuspended() then
        C.K.Start(back.narrate)
        if back.entry and C.K.InScope(back.entry) then C.K.Focus(back.entry) end
      end
    end
  end)
  X.DailyAPI.Suspend(parent,child)
  return true
end
function X.WorkflowParent()
  return C.GetCfg() and C.GetCfg():IsVisible() and (C.K.Modal() or C.GetCfg()) or nil
end
function X.ReleaseWorkflowNavigation() if C.K.active then C.K.Stop(true) end end
function X.WorkflowModalBlocked()
  return (C.GetCfg() and C.GetCfg():IsShown()) or (X.wizardFrame and X.wizardFrame:IsShown()) or false
end

function AssignmentUI.BuildPicker(panel)
  local picker = AssignmentUI.CreatePanel(panel, "BuffRadarAssignmentPicker", 574, 405, panel:GetFrameLevel() + 5)
  picker.title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(picker.title,"section",{font="title"})
  picker.title:SetPoint("TOPLEFT", 16, -14)
  picker.title:SetPoint("TOPRIGHT", -45, -14)
  picker.title:SetJustifyH("LEFT")
  picker.closeButton = AssignmentUI.CloseButton(picker, function() AssignmentUI.CancelEdit(picker, picker.blockers) end)
  if picker.SetPropagateKeyboardInput then
    picker:EnableKeyboard(true)
    picker:HookScript("OnShow", function(self)
      self:EnableKeyboard(not InCombatLockdown() and not X.PlayerSuspended()
        and not (self.activeChild and self.activeChild:IsShown()))
      if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
    end)
    picker:SetScript("OnKeyDown", function(self, key)
      if key == "ESCAPE" and not C.K.active and C.K.Modal() == self
        and not InCombatLockdown() and not X.PlayerSuspended() then
        self:SetPropagateKeyboardInput(false)
        self.closeButton:Click()
      end
    end)
  end
  picker.state = picker:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  picker.state:SetPoint("TOPLEFT", 16, -40)
  picker.hint = picker:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  picker.hint:SetPoint("TOPLEFT", 16, -63)
  picker.hint:SetPoint("TOPRIGHT", -16, -63)
  picker.hint:SetJustifyH("LEFT")
  picker.noSpells = picker:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  picker.noSpells:SetPoint("TOPLEFT", 16, -112)
  picker.noSpells:SetText(L["No known targeted buffs."])
  picker.options = {}
  for i = 1, 18 do
    local button
    button = C.MakeCheck(picker, "", function() return false end, function(checked)
      if button.option then AssignmentUI.ToggleOption(picker, button.option.key, checked) end
    end)
    button:SetPoint("TOPLEFT", i % 2 == 1 and 12 or 290, -91 - math_floor((i - 1) / 2) * 27)
    button.label:SetJustifyH("LEFT")
    button.label:SetWordWrap(false)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(16, 16)
    button.icon:SetPoint("LEFT", button, "RIGHT", 4, 0)
    button.label:ClearAllPoints()
    button.label:SetPoint("LEFT", button, "RIGHT", 24, 1)
    button.label.maxWidth = 220
    button.label:SetWidth(220)
    function button:FitLabel()
      self:SetHitRectInsets(0, -(24 + math_min(self.label.maxWidth, self.label:GetStringWidth())), 0, 0)
    end
    C.Tip(button, function() return button.label:GetText() end)
    picker.options[i] = button
  end
  picker.defaultButton = C.MakeButton(picker, L["Default"], 112, function()
    if AssignmentUI.Save(picker, nil) then picker:Hide() end
  end)
  picker.defaultButton:SetPoint("BOTTOMLEFT", 16, 12)
  C.Tip(picker.defaultButton, L["Default"], L["Inherit from All Roles or the built-in rules."])
  picker.noneButton = C.MakeButton(picker, L["None"], 112, function()
    if AssignmentUI.Save(picker, false) then picker:Hide() end
  end)
  picker.noneButton:SetPoint("LEFT", picker.defaultButton, "RIGHT", 8, 0)
  C.Tip(picker.noneButton, L["None"], L["Offer no assigned buffs for this cell."])
  picker.backButton = C.MakeButton(picker, L["Cancel"], 100, function()
    AssignmentUI.CancelEdit(picker, picker.blockers)
  end)
  picker.backButton:SetPoint("BOTTOMRIGHT", -16, 12)
  picker.reviewButton = C.MakeButton(picker, L["Review Changes"], 182, function()
    AssignmentUI.OpenReview(picker, picker.blockers)
  end)
  picker.reviewButton:SetPoint("RIGHT", picker.backButton, "LEFT", -8, 0)
  picker.copyCell=C.MakeButton(picker,L["Copy Cell…"],170,function()
    X.Workflow.Copy("cell",{class=picker.class,slot=picker.slot},picker,picker.copyCell)
  end)
  picker.copyCell:SetPoint("TOPLEFT",16,-345)
  picker.copyRow=C.MakeButton(picker,L["Copy Row…"],170,function()
    X.Workflow.Copy("row",{class=picker.class},picker,picker.copyRow)
  end)
  picker.copyRow:SetPoint("TOPLEFT",194,-345)
  return picker
end

function AssignmentUI.OpenPicker(panel, class, slot, blockers, action)
  if InCombatLockdown() or X.PlayerSuspended() then return end
  local picker = panel.picker
  picker.class, picker.slot = class, slot
  picker.blockers, picker.action = blockers, action
  if action then picker.draft = X.GetAssignment(class, slot) end
  picker.backButton:SetText(L[blockers and "Cancel" or "Done"])
  picker.reviewButton:SetShown(blockers ~= nil)
  picker.copyCell:SetShown(blockers==nil);picker.copyRow:SetShown(blockers==nil)
  picker.hint:SetText(L[blockers and "Edit the draft, then review the changes before applying."
    or "Select spells for this cell. Changes apply immediately."])
  picker:SetFrameLevel(blockers and blockers:GetFrameLevel() + 5 or panel:GetFrameLevel() + 5)
  picker.closeButton:SetFrameLevel(picker:GetFrameLevel() + 1)
  panel.closeButton:Hide()
  picker.title:SetText(AssignmentUI.CellLabel(class, slot))
  picker:Show()
  AssignmentUI.Update()
  if C.K.active and not C.K.edit then C.K.Move(1) end
end

function AssignmentUI.UpdateBlockers(panel)
  local lines = panel.member.groupDetails
  local pages = math.max(1, math.ceil(#lines / #panel.rows))
  panel.page = math_min(pages, math.max(1, panel.page))
  local first = (panel.page - 1) * #panel.rows + 1
  panel.previous:SetShown(panel.page > 1)
  panel.next:SetShown(panel.page < pages)
  for i, row in ipairs(panel.rows) do
    local index = first + i - 1
    local line = lines[index]
    row.action = panel.member.groupActions and panel.member.groupActions[index]
    row.text:SetText(line   or   "")
    row.text:SetPoint("TOPRIGHT", row.action and -111 or 0, 0)
    row.edit:SetShown(row.action ~= nil)
    row:SetShown(line ~= nil)
  end
end

function AssignmentUI.FindPreviewMember(members, identity)
  if not identity then return nil end
  for _, member in ipairs(members) do
    if member.identity == identity then return member end
  end
end

function AssignmentUI.CheckBlocker(panel, action)
  if not panel or not panel:IsVisible() or not panel.member then return false end
  local member = AssignmentUI.FindPreviewMember(X.AssignmentPreview(), panel.member.identity)
  for _, candidate in pairs(member and member.groupActions or {}) do
    if candidate.kind == action.kind and candidate.guid == action.guid and candidate.class == action.class
      and candidate.slot == action.slot then return true end
  end
  Print(L["The blocker changed. Check the updated list."])
  AssignmentUI.RefreshPreview(panel.preview, panel)
  return false
end

function AssignmentUI.CancelEdit(editor, blockers)
  if not editor then return end
  editor:Hide()
  if blockers and blockers:IsVisible() then AssignmentUI.RefreshPreview(blockers.preview, blockers) end
end

function AssignmentUI.UpdateReview(panel)
  local lastPage = math.max(1, math.ceil(#panel.lines / #panel.rows))
  panel.page = math_min(lastPage, math.max(1, panel.page))
  panel.previous:SetShown(panel.page > 1)
  panel.next:SetShown(panel.page < lastPage)
  local start = (panel.page - 1) * #panel.rows
  panel.count:SetText(lastPage > 1   and   string.format(L["Rows %d–%d of %d"], start + 1,
    math_min(start + #panel.rows, #panel.lines), #panel.lines)   or   "")
  for index, widget in ipairs(panel.rows) do
    local line = panel.lines[start + index]
    widget.heading:SetText(line   and   line.name   or   "")
    widget.detail:SetText(line   and   line.detail   or   "")
    widget:SetShown(line ~= nil)
  end
end

function AssignmentUI.ShowReview(panel, review, changed)
  panel.snapshot, panel.page, panel.lines = review, 1, {}
  local message = changed and L["The group or rules changed. Review again before applying."]
    or L["Review the changes before applying to the current group."]
  if panel.practice then message = L["Practice with sample players. Your group and settings are unaffected."] end
  if review.incomplete then message = message .. "\n" .. L["Some group members could not be checked."] end
  -- Coverage simulation (1.27.0): the plan's totals plus who would still
  -- miss each changed spell once it is applied, shown above the list so
  -- the per-member rows stay a pure before/after diff.
  local gainsTotal, lossesTotal, changedSpells = 0, 0, {}
  for _, member in ipairs(review.rows) do
    gainsTotal, lossesTotal = gainsTotal + #member.gains, lossesTotal + #member.losses
    for _, spell in ipairs(member.gains) do changedSpells[spell] = true end
    for _, spell in ipairs(member.losses) do changedSpells[spell] = true end
  end
  local spellOrder = {}
  for spell in pairs(changedSpells) do spellOrder[#spellOrder + 1] = spell end
  table_sort(spellOrder)
  if gainsTotal + lossesTotal > 0 then
    message = message .. "\n" .. string.format(L["Plan coverage: %d gains, %d losses"], gainsTotal, lossesTotal)
    if review.state and review.state.members and #spellOrder <= 3 then
      for _, spell in ipairs(spellOrder) do
        local count = 0
        for _, member in pairs(review.state.members) do
          if member.eligible then
            for _, after in ipairs(member.after) do
              if after == spell then count = count + 1; break end
            end
          end
        end
        message = message .. "\n" .. string.format(L["Still missing %s after this change: %d"], spell, count)
      end
    end
  end
  panel.notice:SetText(message)
  if #review.rows == 0 then
    panel.lines[1] = { name = L["No changes to group buff offers."], detail = "" }
  end
  for _, member in ipairs(review.rows) do
    local function add(names, pattern)
      -- Large edits stay readable even when translated spell names wrap.
      for index = 1, #names, 3 do
        local detail = table.concat(names, ", ", index, math_min(index + 2, #names))
        panel.lines[#panel.lines + 1] = { name = member.name, detail = string.format(pattern, detail) }
      end
    end
    add(member.gains, L["Gains: %s"])
    add(member.losses, L["Loses: %s"])
  end
  if review.incomplete then panel.apply:Disable() else panel.apply:Enable() end
  AssignmentUI.UpdateReview(panel)
  panel:Show()
  if C.K.active and not C.K.edit then C.K.Focus(panel.header.navigation) end
end

function AssignmentUI.BuildReview(blockers, practice)
  local name = practice and "BuffRadarPracticeReview" or "BuffRadarBlockerReview"
  local panel = AssignmentUI.CreatePanel(blockers, name, 574, 405, blockers:GetFrameLevel() + 10)
  panel.practice = practice
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(title,"section",{font="title"})
  title:SetPoint("TOPLEFT", 16, -14)
  title:SetText(L["Review Changes"])
  local function cancel()
    if practice then
      panel:Hide()
      practice.setDraft(nil)
      if C.K.active and not C.K.edit then C.K.Move(1) end
    else
      AssignmentUI.CancelEdit(panel.editor, blockers)
    end
  end
  AssignmentUI.CloseButton(panel, cancel)
  local header = CreateFrame("Button", nil, panel)
    X.UIStyle.Register(header,"button")
  panel.header = header
  header:SetSize(542, 52)
  header:SetPoint("TOPLEFT", 16, -42)
  panel.notice = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  panel.notice:SetPoint("TOPLEFT")
  panel.notice:SetPoint("TOPRIGHT")
  panel.notice:SetJustifyH("LEFT")
  panel.notice:SetWordWrap(true)
  panel.count = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  panel.count:SetPoint("BOTTOMLEFT", 0, 3)
  C.K.Register(header, panel, L["Review Changes"], "detail", function()
    local count = panel.count:GetText()
    return panel.notice:GetText() .. (count and count ~= "" and ", " .. count or "")
  end)
  panel.rows = {}
  for index = 1, 5 do
    local row = CreateFrame("Button", nil, panel)
    X.UIStyle.Register(row,"button")
    row:SetSize(542, 49)
    row:SetPoint("TOPLEFT", 16, -96 - (index - 1) * 51)
    row.heading = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    X.UIStyle.Register(row.heading,"section",{font="body"})
    row.heading:SetPoint("TOPLEFT")
    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", 0, -17)
    row.detail:SetPoint("TOPRIGHT", 0, -17)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(true)
    C.K.Register(row, panel, function() return row.heading:GetText() end, "detail", function() return row.detail:GetText() end)
    panel.rows[index] = row
  end
  local function move(delta)
    panel.page = panel.page + delta
    AssignmentUI.UpdateReview(panel)
    if C.K.active and not C.K.edit then C.K.Focus(panel.rows[1].navigation) end
  end
  panel:EnableMouseWheel(true)
  panel:SetScript("OnMouseWheel", function(_, delta) move(delta > 0 and -1 or 1) end)
  panel.previous = C.MakeButton(panel, L["Previous"], 98, function() move(-1) end)
  panel.previous:SetPoint("BOTTOMLEFT", 16, 12)
  panel.next = C.MakeButton(panel, L["Next"], 80, function() move(1) end)
  panel.next:SetPoint("BOTTOMLEFT", 122, 12)
  panel.cancel = C.MakeButton(panel, L["Cancel"], 100, cancel)
  panel.cancel:SetPoint("BOTTOMRIGHT", -16, 12)
  panel.apply = C.MakeButton(panel, L["Apply"], 100, function()
    if not panel:IsVisible() or not panel.snapshot or panel.snapshot.incomplete
      or InCombatLockdown() or X.PlayerSuspended() then return end
    if practice then
      practice.applied[practice.draft] = true
      panel:Hide()
      practice.setDraft(nil)
      practice.notice:SetText(L["Practice changes applied to the sample raid."])
      if C.K.active and not C.K.edit then C.K.Move(1) end
      return
    end
    local editor = panel.editor
    if not editor then return end
    local applied, fresh = X.ApplyBlockerEdit(editor.action, editor.draft, panel.snapshot)
    if fresh then
      AssignmentUI.ShowReview(panel, fresh, true)
    else
      editor:Hide()
      if applied then
        AssignmentUI.Update()
        Refresh()
      else
        Print(L["The blocker changed. Check the updated list."])
      end
      AssignmentUI.RefreshPreview(blockers.preview, blockers)
    end
  end)
  panel.apply:SetPoint("RIGHT", panel.cancel, "LEFT", -8, 0)
  panel.back = C.MakeButton(panel, L["Back"], 100, function() panel:Hide() end)
  panel.back:SetPoint("RIGHT", panel.apply, "LEFT", -8, 0)
  panel:HookScript("OnHide", function()
    local editor = panel.editor
    panel.snapshot, panel.editor, panel.lines = nil, nil, nil
    if C.K.active and not C.K.edit and editor and editor:IsVisible() then C.K.Focus(editor.reviewButton.navigation) end
    if C.K.active and not C.K.edit and practice and practice:IsVisible() then C.K.Focus(practice.reviewButton.navigation) end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, name) end
  return panel
end

function AssignmentUI.BuildPractice(parent)
  local panel = AssignmentUI.CreatePanel(parent, "BuffRadarPractice", 574, 405, parent:GetFrameLevel() + 5)
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(title,"section",{font="title"})
  title:SetPoint("TOPLEFT", 16, -14)
  title:SetText(L["Practice Mode"] .. " · " .. L["Sample Raid"])
  AssignmentUI.CloseButton(panel, function() panel:Hide() end)
  panel.notice = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  panel.notice:SetPoint("TOPLEFT", 16, -42)
  panel.notice:SetPoint("TOPRIGHT", -16, -42)
  panel.notice:SetJustifyH("LEFT")
  local samples = {
    { label = L["Mira · Inherited All Roles rule"], name = "Mira", choice = L["Offer Fortitude to the sample group"],
      gains = { L["Power Word: Fortitude"] }, losses = {} },
    { label = L["Thoren · Individual blessing exception"], name = "Thoren", choice = L["Clear Thoren's blessing exception"],
      gains = { L["Blessing of Kings"] }, losses = { L["Blessing of Wisdom"] } },
    { label = L["Arden · Buff data unavailable"] },
  }
  panel.edits = {}
  for i, sample in ipairs(samples) do
    local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("TOPLEFT", 16, -82 - (i - 1) * 44)
    label:SetText(sample.label)
    if sample.choice then
      local edit = C.MakeButton(panel, L["Edit Rule"], 145, function() panel.setDraft(i) end)
      edit:SetPoint("TOPRIGHT", -16, -76 - (i - 1) * 44)
      edit.navigation.value = function() return sample.label end
      panel.edits[i] = edit
    end
  end
  panel.choice = C.MakeCheck(panel, "", function() return panel.chosen end, function(value)
    panel.chosen = value
    if value then panel.reviewButton:Enable() else panel.reviewButton:Disable() end
  end)
  panel.choice:SetPoint("TOPLEFT", 16, -242)
  panel.reviewButton = C.MakeButton(panel, L["Review Changes"], 182, function()
    if InCombatLockdown() or X.PlayerSuspended() or not panel.draft or not panel.chosen then return end
    local sample = samples[panel.draft]
    local rows = {}
    if not panel.applied[panel.draft] then rows[1] = { name = sample.name, gains = sample.gains, losses = sample.losses } end
    panel.review = panel.review or AssignmentUI.BuildReview(panel, panel)
    AssignmentUI.ShowReview(panel.review, { rows = rows })
  end)
  panel.reviewButton:SetPoint("BOTTOMRIGHT", -16, 12)
  panel.setDraft = function(selected)
    panel.draft, panel.chosen = selected, false
    panel.choice:SetShown(selected ~= nil)
    panel.reviewButton:SetShown(selected ~= nil)
    panel.reviewButton:Disable()
    if selected then
      panel.choice.label:SetText(samples[selected].choice)
      panel.choice:FitLabel()
      panel.choice:SetChecked(false)
      if C.K.active and not C.K.edit then C.K.Focus(panel.choice.navigation) end
    end
  end
  panel:HookScript("OnHide", function()
    if panel.review then panel.review:Hide() end
    panel.draft, panel.chosen, panel.applied = nil, nil, nil
    if C.K.active and not C.K.edit and parent:IsVisible() then C.K.Move(1) end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarPractice") end
  return panel
end

function X.OpenPractice()
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  if not CLASSIC_FEATURES or X.PlayerSuspended() or InCombatLockdown() then return end
  X.OpenAssignments()
  local parent = C.GetCfg().assignmentPanel
  parent.picker:Hide()
  if parent.subgroup then parent.subgroup:Hide() end
  if parent.coordination then parent.coordination:Hide() end
  if parent.preparation then parent.preparation:Hide() end
  if parent.preview then parent.preview:Hide() end
  if parent.coverage then parent.coverage:Hide() end
  local practice = parent.practice or AssignmentUI.BuildPractice(parent)
  parent.practice = practice
  practice.applied = practice.applied or {}
  practice.notice:SetText(L["Practice with sample players. Your group and settings are unaffected."])
  practice.setDraft(nil)
  practice:Show()
  if C.K.active and not C.K.edit then C.K.Move(1) end
end

function X.RunBlockerUndo()
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  if not CLASSIC_FEATURES or X.PlayerSuspended() or InCombatLockdown() then return end
  local applied, message = X.UndoBlockerEdit()
  if message then Print(L[message]) end
  if applied then
    AssignmentUI.Update()
    Refresh()
    local preview = C.GetCfg() and C.GetCfg().assignmentPanel and C.GetCfg().assignmentPanel.preview
    if preview and preview:IsVisible() then AssignmentUI.RefreshPreview(preview, preview.blockers) end
  end
end

function AssignmentUI.OpenReview(editor, blockers)
  local action = editor.action
  if not action or not editor:IsVisible() or InCombatLockdown() or X.PlayerSuspended() then return end
  if not AssignmentUI.CheckBlocker(blockers, action) then editor:Hide(); return end
  local review = X.ReviewBlockerEdit(action, editor.draft)
  if not review then
    Print(L["The blocker changed. Check the updated list."])
    AssignmentUI.CancelEdit(editor, blockers)
    return
  end
  blockers.review = blockers.review or AssignmentUI.BuildReview(blockers)
  blockers.review.editor = editor
  AssignmentUI.ShowReview(blockers.review, review)
end

function AssignmentUI.OpenExceptionEditor(panel, action)
  local state = X.GetBlessingExceptionForGUID(action.guid)
  if not state then return end
  local editor = panel.exceptionEditor
  if not editor then
    editor = AssignmentUI.CreatePanel(panel, "BuffRadarBlockerExceptionEditor", 574, 405, panel:GetFrameLevel() + 5)
    panel.exceptionEditor = editor
    editor.title = editor:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    X.UIStyle.Register(editor.title,"section",{font="title"})
    editor.title:SetPoint("TOPLEFT", 16, -14)
    editor.title:SetPoint("TOPRIGHT", -45, -14)
    editor.title:SetJustifyH("LEFT")
    AssignmentUI.CloseButton(editor, function() AssignmentUI.CancelEdit(editor, panel) end)
    editor.selection = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    editor.selection:SetPoint("TOPLEFT", 16, -45)
    local function stage(key)
      if InCombatLockdown() or X.PlayerSuspended() or not editor:IsVisible() then return end
      editor.draft = key
      local name = L["Default"]
      for _, button in ipairs(editor.choices) do
        if button.option and button.option.key == key then name = button.option.name; break end
      end
      if key ~= "DEFAULT" and name == L["Default"] then name = L["Previously selected blessing unavailable"] end
      editor.selection:SetText(L["Current selection"] .. " · " .. name)
      if C.K.active and not C.K.edit then C.K.Focus(C.K.current) end
    end
    editor.stage = stage
    editor.choices = {}
    for index = 1, #X.BLESSING_KEYS do
      local button = C.MakeButton(editor, "", 260, function(widget)
        if widget.option then stage(widget.option.key) end
      end)
      button:SetPoint("TOPLEFT", 16, -73 - (index - 1) * 34)
      C.K.Register(button, editor, function() return button:GetText() end, "button", function()
        if editor.action and button.option and editor.draft == button.option.key then return L["Current selection"] end
      end)
      editor.choices[index] = button
    end
    editor.defaultButton = C.MakeButton(editor, L["Default"], 112, function() stage("DEFAULT") end)
    editor.defaultButton:SetPoint("BOTTOMLEFT", 16, 12)
    local cancel = C.MakeButton(editor, L["Cancel"], 100, function() AssignmentUI.CancelEdit(editor, panel) end)
    cancel:SetPoint("BOTTOMRIGHT", -16, 12)
    editor.reviewButton = C.MakeButton(editor, L["Review Changes"], 182, function() AssignmentUI.OpenReview(editor, panel) end)
    editor.reviewButton:SetPoint("RIGHT", cancel, "LEFT", -8, 0)
    editor:HookScript("OnHide", function()
      editor.action, editor.draft = nil, nil
      if panel.review then panel.review:Hide() end
      if C.K.active and not C.K.edit and panel:IsVisible() then C.K.Move(1) end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarBlockerExceptionEditor") end
  end
  editor.title:SetText(L["Edit Blessing Exception"] .. " · " .. state.name)
  editor.action = action
  for index, button in ipairs(editor.choices) do
    local option = state.canSet and state.options[index]
    button.option = option
    if option then button:SetText(option.name) end
    button:SetShown(option and true or false)
  end
  editor:Show()
  if C.K.active and not C.K.edit then C.K.Move(1) end
  editor.stage(state.key or "DEFAULT")
end

function AssignmentUI.OpenBlockers(preview, member)
  if InCombatLockdown() or X.PlayerSuspended() or not member or not member.groupDetails or #member.groupDetails == 0 then return end
  local panel = preview.blockers
  if not panel then
    panel = AssignmentUI.CreatePanel(preview, "BuffRadarAssignmentBlockers", 574, 405, preview:GetFrameLevel() + 5)
    preview.blockers = panel
    panel.preview = preview
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    X.UIStyle.Register(title,"section",{font="title"})
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText(L["Group Cast Blockers"])
    AssignmentUI.CloseButton(panel, function() panel:Hide() end)
    panel.rows = {}
    local function move(delta)
      panel.page = panel.page + delta
      AssignmentUI.UpdateBlockers(panel)
      if C.K.active and not C.K.edit and not C.K.InScope(C.K.current) then C.K.Move(1) end
    end
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, delta) move(delta > 0 and -1 or 1) end)
    for i = 1, 6 do
      local row = CreateFrame("Button", nil, panel)
    X.UIStyle.Register(row,"button")
      row:SetSize(542, 50)
      row:SetPoint("TOPLEFT", 16, -45 - (i - 1) * 53)
      row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      row.text:SetPoint("TOPLEFT")
      row.text:SetPoint("TOPRIGHT")
      row.text:SetJustifyH("LEFT")
      row.text:SetWordWrap(true)
      C.K.Register(row, panel, function() return row.text:GetText() end, "detail")
      row.edit = C.MakeButton(row, "", 105, function()
        local action = row.action
        if not action or InCombatLockdown() or X.PlayerSuspended() or not AssignmentUI.CheckBlocker(panel, action) then return end
        if action.kind == "rule" then
          AssignmentUI.OpenPicker(C.GetCfg().assignmentPanel, action.class, action.slot, panel, action)
        elseif action.kind == "exception" then
          AssignmentUI.OpenExceptionEditor(panel, action)
        end
      end)
      row.edit:SetText(L["Edit Rule"])
      row.edit:SetPoint("TOPRIGHT")
      C.K.Register(row.edit, panel, L["Edit Rule"], "button", function() return row.text:GetText() end)
      panel.rows[i] = row
    end
    panel.previous = C.MakeButton(panel, L["Previous"], 110, function() move(-1) end)
    panel.previous:SetPoint("BOTTOMLEFT", 16, 12)
    panel.next = C.MakeButton(panel, L["Next"], 110, function() move(1) end)
    panel.next:SetPoint("LEFT", panel.previous, "RIGHT", 8, 0)
    panel:HookScript("OnHide", function()
      local sourceRow = panel.sourceRow
      local identity = panel.member and panel.member.identity
      local picker = C.GetCfg().assignmentPanel.picker
      if picker.blockers == panel then picker:Hide() end
      if panel.exceptionEditor then panel.exceptionEditor:Hide() end
      if panel.review then panel.review:Hide() end
      panel.member, panel.sourceRow = nil, nil
      if C.K.active and not C.K.edit and preview:IsVisible() then
        local entry = sourceRow and sourceRow.member and sourceRow.member.identity == identity and sourceRow.navigation
        C.K.Focus(C.K.InScope(entry) and entry or preview.refresh.navigation)
      end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarAssignmentBlockers") end
  end
  panel.member, panel.page = member, 1
  AssignmentUI.UpdateBlockers(panel)
  panel:Show()
  if C.K.active and not C.K.edit then C.K.Move(1) end
end

function AssignmentUI.UpdatePreview(preview, editorClosed)
  local members = preview.members
  local focusChanged = editorClosed
  local pages = math.max(1, math.ceil(#members / #preview.rows))
  preview.page = math_min(pages, math.max(1, preview.page))
  local first = (preview.page - 1) * #preview.rows + 1
  local last = math_min(#members, first + #preview.rows - 1)
  preview.count:SetText(#members == 0   and   L["No group to preview."]
      or   string.format(L["Members %d–%d of %d"], first, last, #members))
  preview.previous:SetShown(preview.page > 1)
  preview.next:SetShown(preview.page < pages)
  for index, row in ipairs(preview.rows) do
    local member = members[first + index - 1]
    if C.K.current == row.navigation or C.K.current == row.roleButton.navigation then
      local previous = row.member
      local identity = previous and previous.identity
      focusChanged = previous ~= member and not (identity and member and identity == member.identity)
    end
    row.member = member
    if member then
      local parts = {}
      if member.evaluated and (#member.buffs > 0 or not member.unknown) then
        parts[#parts + 1] = #member.buffs > 0
          and string.format(L["Due: %s"], table.concat(member.buffs, ", ")) or L["No buffs due"]
        parts[#parts + 1] = #member.available > 0
          and string.format(L["Available: %s"], table.concat(member.available, ", ")) or L["No buffs available"]
      end
      if member.status then parts[#parts + 1] = member.status end
      if member.group then parts[#parts + 1] = member.group end
      row.name = member.name
      row.heading:SetText(member.name .. " · " .. member.rule)
      local action = member.groupDetails and #member.groupDetails > 0
      row.description = member.rule .. "\n" .. table.concat(parts, "\n")
        .. (action and "\n" .. L["Group Cast Blockers"] or "")
      row.detail:SetText(table.concat(parts, " · "))
      if member.roleEditable then
        row.roleButton:SetText(member.roleOverride   and   L["Change Role"]   or   L["Set Role"])
      end
    end
    row.roleButton:SetShown(member ~= nil and member.roleEditable == true)
    row.heading:SetPoint("TOPRIGHT", member and member.roleEditable and -132 or -3, -3)
    row.detail:SetPoint("TOPRIGHT", member and member.roleEditable and -132 or -3, -20)
    row:SetShown(member ~= nil)
  end
  if C.K.active and not C.K.edit then
    if focusChanged then C.K.Focus(preview.refresh.navigation)
    elseif C.K.InScope(C.K.current) then C.K.Focus(C.K.current)
    else C.K.Move(1) end
  end
end

function AssignmentUI.RefreshPreview(preview, preserveBlockers, fromRoster)
  if InCombatLockdown() or X.PlayerSuspended() or not preview:IsVisible() then return end
  preview.pendingRefresh = nil
  preview.members = X.AssignmentPreview()
  local blockers = preview.blockers
  local blockMember
  local picker = C.GetCfg().assignmentPanel.picker
  local editingBlocker = blockers and (picker.blockers == blockers and picker:IsVisible()
    or blockers.exceptionEditor and blockers.exceptionEditor:IsVisible())
  if blockers and blockers:IsShown() then
    if (blockers == preserveBlockers or fromRoster and editingBlocker) and blockers.member then
      blockMember = AssignmentUI.FindPreviewMember(preview.members, blockers.member.identity)
    end
    if blockMember and blockMember.groupDetails and #blockMember.groupDetails > 0 then
      blockers.member = blockMember
      AssignmentUI.UpdateBlockers(blockers)
    elseif not (fromRoster and editingBlocker) then
      if blockMember then Print(L["No group cast blockers are currently listed."]) end
      blockers:Hide()
    end
  end
  local editor = preview.roleEditor
  local editorClosed
  if editor and editor:IsVisible() then
    local guid = editor.member and editor.member.guid
    local match
    for _, member in ipairs(preview.members) do
      if guid and member.guid == guid and member.roleEditable then match = member; break end
    end
    if match then
      AssignmentUI.OpenRoleEditor(preview, match)
    else
      editorClosed = true
      editor:Hide()
    end
  end
  AssignmentUI.UpdatePreview(preview, editorClosed)
end

function X.QueueAssignmentPreviewRefresh(preparationOnly)
  local panel = C.GetCfg() and C.GetCfg().assignmentPanel
  local preview = panel and panel.preview
  local coverage = panel and panel.coverage
  local subgroup = panel and panel.subgroup
  local preparation = panel and panel.preparation
  if preparation and not preparation:IsVisible() then preparation = nil end
  if preparationOnly and not preparation then return end
  if coverage and not coverage:IsVisible() then coverage = nil end
  if preview and not preview:IsVisible() then preview = nil end
  if subgroup and not subgroup:IsVisible() then subgroup = nil end
  if not (preparation or preview or coverage or subgroup) or InCombatLockdown() or X.PlayerSuspended() then return end
  local visible = preparation or subgroup or coverage or preview
  if visible.pendingRefresh then return end
  local function refresh()
    if preparation then AssignmentUI.RefreshPreparation(preparation, true)
    elseif subgroup then AssignmentUI.RefreshSubgroup(subgroup)
    elseif coverage then AssignmentUI.RefreshCoverage(coverage)
    else AssignmentUI.RefreshPreview(preview, nil, true) end
  end
  if not C_Timer or not C_Timer.After then
    refresh()
    return
  end
  local request = {}
  visible.pendingRefresh = request
  C_Timer.After(0, function()
    if visible.pendingRefresh ~= request then return end
    visible.pendingRefresh = nil
    refresh()
  end)
end

function AssignmentUI.BuildRoleEditor(preview)
  local editor = AssignmentUI.CreatePanel(preview, "BuffRadarAssignmentRoleEditor", 574, 405,
    preview:GetFrameLevel() + 5)
  editor.title = editor:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(editor.title,"section",{font="title"})
  editor.title:SetPoint("TOPLEFT", 16, -14)
  editor.title:SetPoint("TOPRIGHT", -45, -14)
  editor.title:SetJustifyH("LEFT")
  AssignmentUI.CloseButton(editor, function() editor:Hide() end)
  local hint = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  hint:SetPoint("TOPLEFT", 16, -62)
  hint:SetPoint("TOPRIGHT", -16, -62)
  hint:SetJustifyH("LEFT")
  hint:SetText(L["Choose a fallback when the game does not report a role."])
  editor.selection = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  editor.selection:SetPoint("TOPLEFT", 16, -91)
  local function choose(role)
    local member = editor.member
    if not editor:IsVisible() or not member or InCombatLockdown() or X.PlayerSuspended() then return end
    local changed = X.SetAssignmentRole(member.unit, member.guid, role)
    editor:Hide()
    if changed then
      Refresh()
    else
      Print(L["The member or role changed. Refresh and try again."])
    end
    AssignmentUI.RefreshPreview(preview)
  end
  editor.choices = {}
  for index, role in ipairs({ "TANK", "HEALER", "DAMAGER", "GAME" }) do
    local label = role == "GAME" and L["Use Game Role"] or AssignmentUI.labels[role]
    local button = C.MakeButton(editor, label, 220, function()
      if role == "GAME" then choose(nil) else choose(role) end
    end)
    button:SetPoint("TOPLEFT", 16, -119 - (index - 1) * 34)
    button.navigation.value = function()
      if editor.member and (editor.member.roleOverride or "GAME") == role then
        return L["Current selection"]
      end
    end
    editor.choices[role] = button
  end
  editor:HookScript("OnHide", function() editor.member = nil end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarAssignmentRoleEditor") end
  return editor
end

function AssignmentUI.OpenRoleEditor(preview, member)
  if not member or not member.roleEditable or InCombatLockdown() or X.PlayerSuspended() then return end
  preview.roleEditor = preview.roleEditor or AssignmentUI.BuildRoleEditor(preview)
  local editor = preview.roleEditor
  editor.member = member
  editor.title:SetText(string.format(L["Session Role for %s"], member.name))
  local label = AssignmentUI.labels[member.roleOverride] or L["Use Game Role"]
  editor.selection:SetText(L["Current selection"] .. " · " .. label)
  for role, button in pairs(editor.choices) do
    button:SetShown(role == "GAME" and member.roleOverride ~= nil or role ~= "GAME" and member.roleCanSet == true)
  end
  editor:Show()
end

function AssignmentUI.BuildPreview(panel)
  local preview = AssignmentUI.CreatePanel(panel, "BuffRadarAssignmentPreview", 574, 405, panel:GetFrameLevel() + 5)
  preview.page, preview.members, preview.rows = 1, {}, {}
  local title = preview:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(title,"section",{font="title"})
  title:SetPoint("TOPLEFT", 16, -14)
  title:SetPoint("TOPRIGHT", -45, -14)
  title:SetJustifyH("LEFT")
  title:SetText(L["Preview Current Group"])
  AssignmentUI.CloseButton(preview, function() preview:Hide() end)
  preview.count = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  preview.count:SetPoint("TOPLEFT", 16, -40)
  preview.count:SetPoint("TOPRIGHT", -204, -40)
  preview.count:SetJustifyH("LEFT")

  preview.refresh = C.MakeButton(preview, L["Refresh Preview"], 172, function() AssignmentUI.RefreshPreview(preview) end)
  preview.refresh:SetPoint("TOPRIGHT", -16, -35)
  local function move(delta)
    if not preview:IsVisible() then return end
    preview.page = preview.page + delta
    AssignmentUI.UpdatePreview(preview)
  end
  local function onWheel(_, delta) move(delta > 0 and -1 or 1) end
  preview:EnableMouseWheel(true)
  preview:SetScript("OnMouseWheel", onWheel)

  for index = 1, 7 do
    local row = CreateFrame("Button", nil, preview)
    X.UIStyle.Register(row,"button")
    row:SetSize(542, 39)
    row:SetPoint("TOPLEFT", 16, -65 - (index - 1) * 42)
    row:EnableMouse(true)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", onWheel)
    row:SetScript("OnClick", function()
      AssignmentUI.OpenBlockers(preview, row.member)
      if preview.blockers and preview.blockers:IsShown() then preview.blockers.sourceRow = row end
    end)
    row.heading = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.heading:SetPoint("TOPLEFT", 3, -3)
    row.heading:SetPoint("TOPRIGHT", -3, -3)
    row.heading:SetJustifyH("LEFT")
    row.heading:SetWordWrap(false)
    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.detail:SetPoint("TOPLEFT", 3, -20)
    row.detail:SetPoint("TOPRIGHT", -3, -20)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)
    row.roleButton = C.MakeButton(row, "", 126, function() AssignmentUI.OpenRoleEditor(preview, row.member) end)
    row.roleButton:SetPoint("RIGHT", -1, 0)
    C.K.Register(row.roleButton, preview,
      function() return row.roleButton:GetText() .. " · " .. row.name end, "button",
      function() return AssignmentUI.labels[row.member.roleOverride] end)
    local function name() return row.name end
    local function description() return row.description end
    C.K.Register(row, preview, name, "button", description)
    C.Tip(row, name, description)
    preview.rows[index] = row
  end
  preview.previous = C.MakeButton(preview, L["Previous"], 110, function() move(-1) end)
  preview.previous:SetPoint("BOTTOMLEFT", 16, 12)
  preview.next = C.MakeButton(preview, L["Next"], 110, function() move(1) end)
  preview.next:SetPoint("LEFT", preview.previous, "RIGHT", 8, 0)
  preview:HookScript("OnHide", function()
    if preview.roleEditor then preview.roleEditor:Hide() end
    if preview.blockers then preview.blockers:Hide() end
    preview.pendingRefresh, preview.members = nil, {}
    for _, row in ipairs(preview.rows) do row.member = nil end
    GameTooltip:Hide()
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarAssignmentPreview") end
  return preview
end

function AssignmentUI.OpenPreview(panel)
  if InCombatLockdown() or X.PlayerSuspended() then return end
  panel.picker:Hide()
  if panel.subgroup then panel.subgroup:Hide() end
  if panel.coordination then panel.coordination:Hide() end
  if panel.preparation then panel.preparation:Hide() end
  if panel.coverage then panel.coverage:Hide() end
  panel.preview = panel.preview or AssignmentUI.BuildPreview(panel)
  panel.preview.page = 1
  panel.preview:Show()
  AssignmentUI.RefreshPreview(panel.preview)
end

function AssignmentUI.CoverageGroupLabel(raid, subgroup)
  if not raid then return L["Party"] end
  if not subgroup or subgroup == 0 then return L["Unknown Subgroup"] end
  return string.format(L["Raid Group %d"], subgroup)
end

function AssignmentUI.UpdateCoverage(view)
  if not view.report then return end
  local report, lines = view.report, {}
  local caption, selected
  if view.selection then
    for _, group in ipairs(report.groups) do
      if group.id == view.selection.group then
        for _, buff in ipairs(group.buffs) do
          if buff.name == view.selection.spell then selected = buff; break end
        end
        if selected then caption = AssignmentUI.CoverageGroupLabel(report.raid, group.id) .. " · " .. selected.name end
        break
      end
    end
  end
  if selected then
    for _, name in ipairs(selected.missing) do lines[#lines + 1] = { text = string.format(L["Missing: %s"], name) } end
    for _, name in ipairs(selected.unknown) do lines[#lines + 1] = { text = string.format(L["Unknown: %s"], name) } end
    if #lines == 0 then lines[1] = { text = L["All checked players have this buff."] } end
  else
    if view.selection then view.page = view.summaryPage end
    view.selection = nil
    for _, group in ipairs(report.groups) do
      local name = AssignmentUI.CoverageGroupLabel(report.raid, group.id)
      for _, buff in ipairs(group.buffs) do
        lines[#lines + 1] = { text = name .. " · " .. buff.name, group = group.id, spell = buff.name,
          counts = string.format(L["%d Confirmed · %d Missing · %d Unknown"], buff.confirmed, #buff.missing, #buff.unknown) }
      end
    end
    if #lines == 0 then
      lines[1] = { text = report.grouped and L["No applicable buffs"] or L["Join a party or raid to check buff coverage."] }
    end
  end
  view.title:SetText(caption   or   L["Raid Coverage"])
  view.notice:SetText(report.incomplete   and   L["Some roster information could not be checked."]   or   "")
  local pages = math.max(1, math.ceil(#lines / #view.rows))
  view.page = math.max(1, math_min(view.page, pages))
  view.previous:SetShown(view.page > 1)
  view.next:SetShown(view.page < pages)
  view.back:SetShown(selected ~= nil)
  view.subgroupButton:SetShown(selected == nil)
  view.preparationButton:SetShown(selected == nil)
  for index, row in ipairs(view.rows) do
    local line = lines[(view.page - 1) * #view.rows + index]
    row.line = line
    row.heading:SetText(line   and   line.text   or   "")
    row.counts:SetText(line   and   line.counts   or   "")
    row.navigation.role = line and line.spell and "button" or "detail"
    row:SetShown(line ~= nil)
  end
  if C.K.active and not C.K.edit and not C.K.InScope(C.K.current) then C.K.Move(1) end
end

function AssignmentUI.RefreshCoverage(view)
  if not view:IsVisible() or InCombatLockdown() or X.PlayerSuspended() then return end
  view.pendingRefresh = nil
  view.report = X.RaidCoverage()
  if view.report then AssignmentUI.UpdateCoverage(view) end
end

function AssignmentUI.BuildCoverage(panel)
  local view = AssignmentUI.CreatePanel(panel, "BuffRadarRaidCoverage", 574, 405, panel:GetFrameLevel() + 5)
  view.searchOpen = function() AssignmentUI.OpenCoverage(panel) end
  view.searchFilter = function(widget) return widget == view.refresh end
  view.rows = {}
  view.title = view:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(view.title,"section",{font="title"})
  view.title:SetPoint("TOPLEFT", 16, -14)
  view.title:SetPoint("TOPRIGHT", -44, -14)
  view.title:SetJustifyH("LEFT")
  AssignmentUI.CloseButton(view, function() view:Hide() end)
  view.notice = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  view.notice:SetPoint("TOPLEFT", 16, -46)
  view.notice:SetPoint("TOPRIGHT", -172, -46)
  view.notice:SetJustifyH("LEFT")
  view.refresh = C.MakeButton(view, L["Refresh Preview"], 144, function() AssignmentUI.RefreshCoverage(view) end)
  view.refresh:SetPoint("TOPRIGHT", -16, -37)
  for index = 1, 7 do
    local row = CreateFrame("Button", nil, view)
    X.UIStyle.Register(row,"button")
    row:SetSize(542, 39)
    row:SetPoint("TOPLEFT", 16, -69 - (index - 1) * 42)
    row.heading = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.heading:SetPoint("TOPLEFT", 3, -3)
    row.heading:SetPoint("TOPRIGHT", -3, -3)
    row.heading:SetJustifyH("LEFT")
    row.heading:SetWordWrap(false)
    row.counts = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.counts:SetPoint("TOPLEFT", 3, -20)
    row:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    row:SetScript("OnClick", function()
      if not row.line or not row.line.spell or InCombatLockdown() or X.PlayerSuspended() then return end
      view.selection = { group = row.line.group, spell = row.line.spell }
      view.summaryPage, view.page = view.page, 1
      AssignmentUI.UpdateCoverage(view)
    end)
    C.K.Register(row, view, function() return row.heading:GetText() end, "button", function()
      if row.line then return row.line.counts end
    end)
    view.rows[index] = row
  end
  local function move(delta)
    if not view:IsVisible() or not view.report then return end
    view.page = view.page + delta
    AssignmentUI.UpdateCoverage(view)
  end
  local function wheel(_, delta) move(delta > 0 and -1 or 1) end
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", wheel)
  for _, row in ipairs(view.rows) do
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", wheel)
  end
  view.previous = C.MakeButton(view, L["Previous"], 86, function() move(-1) end)
  view.previous:SetPoint("BOTTOMLEFT", 16, 12)
  view.next = C.MakeButton(view, L["Next"], 86, function() move(1) end)
  view.next:SetPoint("LEFT", view.previous, "RIGHT", 8, 0)
  view.back = C.MakeButton(view, L["Back"], 110, function()
    view.selection, view.page = nil, view.summaryPage
    AssignmentUI.UpdateCoverage(view)
  end)
  view.back:SetPoint("BOTTOMRIGHT", -16, 12)
  view.subgroupButton = C.MakeButton(view, L["Subgroup Responsibilities"], 199, function()
    AssignmentUI.OpenSubgroup(panel, true)
  end)
  view.subgroupButton:SetPoint("BOTTOMRIGHT", -16, 12)
  view.preparationButton = C.MakeButton(view, L["Raid Preparation"], 150, function()
    X.RaidPreparationCommand("show")
  end)
  view.preparationButton:SetPoint("RIGHT", view.subgroupButton, "LEFT", -8, 0)
  view.planButton = C.MakeButton(view, L["Generate Plan"], 132, function()
    X.GenerateCoordinationPlan()
  end)
  view.planButton:SetPoint("RIGHT", view.preparationButton, "LEFT", -8, 0)
  view:HookScript("OnHide", function()
    view.pendingRefresh, view.report, view.selection = nil, nil, nil
    for _, row in ipairs(view.rows) do row.line = nil end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarRaidCoverage") end
  return view
end

function AssignmentUI.OpenCoverage(panel)
  if InCombatLockdown() or X.PlayerSuspended() then return end
  panel.picker:Hide()
  if panel.subgroup then panel.subgroup:Hide() end
  if panel.coordination then panel.coordination:Hide() end
  if panel.preparation then panel.preparation:Hide() end
  if panel.preview then panel.preview:Hide() end
  if panel.practice then panel.practice:Hide() end
  panel.coverage = panel.coverage or AssignmentUI.BuildCoverage(panel)
  local view = panel.coverage
  view.selection, view.page = nil, 1
  view:Show()
  AssignmentUI.RefreshCoverage(view)
end

function X.QueuePersonalReadiness()
  local view = C.GetCfg() and C.GetCfg().assignmentPanel and C.GetCfg().assignmentPanel.preparation
  if view and view.tab == "personal" then X.QueueAssignmentPreviewRefresh(true) end
end

function AssignmentUI.PreparationAvailable(tab)
  local settings = X.GetDB()
  return settings and not settings.liteMode and not InCombatLockdown() and not X.PlayerSuspended()
    and (tab == "personal" or X.InGroup())
end

function AssignmentUI.DrawPreparation(view, rosterRefresh)
  local report = view.report
  local personal = view.tab == "personal"
  local lines = personal and report.personal or {}
  local attention, unknown = 0, 0
  local oldExpandedIndex = view.expandedIndex
  local expandedIndex, expandedEnd
  local labels = { attention = L["Needs Attention"], unknown = L["Unknown"], clear = L["Checks Complete"] }
  for _, member in ipairs(report.members) do
    if member.status == "attention" then attention = attention + 1 end
    if member.unknown or member.status == "unknown" then unknown = unknown + 1 end
    if view.tab == "players" then
      local status = labels[member.status] or labels.unknown
      if member.status == "attention" and member.unknown then status = status .. " · " .. labels.unknown end
      local guid = #member.details > 0 and member.guid or nil
      local expanded = guid and view.expanded == guid
      lines[#lines + 1] = { text = member.name .. " · " .. status, guid = guid,
        hint = guid and (expanded and L["Collapse details"] or L["Expand details"]) or nil }
      if expanded then
        expandedIndex = #lines
        for _, detail in ipairs(member.details) do lines[#lines + 1] = { text = detail, indented = true } end
        expandedEnd = #lines
      end
    end
  end
  if view.tab == "reagents" then
    for _, reagent in ipairs(report.reagents) do
      local text = reagent.carried and string.format(L["%d carried · %d needed"], reagent.carried, reagent.needed)
        or string.format(L["Carried quantity unknown · %d needed"], reagent.needed)
      if reagent.carried and reagent.carried < reagent.needed then
        text = text .. " · " .. string.format(L["Shortfall: %d"], reagent.needed - reagent.carried)
      end
      lines[#lines + 1] = { text = reagent.name, hint = text }
    end
  else
    if view.expanded and not expandedIndex then view.expanded = nil end
    -- Follow the same player's block if the current page showed it before an
    -- event. Paging manually through unrelated rows is kept where possible.
    if rosterRefresh and expandedIndex and oldExpandedIndex then
      local offset = (view.page - 1) * #view.rows + 1 - oldExpandedIndex
      if offset < #view.rows and offset <= (view.expandedEnd or oldExpandedIndex) - oldExpandedIndex
        and expandedIndex ~= oldExpandedIndex then
        view.page = math.ceil(math_min(expandedEnd, expandedIndex + math.max(0, offset)) / #view.rows)
      end
    end
    view.expandedIndex, view.expandedEnd = expandedIndex, expandedEnd
  end
  if #lines == 0 then
    lines[1] = { text = view.tab == "players" and L["No eligible players to check."]
      or (report.incomplete and L["Reagent needs could not be confirmed."]
        or L["No reagents required for the current checklist."]) }
  end
  view.summary:SetText(personal   and   L["Your character only"]
      or   string.format(L["%d Players · %d Need Attention · %d With Unknowns"], #report.members, attention, unknown))
  view.notice:SetText(personal   and   L["Soulwell availability cannot be checked."]
      or   report.incomplete   and   L["Some roster information could not be checked."]   or   "")
  local grouped = X.InGroup()
  view.players:SetShown(grouped)
  view.reagents:SetShown(grouped)
  view.back:SetShown(grouped)
  view.personalTab:ClearAllPoints()
  if grouped then view.personalTab:SetPoint("LEFT", view.reagents, "RIGHT", 8, 0)
  else view.personalTab:SetPoint("TOPLEFT", 16, -75) end
  for _, tab in ipairs({ "players", "reagents", "personal" }) do
    local button = tab == "personal" and view.personalTab or view[tab]
    if view.tab == tab then button:Disable() else button:Enable() end
  end
  local pages = math.max(1, math.ceil(#lines / #view.rows))
  view.page = math.max(1, math_min(view.page, pages))
  view.pageLabel:SetText(string.format(L["Page %d of %d"], view.page, pages))
  view.previous:SetShown(view.page > 1)
  view.next:SetShown(view.page < pages)
  local previousFocus, focusedRow
  if C.K.active and not C.K.edit then
    for _, row in ipairs(view.rows) do
      if C.K.current == row.navigation then
        focusedRow, previousFocus = row, row.line and row.line.guid
        break
      end
    end
  end
  local focus
  for index, row in ipairs(view.rows) do
    local line = lines[(view.page - 1) * #view.rows + index]
    if GameTooltip.IsOwned and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
    row.line = line
    row.heading:SetPoint("TOPLEFT", line and line.indented and 20 or 3, -3)
    row.heading:SetText(line   and   ((line.guid   and   (line.guid == view.expanded   and   "− "   or   "+ ")   or   "") .. line.text)   or   "")
    row.hint:SetText(line   and   line.hint   or   "")
    row.navigation.role = line and line.guid and "button" or "detail"
    row:SetShown(line ~= nil)
    if previousFocus and line and line.guid == previousFocus then focus = row.navigation end
  end
  if C.K.active and not C.K.edit then
    if focus then C.K.Focus(focus)
    elseif focusedRow then C.K.Focus(view.refresh.navigation)
    elseif not C.K.InScope(C.K.current) then C.K.Move(1) end
  end
end

function AssignmentUI.RefreshPreparation(view, rosterRefresh)
  if not view:IsVisible() then return end
  view.pendingRefresh = nil
  if not AssignmentUI.PreparationAvailable(view.tab) then view:Hide(); return end
  view.report = X.Measure("prepare", X.RaidPreparationSnapshot, view.tab == "personal")
  if not view.report then view:Hide(); return end
  AssignmentUI.DrawPreparation(view, rosterRefresh)
end

function X.CloseRaidPreparation(groupOnly)
  local view = C.GetCfg() and C.GetCfg().assignmentPanel and C.GetCfg().assignmentPanel.preparation
  if view and (not groupOnly or view.tab ~= "personal") then view:Hide() end
end

function X.MoveRaidPreparation(delta)
  local view = C.GetCfg() and C.GetCfg().assignmentPanel and C.GetCfg().assignmentPanel.preparation
  if not view or not view.report or not view:IsVisible() or not AssignmentUI.PreparationAvailable(view.tab) then return end
  view.page = view.page + delta
  AssignmentUI.DrawPreparation(view)
end

function AssignmentUI.BuildPreparation(panel)
  local view = AssignmentUI.CreatePanel(panel, "BuffRadarRaidPreparation", 574, 405, panel:GetFrameLevel() + 5)
  local function text(font, x, y, right)
    local label = view:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint("TOPLEFT", x, y)
    label:SetPoint("TOPRIGHT", -right, y)
    label:SetJustifyH("LEFT")
    return label
  end
  text("GameFontNormalLarge", 16, -14, 44):SetText(L["Raid Preparation"])
  AssignmentUI.CloseButton(view, function() view:Hide() end)
  view.summary = text("GameFontHighlightSmall", 16, -44, 210)
  view.refresh = C.MakeButton(view, L["Refresh Preparation"], 182, function() AssignmentUI.RefreshPreparation(view, true) end)
  view.refresh:SetPoint("TOPRIGHT", -16, -37)
  view.notice = text("GameFontHighlightSmall", 16, -104, 16)
  local function selectTab(tab)
    if not view.report or view.tab == tab or not view:IsVisible() or not AssignmentUI.PreparationAvailable(tab) then return end
    local personalChanged = (view.tab == "personal") ~= (tab == "personal")
    view.tab, view.page, view.expanded, view.expandedIndex, view.expandedEnd = tab, 1, nil, nil, nil
    if personalChanged then AssignmentUI.RefreshPreparation(view) else AssignmentUI.DrawPreparation(view) end
  end
  view.players = C.MakeButton(view, L["Players"], 102, function() selectTab("players") end)
  view.players:SetPoint("TOPLEFT", 16, -75)
  view.reagents = C.MakeButton(view, L["Reagents"], 102, function() selectTab("reagents") end)
  view.reagents:SetPoint("LEFT", view.players, "RIGHT", 8, 0)
  view.personalTab = C.MakeButton(view, L["Personal"], 120, function() selectTab("personal") end)
  view.rows = {}
  local function wheel(_, delta) X.MoveRaidPreparation(delta > 0 and -1 or 1) end
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", wheel)
  for index = 1, 6 do
    local row = CreateFrame("Button", nil, view)
    X.UIStyle.Register(row,"button")
    row:SetSize(542, 37)
    row:SetPoint("TOPLEFT", 16, -130 - (index - 1) * 38)
    row.heading = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.heading:SetPoint("TOPLEFT", 3, -3)
    row.heading:SetPoint("TOPRIGHT", -3, -3)
    row.heading:SetJustifyH("LEFT")
    row.hint = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.hint:SetPoint("TOPLEFT", 17, -21)
    row.hint:SetPoint("TOPRIGHT", -3, -21)
    row.hint:SetJustifyH("LEFT")
    row.hint:SetWordWrap(false)
    row:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
    row:SetScript("OnClick", function()
      local line = row.line
      if not line or not line.guid or not view:IsVisible() or not X.InGroup()
        or InCombatLockdown() or X.PlayerSuspended() then return end
      if view.expanded == line.guid then view.expanded = nil else view.expanded = line.guid end
      AssignmentUI.DrawPreparation(view)
    end)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", wheel)
    local function name() return row.line and row.line.text end
    local function description() return row.line and row.line.hint end
    C.K.Register(row, view, name, "detail", description)
    C.Tip(row, name, description)
    view.rows[index] = row
  end
  view.previous = C.MakeButton(view, L["Previous"], 110, function() X.MoveRaidPreparation(-1) end)
  view.previous:SetPoint("BOTTOMLEFT", 16, 12)
  view.next = C.MakeButton(view, L["Next"], 110, function() X.MoveRaidPreparation(1) end)
  view.next:SetPoint("LEFT", view.previous, "RIGHT", 8, 0)
  view.pageLabel = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  view.pageLabel:SetPoint("BOTTOM", 35, 18)
  view.back = C.MakeButton(view, L["Back"], 110, function() AssignmentUI.OpenCoverage(panel) end)
  view.back:SetPoint("BOTTOMRIGHT", -16, 12)
  view:HookScript("OnHide", function()
    view.pendingRefresh, view.report, view.expanded, view.expandedIndex, view.expandedEnd = nil, nil, nil, nil, nil
    for _, row in ipairs(view.rows) do row.line = nil end
    GameTooltip:Hide()
    if C.K.active and not C.K.edit and panel:IsVisible() then C.K.Move(1) end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarRaidPreparation") end
  return view
end

function X.OpenRaidPreparation(personal)
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  local tab = personal and "personal" or "players"
  if not CLASSIC_FEATURES or not AssignmentUI.PreparationAvailable(tab) then return end
  if not C.GetCfg() or not C.GetCfg().assignmentPanel or not C.GetCfg().assignmentPanel:IsVisible() then X.OpenAssignments() end
  local panel = C.GetCfg().assignmentPanel
  panel.picker:Hide()
  if panel.coverage then panel.coverage:Hide() end
  if panel.coordination then panel.coordination:Hide() end
  if panel.subgroup then panel.subgroup:Hide() end
  if panel.preview then panel.preview:Hide() end
  if panel.practice then panel.practice:Hide() end
  panel.preparation = panel.preparation or AssignmentUI.BuildPreparation(panel)
  local view = panel.preparation
  view.tab, view.page = tab, 1
  view.expanded, view.expandedIndex, view.expandedEnd = nil, nil, nil
  view:Show()
  AssignmentUI.RefreshPreparation(view)
end

function AssignmentUI.SameSubgroups(left, right)
  if not left or not right then return left == right end
  for group = 1, 8 do
    if left[group] ~= right[group] then return false end
  end
  return true
end

function AssignmentUI.DrawSubgroup(view)
  local option = view.options[view.index]
  local editable = option and X.InRaid()
  local changed = editable and not AssignmentUI.SameSubgroups(view.saved, view.draft)
  local report = view.report
  local rows = report and report.members or {}
  local notice = view.warning
  if not X.InRaid() then notice = L["Join a raid to set subgroup responsibilities."]
  elseif not option then notice = L["No known targeted buffs."]
  elseif not report or report.incomplete then notice = L["Some roster information could not be checked."]
  elseif #rows == 0 then notice = L["No raid members to preview."] end
  view.notice:SetText(notice   or   "")
  view.buff:SetText(option   and   option.name   or   L["No known targeted buffs."])
  local scope = not view.draft and L["All Groups"] or
    (next(view.draft) and L["Selected Groups"] or L["No Groups"])
  view.scope:SetText(editable   and   scope   or   "")
  for _, button in ipairs(view.editButtons) do
    if editable then button:Enable() else button:Disable() end
  end
  if editable and not changed and #view.options > 1 then view.buff:Enable() else view.buff:Disable() end
  if changed then view.apply:Enable() else view.apply:Disable() end
  for _, check in ipairs(view.groups) do check:Update() end
  local pageCount = math.max(1, math.ceil(#rows / #view.rows))
  view.page = math.max(1, math_min(view.page, pageCount))
  view.previous:SetShown(view.page > 1)
  view.next:SetShown(view.page < pageCount)
  local status = { eligible = L["Included"], excluded = L["Outside Selected Groups"], unknown = L["Unknown"] }
  for index, row in ipairs(view.rows) do
    local member = rows[(view.page - 1) * #view.rows + index]
    row.title:SetText(member   and   (AssignmentUI.CoverageGroupLabel(true, member.subgroup) .. " · " .. member.name .. " · " .. (status[member.status]   or   L["Unknown"]))   or   "")
    local detail = member and (member.fallback or member.detail)
    if member and member.group then detail = string.format(L["Group option: %s"], member.group) end
    local text = member and member.spell
    if detail and text then text = text .. " · " .. detail
    elseif detail then text = detail end
    row.detail:SetText(text   or   "")
    row:SetShown(member ~= nil)
  end
  if C.K.active and not C.K.edit and not C.K.InScope(C.K.current) then C.K.Move(1) end
end

function AssignmentUI.RefreshSubgroup(view)
  if not view:IsVisible() or InCombatLockdown() or X.PlayerSuspended() then return end
  local inRaid = X.InRaid()
  if view.inRaid and not inRaid then view:Hide(); return end
  view.inRaid = inRaid
  local old = view.options[view.index]
  view.options, view.index = X.SubgroupDutyOptions(), 1
  if old then
    for index, option in ipairs(view.options) do
      if option.key == old.key then view.index = index; break end
    end
  end
  local option = view.options[view.index]
  local key = inRaid and option and option.key
  local saved = key and X.GetSubgroupDuty(key)
  if key ~= view.key or not AssignmentUI.SameSubgroups(view.saved, saved) then
    view.warning = key and view.key == key and L["Subgroup responsibilities changed. Review the current selection and try again."] or nil
    view.key, view.saved, view.draft, view.page = key, saved, key and X.GetSubgroupDuty(key), 1
  end
  if key then view.report = X.PreviewSubgroupDuty(key, view.draft) else view.report = nil end
  AssignmentUI.DrawSubgroup(view)
end

function X.QueueSubgroupDutyRefresh(key)
  local panel = C.GetCfg() and C.GetCfg().assignmentPanel
  local view = panel and panel.subgroup
  if view and view:IsVisible() and view.key == key then AssignmentUI.RefreshSubgroup(view) end
end

function AssignmentUI.BuildSubgroup(panel)
  local view = AssignmentUI.CreatePanel(panel, "BuffRadarSubgroupResponsibilities", 574, 405, panel:GetFrameLevel() + 5)
  local title = view:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(title,"section",{font="title"})
  title:SetPoint("TOPLEFT", 16, -14)
  title:SetText(L["Subgroup Responsibilities"])
  local function close()
    local returnToCoverage = view.returnToCoverage
    view:Hide()
    if returnToCoverage then AssignmentUI.OpenCoverage(panel) end
  end
  AssignmentUI.CloseButton(view, close)
  view.notice = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  view.notice:SetPoint("TOPLEFT", 16, -113)
  view.notice:SetPoint("TOPRIGHT", -16, -113)
  view.notice:SetJustifyH("LEFT")
  view.notice:SetWordWrap(true)
  local hint = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("BOTTOMLEFT", 16, 40)
  hint:SetText(L["Session only. Changes apply after you select Apply."])
  view.scope = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  view.scope:SetPoint("BOTTOMRIGHT", -16, 40)
  view.scope:SetJustifyH("RIGHT")
  local function canEdit()
    return view:IsVisible() and view.key and X.InRaid() and not InCombatLockdown() and not X.PlayerSuspended()
  end
  local function choose(delta)
    if not canEdit() or not AssignmentUI.SameSubgroups(view.saved, view.draft) or #view.options < 2 then return end
    view.index = ((view.index - 1 + delta) % #view.options) + 1
    AssignmentUI.RefreshSubgroup(view)
  end
  view.buff = C.MakeButton(view, "", 300, function() choose(1) end)
  view.buff:SetPoint("TOPLEFT", 16, -41)
  C.K.Register(view.buff, view, L["Buff"], "choice", function() return view.buff:GetText() end, choose)
  view.refresh = C.MakeButton(view, L["Refresh Preview"], 180, function() AssignmentUI.RefreshSubgroup(view) end)
  view.refresh:SetPoint("TOPRIGHT", -16, -41)
  local function setDraft(draft)
    if not canEdit() then return end
    view.draft, view.warning, view.page = draft, nil, 1
    AssignmentUI.RefreshSubgroup(view)
  end
  view.all = C.MakeButton(view, L["All Groups"], 130, function() setDraft(nil) end)
  view.all:SetPoint("TOPLEFT", 16, -76)
  view.none = C.MakeButton(view, L["No Groups"], 130, function() setDraft({}) end)
  view.none:SetPoint("LEFT", view.all, "RIGHT", 8, 0)
  view.groups, view.editButtons = {}, { view.all, view.none }
  for group = 1, 8 do
    local check = C.MakeCheck(view, "", function() return not view.draft or view.draft[group] end, function(checked)
      if not canEdit() then return end
      if not view.draft then
        view.draft = {}
        for index = 1, 8 do view.draft[index] = true end
      end
      view.draft[group] = checked and true or nil
      setDraft(view.draft)
    end)
    check:SetSize(20, 24)
    check.label:SetText(tostring(group))
    check:SetHitRectInsets(0, -10, 0, 0)
    check.navigation.label = function() return string.format(L["Raid Group %d"], group) end
    check:SetPoint("TOPLEFT", 301 + (group - 1) * 32, -74)
    view.groups[group] = check
    view.editButtons[#view.editButtons + 1] = check
  end
  view.rows = {}
  local function move(delta)
    if not view:IsVisible() then return end
    view.page = view.page + delta
    AssignmentUI.DrawSubgroup(view)
  end
  local function wheel(_, delta) move(delta > 0 and -1 or 1) end
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", wheel)
  for index = 1, 5 do
    local row = CreateFrame("Button", nil, view)
    X.UIStyle.Register(row,"button")
    row:SetSize(542, 41)
    row:SetPoint("TOPLEFT", 16, -142 - (index - 1) * 42)
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.title:SetPoint("TOPLEFT", 3, 0)
    row.title:SetPoint("TOPRIGHT", -3, 0)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)
    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", 3, -15)
    row.detail:SetPoint("TOPRIGHT", -3, -15)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetMaxLines(2)
    local function heading() return row.title:GetText() end
    local function detail()
      local value = row.detail:GetText()
      if value and value ~= "" then return value end
    end
    C.Tip(row, heading, detail)
    C.K.Register(row, view, heading, "detail", detail)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", wheel)
    view.rows[index] = row
  end
  view.previous = C.MakeButton(view, L["Previous"], 108, function() move(-1) end)
  view.previous:SetPoint("BOTTOMLEFT", 16, 12)
  view.next = C.MakeButton(view, L["Next"], 108, function() move(1) end)
  view.next:SetPoint("LEFT", view.previous, "RIGHT", 8, 0)
  view.cancel = C.MakeButton(view, L["Cancel"], 110, close)
  view.cancel:SetPoint("BOTTOMRIGHT", -16, 12)
  view.apply = C.MakeButton(view, L["Apply"], 110, function()
    if not canEdit() then return end
    local key, draft = view.key, view.draft
    if not AssignmentUI.SameSubgroups(view.saved, X.GetSubgroupDuty(key)) then
      AssignmentUI.RefreshSubgroup(view)
      return
    end
    if X.SetSubgroupDuty(key, draft) then
      view.saved, view.draft = X.GetSubgroupDuty(key), X.GetSubgroupDuty(key)
      view.warning = nil
    end
    AssignmentUI.RefreshSubgroup(view)
  end)
  view.apply:SetPoint("RIGHT", view.cancel, "LEFT", -8, 0)
  view:HookScript("OnHide", function()
    view.pendingRefresh, view.options, view.index = nil, {}, 1
    view.key, view.draft, view.saved, view.report, view.warning = nil, nil, nil, nil, nil
    view.inRaid, view.returnToCoverage = nil, nil
    GameTooltip:Hide()
    if C.K.active and not C.K.edit and panel:IsVisible() then C.K.Move(1) end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarSubgroupResponsibilities") end
  return view
end

function AssignmentUI.OpenSubgroup(panel, fromCoverage)
  panel.picker:Hide()
  if panel.coordination then panel.coordination:Hide() end
  if panel.preview then panel.preview:Hide() end
  if panel.practice then panel.practice:Hide() end
  if panel.coverage then panel.coverage:Hide() end
  if panel.preparation then panel.preparation:Hide() end
  panel.subgroup = panel.subgroup or AssignmentUI.BuildSubgroup(panel)
  local view = panel.subgroup
  view:Hide()
  view.options, view.index, view.page = {}, 1, 1
  view.key, view.report, view.returnToCoverage = nil, nil, fromCoverage
  view:Show()
  AssignmentUI.RefreshSubgroup(view)
  if C.K.active and not C.K.edit then C.K.Move(1) end
end

function X.OpenSubgroupResponsibilities()
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  if not CLASSIC_FEATURES or X.PlayerSuspended() or InCombatLockdown() then return end
  X.OpenAssignments()
  AssignmentUI.OpenSubgroup(C.GetCfg().assignmentPanel)
end

function AssignmentUI.UpdateCoordination(view)
  local model, lines = view.model, {}
  local leader = model.active == true and model.leader == true
  if view.tab ~= "inbox" and view.tab ~= "peers" and not leader then view.tab, view.page = "inbox", 1 end
  local tab = view.tab
  local pending = model.pending
  local status = model.reason and L[model.reason]
    or (model.active and L["Caster Coordination is on for this group."] or L["Caster Coordination is off."])
  view.notice:SetText(status)
  view.participation:SetText(model.active   and   L["Opt Out"]   or   L["Opt In"])
  view.tabs.inbox:SetText(pending   and   L["Inbox"] .. " (1)"   or   L["Inbox"])
  if model.active or model.available then view.participation:Enable() else view.participation:Disable() end
  for key, button in pairs(view.tabs) do
    button:SetShown(key == "peers" or model.active == true and (key == "inbox" or leader))
    if key == tab then button:Disable() else button:Enable() end
  end
  view.request:SetShown(leader and tab == "reports")
  if model.canRequest then view.request:Enable() else view.request:Disable() end
  view.review:SetShown(leader and (tab == "reports" or tab == "draft") and model.reportRequest == true)
  view.publish:SetShown(leader and tab == "draft" and model.draft ~= nil)
  if model.canPublish then view.publish:Enable() else view.publish:Disable() end
  view.need:SetShown(leader and tab == "reports")
  view.needLabel:SetShown(leader and tab == "reports")
  view.add:SetShown(leader and tab == "reports")
  view.inbox:SetShown(tab == "inbox" and pending ~= nil)
  if pending and not pending.reviewed then view.inbox:Enable() else view.inbox:Disable() end
  view.accept:SetShown(tab == "inbox" and pending ~= nil)
  view.decline:SetShown(tab == "inbox" and pending ~= nil)
  if pending and pending.reviewed then view.accept:Enable() else view.accept:Disable() end

  if tab == "peers" then
    local labels = { verified=L["Verified"], awaiting=L["Awaiting verification reply"],
      retrying=L["Retrying verification"], unverified=L["Not verified / no response"], incompatible=L["Incompatible protocol"] }
    for _, peer in ipairs(view.peers.members) do
      lines[#lines + 1] = { title=peer.name, detail=labels[peer.status] }
    end
    if #lines == 0 then lines[1] = { title=L["No peers available for verification."] } end
    view.notice:SetText(L["Peer verification is separate from plan delivery and buff coverage."])
  elseif model.active and tab == "reports" then
    if model.reportRequest then
      for _, report in ipairs(model.reports or {}) do
        local keys = report.keys
        lines[#lines + 1] = { title = report.name, detail = keys and
          (#keys > 0 and table.concat(keys, ", ") or L["No learned buff capabilities have been reported."]) or L["No response"] }
      end
    else
      lines[1] = { title = L["No caster reports requested."] }
    end
  elseif model.active and tab == "draft" then
    for _, row in ipairs(model.draft or {}) do
      lines[#lines + 1] = { title = row.key, detail = row.before .. " → " .. row.after }
    end
    if #lines == 0 then
      lines[1] = { title = model.draft and L["No learned buff capabilities have been reported."] or L["No reviewed draft."] }
    end
  elseif model.active and tab == "delivery" then
    local delivery = { sent = L["Awaiting acknowledgement"], acknowledged = L["Acknowledged"],
      failed = L["Send failed"], localOnly = L["Assigned locally"] }
    for _, recipient in ipairs(model.sent or {}) do
      lines[#lines + 1] = { title = recipient.name, detail = delivery[recipient.status] }
    end
    if #lines == 0 then lines[1] = { title = L["No plan has been published."] } end
    view.notice:SetText(L["Delivery status is separate from buff coverage."])
  elseif model.active and tab == "inbox" then
    if pending then
      lines[1] = { title = string.format(L["Plan from %s"], pending.name) }
      for _, key in ipairs(pending.keys) do lines[#lines + 1] = { title = key } end
      if #pending.keys == 0 then lines[2] = { title = L["No assigned buffs"] } end
    else
      lines[1] = { title = L["No plan waiting for review."] }
    end
    if model.accepted then
      lines[#lines + 1] = { title = string.format(L["Your accepted duties: %s"], table.concat(model.accepted.keys, ", ")) }
    end
  end
  local pages = math.max(1, math.ceil(#lines / #view.rows))
  view.page = math.max(1, math_min(view.page, pages))
  view.previous:SetShown(view.page > 1)
  view.next:SetShown(view.page < pages)
  for index, row in ipairs(view.rows) do
    local line = lines[(view.page - 1) * #view.rows + index]
    local previousTitle, previousDetail = row.title:GetText(), row.detail:GetText()
    row.title:SetText(line   and   line.title   or   "")
    row.detail:SetText(line   and   line.detail   or   "")
    row:SetShown(line ~= nil)
    if line and C.K.active and not C.K.edit and C.K.current == row.navigation
      and (previousTitle ~= line.title or previousDetail ~= (line.detail or "")) then C.K.Focus(row.navigation) end
  end
  if C.K.active and not C.K.edit and not C.K.InScope(C.K.current) then C.K.Move(1) end
end

function AssignmentUI.RefreshCoordination(view)
  if not view:IsVisible() or InCombatLockdown() or X.PlayerSuspended() then return end
  local model = X.CoordinationSnapshot(view.tab == "peers")
  view.peers = X.SyncPeerSnapshot()
  local before = view.model
  if before and before.generation ~= model.generation then
    view.page = 1
    view.need:ClearFocus()
    view.need:SetText("")
  end
  view.model = model
  AssignmentUI.UpdateCoordination(view)
  local deadline = model.nextRefreshAt
  local peerDeadline = view.peers.nextRefreshAt
  if peerDeadline and (not deadline or peerDeadline < deadline) then deadline = peerDeadline end
  if view.deadline == deadline then return end
  view.deadline, view.refreshTicket = deadline, nil
  if deadline and C_Timer and C_Timer.After then
    local ticket = {}
    view.refreshTicket = ticket
    C_Timer.After(math.max(0.05, deadline - GetTime() + 0.05), function()
      if view.refreshTicket ~= ticket then return end
      view.deadline, view.refreshTicket = nil, nil
      AssignmentUI.RefreshCoordination(view)
    end)
  end
end

function X.QueueCoordinationRefresh()
  local panel = C.GetCfg() and C.GetCfg().assignmentPanel
  local view = panel and panel.coordination
  if view then AssignmentUI.RefreshCoordination(view) end
end

function AssignmentUI.BuildCoordination(panel)
  local view = AssignmentUI.CreatePanel(panel, "BuffRadarCasterCoordination", 574, 405, panel:GetFrameLevel() + 5)
  local title = view:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(title,"section",{font="title"})
  title:SetPoint("TOPLEFT", 16, -14)
  title:SetText(L["Caster Coordination"])
  AssignmentUI.CloseButton(view, function() view:Hide() end)
  view.notice = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  view.notice:SetPoint("TOPLEFT", 17, -44)
  view.notice:SetPoint("TOPRIGHT", -147, -44)
  view.notice:SetJustifyH("LEFT")
  view.notice:SetWordWrap(true)
  local function command(action, value, selected)
    if not view:IsVisible() or not view.model or InCombatLockdown() or X.PlayerSuspended() then return end
    if selected then view.tab, view.page = selected, 1 end
    X.Coordinate(action, value, view.model.token)
    AssignmentUI.RefreshCoordination(view)
  end
  view.participation = C.MakeButton(view, L["Opt In"], 124, function()
    if view.model then command(view.model.active and "off" or "on", nil, "reports") end
  end)
  view.participation:SetPoint("TOPRIGHT", -16, -39)
  view.tabs = {}
  local sections = { { "reports", L["Reports"] }, { "draft", L["Draft"] },
    { "delivery", L["Delivery"] }, { "inbox", L["Inbox"] }, { "peers", L["Peers"] } }
  for index, section in ipairs(sections) do
    local key = section[1]
    local tab = C.MakeButton(view, section[2], 102, function()
      view.tab, view.page = key, 1
      AssignmentUI.RefreshCoordination(view)
    end)
    tab:SetPoint("TOPLEFT", 16 + (index - 1) * 110, -77)
    view.tabs[key] = tab
  end
  local function move(delta)
    if not view.model then return end
    view.page = view.page + delta
    AssignmentUI.RefreshCoordination(view)
  end
  local function wheel(_, delta) move(delta > 0 and -1 or 1) end
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", wheel)
  view.rows = {}
  for index = 1, 5 do
    local row = CreateFrame("Button", nil, view)
    X.UIStyle.Register(row,"button")
    row:SetSize(542, 40)
    row:SetPoint("TOPLEFT", 16, -109 - (index - 1) * 42)
    row.title = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.title:SetPoint("TOPLEFT", 3, -2)
    row.title:SetPoint("TOPRIGHT", -3, -2)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)
    row.detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", 3, -19)
    row.detail:SetPoint("TOPRIGHT", -3, -19)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetWordWrap(false)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", wheel)
    local function heading() return row.title:GetText() end
    local function detail()
      local value = row.detail:GetText()
      if value and value ~= "" then return value end
    end
    C.Tip(row, heading, detail)
    C.K.Register(row, view, heading, "detail", detail)
    view.rows[index] = row
  end
  view.request = C.MakeButton(view, L["Request Reports"], 175, function() command("request") end)
  view.request:SetPoint("BOTTOMLEFT", 16, 13)
  view.review = C.MakeButton(view, L["Review Caster Plan"], 192, function() command("review", nil, "draft") end)
  view.review:SetPoint("BOTTOMRIGHT", -16, 13)
  view.publish = C.MakeButton(view, L["Publish Plan"], 157, function() command("publish", nil, "draft") end)
  view.publish:SetPoint("BOTTOMLEFT", 16, 13)
  view.inbox = C.MakeButton(view, L["Review Incoming Plan"], 200, function() command("inbox") end)
  view.inbox:SetPoint("BOTTOMLEFT", 16, 13)
  view.accept = C.MakeButton(view, L["Accept"], 114, function() command("accept") end)
  view.accept:SetPoint("BOTTOMRIGHT", -138, 13)
  view.decline = C.MakeButton(view, L["Decline"], 114, function() command("decline") end)
  view.decline:SetPoint("BOTTOMRIGHT", -16, 13)
  view.previous = C.MakeButton(view, L["Previous"], 114, function() move(-1) end)
  view.previous:SetPoint("BOTTOMLEFT", 16, 42)
  view.next = C.MakeButton(view, L["Next"], 114, function() move(1) end)
  view.next:SetPoint("LEFT", view.previous, "RIGHT", 6, 0)
  view.needLabel = view:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  view.needLabel:SetPoint("BOTTOMLEFT", 260, 65)
  view.needLabel:SetText(L["Buff Key"])
  view.need = X.PanelWidget("EditBox", nil, view, "InputBoxTemplate")
  view.need:SetSize(122, 20)
  view.need:SetPoint("BOTTOMLEFT", 265, 42)
  view.need:SetAutoFocus(false)
  view.need:SetMaxLetters(30)
  local function add()
    local key = (view.need:GetText() or ""):match("^%s*(.-)%s*$")
    if key ~= "" then command("need", key) end
    view.need:ClearFocus()
    view.need:SetText("")
  end
  view.need:SetScript("OnEnterPressed", add)
  view.need:SetScript("OnEscapePressed", function(box) box:SetText(""); box:ClearFocus() end)
  C.K.RegisterEdit(view.need, view, L["Buff Key"])
  view.add = C.MakeButton(view, L["Add Needed Buff"], 164, add)
  view.add:SetPoint("BOTTOMRIGHT", -16, 41)
  view:HookScript("OnHide", function()
    view.need:ClearFocus()
    view.need:SetText("")
    view.model, view.deadline, view.refreshTicket = nil, nil, nil
    if C.K.active and not C.K.edit and panel:IsVisible() then C.K.Move(1) end
  end)
  if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarCasterCoordination") end
  return view
end

-- Turn the coverage report into a draft plan (1.27.0): joins the planning
-- session if needed, asks for fresh reports, and opens the review. Nothing is
-- published or cast without further clicks.
function X.GenerateCoordinationPlan()
  if not CLASSIC_FEATURES then Print(L["Caster Coordination is available in WoW: Forever."]) return end
  if InCombatLockdown() or X.PlayerSuspended() then return end
  local state = X.CoordinationSnapshot and X.CoordinationSnapshot(true) or {}
  if state.reason and not state.available then Print(L[state.reason] or state.reason) return end
  if not state.active then X.Coordinate("on") end
  X.Coordinate("request")
  X.Coordinate("review")
  X.OpenCoordination()
end

function X.OpenCoordination(tab)
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  if not CLASSIC_FEATURES or X.PlayerSuspended() or InCombatLockdown() then return end
  X.OpenAssignments()
  local panel = C.GetCfg().assignmentPanel
  panel.picker:Hide()
  if panel.subgroup then panel.subgroup:Hide() end
  if panel.preview then panel.preview:Hide() end
  if panel.coverage then panel.coverage:Hide() end
  if panel.preparation then panel.preparation:Hide() end
  if panel.practice then panel.practice:Hide() end
  panel.coordination = panel.coordination or AssignmentUI.BuildCoordination(panel)
  local view = panel.coordination
  view.tab, view.page = tab == "peers" and "peers" or "reports", 1
  view:Show()
  AssignmentUI.RefreshCoordination(view)
  if view.model and view.model.pending then
    view.tab = "inbox"
    AssignmentUI.UpdateCoordination(view)
  end
  if C.K.active and not C.K.edit then C.K.Move(1) end
end

function AssignmentUI.Build()
  local panel = AssignmentUI.CreatePanel(C.GetCfg(), "BuffRadarAssignments", 574, 405, C.GetCfg():GetFrameLevel() + 8)
  panel.searchTab = "buffs"
  panel.searchOpen = function() X.OpenAssignments() end
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  X.UIStyle.Register(title,"section",{font="title"})
  title:SetPoint("TOPLEFT", 15, -14)
  title:SetPoint("TOPRIGHT", -241, -14)
  title:SetJustifyH("LEFT")
  title:SetText(L["Class & Role Assignments"])
  panel.closeButton = AssignmentUI.CloseButton(panel, function() panel:Hide() end)
  panel.enabled = C.MakeCheck(panel, L["Use Class & Role Assignments"], X.AssignmentEnabled, function(value)
    if InCombatLockdown() or X.PlayerSuspended() then return end
    X.SetAssignmentEnabled(value)
    Refresh()
  end)
  panel.enabled:SetPoint("TOPLEFT", 11, -39)
  panel.previewButton = C.MakeButton(panel, L["Preview Current Group"], 220, function() AssignmentUI.OpenPreview(panel) end)
  panel.previewButton:SetPoint("TOPRIGHT", -16, -39)
  local practice = C.MakeButton(panel, L["Practice Mode"], 145, X.OpenPractice)
  practice:SetPoint("BOTTOMLEFT", 15, 11)
  local undo = C.MakeButton(panel, L["Undo Last Change"], 202, X.RunBlockerUndo)
  undo:SetPoint("BOTTOMRIGHT", -15, 11)
  panel.coverageButton = C.MakeButton(panel, L["Raid Coverage"], 172, function() AssignmentUI.OpenCoverage(panel) end)
  panel.coverageButton:SetPoint("LEFT", practice, "RIGHT", 12, 0)
  panel.coordinationButton = C.MakeButton(panel, L["Caster Coordination"], 190, X.OpenCoordination)
  panel.coordinationButton:SetPoint("TOPRIGHT", -45, -9)
  local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", 15, -67)
  hint:SetPoint("TOPRIGHT", -15, -67)
  hint:SetJustifyH("LEFT")
  hint:SetText(L["World applies to nearby players and unknown roles. A role or World rule takes priority over All Roles. Only enabled buffs are offered."])
  panel.cells = {}
  for column, slot in ipairs(X.ASSIGNMENT_SLOTS) do
    local heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    X.UIStyle.Register(heading,"section",{font="body"})
    heading:SetPoint("TOP", panel, "TOPLEFT", 166 + (column - 1) * 87, -110)
    heading:SetText(AssignmentUI.labels[slot])
  end
  local classNames = _G.LOCALIZED_CLASS_NAMES_MALE
  for index, class in ipairs(X.BLESSING_CLASS_ORDER) do
    local y = -130 - (index - 1) * 27
    local label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", 15, y - 4)
    label:SetWidth(107)
    label:SetJustifyH("LEFT")
    label:SetText(classNames   and   classNames[class]   or   class)
    panel.cells[class] = {}
    for column, slot in ipairs(X.ASSIGNMENT_SLOTS) do
      local button = C.MakeButton(panel, "", 82, function()
        AssignmentUI.OpenPicker(panel, class, slot)
      end)
      button:SetPoint("TOPLEFT", 125 + (column - 1) * 87, y)
      local function labelText() return AssignmentUI.CellLabel(class, slot) end
      local function valueText() return button.assignmentText end
      C.K.Register(button, panel, labelText, "button", valueText)
      C.Tip(button, labelText, valueText)
      panel.cells[class][slot] = button
    end
  end
  panel.picker = AssignmentUI.BuildPicker(panel)
  panel:HookScript("OnHide", function()
    panel.picker:Hide()
    if panel.practice then panel.practice:Hide() end
    if panel.preview then panel.preview:Hide() end
    if panel.coverage then panel.coverage:Hide() end
    if panel.preparation then panel.preparation:Hide() end
    if panel.coordination then panel.coordination:Hide() end
    if panel.subgroup then panel.subgroup:Hide() end
    C.GetCfg().searchToggle:Show()
    GameTooltip:Hide()
  end)
  panel.picker:HookScript("OnHide", function(picker)
    local blockers = picker.blockers
    picker.blockers, picker.action, picker.draft = nil, nil, nil
    if blockers and blockers.review then blockers.review:Hide() end
    panel.closeButton:Show()
    GameTooltip:Hide()
    if C.K.active and not C.K.edit then
      local cell = panel.cells[picker.class] and panel.cells[picker.class][picker.slot]
      if not blockers and cell and C.K.InScope(cell.navigation) then C.K.Focus(cell.navigation)
      elseif blockers and blockers:IsVisible() then C.K.Move(1) end
    end
  end)
  if UISpecialFrames then
    table.insert(UISpecialFrames, "BuffRadarAssignments")
  end
  return panel
end

function X.OpenAssignments(preview)
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  if not CLASSIC_FEATURES or X.PlayerSuspended() or InCombatLockdown() then return end
  C.OpenConfig(true)
  C.SelectTab("buffs")
  C.GetCfg().assignmentPanel = C.GetCfg().assignmentPanel or AssignmentUI.Build()
  C.GetCfg().searchToggle:Hide()
  C.GetCfg().assignmentPanel:Show()
  AssignmentUI.Update()
  if preview then
    if C.GetCfg().assignmentPanel.practice then C.GetCfg().assignmentPanel.practice:Hide() end
    AssignmentUI.OpenPreview(C.GetCfg().assignmentPanel)
  end
end

function X.OpenRaidCoverage()
  if X.DiagnosticsPaused and X.DiagnosticsPaused() then return end
  if not CLASSIC_FEATURES or X.PlayerSuspended() or InCombatLockdown() then return end
  X.OpenAssignments()
  AssignmentUI.OpenCoverage(C.GetCfg().assignmentPanel)
end

do
  function X.RefreshAutoThemePriority()
    local panel = C.GetCfg() and C.GetCfg().themePriorityPanel
    if not panel or not panel:IsVisible() then return end
    local order = X.AutoThemePriority()
    for index, entry in ipairs(order) do
      local row = panel.rows[index]
      row.palette, row.name = entry[2], X.THEMES[entry[2]].label
      row.label:SetText(string.format("%d. %s", index, row.name))
      if index > 1 then row.up:Enable() else row.up:Disable() end
      if index < #order then row.down:Enable() else row.down:Disable() end
    end
    local status = X.AutoThemeStatus()
    if status ~= panel.status:GetText() then
      panel.status:SetText(status)
      if C.K.active and C.K.current == panel.statusRow.navigation then C.K.Focus(C.K.current) end
    end
  end

  local function BuildAutoThemePriority()
    local panel = AssignmentUI.CreatePanel(C.GetCfg(), "BuffRadarAutoThemePriority", 540, 405, C.GetCfg():GetFrameLevel() + 8)
    panel.searchTab = "look"
    panel.searchOpen = function() X.OpenAutoThemePriority() end
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    X.UIStyle.Register(title,"section",{font="title"})
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText(L["Auto Theme Priority"])
    local help = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 18, -42)
    help:SetText(L["Auto uses the first loaded addon in this list."])
    panel.statusRow = CreateFrame("Button", nil, panel)
    X.UIStyle.Register(panel.statusRow,"button")
    panel.statusRow:SetPoint("TOPLEFT", 18, -62)
    panel.statusRow:SetPoint("TOPRIGHT", -18, -62)
    panel.statusRow:SetHeight(22)
    panel.statusRow:EnableMouse(false)
    panel.status = panel.statusRow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.status:SetAllPoints(panel.statusRow)
    panel.status:SetJustifyH("LEFT")
    C.K.Register(panel.statusRow, panel, L["Auto Theme Priority"], "detail",
      function() return panel.status:GetText() end)
    panel.rows = {}
    local function canEdit()
      return panel:IsVisible() and not InCombatLockdown() and not X.PlayerSuspended()
    end
    for index = 1, #X.AUTO_THEME_ADDONS do
      local row = {}
      row.label = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      row.label:SetPoint("TOPLEFT", 18, -100 - (index - 1) * 25)
      local function move(offset)
        if not canEdit() or not X.MoveAutoThemePriority(row.palette, offset) then return end
        X.RefreshAutoThemePriority()
        if C.K.active then
          local destination = panel.rows[index + offset]
          local button = offset < 0 and destination.up or destination.down
          if not button:IsEnabled() then button = offset < 0 and destination.down or destination.up end
          C.K.Focus(button.navigation)
        end
      end
      row.up = C.MakeButton(panel, L["Move Up"], 108, function() move(-1) end)
      row.up:SetPoint("TOPRIGHT", -134, -97 - (index - 1) * 25)
      row.up.navigation.label = function() return string.format(L["Move %s Up"], row.name) end
      row.down = C.MakeButton(panel, L["Move Down"], 108, function() move(1) end)
      row.down:SetPoint("TOPRIGHT", -18, -97 - (index - 1) * 25)
      row.down.navigation.label = function() return string.format(L["Move %s Down"], row.name) end
      panel.rows[index] = row
    end
    panel.resetButton = C.MakeButton(panel, L["Reset Order"], 155, function()
      if canEdit() then
        X.ResetAutoThemePriority()
        X.RefreshAutoThemePriority()
      end
    end)
    panel.resetButton:SetPoint("BOTTOMLEFT", 18, 14)
    panel.closeButton = C.MakeButton(panel, L["Close"], 108, function() panel:Hide() end)
    panel.closeButton:SetPoint("BOTTOMRIGHT", -18, 14)
    panel:HookScript("OnHide", function()
      if not C.GetCfg():IsVisible() or C.GetCfg().curTab ~= "look" then return end
      C.GetCfg().searchToggle:Show()
      if C.K.active and C.K.InScope(C.GetCfg().themePriorityBtn.navigation) then C.K.Focus(C.GetCfg().themePriorityBtn.navigation) end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarAutoThemePriority") end
    return panel
  end

  function X.OpenAutoThemePriority()
    if X.PlayerSuspended() or InCombatLockdown() then return end
    C.OpenConfig(true)
    C.SelectTab("look")
    C.GetCfg().themePriorityPanel = C.GetCfg().themePriorityPanel or BuildAutoThemePriority()
    C.GetCfg().searchToggle:Hide()
    C.GetCfg().themePriorityPanel:Show()
    X.RefreshAutoThemePriority()
    if C.K.active then C.K.Move(1) end
  end
end

do
  function X.RefreshThemePreview()
    local panel = C.GetCfg() and C.GetCfg().themePreviewPanel
    if not panel or not panel:IsVisible() then return end
    local state = X.ThemePreviewState(panel.owner)
    if not state then panel:Hide(); return end
    panel.choice:SetText(state.id == X.AUTO_THEME_ID and L["Auto"] or state.label)
    panel.status:SetText(state.id == X.AUTO_THEME_ID and (state.addon
      and string.format(L["Selected: %s (%s)"], state.label, state.addon)
      or L["No supported UI addon is loaded. Using Midnight."]) or state.label)
    panel.sample:SetBackdropColor(state.bg[1], state.bg[2], state.bg[3], 1)
    panel.sample:SetBackdropBorderColor(state.border[1], state.border[2], state.border[3], 1)
    if C.K.active and C.K.current == panel.choice.navigation then C.K.Focus(C.K.current) end
  end

  local function BuildThemePreview()
    local panel = AssignmentUI.CreatePanel(C.GetCfg(), "BuffRadarThemePreview", 540, 300, C.GetCfg():GetFrameLevel() + 9)
    panel.searchTab, panel.searchOpen = "look", function() X.OpenThemePreview() end
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    X.UIStyle.Register(title,"section",{font="title"})
    title:SetPoint("TOPLEFT", 18, -14)
    title:SetText(L["Theme Preview"])
    local help = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", 18, -44)
    help:SetPoint("TOPRIGHT", -18, -44)
    help:SetJustifyH("LEFT")
    help:SetText(L["Preview changes the window. Settings stay unchanged until Apply."])
    local function move(delta)
      local state = X.ThemePreviewState(panel.owner)
      if not state then panel:Hide(); return end
      local order, selected = X.ThemeOrder(), 1
      order[#order + 1] = "custom"
      for index, name in ipairs(order) do if name == state.id then selected = index end end
      X.PreviewTheme(panel.owner, order[(selected - 1 + delta) % #order + 1])
      X.RefreshThemePreview()
    end
    panel.previous = C.MakeButton(panel, L["Previous theme"], 122, function() move(-1) end)
    panel.previous:SetPoint("TOPLEFT", 18, -85)
    panel.next = C.MakeButton(panel, L["Next theme"], 122, function() move(1) end)
    panel.next:SetPoint("TOPRIGHT", -18, -85)
    panel.choice = CreateFrame("Button", nil, panel)
    X.UIStyle.Register(panel.choice,"button")
    panel.choice:SetPoint("TOPLEFT", 150, -85)
    panel.choice:SetSize(240, 22)
    local choiceLabel = panel.choice:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    choiceLabel:SetAllPoints(panel.choice)
    panel.choice.SetText = function(_, value) choiceLabel:SetText(value) end
    panel.choice.GetText = function() return choiceLabel:GetText() end
    C.K.Register(panel.choice, panel, L["Theme"], "choice", function() return panel.choice:GetText() end, move)
    panel.choice:SetScript("OnClick", function() move(1) end)
    panel.statusRow = CreateFrame("Button", nil, panel)
    X.UIStyle.Register(panel.statusRow,"button")
    panel.statusRow:SetPoint("TOPLEFT", 18, -119)
    panel.statusRow:SetSize(504, 24)
    panel.status = panel.statusRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.status:SetAllPoints(panel.statusRow)
    panel.status:SetJustifyH("LEFT")
    C.K.Register(panel.statusRow, panel, L["Theme Preview"], "detail", function() return panel.status:GetText() end)
    panel.sample = X.PanelWidget("Frame", nil, panel, BackdropTemplateMixin and "BackdropTemplate" or nil)
    panel.sample:SetSize(504, 76)
    panel.sample:SetPoint("TOPLEFT", 18, -151)
    X.UIStyle.Apply(panel.sample,"panel",{native=false})  -- the sample swatch shows the previewed theme color, not the settings skin
    local sample = panel.sample:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    sample:SetPoint("TOPLEFT", 14, -12)
    sample:SetText(addonName .. "\n" .. L["Missing buff"])
    panel.apply = C.MakeButton(panel, L["Apply"], 108, function()
      X.ApplyThemePreview(panel.owner)
      panel:Hide()
    end)
    panel.apply:SetPoint("BOTTOMRIGHT", -138, 18)
    panel.cancel = C.MakeButton(panel, L["Cancel"], 108, function() panel:Hide() end)
    panel.cancel:SetPoint("BOTTOMRIGHT", -18, 18)
    AssignmentUI.CloseButton(panel, function() panel:Hide() end)
    panel:HookScript("OnHide", function()
      X.CancelThemePreview(panel.owner)
      panel.owner = nil
      if C.GetCfg():IsVisible() and C.GetCfg().curTab == "look" then
        C.GetCfg().searchToggle:Show()
        if C.K.active then C.K.Focus(C.GetCfg().themeBtn.navigation) end
      end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarThemePreview") end
    return panel
  end

  function X.OpenThemePreview()
    if InCombatLockdown() or X.PlayerSuspended() or X.Settings.SaveState() == "future" then return end
    local picker = ColorPickerFrame
    if picker and picker.buffRadarColorOwner then picker.buffRadarColorOwner.finish(true); picker:Hide() end
    C.OpenConfig(true)
    C.SelectTab("look")
    C.GetCfg().themePreviewPanel = C.GetCfg().themePreviewPanel or BuildThemePreview()
    local panel = C.GetCfg().themePreviewPanel
    panel.owner = X.BeginThemePreview()
    if not panel.owner then return end
    C.GetCfg().searchToggle:Hide()
    panel:Show()
    X.RefreshThemePreview()
    if C.K.active then C.K.Move(1) end
  end
end

-- Fixed launchers share the real panels and diagnostics. Search never runs code.
function X.ActionState(id)
  local action = type(id) == "string" and C.Actions.byID[id]
  local reason
  if not action then reason = L["Unknown action."]
  elseif not X.supported then reason = L["BuffRadar requires the Forever package on Interface 16001. Casting is disabled."]
  elseif not X.GetDB() then reason = L["Settings not loaded yet."]
  elseif X.PlayerSuspended() then reason = L["Unavailable while dead or disconnected."]
  elseif InCombatLockdown() then reason = L["Can't do that during combat."]
  elseif X.SimpleMode and X.SimpleMode() then
    reason = L["Simple Mode hides advanced raid, assignment and diagnostic controls."]
  elseif C.diagnosticActions[action.id] and X.PerformanceMode and X.PerformanceMode() then
    reason = L["Diagnostics are paused in Performance Mode."]
  elseif action.writable and X.Settings.SaveState() == "future" then
    reason = L["Unavailable with settings from a newer addon version."]
  elseif action.id == "preparation" and not AssignmentUI.PreparationAvailable("players") then
    reason = X.GetDB().liteMode and L["Raid Preparation is paused in Lite mode."]
      or L["Join a party or raid to use Raid Preparation."]
  end
  return { available = reason == nil, reason = reason, id = action and action.id }
end

function C.Actions.OpenWhy()
  C.OpenConfig(true)
  C.SelectTab(C.GetCfg().curTab or "look")
  local panel = C.GetCfg().actionWhyPanel
  if not panel then
    panel = AssignmentUI.CreatePanel(C.GetCfg(), "BuffRadarWhyAction", 510, 200, C.GetCfg():GetFrameLevel() + 10)
    C.GetCfg().actionWhyPanel = panel
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    X.UIStyle.Register(title,"section",{font="title"})
    title:SetPoint("TOPLEFT", 18, -16)
    title:SetText(L["Why This Buff?"])
    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 18, -49)
    hint:SetWidth(474)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(true)
    hint:SetText(L["Enter a player name. The explanation is printed locally in chat."])
    panel.name = X.PanelWidget("EditBox", nil, panel, "InputBoxTemplate")
    panel.name:SetSize(300, 22)
    panel.name:SetPoint("TOPLEFT", 22, -92)
    panel.name:SetAutoFocus(false)
    panel.name:SetMaxLetters(80)
    local function explain()
      if not X.ActionState("why").available then return end
      local name = panel.name:GetText()
      if type(name) ~= "string" or #name > 80 then return end
      name = name:match("^%s*(.-)%s*$")
      if name == "" or name:find("[%c|]") then
        Print(L["Enter a player name without control characters or formatting."])
        return
      end
      X.Why(name)
      panel.name:ClearFocus()
    end
    panel.name:SetScript("OnEnterPressed", explain)
    panel.name:SetScript("OnEscapePressed", function() panel:Hide() end)
    C.K.RegisterEdit(panel.name, panel, L["Player name"])
    panel.explain = C.MakeButton(panel, L["Explain"], 150, explain)
    panel.explain:SetPoint("BOTTOMLEFT", 18, 20)
    panel.cancel = C.MakeButton(panel, L["Cancel"], 150, function() panel:Hide() end)
    panel.cancel:SetPoint("BOTTOMRIGHT", -18, 20)
    AssignmentUI.CloseButton(panel, function() panel:Hide() end)
    panel:HookScript("OnHide", function()
      panel.name:ClearFocus()
      panel.name:SetText("")
      if C.K.active and C.GetCfg():IsVisible() then C.K.Move(1) end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffRadarWhyAction") end
  end
  panel:Show()
end

function C.Actions.Profiles()
  C.OpenConfig(true)
  C.SelectTab("data")
  if not C.Actions.keyboard then C.GetCfg().profileBox:SetFocus() end
end

function C.Actions.Add(id, category, label, command, writable, run)
  local entry = { kind = "action", id = id, category = category, label = label, command = command,
    writable = writable, run = run, keys = C.SearchKey(label .. " " .. command), order = 100000 + #C.Actions.definitions }
  C.Actions.definitions[#C.Actions.definitions + 1] = entry
  C.Actions.byID[id] = entry
end
C.Actions.Add("why", "Inspect", L["Why This Buff?"], "/br why <name|me|self>", false, C.Actions.OpenWhy)
C.Actions.Add("preparation", "Inspect", L["Raid Preparation"], "/br prep", false, function() X.OpenRaidPreparation(false) end)
C.Actions.Add("coverage", "Inspect", L["Raid Coverage"], "/br coverage", false, function() X.OpenRaidCoverage() end)
C.Actions.Add("preview", "Inspect", L["Assignment Preview"], "/br buffassign preview", true, function() X.OpenAssignments(true) end)
C.Actions.Add("peers", "Inspect", L["Peer Status"], "/br coordinate panel", false, function() X.OpenCoordination("peers") end)
C.Actions.Add("assignments", "Manage", L["Class & Role Assignments"], "/br buffassign", true, function() X.OpenAssignments() end)
C.Actions.Add("subgroups", "Manage", L["Subgroup Responsibilities"], "/br subgroup panel", true, function() X.OpenSubgroupResponsibilities() end)
C.Actions.Add("profiles", "Manage", L["Profiles"], "/br profile", true, C.Actions.Profiles)
C.Actions.Add("recent", "Manage", L["Recent Changes"], "/br prefs", true, function() X.Daily.Recent() end)
C.Actions.Add("themes", "Manage", L["Theme Preview"], "/br theme preview", true, function() X.OpenThemePreview() end)
C.Actions.Add("nearby", "Troubleshoot", L["Nearby Diagnostics"], "/br nearby", false, function() X.OpenNearbyDiagnostics() end)
C.Actions.Add("firstcast", "Troubleshoot", L["First Cast Guide"], "/br firstcast", false, function() X.Support.Open() end)
C.Actions.Add("support", "Troubleshoot", L["Copy Support Report"], "/br support", false, function() X.Support.ShowReport() end)
C.Actions.Add("selftest", "Troubleshoot", L["Self-Test"], "/br selftest", false, function() X.SelfTest() end)

function X.RunAction(id)
  local state = X.ActionState(id)
  if not state.available then
    if C.GetCfg() and C.GetCfg().searchFooter:IsShown() then C.UpdateSearch() end
    Print(state.reason)
    return false
  end
  local keyboard, narrate = C.K.active, C.K.narrate
  C.K.Stop(true)
  if C.GetCfg() then C.CloseSearch() end
  C.Actions.keyboard = keyboard
  local ok = pcall(C.Actions.byID[id].run)
  C.Actions.keyboard = nil
  if not ok then
    Print(L["Action could not be opened."])
    if keyboard and C.GetCfg() and C.GetCfg():IsVisible() then C.K.Start(narrate) end
    return false
  end
  -- Standalone dialogs own their input. Only restore settings navigation when
  -- the destination is an actual settings panel, not a separate report window.
  if keyboard and C.GetCfg() and C.GetCfg():IsVisible() and (C.K.Modal() or id == "profiles" or id == "selftest") then
    C.K.Start(narrate)
    if id == "profiles" then C.K.Focus(C.GetCfg().profileBox.navigation) end
  end
  return true
end


function AssignmentUI.BuildReadinessSettings(panel)
  local r = { checks = {}, rules = {} }
  local I, D = X.Intel, X.Debuffs
  local function label(text, x, y, font)
    local fs = panel:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    return fs
  end
  local function section(text, x, y) return label(L[text], x, y, "GameFontNormal") end
  local function field(text, x, y, width, length, numeric, commit)
    local box = X.PanelWidget("EditBox", nil, panel, "InputBoxTemplate")
    box:SetSize(width, 20)
    box:SetPoint("TOPLEFT", x, y)
    box:SetAutoFocus(false)
    box:SetMaxLetters(length)
    if numeric then box:SetNumeric(true) end
    box:SetScript("OnEnterPressed", function(self)
      if commit then commit(self:GetText()) end
      self:ClearFocus()
      if commit then r.Update() end
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); r.Update() end)
    C.K.RegisterEdit(box, panel, L[text])
    C.RegisterSearch(box, panel, L[text])
    C.Tip(box, L[text], commit   and   L["Press Enter to save."]   or   nil)
    return box
  end
  local function check(key, text, x, y, tip)
    local cb = C.MakeCheck(panel, L[text], function() return db[key] end, function(value)
      X.SetPreference(key, value)
      C.RefreshConfig()
    end)
    cb.preferenceKey = key
    cb:SetPoint("TOPLEFT", x, y)
    C.WrapCheckLabel(cb)
    cb.label.maxWidth = x >= 299 and 224 or 250
    cb.label:SetWidth(cb.label.maxWidth)
    cb:FitLabel()
    if tip then C.Tip(cb, L[text], L[tip]) end
    r.checks[#r.checks + 1] = cb
  end

  section("Buff intelligence", 14, -10)
  label(L["Forecast seconds (0 = off)"], 15, -45)
  r.forecast = field("Forecast seconds (0 = off)", 214, -40, 50, 3, true,
    function(input) I.SetForecast(tonumber(input)) end)
  check("smartPriority", "Smart buff priority", 10, -68,
    "Promote buffs for tanks, healers, recovery and your instance rules without changing eligibility.")
  label(L["Priority buff key for this instance"], 15, -104)
  r.instance = field("Priority buff key for this instance", 18, -122, 152, 32, false)
  local instance = C.MakeButton(panel, L["Apply here"], 98, function()
    local key = r.instance:GetText():match("^%s*(.-)%s*$")
    I.SetInstancePriority(I.InstanceID(), key == "" and "clear" or key)
    r.instance:ClearFocus()
    r.Update()
  end)
  instance:SetPoint("TOPLEFT", 174, -121)
  C.Tip(instance, L["Apply here"], L["Use a key from /br buffs. Clear the field to remove the rule."])

  section("Performance & alerts", 303, -10)
  check("scanThrottle", "Adaptive scan throttle", 299, -35,
    "Back off the non-critical UI sweep at rest or with high latency. Event refreshes stay responsive.")
  check("liteMode", "Lite mode", 299, -63,
    "Pause the checklist, forecasts, debuffs and optional aura watches without changing their settings.")
  check("simpleMode", "Simple Mode", 299, -91,
    "Simple Mode hides advanced raid, assignment and diagnostic controls.")
  check("performanceMode", "Performance Mode", 299, -119,
    "Performance Mode pauses restock previews and complex diagnostics.")
  check("statusMinimap", "Status on the minimap", 299, -147)
  check("visualAlerts", "Quiet visual alerts", 299, -175,
    "Briefly highlight the window or minimap without sound. Respects Reduced Motion.")
  check("gamepadAlert", "Controller rumble alert", 299, -203,
    "Briefly rumble and light up your controller when a new player needs your buff. Only while you use a controller, never in combat.")

  section("Encounter debuffs", 14, -164)
  check("debuffWatch", "Show watched debuffs", 10, -184,
    "Track up to eight harmful spell IDs on you or your focus, when the client exposes them.")
  label(L["Spell ID"], 16, -252)
  label(L["Watch unit"], 111, -252)
  label(L["Encounter ID (optional)"], 252, -252)
  r.spell = field("Spell ID", 18, -270, 78, 7, true)
  r.boss = field("Encounter ID (optional)", 254, -270, 121, 7, true)
  r.unit = "player"
  r.unitButton = C.MakeButton(panel, L["Player"], 123, function()
    r.unit = r.unit == "player" and "focus" or "player"
    r.unitButton:SetText(L[r.unit == "player" and "Player" or "Focus"])
  end)
  r.unitButton:SetPoint("TOPLEFT", 111, -269)
  r.unitButton.navigation.label = L["Watch unit"]
  r.unitButton.navigation.value = function() return r.unitButton:GetText() end
  local add = C.MakeButton(panel, L["Save watch"], 151, function()
    local boss = r.boss:GetText()
    if D.SetRule(tonumber(r.spell:GetText()), r.unit, boss == "" and 0 or tonumber(boss)) then
      r.spell:SetText("")
      r.boss:SetText("")
      C.RefreshConfig()
    end
  end)
  add:SetPoint("TOPLEFT", 402, -269)
  r.noRules = label(L["No debuffs are being tracked."], 15, -308)
  for i = 1, X.Settings.MaxDebuffRules do
    local x, y = 16 + ((i - 1) % 2) * 278, -309 - math_floor((i - 1) / 2) * 26
    local row = { text = label("", x, y) }
    row.text:SetWidth(186)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row.remove = C.MakeButton(panel, L["Remove"], 79, function()
      local rule = db.debuffRules[i]
      if rule then D.Remove(rule.spellID, rule.unit); C.RefreshConfig() end
    end)
    row.remove:SetPoint("TOPLEFT", x + 188, y + 3)
    row.remove.navigation.value = function() return row.full end
    C.Tip(row.remove, L["Remove"], function() return row.full end)
    r.rules[i] = row
  end

  if CLASSIC_FEATURES then
    label(L["Consumable aura ID (0 = off)"], 15, -424)
    r.aura = field("Consumable aura ID (0 = off)", 232, -420, 80, 7, true,
      function(input) X.Readiness.SetAura(tonumber(input)) end)
    local personal = C.MakeButton(panel, L["Open personal checks"], 214, function() X.RaidPreparationCommand("personal") end)
    personal:SetPoint("TOPLEFT", 339, -420)
  end
  r.memory = C.MakeButton(panel, L["Memory usage"], 152, I.MemoryReport)
  r.memory:SetPoint("TOPLEFT", 14, -444)
  local status = C.MakeButton(panel, L["Copy buff status"], 152, function() C.K.Stop(); X.ext.status("export") end)
  status:SetPoint("LEFT", r.memory, "RIGHT", 10, 0)
  r.feedback = C.MakeButton(panel, L["Feedback"], 152, function() C.K.Stop(); X.ShowFeedback() end)
  r.feedback:SetPoint("LEFT", status, "RIGHT", 10, 0)
  r.firstCast = C.MakeButton(panel, L["First cast guide"], 234, function() C.K.Stop(); X.Support.Open() end)
  r.firstCast:SetPoint("TOPLEFT", 14, -474)
  r.support = C.MakeButton(panel, L["Copy Support Report"], 234, function() C.K.Stop(); X.Support.ShowReport() end)
  r.support:SetPoint("LEFT", r.firstCast, "RIGHT", 10, 0)

  function r.Update()
    for _, cb in ipairs(r.checks) do cb:Update() end
    if not r.forecast:HasFocus() then r.forecast:SetText(tostring(db.forecastSeconds)) end
    if r.aura and not r.aura:HasFocus() then r.aura:SetText(tostring(db.readinessAura)) end
    if not r.instance:HasFocus() then
      local id = I.InstanceID()
      r.instance:SetText(id   and   db.instancePriority[id]   or   "")
    end
    r.noRules:SetShown(#db.debuffRules == 0)
    for i, row in ipairs(r.rules) do
      local rule = db.debuffRules[i]
      row.full = rule and D.RuleLabel(rule)
      row.text:SetText(row.full   or   "")
      row.remove:SetShown(rule ~= nil)
    end
  end
  return r
end


X.AssignmentUI = AssignmentUI
