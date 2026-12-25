-- BuffRadar: addon-owned settings rows, sections and native scrolling.
-- Copyright (C) 2026 Malikor. GPLv3 or later.
local _, ns = ...
local X = ns.X
local S = {}
X.SettingsLayout = S
local Owner = {}; Owner.__index = Owner
local pageOrder = {"look","alerts","buffs","behavior","data","readiness"}
local definitions = {
  look={{"theme","Theme & Color"},{"size","Size & Spacing"},{"layout","Window Layout"},{"parts","Show on window"},{"visibility","Visibility"},{"positions","Positions & Tools"}},
  alerts={{"new","New Name Alert"},{"drops","Buff Drops"},{"sounds","Other Alert Sounds"},{"chat","Chat Reminders"},{"keys","Casting Shortcuts"},{"counter","Cast Counter"}},
  buffs={{"known","Known Buffs"},{"self","Self & Order"},{"rebuff","Rebuff Timing"},{"ranks","Spell Ranks"},{"duties","Class & Group Duties"}},
  behavior={{"pause","Where To Pause"},{"watches","Optional Watches"},{"scan","Scan Options"},{"casting","Casting & Order"},{"coordination","Group Coordination"}},
  data={{"ignored","Ignored Players"},{"stats","Casts by spell (all-time)"},{"profiles","Settings Profiles"},{"share","Share & Restore"},{"presets","Activity Presets"}},
  readiness={{"forecast","Forecast & Priority"},{"debuffs","Encounter Debuffs"},{"personal","Personal Checklist"},{"performance","Performance Modes"},{"status","Status & Alerts"},{"support","Diagnostics & Support"}},
}
local fields = {
  theme={"swatch","slider","themeBtn","themePriorityBtn","saveThemeBtn"},
  size={"scaleDrop","cfgScaleDrop","gapSlider","iconSlider"},
  layout={"growCheck","twoColCheck","minimalCheck","gridCheck","displayBtn","textSlider","lockCheck","snapCheck",
    "specScaleCheck","tagSymbolsCheck","motionCheck"},
  parts={"titleCheck","part_count","part_tabs","stripCheck","findCheck","borderCheck","compactCheck","part_icons",
    "part_marks","part_rowboxes","part_next","part_counter","part_tip","part_buttons","partsSimpleBtn","partsAllBtn"},
  visibility={"pillCheck","minimapCheck","fadeSlider","autoHideCheck","roleFilterBtn"},
  positions={"charPointCheck","panelPointCheck","dailyBtn","wizardBtn"},
  new={"soundCheck","soundBtn","muteInstCheck","soundOfferCheck"}, drops={"watchCheck","fallCheck"}, chat={"petChatCheck"}, counter={"counterCheck"},
  self={"selfCheck","contextBuffBtn","contextModeBtn"},rebuff={"rebuffDefault"},ranks={"rankButton"},duties={"blessingButton","assignmentButton","thornsOutdoors"},
  pause={"groupCheck","cityCheck","townCheck","bgCheck","taxiCheck"},
  watches={"consCheck","petsCheck","auraCheck","worldCheck","drinkCheck","weaponCheck","deathCheck","wipeCheck"},
  scan={"throttleCheck","fastAuraCheck","pullFlashCheck","rangeWatchCheck","assumeRangeCheck"},
  casting={"groupCastCheck","gcSlider","sortBtn","modClickCheck","clickThroughCheck","castMethodBtn","clickRegBtn",
    "manaSlider","pvpCheck"},
  coordination={"syncCheck","requestsCheck","digestCheck","queueCheck","buddyCheck","readyPostCheck","enterCheck"},
  profiles={"profileBox"},
}
local labelSections = {
  ["Reset look"]="size",["Reset panel positions"]="positions",["Test"]="new",
  ["Set keybind"]="keys",["Create macro"]="keys",["Reset counts"]="counter",
  ["Reset buff order"]="self",["Clear ignore list"]="ignored",["Reset stats"]="stats",
  ["Save"]="profiles",["Load"]="profiles",["Delete"]="profiles",["Share BR2"]="share",["Import"]="share",
  ["Raid"]="presets",["Dungeon"]="presets",["Solo"]="presets",
}
-- Everyday settings only. Advanced keeps the exact same widgets and values.
local simpleFields={"themeBtn","swatch","slider","scaleDrop","cfgScaleDrop","textSlider","motionCheck",
  "lockCheck","compactCheck","titleCheck","minimapCheck","autoHideCheck","wizardBtn"}
