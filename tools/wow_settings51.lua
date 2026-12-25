-- Real addon modules in a fake native-scroll host; this does not prove game rendering.
return function(step,fresh,_,_,forever)
  local pages={'look','alerts','buffs','behavior','data','readiness'}
  local function New(locale,saved,measureCaptions)
    local f=fresh(saved or {},true,function(c)
      if locale then c.GetLocale=function()return locale end end
      local create=c.CreateFrame
      c.CreateFrame=function(...)
        local frame=create(...);local hit=frame.SetHitRectInsets
        frame.SetHitRectInsets=function(self,...)self.settingsTestInsets={...};return hit(self,...)end
        if measureCaptions and frame.kind=='Button'then
          local caption
          frame.GetFontString=function(self)
            if not caption then
              caption=self:CreateFontString()
              caption.GetText=function()return self:GetText()end
              -- Declared approximate 12pt metrics; no native font-shaping claim.
              caption.GetStringWidth=function()return #self:GetText():gsub('[\128-\191]','')*6 end
              caption.GetStringHeight=function(fs)return math.ceil(fs:GetStringWidth()/(fs.width or 10000))*14 end
              local wrap=caption.SetWordWrap
              caption.SetWordWrap=function(fs,value)fs.settingsTestWrap=value;return wrap(fs,value)end
            end
            return caption
          end
        end
        return frame
      end
    end)
    f.X.OpenConfig(true);return f,f.client.BuffRadarConfig
  end
  local function onscreen(layout,widget)
    local row=assert(layout.rows[widget],'original control has no layout row')
    local state=assert(layout.pages[row.page])
    assert(state.offset>=0 and state.offset<=math.max(0,state.height-state.viewportHeight),'scroll escaped finite bounds')
    assert(state.viewport.verticalScroll==state.offset,'native viewport did not receive scroll offset')
    assert(row.top>=state.offset and row.top+math.min(row.height,row.focusHeight or row.height)<=state.offset+state.viewportHeight,'focused row remains offscreen')
  end
  local function focused(cfg,widget)
    local row=cfg.settingsLayout and cfg.settingsLayout.rows[widget]
    local point=cfg.navOutline.points and cfg.navOutline.points[1]
    local target=point and point[2]
    local label=widget.navigation and widget.navigation.label
    label=type(label)=='function'and label()or label
    return (target==widget or row and target==row.frame) and type(label)=='string' and cfg.navStatus:GetText():find(label,1,true)~=nil
  end
  local function focus(cfg,widget)
    for _=1,#cfg.navControls+2 do
      if focused(cfg,widget) then return end
      cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PADDDOWN')
    end
    error('controller cannot reach original control; page='..tostring(cfg.curTab)..' target visible='..tostring(widget:IsVisible())..' status='..cfg.navStatus:GetText())
  end
  step('WoW settings: six canonical pages have clipped finite native scrolling and section routes',function()
    local f,cfg=New();local X=f.X;local layout=assert(cfg.settingsLayout,'WoW-style layout missing')
    assert(X.SettingsLayout and cfg.size[1]==776 and cfg.size[2]==700,'layout changed canonical shell')
    local before=X.Export()
    for _,page in ipairs(pages)do
      cfg.tabBtns[page]:Click();X.RefreshConfig()
      local state=assert(layout.pages[page]);assert(cfg.curTab==page and state.content==cfg.panels[page])
      assert(state.viewport.scrollChild==state.content and state.viewport.clipsChildren,'native scrolling/clipping was not configured')
      assert(#state.sections>0 and #state.rows>0 and state.height>0 and state.height<20000)
      assert(state.viewportHeight>0 and state.viewportHeight<700)
      assert(state.slider and state.slider.width==16 and state.slider.points[1][2]==state.viewport,'scrollbar gutter detached from viewport')
      local wheel=assert(state.viewport:GetScript('OnMouseWheel'),'mouse wheel route missing')
      state.slider:SetValue(0);wheel(state.viewport,-1)
      assert(state.offset==math.min(48,math.max(0,state.height-state.viewportHeight)) and state.viewport.verticalScroll==state.offset,'mouse wheel failed native scroll route')
      state.slider:SetValue(99999)
      assert(state.offset==math.max(0,state.height-state.viewportHeight) and state.viewport.verticalScroll==state.offset,'scrollbar failed bounded lower edge')
      state.slider:SetValue(-99999)
      assert(state.offset==0 and state.viewport.verticalScroll==0,'scrollbar failed bounded upper edge')
      local seen={}
      for _,row in ipairs(state.rows)do
        assert(row.widget and not seen[row.widget],'duplicate layout control')
        if row.kind~='text' then assert(layout.rows[row.widget]==row,'detached layout control')end
        seen[row.widget]=true
        if row.primary:IsShown() then
          if row.kind~='text' then
            local style=assert(row.frame.uiStyleState,'setting card missing native chrome')
            assert(style.nativePaint and style.role=='row' and style.background and style.background[4]>=.9,'setting card is not bounded native chrome')
          end
          assert(row.top>=0 and row.top==row.top and row.height>0 and row.top+row.height<=state.height,'row escapes finite content bounds')
          if row.kind=='check' or row.kind=='buff' then
            local label=assert(row.label.points[1]);local control=assert(row.widget.points[1])
            assert(label[2]==row.frame and control[2]==row.frame and control[4]+row.widget.size[1]+8<=label[4],'label/control columns overlap')
            assert(control[4]+row.widget.size[1]<=row.frame.width,'control intrudes into scroll gutter')
            local inset=assert(row.widget.settingsTestInsets,'label-inclusive native hit rectangle missing')
            assert(control[4]+inset[1]>=0 and control[4]+row.widget.size[1]-inset[2]>=label[4]+row.label.width,'checkbox label cannot be clicked inside its row')
            assert(inset[3]==0 and 8+24-inset[4]<=row.height and control[4]+row.widget.size[1]-inset[2]<=row.frame.width,'checkbox hit rectangle escapes its row')
          end
        end
      end
      for _,section in ipairs(state.sections)do
        local button=assert(layout.sectionButtons[page][section.id],'section route missing')
        assert(button.navigation and button:IsShown(),'active section route lacks keyboard registration')
        button:Click();assert(cfg.curTab==page,'section jump changed page')
        assert(state.viewport.verticalScroll==state.offset and state.offset>=0,'section jump skipped native scroll')
        assert(section.top>=state.offset and section.top<state.offset+state.viewportHeight,'section heading not revealed')
      end
    end
    assert(X.Export()==before,'navigation saved layout session state')
  end)
  step('WoW settings: every original main-page registration retains exactly one real widget row',function()
    local f,cfg=New();local X=f.X;local layout=assert(cfg.settingsLayout)
    local count=0
    for _,page in ipairs(pages)do
      for _,entry in ipairs(cfg.navControls)do
        if entry.panel==cfg.panels[page] then
          local row=assert(layout.rows[entry.widget],'navigation control omitted from layout: '..page)
          assert(row.page==page and entry.widget.navigation==entry,'navigation identity replaced')
          local found=false;for _,widget in ipairs(row.widgets or {row.widget})do if widget==entry.widget then found=true end end
          assert(found,'original registered control detached from its task row')
          count=count+1
        end
      end
      for _,entry in ipairs(X.cfgReg)do
        if entry.panel==cfg.panels[page] then
          assert(layout.rows[entry.w] and layout.rows[entry.w].page==page,'search control omitted from layout: '..entry.label)
        end
      end
    end
    assert(count>=100,'main-page feature inventory unexpectedly shrank')
    -- Named identities from the pre-redesign inventory: masks count-preserving omissions.
    for _,name in ipairs({'titleCheck','borderCheck','compactCheck','charPointCheck','stripCheck','pillCheck','growCheck','twoColCheck','wizardBtn','themeBtn','themePriorityBtn','saveThemeBtn','findCheck','displayBtn','panelPointCheck','dailyBtn','minimapCheck','slider','gapSlider','iconSlider','fadeSlider','scaleDrop','cfgScaleDrop','soundCheck','soundBtn','muteInstCheck','watchCheck','fallCheck','counterCheck','selfCheck','rebuffDefault','groupCheck','cityCheck','townCheck','bgCheck','taxiCheck','consCheck','groupCastCheck','gcSlider','sortBtn','syncCheck','requestsCheck','digestCheck','queueCheck','buddyCheck','readyPostCheck','weaponCheck','enterCheck','clickThroughCheck','modClickCheck','throttleCheck','fastAuraCheck','pullFlashCheck','petsCheck','auraCheck','worldCheck','drinkCheck','deathCheck','wipeCheck','profileBox'})do
      assert(cfg[name] and layout.rows[cfg[name]],'named existing setting/action lost: '..name)
    end
    local expected={
      look={'Reset look','Reset panel positions'},
      alerts={'Test','Reset counts','Set keybind','Create macro'},
      data={'Clear ignore list','Reset stats','Save','Load','Delete','Share BR2','Import','Raid','Dungeon','Solo'},
      readiness={'Forecast seconds (0 = off)','Smart buff priority','Priority buff key for this instance','Apply here','Lite mode','Simple Mode','Performance Mode','Status on the minimap','Quiet visual alerts','Controller rumble alert','Show watched debuffs','Spell ID','Encounter ID (optional)','Save watch','Memory usage','Copy buff status','Feedback','First cast guide','Copy Support Report'},
    }
    if cfg.readiness.aura then expected.readiness[#expected.readiness+1]='Consumable aura ID (0 = off)';expected.readiness[#expected.readiness+1]='Open personal checks'end
    for page,labels in pairs(expected)do
      local actual={}
      for _,entry in ipairs(cfg.navControls)do if entry.panel==cfg.panels[page]then
        local label=type(entry.label)=='function'and entry.label()or entry.label
        if label then actual[label]=(actual[label]or 0)+1 end
      end end
      for _,label in ipairs(labels)do
        -- Existing activity presets deliberately use literal title-cased preset IDs.
        local literal=page=='data' and (label=='Raid' or label=='Dungeon' or label=='Solo')
        assert(actual[literal and label or X.L[label]]==1,'named baseline action omitted or duplicated: '..page..'/'..label)
      end
    end
    if forever then assert(layout.rows[cfg.rankButton] and layout.rows[cfg.assignmentButton] and layout.rows[cfg.blessingButton]) end
    local before=X.Export();local n=#cfg.navControls;local city=cfg.cityCheck
    for _=1,5 do X.RefreshConfig();layout:Reflow()end
    assert(X.Export()==before and #cfg.navControls==n and cfg.cityCheck==city,'reflow mutates values or duplicates controls')
  end)
  step('WoW settings: controller focus reveals below-fold control before activation and narration',function()
    local f,cfg=New();local X=f.X;local layout=assert(cfg.settingsLayout)
    cfg.tabBtns.behavior:Click();X.RefreshConfig()
    local row=assert(layout.rows[cfg.modClickCheck]);local state=layout.pages.behavior
    assert(row.top>state.viewportHeight,'test target is not below fold')
    assert(cfg.modClickCheck.mouseEnabled==false,'offscreen original checkbox still accepts pointer input')
    f.slash('config navigate');focus(cfg,cfg.modClickCheck);onscreen(layout,cfg.modClickCheck)
    assert(cfg.modClickCheck.mouseEnabled==true,'revealed control did not regain pointer input')
    local bottom=cfg.navOutline.points[2]
    assert(bottom[2]==row.frame and bottom[3]=='TOPLEFT' and -bottom[5]<=row.focusHeight+2,'outline extends beyond revealed label/control rectangle')
    local before=f.db.modClick
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PAD1')
    assert(f.db.modClick~=before,'original immediate-save callback stopped working')
    cfg.navInput.scripts.OnKeyDown(cfg.navInput,'F1')
    assert(cfg.navStatus:GetText():find(cfg.modClickCheck.label:GetText(),1,true),'narration lost focused setting')
  end)
  step('WoW settings: real search result activation selects and reveals original below-fold setting',function()
    local f,cfg=New();local X=f.X;local layout=assert(cfg.settingsLayout)
    local target=cfg.modClickCheck;local row=assert(layout.rows[target])
    assert(row.top>layout.pages.behavior.viewportHeight,'search target must exercise scrolling')
    cfg.searchToggle:Click();cfg.searchBox:SetText(target.label:GetText())
    cfg.searchBox.scripts.OnTextChanged(cfg.searchBox)
    local result
    for _,button in ipairs(cfg.searchRows)do if button.entry and button.entry.w==target then result=button;break end end
    assert(result,'existing exact setting search lost original widget')
    local before=X.Export();result:Click()
    assert(cfg.curTab=='behavior' and focused(cfg,target),'search did not focus original setting')
    onscreen(layout,target);assert(X.Export()==before,'search accidentally activated setting')
  end)
  step('WoW settings: measured wrapped labels grow rows and move following controls',function()
    local f,cfg=New('deDE');local X=f.X;local layout=assert(cfg.settingsLayout)
    cfg.tabBtns.behavior:Click();X.RefreshConfig()
    local target=cfg.cityCheck;local row=assert(layout.rows[target]);local state=layout.pages.behavior
    local oldHeight=row.height;local oldTotal=state.height;local nextRow
    for _,candidate in ipairs(state.rows)do if candidate.top and candidate.top>row.top and (not nextRow or candidate.top<nextRow.top)then nextRow=candidate end end
    assert(nextRow,'wrapped row has no following control');local nextTop=nextRow.top
    target.label.GetStringHeight=function()return oldHeight+70 end
    layout:Reflow()
    assert(row.height>=oldHeight+70 and state.height>oldTotal and nextRow.top>nextTop,'reflow ignored measured wrapped height')
    assert(nextRow.top>=row.top+row.height,'wrapped label overlaps following row')
  end)
  step('WoW settings: conditional buffs and readiness rows reflow without cloning registrations',function()
    local f,cfg=New();local X=f.X;local layout=assert(cfg.settingsLayout)
    cfg.tabBtns.buffs:Click();X.RefreshConfig()
    assert(#cfg.buffChecks>0)
    for _,check in ipairs(cfg.buffChecks)do assert(layout.rows[check],'known buff omitted')end
    local check=cfg.buffChecks[1];local before=#cfg.navControls;local oldHeight=layout.pages.buffs.height
    check:Hide();layout:Reflow();assert(layout.pages.buffs.height<oldHeight,'hidden buff retained its row footprint')
    check:Show();layout:Reflow();assert(layout.pages.buffs.height==oldHeight and #cfg.navControls==before,'conditional buff reflow duplicated controls')
    cfg.tabBtns.readiness:Click()
    for i=1,8 do f.db.debuffRules[i]={spellID=1000+i,unit='player',encounterID=0}end
    X.RefreshConfig();layout:Reflow()
    for _,rule in ipairs(cfg.readiness.rules)do
      assert(rule.remove:IsShown() and layout.rows[rule.remove],'populated debuff action omitted')
      layout:Reveal(rule.remove);onscreen(layout,rule.remove)
    end
  end)
  step('WoW settings: mode transition repairs deferred viewport and resets active scroll',function()
    local f,cfg=New();local X=f.X;local layout=assert(cfg.settingsLayout)
    cfg.tabBtns.look:Click()
    local state=layout.pages.look
    assert(layout:SetOffset('look',500) and state.offset>0)
    cfg.simpleModeBtn:Click()
    assert(f.db.simpleMode and state.offset==0 and state.viewport:IsVisible() and state.content:IsVisible())
    -- Reproduce a deferred native visibility reconciliation explicitly.
    state.viewport:Hide();state.content:Hide()
    X.combatLatch=true
    assert(not layout:Select('look') and layout.pending)
    X.combatLatch=false
    X.RefreshConfig()
    assert(state.viewport:IsVisible() and state.content:IsVisible(),'safe refresh left active page blank')
    cfg.simpleModeBtn:Click()
    assert(not f.db.simpleMode and state.offset==0)
    for key,p in pairs(layout.pages)do
      assert(p.viewport:IsShown()==(key=='look') and p.content:IsShown()==(key=='look'))
    end
  end)
  step('WoW settings: boxed controls keep label and helper associated in Simple and Full',function()
    local function luminance(c)
      local function channel(v) return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
      return .2126*channel(c[1])+.7152*channel(c[2])+.0722*channel(c[3])
    end
    for _,locale in ipairs({'enUS','deDE','esES','frFR','ruRU','zhCN'})do
      local f,cfg=New(locale,nil,true);local X=f.X;local layout=assert(cfg.settingsLayout)
      local row=assert(layout.rows[cfg.motionCheck])
      local before=X.Export()
      assert(row.frame.uiStyleState.nativePaint and row.frame.uiStyleState.fill and #row.frame.uiStyleState.edges==4,
        'setting lacks four native bounding edges')
      cfg.simpleModeBtn:Click()
      assert(row.frame:IsVisible() and row.label.points[1][4]==48 and row.widget.points[1][4]==12,
        'checkbox and label are separated')
      assert(row.help:IsShown() and row.help.points[1][2]==row.frame and row.help.points[1][4]==row.label.points[1][4],
        'helper not associated with its label in '..locale)
      assert(-row.help.points[1][5]+row.helpHeight<=row.height,'helper escapes card')
      local bg=row.frame.uiStyleState.background
      local fg=row.help.color
      assert(fg and (luminance(fg)+.05)/(luminance(bg)+.05)>=4.5,'helper token contrast below 4.5')
      local slider=assert(layout.rows[cfg.textSlider])
      assert(slider.widget.points[1][4]+slider.widget.width<=slider.value.points[1][4]
        and slider.value.points[1][4]+slider.value.width<=slider.frame.width,'slider/value overlap')
      cfg.simpleModeBtn:Click()
      assert(row.frame:IsVisible() and row.frame.uiStyleState.edges and X.Export()==before,
        'layout mode toggle changed settings')
    end
  end)
  step('WoW settings: Simple Mode has useful controls and restores full settings and navigation',function()
    for _,locale in ipairs({'enUS','deDE','esES','frFR','ruRU','zhCN'})do
      local f,cfg=New(locale);local X=f.X;local layout=assert(cfg.settingsLayout)
      local state=layout.pages.look;local fullHeight=state.height
      local oldTheme,oldText=f.db.theme,f.db.textScale
      cfg.simpleModeBtn:Click()
      local count=0
      for _,row in ipairs(state.rows)do if row.frame:IsVisible()then
        count=count+1;assert(row.top+row.height<=state.height)
      end end
      assert(count==13 and state.height<fullHeight,'Simple Mode is blank or overwhelming: '..locale)
      assert(cfg.scaleDrop:IsVisible() and cfg.themeBtn:IsVisible() and cfg.motionCheck:IsVisible()
        and cfg.textSlider:IsVisible() and cfg.wizardBtn:IsVisible(),'missing everyday settings')
      assert(not cfg.themePriorityBtn:IsVisible() and not cfg.searchToggle:IsVisible(),'advanced row leaked')
      f.slash('config navigate')
      assert(cfg.navInput:HasFocus(),'Simple keyboard capture unavailable')
      focus(cfg,cfg.simpleModeBtn)
      cfg.navInput.scripts.OnEnterPressed(cfg.navInput)
      assert(not f.db.simpleMode and cfg.themePriorityBtn:IsVisible() and cfg.searchToggle:IsVisible())
      assert(f.db.theme==oldTheme and f.db.textScale==oldText,'mode toggle changed a saved setting')
      assert(state.height==fullHeight,'full layout not recovered')
      cfg:Hide()
    end
  end)
  step('WoW settings: locale Simple Mode future-schema and modal return retain policy',function()
    for _,locale in ipairs({'enUS','deDE','esES','frFR','ruRU','zhCN'})do
      local f,cfg=New(locale);local X=f.X;local layout=assert(cfg.settingsLayout)
      for _,page in ipairs(pages)do
        local state=layout.pages[page];local occupied={}
        for _,row in ipairs(state.rows)do if row.primary:IsShown()then
          assert(row.top>=0 and row.top+row.height<=state.height,'localized row escapes content: '..locale)
          for _,other in ipairs(occupied)do
            assert(row.top>=other.top+other.height or other.top>=row.top+row.height,'localized rows overlap: '..locale)
          end
          occupied[#occupied+1]=row
          if row.kind=='check' or row.kind=='buff'then
            assert(row.widget.points[1][4]+row.widget.size[1]+8<=row.label.points[1][4],'localized label/control columns overlap: '..locale)
          end
        end end
      end
      assert(cfg.tabBtns.data:GetText()==X.L['Ignore & Stats'] and cfg.cityCheck.label:GetText()==X.L['Pause scanning in major cities'])
      X.SetPreference('simpleMode',true);X.RefreshConfig()
      assert(not cfg.tabBtns.buffs:IsShown() and cfg.simpleModeBtn:IsShown())
      for _,button in pairs(layout.sectionButtons.buffs)do assert(not button:IsVisible(),'hidden advanced subsection became reachable')end
      X.SetPreference('simpleMode',false);X.RefreshConfig();cfg.tabBtns.look:Click()
      f.slash('config navigate');focus(cfg,cfg.themePriorityBtn)
      cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PAD1')
      assert(cfg.themePriorityPanel and cfg.themePriorityPanel:IsShown(),'original modal launcher lost callback')
      cfg.navInput.scripts.OnEscapePressed(cfg.navInput)
      assert(not cfg.themePriorityPanel:IsShown() and cfg.navInput:HasFocus(),'modal failed to return keyboard ownership')
      assert(focused(cfg,cfg.themePriorityBtn),'modal failed original launcher focus return')
      onscreen(layout,cfg.themePriorityBtn)
      local state=X.Settings.SaveState;X.Settings.SaveState=function()return 'future'end
      local saved=f.db.pauseInTowns;cfg.tabBtns.behavior:Click();cfg.townCheck:SetChecked(not saved);cfg.townCheck:Click()
      assert(f.db.pauseInTowns==saved and cfg.townCheck:GetChecked()==saved,'future-schema refusal lost canonical value')
      X.Settings.SaveState=state;assert(f.db.dbVersion==34,'layout changed schema')
    end
  end)
  step('WoW settings: native scroll failure preserves last committed offset and recovers',function()
    local f,cfg=New();local layout=assert(cfg.settingsLayout);cfg.tabBtns.behavior:Click()
    local state=layout.pages.behavior;layout:SetOffset('behavior',40)
    local saved=state.offset;local native=state.viewport.SetVerticalScroll
    state.viewport.SetVerticalScroll=function()error('declared native scroll failure')end
    assert(not layout:SetOffset('behavior',80) and state.offset==saved and state.viewport.verticalScroll==saved,'failed native scroll committed desired offset')
    state.viewport.SetVerticalScroll=native
    assert(layout:SetOffset('behavior',80) and state.offset==80 and state.viewport.verticalScroll==80,'native scroll did not recover')
    assert(f.db.dbVersion==34)
  end)
  step('WoW settings: missing native scroll API retains usable original controls',function()
    local f=fresh({},true,function(c)
      local create=c.CreateFrame
      c.CreateFrame=function(...)
        local frame=create(...)
        if frame.kind=='ScrollFrame'then frame.SetScrollChild=false end
        return frame
      end
    end)
    f.X.OpenConfig(true);local cfg=f.client.BuffRadarConfig
    assert(not cfg.settingsLayout and cfg.settingsLayoutDeferred==false,'unsupported scroll API attached partial layout or remained pending')
    local frames,controls=#f.client.__frames,#cfg.navControls
    for _=1,5 do f.X.RefreshConfig()end
    assert(#f.client.__frames==frames and #cfg.navControls==controls,'terminal unsupported fallback repeatedly allocated frames')
    cfg.tabBtns.behavior:Click();f.X.RefreshConfig()
    assert(cfg.cityCheck:IsVisible() and cfg.cityCheck:GetParent()==cfg.panels.behavior,'fallback detached original settings controls')
    local saved=f.db.pauseInTowns;cfg.townCheck:SetChecked(not saved);cfg.townCheck:Click()
    assert(f.db.pauseInTowns~=saved,'fallback lost original setting callback')
  end)
  step('WoW settings: failed controller reveal cannot outline or activate an unseen setting',function()
    local f,cfg=New();local layout=assert(cfg.settingsLayout);cfg.tabBtns.behavior:Click()
    local widget=cfg.modClickCheck;local row=layout.rows[widget];local state=layout.pages.behavior
    f.slash('config navigate');focus(cfg,widget);onscreen(layout,widget)
    -- Establish a real controller position, then make its next reveal fail.
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PADDDOWN')
    layout:SetOffset('behavior',0)
    local native=state.viewport.SetVerticalScroll;state.viewport.SetVerticalScroll=function()error('declared controller scroll failure')end
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PADDUP')
    if cfg.navOutline:IsShown()then
      local target=cfg.navOutline.points[1][2]
      for _,candidate in ipairs(state.rows)do if candidate.frame==target then
        assert(candidate.top>=state.offset and candidate.top+(candidate.focusHeight or candidate.height)<=state.offset+state.viewportHeight,'failed reveal left an offscreen controller outline')
      end end
    end
    local saved=f.db.modClick;local snapshot=f.X.Export()
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PAD1')
    assert(f.db.modClick==saved and f.X.Export()==snapshot,'failed reveal activated unseen original checkbox')
    f.client.IsShiftKeyDown=function()return false end -- declared unmodified-key fixture
    cfg.searchToggle:Click();assert(cfg.searchBox:HasFocus(),'failed scroll blocked unrelated header search')
    cfg.searchBox.scripts.OnEscapePressed(cfg.searchBox)
    state.viewport.SetVerticalScroll=native
    focus(cfg,widget);onscreen(layout,widget)
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PAD1')
    assert(f.db.modClick~=saved,'controller activation failed to recover after native scroll resumed')
  end)
  step('WoW settings: translated subsection captions wrap inside separated sidebar buttons',function()
    local wrapped=false
    for _,locale in ipairs({'enUS','deDE','esES','frFR','ruRU','zhCN'})do
      local f,cfg=New(locale,nil,true);local layout=assert(cfg.settingsLayout)
      for _,page in ipairs(pages)do
        cfg.tabBtns[page]:Click();f.X.RefreshConfig()
        local previous
        for _,section in ipairs(layout.pages[page].sections)do
          local button=section.button;local font=assert(section.caption,'native sidebar caption path was skipped')
          assert(font==button:GetFontString() and font.width==122 and font.settingsTestWrap==true,'sidebar caption lost bounded native wrapping')
          local height=font:GetStringHeight()
          assert(button.size[1]==138 and button.size[2]>=height+8,'translated caption exceeds its button')
          if height>14 then wrapped=true end
          local top=-button.points[1][5]
          if previous then assert(top>=previous+2,'translated subsection buttons overlap')end
          previous=top+button.size[2]
        end
      end
    end
    assert(wrapped,'caption fixture never exercised a wrapped section name')
  end)
  step('WoW settings: manual scrolling hides owned row outline and activation reveals before saving',function()
    local f,cfg=New();local layout=assert(cfg.settingsLayout);cfg.tabBtns.behavior:Click()
    local widget=cfg.modClickCheck;local state=layout.pages.behavior
    f.slash('config navigate');focus(cfg,widget);onscreen(layout,widget)
    local saved=f.db.modClick;local transactions=f.X.Preferences.Usage().transactions
    state.slider:SetValue(0)
    assert(state.offset==0 and state.viewport.verticalScroll==0 and widget.mouseEnabled==false,'manual slider did not move focused setting offscreen')
    assert(not cfg.navOutline:IsShown(),'manual scrolling left owned row outline outside viewport')
    assert(f.db.modClick==saved,'manual scrolling activated setting')
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,'PAD1')
    onscreen(layout,widget)
    assert(cfg.navOutline:IsShown() and focused(cfg,widget),'activation did not restore original row outline')
    assert(f.db.modClick~=saved and f.X.Preferences.Usage().transactions==transactions+1,'activation failed exact original checkbox callback')
    focus(cfg,cfg.searchToggle)
    assert(cfg.navOutline:IsShown(),'header focus unavailable')
    state.slider:SetValue(0)
    assert(cfg.navOutline:IsShown() and focused(cfg,cfg.searchToggle),'manual scrolling hid unrelated header outline')
  end)
  step('Quick Setup owns foreground mouse/keyboard and returns to original Settings focus',function()
    local f,cfg=New(nil,{simpleMode=true,autoHide=false,bgAlpha=0});local X,c=f.X,f.client
    local K=X.CfgUI.K
    local original=X.Export()
    local oldAutoHide=f.db.autoHide
    X.OpenSettingsNavigation(false)
    assert(K.active and cfg.navInput:HasFocus(),"fixture did not own Settings navigation")
    K.Focus(cfg.wizardBtn.navigation)
    cfg.navInput.scripts.OnEnterPressed(cfg.navInput)
    local w=assert(X.wizardFrame)
    assert(w:IsShown() and not cfg:IsShown() and not cfg.autoHideCheck:IsVisible(),
      "Settings remained interactive behind Quick Setup")
    assert(not K.active and not cfg.navInput:HasFocus() and not cfg.searchBox:HasFocus(),
      "Settings retained keyboard input behind wizard")
    assert(w.strata=="FULLSCREEN_DIALOG" and w.mouseEnabled==true
      and w.uiStyleState.palette and w.uiStyleState.background[4]==1,
      "wizard did not own an opaque foreground surface")
    for _,button in ipairs(w.navControls)do
      assert(button.strata==w.strata and button:GetFrameLevel()>w:GetFrameLevel() and button.mouseEnabled==true,
        "wizard button did not own foreground mouse input")
    end
    assert(w.navOutline.mouseEnabled==false and not w.navActive and not w.keyboard)
    w.navButton:Click()
    assert(w.navActive and w.keyboard and not cfg:IsShown())
    -- The ordinary coalesced/full queue refresh re-applies Basic's mode
    -- mask. In the live predecessor it closed the wizard and reopened
    -- Settings beneath the next input. Exercise that actual path.
    for _=1,3 do
      X.Core.QueueRefresh();f.advance(2,true)
      assert(w:IsShown() and not cfg:IsShown() and w.navActive and w.page==1,
        "ordinary Basic queue refresh canceled wizard and reopened Settings")
    end
    K.Start(false)
    assert(not K.active and not cfg.navInput:HasFocus(),"hidden Settings reacquired navigation")
    w.scripts.OnKeyDown(w,"ENTER")
    assert(w.page==2 and w.draft.activity=="solo")
    X.Core.QueueRefresh();f.advance(2,true)
    assert(w:IsShown() and not cfg:IsShown() and w.draft.activity=="solo",
      "ordinary refresh discarded the selected activity")
    w.scripts.OnKeyDown(w,"ESCAPE")
    assert(w:IsShown() and w.propagate==false and not cfg:IsShown(),"Escape propagated before wizard owned cancel")
    f.advance(0)
    assert(not w:IsShown() and not w.draft and not w.keyboard and cfg:IsShown(),
      "cancel did not return to original Settings owner")
    assert(K.active and cfg.navInput:HasFocus() and focused(cfg,cfg.wizardBtn),
      "cancel did not restore original Settings keyboard focus")
    assert(f.db.autoHide==oldAutoHide and X.Export()==original,"wizard cancel changed a live setting")
    K.Stop()
    cfg.wizardBtn:Click();assert(w:IsShown() and not cfg:IsShown())
    w:Hide()
    assert(not cfg:IsShown() and not w:IsShown() and not w.draft and not K.active,
      "incidental Hide reopened Settings")
    X.OpenConfig(true)
    cfg.wizardBtn:Click();assert(w:IsShown() and not cfg:IsShown())
    w.close:Click();assert(cfg:IsShown() and not w:IsShown() and not K.active,
      "pointer cancel unexpectedly captured Settings keyboard")
    cfg.wizardBtn:Click();assert(w:IsShown())
    X.OpenConfig(true)
    assert(cfg:IsShown() and not w:IsShown() and not w.draft and not w.keyboard,
      "explicit Settings open stacked over an active wizard")
    cfg.wizardBtn:Click();assert(w:IsShown() and not cfg:IsShown())
    c.__combat=true
    w.scripts.OnEvent(w,"PLAYER_REGEN_DISABLED")
    assert(not w:IsShown() and not cfg:IsShown() and not w.keyboard and not w.draft,
      "combat interruption reopened Settings or kept the draft")
    c.__combat=false
    f.slash("wizard navigate")
    assert(w:IsShown() and w.page==1 and not w.draft.activity,"Basic rejected its supported wizard command")
    if c.C_Timer and c.C_Timer.After then
      assert(not w.keyboard and not w.navActive)
      w.scripts.OnKeyDown(w,"ENTER");assert(w.page==1 and not w.draft.activity)
      X.OpenWizard();f.advance(0)
      assert(w:IsShown() and not w.navActive,"pending slash capture affected a reopened mouse-only draft")
      w.close:Click()
      f.slash("quicksetup navigate")
      w.navButton:Click();w.navButton:Click();f.advance(0)
      assert(w:IsShown() and not w.navActive,"pending slash capture defeated explicit Exit Navigation")
      w.close:Click()
      f.slash("wizard navigate");f.advance(0)
      assert(w:IsShown() and w.navActive and w.page==1 and not w.draft.activity)
    end
    X.OpenWizard(true);assert(w:IsShown())
    local canceled=w.draft;w.scripts.OnKeyDown(w,"ESCAPE")
    X.OpenWizard(true);assert(w.draft~=canceled)
    f.advance(0)
    assert(w:IsShown() and w.navActive,"deferred Escape canceled a newer wizard draft")
    local after=c.C_Timer.After;c.C_Timer.After=nil
    w.scripts.OnKeyDown(w,"ESCAPE")
    assert(not w:IsShown() and not w.draft and w.propagate==false,"no-timer Escape fallback leaked propagation")
    c.C_Timer.After=after
    X.OpenWizard();assert(w:IsShown() and w.propagate==true)
    w.close:Click()
    assert(not cfg:IsShown() and not w:IsShown(),"standalone wizard opened Settings on cancel")
    assert(X.Export()==original and f.db.autoHide==oldAutoHide,"modal ownership changed preferences")
  end)
  step('Quick Setup consumes terminal Enter/Space before releasing keyboard ownership',function()
    local f,cfg=New(nil,{simpleMode=true,autoHide=false});local X,c=f.X,f.client
    local timer=c.C_Timer and c.C_Timer.After
    local original=X.Export()
    local function key(k) local w=X.wizardFrame;w.scripts.OnKeyDown(w,k) end
    local function focusWizard(button)
      local w=X.wizardFrame
      for _=1,#w.navControls do
        if w.navControls[w.navIndex]==button then return end
        key("TAB")
      end
      error("wizard could not focus exact terminal control")
    end
    local function open()
      X.OpenWizard(true)
      local w=X.wizardFrame;assert(w:IsShown() and w.keyboard and w.page==1)
      return w
    end
    local w=open();focusWizard(w.close)
    key("ENTER")
    assert(w.propagate==false,"keyboard Close released the original Enter")
    if timer then
      assert(w:IsShown() and w.keyboard and not cfg:IsShown())
      local pending=w.terminalPending
      assert(pending and pending.button==w.close and pending.draft==w.draft)
      key("SPACE");assert(w.terminalPending==pending and w.propagate==false)
    end
    f.advance(0)
    assert(not w:IsShown() and not w.keyboard and cfg:IsShown())
    w=open();focusWizard(w.navButton)
    key("SPACE")
    assert(w.propagate==false,"Exit Navigation released the original Space")
    if timer then assert(w:IsShown() and w.keyboard and w.terminalPending.button==w.navButton) end
    f.advance(0)
    assert(w:IsShown() and not w.keyboard and not w.navActive and not cfg:IsShown() and w.page==1)
    w.navButton:Click();assert(w.navActive)
    if timer then
      focusWizard(w.close);key("ENTER")
      local pending=w.terminalPending
      X.OpenWizard(true);assert(w.draft~=pending.draft)
      f.advance(0)
      assert(w:IsShown() and w.navActive and w.page==1,"stale Close canceled new draft")
      focusWizard(w.navButton);key("ENTER")
      X.OpenWizard(true);f.advance(0)
      assert(w:IsShown() and w.navActive and w.page==1,"stale Exit disabled new draft")
    end
    -- Observe real synthetic Apply exactly once, with no write before its
    -- consumed originating event and no overtaking pointer or repeat.
    local apply,applies=X.ApplyPreset,0
    X.ApplyPreset=function(...) applies=applies+1;return apply(...) end
    local function review()
      X.OpenWizard(true)
      w.choice[2]:Click();w.choice[3]:Click();assert(w.page==3)
      focusWizard(w.next)
    end
    review()
    if timer then
      key("ENTER");assert(w.propagate==false and w:IsShown() and applies==0 and X.Export()==original)
      w.next:Click();w.back:Click();key("ENTER")
      assert(w.page==3 and applies==0 and w.terminalPending.button==w.next)
      w.close:Click();review()
      f.advance(0)
      assert(w:IsShown() and w.page==3 and applies==0,"stale Apply modified newer draft")
      key("SPACE")
      assert(w.propagate==false and w:IsShown() and applies==0)
      key("ENTER");w.next:Click()
    else
      key("SPACE")
      assert(w.propagate==false,"synchronous Apply released the original Space")
    end
    f.advance(0)
    assert(applies==1 and not w:IsShown() and cfg:IsShown(),"terminal Apply did not commit exactly once")
    assert(f.db.wizardSeen and f.db.forecastSeconds==45 and f.db.smartPriority,"synthetic reviewed preset missing")
    f.advance(0);assert(applies==1)
    X.ApplyPreset=apply
    -- Even when this host normally has timers, explicitly check the
    -- old-client fallback during the originating callback.
    if timer then c.C_Timer.After=nil end
    w=open();focusWizard(w.close);key("ENTER")
    assert(not w:IsShown() and w.propagate==false and cfg:IsShown())
    w=open();focusWizard(w.navButton);key("SPACE")
    assert(w:IsShown() and not w.keyboard and w.propagate==false)
    if timer then c.C_Timer.After=timer end
    w.close:Click()
  end)
  step('WoW settings: first combat open defers allocation then attaches once on safe visible refresh',function()
    local f=fresh({},true);local X,c=f.X,f.client
    assert(not c.BuffRadarConfig,'fixture opened settings before first-open scenario')
    c.__combat=true;X.OpenConfig(true);local cfg=assert(c.BuffRadarConfig)
    assert(not cfg.settingsLayout and cfg.settingsLayoutDeferred==true,'unsafe first open did not defer layout')
    local options=assert(cfg.settingsLayoutOptions);local city=cfg.cityCheck;local panels=cfg.panels
    cfg.tabBtns.behavior:Click()
    local frames,controls=#c.__frames,#cfg.navControls;local saved=X.Export()
    for _=1,5 do X.RefreshConfig()end
    assert(#c.__frames==frames and #cfg.navControls==controls and cfg.settingsLayoutDeferred==true,'unsafe retry allocated or duplicated layout controls')
    assert(cfg.cityCheck==city and cfg.panels==panels and X.Export()==saved,'deferred refresh changed original controls or values')
    c.__combat=false;f.event('PLAYER_REGEN_ENABLED');X.RefreshConfig()
    local layout=assert(cfg.settingsLayout,'safe visible refresh failed deferred attachment')
    assert(cfg.settingsLayoutDeferred==false and cfg.settingsLayoutOptions==options,'attachment did not settle or replaced its options')
    assert(cfg.curTab=='behavior' and cfg.panels.behavior:IsShown() and cfg.cityCheck==city and cfg.panels==panels,'deferred attachment changed page or control identity')
    assert(X.Export()==saved,'deferred attachment changed settings')
    local sections=0;local seen={}
    for _,state in pairs(layout.pages)do sections=sections+#state.sections end
    assert(#cfg.navControls==controls+sections,'deferred attachment lost or duplicated registered controls')
    for _,entry in ipairs(cfg.navControls)do assert(not seen[entry.widget],'deferred attachment duplicated navigation widget');seen[entry.widget]=true end
    frames,controls=#c.__frames,#cfg.navControls
    for _=1,5 do X.RefreshConfig()end
    assert(cfg.settingsLayout==layout and #c.__frames==frames and #cfg.navControls==controls,'safe refresh reattached layout')
  end)end
