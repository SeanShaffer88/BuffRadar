-- Actual sidebar callbacks in the declared offline native-scroll host.
return function(step,fresh)
  local pages={'look','alerts','buffs','behavior','data','readiness'}
  local function New(locale)
    local f=fresh({},true,function(c)if locale then c.GetLocale=function()return locale end end end)
    f.X.OpenConfig(true)
    return f,f.client.BuffRadarConfig
  end
  local function selected(state,id)
    assert(state.selectedSection==id,'clicked subsection did not become selected: '..id)
    for _,section in ipairs(state.sections)do
      assert(section.button.uiStyleState.selected==(section.id==id),'sidebar paint disagrees with selection')
    end
  end
  step('sidebar clicks: every subsection including shared clamped ends remains selected',function()
    for _,locale in ipairs({'enUS','deDE'})do
      local f,cfg=New(locale);local X=f.X;local layout=cfg.settingsLayout
      local profile=X.Export();local shared=0
      for _,page in ipairs(pages)do
        cfg.tabBtns[page]:Click();X.RefreshConfig()
        local state=layout.pages[page];local height=state.height;local previous
        for _,section in ipairs(state.sections)do
          section.button:Click();selected(state,section.id)
          assert(section.top>=state.offset and section.top<state.offset+state.viewportHeight,'clicked heading is not visible')
          assert(state.offset==state.viewport:GetVerticalScroll() and state.height==height,'click changed native scroll extent')
          if previous and previous.offset==state.offset then shared=shared+1 end
          previous={offset=state.offset,id=section.id}
          X.RefreshConfig();selected(state,section.id)
          layout:Reflow();selected(state,section.id)
        end
        local last=state.sections[#state.sections];local prior=state.sections[#state.sections-1]
        for _=1,3 do prior.button:Click();selected(state,prior.id);last.button:Click();selected(state,last.id)end
        if state.height>state.viewportHeight then
          local offset=state.offset
          state.viewport.scripts.OnMouseWheel(state.viewport,-1)
          assert(state.offset==offset,'last section was not clamped at the lower edge')
          selected(state,last.id)
          state.slider:SetValue(0)
          selected(state,state.sections[1].id)
          last.button:Click();selected(state,last.id)
          state.viewport:SetVerticalScroll(0)
          selected(state,state.sections[1].id)
          last.button:Click();selected(state,last.id)
          state.viewport.scripts.OnMouseWheel(state.viewport,1)
          assert(state.offset<offset and state.selectedSection~=last.id,'actual wheel movement kept stale explicit selection')
        else
          -- The page fits on one screen (the taller 1.27.1 shell does this
          -- to short pages): its scrollbar is hidden in game, so the pokes
          -- below are no-ops and the click selection must simply persist.
          state.slider:SetValue(0)
          selected(state,last.id)
          state.viewport:SetVerticalScroll(0)
          selected(state,last.id)
        end
      end
      assert(shared>0,'fixture never exercised multiple sections sharing one clamped offset')
      assert(X.Export()==profile,'sidebar navigation changed preferences')
    end
  end)
  step('sidebar clicks: invalid unsafe and failed requests never claim a new selection',function()
    local f,cfg=New();local X,c=f.X,f.client;local layout=cfg.settingsLayout
    cfg.tabBtns.buffs:Click();local state=layout.pages.buffs
    local first,last=state.sections[1],state.sections[#state.sections]
    first.button:Click();local before,offset,profile=state.selectedSection,state.offset,X.Export()
    local function unchanged()
      assert(cfg.curTab=='buffs' and state.selectedSection==before and state.offset==offset,'refused jump changed selection or offset')
      assert(X.Export()==profile,'refused jump changed preferences')
    end
    local writes=0;local native=state.viewport.SetVerticalScroll
    state.viewport.SetVerticalScroll=function(...)writes=writes+1;return native(...)end
    assert(layout:Jump('missing','missing')==false);unchanged()
    assert(layout:Jump('look','missing')==false);unchanged()
    assert(layout:SetOffset('buffs',100,'missing')==false and writes==0);unchanged()
    state.viewport.SetVerticalScroll=function()writes=writes+1;error('declared native scroll failure')end
    assert(layout:Jump('buffs',last.id)==false and writes==1);unchanged()
    state.viewport.SetVerticalScroll=native
    c.__combat=true
    assert(layout:Jump('buffs',last.id)==false);unchanged()
    c.__combat=false
    local suspended=X.PlayerSuspended;X.PlayerSuspended=function()return true end
    assert(layout:Jump('buffs',last.id)==false);unchanged()
    X.PlayerSuspended=suspended
    last.button:Click();selected(state,last.id)
    assert(state.offset==state.viewport:GetVerticalScroll() and X.Export()==profile)
  end)
end