local information = {
  ["Drag either bottom corner to scale the window. Width: /br width <180-400>."]={"look","size"},
  ["Cast next buff works with a keyboard or controller and does not fire in combat."]={"alerts","keys"},
  ["Your own buff order: /br prio"]={"buffs","self"},
  ["Whole seconds, 0 to 3600. Press Enter to save, Esc to cancel."]={"buffs","rebuff"},
  ["role = tanks & leaders · distance = nearest · need = most missing · urgent = soonest to expire"]={"behavior","casting"},
  ["Save window, alert and buff preferences to load here or with /br profile."]={"data","profiles"},
  ["Presets set window and behavior only (buff toggles are kept):"]={"data","presets"},
}
local function Safe()
  return not InCombatLockdown() and not X.combatLatch and not X.PlayerSuspended()
end
local function Number(value,fallback)
  if X.Readable(value) and type(value)=="number" and value==value and value>-100000 and value<100000 then return value end
  return fallback
end
local function Text(value)
  if type(value)=="function" then local ok,result=pcall(value);value=ok and result or nil end
  return X.Readable(value) and type(value)=="string" and value or ""
end
local function Height(font,width)
  font:SetWidth(width)
  return math.max(14,Number(font:GetStringHeight(),14))
end
function S.PreparePage(panel)
  panel.settingsLabels={}
  local create=panel.CreateFontString
  panel.CreateFontString=function(self,...)
    local font=create(self,...);self.settingsLabels[#self.settingsLabels+1]=font;return font
  end
end
function Owner:UpdatePointer(state)
  if not Safe()then self.pending=true;return end
  for _,row in ipairs(state.rows)do
    local enabled=self.cfg.curTab==row.page and row.frame:IsShown() and row.top
      and row.top>=state.offset and row.top+(row.focusHeight or row.height or 40)<=state.offset+state.viewportHeight
    for _,widget in ipairs(row.widgets)do widget:EnableMouse(not not enabled)end
    local outline=self.cfg.navOutline
    if outline.settingsRow==row then outline:SetShown(not not enabled)end
  end
end
function Owner.UpdateSelection(self,state,requested,previous)
  local valid,inferred
  for _,section in ipairs(state.sections)do
    if not self.simpleMode or section.basicVisible then
      if section.id==state.selectedSection then valid=true end
      if section.top<=state.offset+12 then inferred=section.id end
    end
  end
  if requested~=nil then state.selectedSection=requested
  elseif state.offset~=previous or not valid then state.selectedSection=inferred end
  for _,section in ipairs(state.sections)do
    X.UIStyle.Register(section.button,"navigation",{selected=section.id==state.selectedSection})
  end
end
function Owner:SetOffset(page,value,requested)
  local state=self.pages[page]
  if not state or not Safe() then self.pending=true;return false end
  if requested~=nil then
    local valid
    for _,section in ipairs(state.sections)do if section.id==requested then valid=true;break end end
    if not valid then return false end
  end
  value=math.max(0,math.min(math.max(0,state.height-state.viewportHeight),Number(value,0)))
  local previous=state.offset
  state.settingOffset=true
  local ok=pcall(state.viewport.SetVerticalScroll,state.viewport,value)
  state.settingOffset=nil
  if not ok then state.offset=previous;self.pending=true;return false end
  state.offset=value
  if not state.settingSlider then state.settingSlider=true;state.slider:SetValue(value);state.settingSlider=nil end
  self:UpdateSelection(state,requested,previous)
  self:UpdatePointer(state)
  return true
end
function Owner:Reveal(widget)
  local row=self.rows[widget]
  if not row then return false end
  local state=self.pages[row.page]
  if self.cfg.curTab~=row.page or not row.frame:IsShown() then return false end
  local bottom=row.top+math.min(row.height,row.focusHeight or row.height)
  local offset=state.offset
  if row.top<offset then offset=row.top
  elseif bottom>offset+state.viewportHeight then offset=bottom-state.viewportHeight end
  return self:SetOffset(row.page,offset)
end
function Owner:Jump(page,id)
  if not Safe() then return false end
  local state=self.pages[page]
  if not state then return false end
  for _,section in ipairs(state.sections)do if section.id==id then
    if self.simpleMode and not section.basicVisible then return false end
    if self.cfg.curTab~=page then self.options.select(page) end
    return self:SetOffset(page,section.top,id)
  end end
  return false
end
function Owner:ReconcilePage()
  local page=self.cfg.curTab
  for key,state in pairs(self.pages)do
    local active=key==page
    -- A page is owned by its viewport AND its original content frame.
    -- Repair both after a deferred selection or native scroll visibility change.
    state.viewport:SetShown(active)
    state.content:SetShown(active)
    state.slider:SetShown(active and state.height>state.viewportHeight)
  end
end
function Owner:Select()
  if not Safe() then self.pending=true;return false end
  return self:Reflow()
end
function Owner:FitCheck(row)
  local widget=row.widget
  if not Safe() then self.pending=true;return end
  -- Checkbox sits immediately before its label. Extend only through
  -- that label, never through a neighbor's rebuff field or helper text.
  widget:SetHitRectInsets(0,-math.max(0,(row.labelRight or 36)-36),0,-math.max(0,(row.labelHeight or 24)-24))
end
function Owner:Add(page,section,entry,options)
  options=options or {}
  local widget=entry.widget
  if self.rows[widget] then return self.rows[widget] end
  local state=self.pages[page]
  local frame=CreateFrame("Frame",nil,state.content)
  frame:SetWidth(self.contentWidth)
  local row={frame=frame,widget=widget,primary=options.primary or widget,widgets=options.widgets or {widget},
    entry=entry,page=page,section=section,kind=options.kind or entry.role,caption=options.caption}
  state.rows[#state.rows+1]=row
  if row.kind~="text" then
    -- Reuse native settings chrome; outlines convey grouping without
    -- competing with the existing, brighter selected/focused border.
    X.UIStyle.Register(frame,"row",{native=true,alpha=.97,border=true})
  end
  for _,member in ipairs(row.widgets)do self.rows[member]=row end
  if options.kind~="cell" then
    widget:SetParent(frame)
    row.label=options.caption or widget.label or frame:CreateFontString(nil,"OVERLAY","GameFontNormal")
    row.label:SetJustifyH("LEFT");row.label:SetWordWrap(true)
  else row.primary:SetParent(frame) end
  row.help=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  row.help:SetTextColor(.88,.88,.88)
  row.help:SetJustifyH("LEFT");row.help:SetWordWrap(true)
  if entry.role=="slider" then
    row.value=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    row.value:SetTextColor(1,0.82,0)  -- slider values in gold, like the native window
    row.value:SetJustifyH("LEFT")
  end
  if row.kind=="buff" then
    row.rebuff=row.widgets[2];row.rebuff:SetParent(frame)
    row.rebuffLabel=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    row.rebuffLabel:SetTextColor(1,0.82,0)
    row.rebuffLabel:SetText(X.L["Rebuff (s)"])
  end
  if row.kind=="check" or row.kind=="buff" then widget.FitLabel=function()self:FitCheck(row)end end
  return row
end
function Owner:AddText(page,section,font)
  if not font then return end
  self.keep[font]=true
  local row=self:Add(page,section,{widget=font,role="text",label=""},{kind="text",caption=font})
  row.widgets={};self.rows[font]=nil
  return row
end
function Owner:Reflow()
  if not Safe() then self.pending=true;return false end
  self.pending=nil
  self:ReconcilePage()
  local simple=X.GetDB().simpleMode==true
  local modeChanged=self.simpleMode~=nil and self.simpleMode~=simple
  self.simpleMode=simple
  local function visible(row)
    return row.primary:IsShown() and (not simple or (row.page=="look" and self.simpleWidgets[row.widget]))
  end
  for key,state in pairs(self.pages)do
    local y=12
    for _,section in ipairs(state.sections)do
      section.top=y
      local hasRows=false
      for _,row in ipairs(state.rows)do if row.section==section.id and visible(row)then hasRows=true;break end end
      section.basicVisible=hasRows
      section.heading:ClearAllPoints();section.heading:SetPoint("TOPLEFT",state.content,"TOPLEFT",12,-y)
      section.heading:SetWidth(self.contentWidth-24);section.heading:SetShown(not simple or hasRows)
      if not simple or hasRows then y=y+30 end
      for _,row in ipairs(state.rows)do if row.section==section.id then
        local shown=visible(row)
        row.frame:SetShown(shown)
        if shown then
          row.top=y;row.frame:ClearAllPoints();row.frame:SetPoint("TOPLEFT",state.content,"TOPLEFT",0,-y)
          local body=24
          if row.kind=="cell" then
            row.primary:ClearAllPoints();row.primary:SetPoint("TOPLEFT",row.frame,"TOPLEFT",12,-8)
            row.primary:SetWidth(self.contentWidth-24)
          elseif row.kind=="text" then
            row.label:ClearAllPoints();row.label:SetPoint("TOPLEFT",row.frame,"TOPLEFT",12,-8)
            body=Height(row.label,self.contentWidth-24)
          else
            local check=row.kind=="check" or row.kind=="buff"
            local labelX=check and 48 or 12
            local labelWidth=check and (row.kind=="buff" and 254 or self.contentWidth-60) or 216
            row.label:ClearAllPoints();row.label:SetPoint("TOPLEFT",row.frame,"TOPLEFT",labelX,-8)
            if not row.caption and not row.widget.label then row.label:SetText(Text(row.entry.label))end
            row.labelHeight=Height(row.label,labelWidth)
            row.labelRight=labelX+labelWidth
            body=math.max(body,row.labelHeight)
            row.widget:ClearAllPoints();row.widget:SetPoint("TOPLEFT",row.frame,"TOPLEFT",check and 12 or 244,-8)
            if check then
              row.widget:SetSize(24,24)
            elseif row.widget==self.cfg.swatch then row.widget:SetSize(20,20)
            elseif row.entry.role=="slider" then row.widget:SetWidth(218)
            elseif row.widget==self.cfg.scaleDrop or row.widget==self.cfg.cfgScaleDrop then
              row.widget:SetWidth(math.max(230,Number(row.widget:GetWidth(),230)))
            elseif row.entry.role=="edit" then row.widget:SetWidth(math.min(218,Number(row.widget:GetWidth(),120)))
            else row.widget:SetWidth(218)end
            if row.entry.role=="button"then
              local caption=row.widget:GetFontString()
              if caption then
                caption:SetWordWrap(true)
                local height=math.max(22,Height(caption,198)+8)
                row.widget:SetHeight(height);body=math.max(body,height)
              end
            end
            if row.rebuff then
              row.rebuff:ClearAllPoints();row.rebuff:SetPoint("TOPLEFT",row.frame,"TOPLEFT",414,-8)
              row.rebuff:SetWidth(70)
              row.rebuffLabel:ClearAllPoints();row.rebuffLabel:SetPoint("TOPLEFT",row.frame,"TOPLEFT",318,-11)
              row.rebuffLabel:SetShown(row.rebuff:IsShown())
            end
            if row.value then
              -- Value is next to its slider, inside the same setting card.
              row.value:SetText(Text(row.entry.value));row.value:ClearAllPoints()
              row.value:SetPoint("TOPLEFT",row.frame,"TOPLEFT",470,-11);row.value:SetWidth(66)
              body=math.max(body,38)
            end
          end
          row.focusHeight=body+16
          -- Keep detailed prose on its existing tooltip; the list only repeats
          -- the commit instruction needed to operate an edit field.
          local help=simple and Text(row.widget.settingsHelp)
            or (row.entry.role=="edit" and Text(row.widget.settingsHelp)==X.L["Press Enter to save."]
              and X.L["Press Enter to save."] or "")
          row.help:SetText(help);row.help:SetShown(help~="")
          if help~=""then
            local helpX=(row.kind=="check" or row.kind=="buff") and 48 or 12
            row.help:ClearAllPoints();row.help:SetPoint("TOPLEFT",row.frame,"TOPLEFT",helpX,-body-14)
            row.helpHeight=Height(row.help,self.contentWidth-helpX-12)
            body=body+row.helpHeight+10
          end
          row.height=math.max(40,body+16)
          if row.height<=state.viewportHeight then row.focusHeight=row.height end
          row.frame:SetHeight(row.height)
          if row.kind=="check" or row.kind=="buff" then self:FitCheck(row)end
          y=y+row.height+6
        end
      end end
      if not simple or hasRows then y=y+14 end
    end
    state.height=math.min(20000,y)
    state.content:SetSize(self.contentWidth,state.height)
    state.viewportHeight=math.max(100,Number(state.viewport:GetHeight(),self.viewportHeight))
    state.slider:SetMinMaxValues(0,math.max(0,state.height-state.viewportHeight))
    if self.cfg.curTab==key and state.viewport.UpdateScrollChildRect then
      -- Native scroll bounds are computed from the child dimensions; refresh
      -- after showing the page and before restoring a bounded offset.
      local ok=pcall(state.viewport.UpdateScrollChildRect,state.viewport)
      if not ok then self.pending=true end
    end
    self:SetOffset(key,(modeChanged and key==self.cfg.curTab) and 0 or state.offset)
    state.slider:SetShown(self.cfg.curTab==key and state.height>state.viewportHeight)
  end
  self:PositionNavigation()
  return true
end
function Owner:PositionNavigation()
  local y=48
  for _,key in ipairs(pageOrder)do
    local button=self.cfg.tabBtns[key]
    button:ClearAllPoints();button:SetPoint("TOPLEFT",self.cfg,"TOPLEFT",12,-y);button:SetSize(152,28)
    y=y+32
    for _,section in ipairs(self.pages[key].sections)do
      local show=key==self.cfg.curTab and (not self.simpleMode or section.basicVisible)
      section.button:SetShown(show)
      if show then
        section.button:ClearAllPoints();section.button:SetPoint("TOPLEFT",self.cfg,"TOPLEFT",26,-y)
        local height=section.caption and math.max(24,Height(section.caption,122)+8)or 24
        section.button:SetSize(138,height);y=y+height+2
      end
    end
  end
end
function S.Attach(cfg,options)
  if not Safe()then return nil,true end
  local self=setmetatable({cfg=cfg,options=options,pages={},rows={},sectionButtons={},keep={},
    contentWidth=548,viewportHeight=564,simpleWidgets={}},Owner)
  for _,name in ipairs(simpleFields)do if cfg[name]then self.simpleWidgets[cfg[name]]=true end end
  -- Probe the documented intrinsic interface before changing any existing page.
  -- A missing host capability leaves the original settings layout intact.
  local viewports={}
  for _,key in ipairs(pageOrder)do
    local viewport=CreateFrame("ScrollFrame",nil,cfg)
    local probe=CreateFrame("Frame",nil,viewport)
    local ok=type(viewport.SetScrollChild)=="function" and type(viewport.SetVerticalScroll)=="function"
      and type(viewport.SetClipsChildren)=="function"
    if ok then ok=pcall(function()
      viewport:SetClipsChildren(true);viewport:SetScrollChild(probe);viewport:SetVerticalScroll(0)
    end)end
    viewport:Hide();probe:Hide()
    if not ok then for _,created in pairs(viewports)do created:Hide()end;return nil,false end
    viewports[key]=viewport
  end
  local panelKeys={}
  for _,key in ipairs(pageOrder)do
    local panel=cfg.panels[key];panelKeys[panel]=key
    local viewport=viewports[key]
    viewport:SetPoint("TOPLEFT",cfg,"TOPLEFT",184,-86);viewport:SetPoint("BOTTOMRIGHT",cfg,"BOTTOMRIGHT",-28,42)
    viewport:SetSize(self.contentWidth,self.viewportHeight)
    viewport:SetClipsChildren(true);viewport:EnableMouseWheel(true)
    panel:ClearAllPoints();panel:SetParent(viewport);panel:SetPoint("TOPLEFT",viewport,"TOPLEFT",0,0)
    viewport:SetScrollChild(panel)
    local slider=CreateFrame("Slider",nil,cfg)
    slider:SetOrientation("VERTICAL");slider:SetWidth(16)
    slider:SetPoint("TOPLEFT",viewport,"TOPRIGHT",6,0);slider:SetPoint("BOTTOMLEFT",viewport,"BOTTOMRIGHT",6,0)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8");slider:SetValueStep(24)
    X.UIStyle.Register(slider,"slider")
    local state={viewport=viewport,content=panel,slider=slider,offset=0,height=1,viewportHeight=self.viewportHeight,sections={},rows={}}
    self.pages[key]=state;self.sectionButtons[key]={}
    viewport:SetScript("OnMouseWheel",function(_,delta)self:SetOffset(key,state.offset-delta*48)end)
    viewport:SetScript("OnVerticalScroll",function(_,value)
      if state.settingOffset then return end
      if not Safe()then self.pending=true;return end
      local previous=state.offset
      state.offset=Number(value,state.offset)
      self:UpdateSelection(state,nil,previous)
      state.settingSlider=true;state.slider:SetValue(state.offset);state.settingSlider=nil
      self:UpdatePointer(state)
    end)
    slider:SetScript("OnValueChanged",function(_,value)if not state.settingSlider then self:SetOffset(key,value)end end)
    for index,definition in ipairs(definitions[key])do
      local section={id=definition[1],title=X.L[definition[2]],top=0}
      section.heading=panel:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
      section.heading:SetTextColor(1,1,1)  -- white section headings, like the native Mouse heading
      self.keep[section.heading]=true
      section.heading:SetText(section.title)
      section.button=X.PanelWidget("Button",nil,cfg,"UIPanelButtonTemplate")
      section.button:SetText(section.title)
      local caption=section.button:GetFontString()
      if caption then
        caption:SetWidth(122);caption:SetWordWrap(true);section.caption=caption
      end
      section.button:SetScript("OnClick",function()self:Jump(key,section.id)end)
      X.UIStyle.Register(section.button,"navigation")
      local entry=options.register(section.button,cfg,section.title,"tab")
      entry.key=key..":"..section.id
      entry.order=cfg.tabBtns[key].navigation.order+index/100
      self.sectionButtons[key][section.id]=section.button
      state.sections[#state.sections+1]=section
    end
  end
  local widgetSections={}
  for section,names in pairs(fields)do for _,name in ipairs(names)do if cfg[name]then widgetSections[cfg[name]]=section end end end
  for _,button in pairs(cfg.soundBtns or {})do widgetSections[button]="sounds"end
  local r=cfg.readiness
  if r then
    for _,name in ipairs({"forecast","instance"})do widgetSections[r[name]]="forecast"end
    for _,name in ipairs({"spell","boss","unitButton"})do widgetSections[r[name]]="debuffs"end
    if r.aura then widgetSections[r.aura]="personal"end
    for _,name in ipairs({"memory","feedback","firstCast","support"})do widgetSections[r[name]]="support"end
    for _,check in ipairs(r.checks)do
      local key=check.preferenceKey
      widgetSections[check]=key=="smartPriority"and"forecast"or key=="debuffWatch"and"debuffs"
        or (key=="statusMinimap"or key=="visualAlerts"or key=="gamepadAlert")and"status"or"performance"
    end
    for _,rule in ipairs(r.rules)do self.keep[rule.text]=true;self:Add("readiness","debuffs",rule.remove.navigation,{caption=rule.text})end
  end
  for _,check in ipairs(cfg.buffChecks)do self:Add("buffs","known",check.navigation,{kind="buff",widgets={check,check.rebuffBox}})end
  for _,cell in ipairs(cfg.ignoreCells)do
    for _,entry in ipairs(cfg.navControls)do if entry.panel==cfg.panels.data and entry.widget:GetParent()==cell then
      self:Add("data","ignored",entry,{kind="cell",primary=cell});break
    end end
  end
  local translated={}
  for label,section in pairs(labelSections)do translated[X.L[label]]=section end
  for _,entry in ipairs(cfg.navControls)do
    local page=panelKeys[entry.panel]
    if page and not self.rows[entry.widget]then
      local section=widgetSections[entry.widget]or translated[Text(entry.label)]or definitions[page][1][1]
      if page=="readiness"and not widgetSections[entry.widget]then
        local label=Text(entry.label)
        section=label==X.L["Apply here"]and"forecast"or label==X.L["Save watch"]and"debuffs"
          or label==X.L["Open personal checks"]and"personal"or"support"
      end
      self:Add(page,section,entry)
    end
  end
  self:AddText("alerts","keys",cfg.keyText);self:AddText("alerts","keys",cfg.keyText2)
  self:AddText("buffs","known",cfg.noBuffs)
  self:AddText("buffs","known",cfg.customListText)
  if r then self:AddText("readiness","debuffs",r.noRules)end
  self:AddText("data","ignored",cfg.ignoreText);self:AddText("data","stats",cfg.statsText);self:AddText("data","profiles",cfg.profileText)
  for key,destination in pairs(information)do
    for _,font in ipairs(cfg.panels[destination[1]].settingsLabels or {})do
      if font:GetText()==X.L[key]then self:AddText(destination[1],destination[2],font);break end
    end
  end
  for _,panel in pairs(cfg.panels)do for _,font in ipairs(panel.settingsLabels or {})do
    if not self.keep[font]then font:Hide()end
  end end
  -- The existing page title remains the content header; search controls retain their callbacks.
  cfg.pageTitle:ClearAllPoints();cfg.pageTitle:SetPoint("TOPLEFT",cfg,"TOPLEFT",184,-42)
  self:Select(cfg.curTab or"look")
  return self,false
end
