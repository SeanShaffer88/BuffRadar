-- Keyboard lifecycle and selected recipient feedback regressions against real modules.
return function(step, fresh)
  local function Evidence(X, count)
    X.CoverageEvidence = function()
      local members = {}
      for i = 1, count do members[i] = {guid=tostring(i),label="Member"..i,cells={A={state="missing"}}} end
      return {buffs={{key="A",name="Alpha"}},members=members,freshness={state="current"}}
    end
  end
  step("audit UI: matrix skips empty or disabled rows and invalidates departed focus", function()
    local f=fresh({},true);local X,c=f.X,f.client;local seen={}
    X.Why=function(name) seen[#seen+1]=name end
    Evidence(X,2);X.Views.ShowMatrix();local m=X.Views.GetMatrixFrame()
    local function key(k) m.scripts.OnKeyDown(m,k) end
    key("TAB");key("TAB");key("ENTER");assert(seen[#seen]=="Member2")
    Evidence(X,1);X.Views.Refresh()
    assert(not m.rows[2].name:GetScript("OnClick") and not m.rows[2].name:GetScript("OnEnter"),"departed row retained scripts")
    key("ENTER");assert(seen[#seen]=="Member1","departed focus was not reconciled")
    key("TAB");assert(m.focusIndex==9,"Tab focused an empty row")
    c.IsShiftKeyDown=function() return true end
    key("TAB");assert(m.focusIndex==1)
    key("TAB");assert(m.focusIndex==13,"backwards wrap missed Close")
    c.IsShiftKeyDown=function() return false end
    key("TAB");m.rows[1].name:Disable();key("ENTER")
    assert(#seen==2,"disabled focused row activated")
    key("TAB");assert(m.focusIndex~=1,"disabled row was navigable")
    m.rows[1].name:Enable();Evidence(X,10);X.Views.Refresh()
    for _=1,20 do if m.focusIndex==10 then break end;key("TAB") end
    assert(m.focusIndex==10);key("ENTER")
    assert(m.rows[1].name:GetText()=="Member9" and not m.rows[3].name:GetScript("OnClick"))
    Evidence(X,0);X.Views.Refresh();key("TAB");assert(m.focusIndex>=9)
  end)
  step("audit UI: self strip restores keyboard through combat and death, Close and Escape persist",function()
    local f=fresh({},true);local X,c=f.X,f.client
    X.Views.ToggleSelf();local s=X.Views.GetSelfFrame()
    assert(s:IsShown() and s.keyboard)
    for _=1,2 do
      c.__combat=true;s.scripts.OnEvent(s,"PLAYER_REGEN_DISABLED")
      assert(not s:IsShown() and not s.keyboard)
      c.__combat=false;s.scripts.OnEvent(s,"PLAYER_REGEN_ENABLED")
      assert(s:IsShown() and s.keyboard,"restored strip lost keyboard")
    end
    c.__over.UnitIsDeadOrGhost=function() return true end;X.Views.Refresh()
    assert(not s:IsShown() and not s.keyboard)
    c.__over.UnitIsDeadOrGhost=function() return false end;X.Views.Refresh()
    assert(s:IsShown() and s.keyboard)
    s.scripts.OnKeyDown(s,"TAB");s.scripts.OnKeyDown(s,"ENTER")
    assert(not s:IsShown() and not f.db.selfStatusStrip and not s.keyboard)
    X.Views.ToggleSelf();s.scripts.OnKeyDown(s,"ESCAPE")
    assert(not f.db.selfStatusStrip and not s:IsShown())
    X.Views.ToggleSelf();assert(s.keyboard);s:Hide();assert(not s.keyboard)
    X.Views.Refresh();assert(s.keyboard,"mouse hide/refresh lost keyboard")
  end)
  step("audit UI: folded selection shows bound recipient with reserved height and full tooltip",function()
    local f=fresh({includeSelf=true,pauseInCities=false,viewMode="buffs",showCounter=false,showTitle=false,pill=true},true)
    local X,c=f.X,f.client
    X.Refresh();local main=c.BuffRadarFrame;local status=assert(main.selectedStatus,"selection status missing")
    assert(not status:IsShown());local height=main.height
    assert(X.SelectPlayer(1));local next=c.BuffRadarNextButton
    assert(status:IsShown() and next.entry and next.entry.guid==X.selectedGuid)
    assert(status.text:GetText()==string.format(X.L["Selected player: %s"],next.entry.fullName or next.entry.name),"selection differs from next cast")
    assert(main.height==height+16,"selection overlaps existing rows/footer instead of reserving space")
    local first=X.selectedGuid;assert(X.SelectPlayer(-1));assert(X.selectedGuid~=first)
    assert(X.SelectPlayer(1) and X.selectedGuid==first,"next/previous did not wrap")
    local name=string.rep("LongName",25).."-Realm";next.entry.fullName=name;X.SetNextCast(next.entry)
    assert(status.fullText==string.format(X.L["Selected player: %s"],name))
    status.scripts.OnEnter(status);assert(c.GameTooltip:GetText()==status.fullText,"full name tooltip lost")
    local aggregate=c.BuffRadarRow1.entry
    assert(aggregate.guid:find("buff:",1,true)==1 and aggregate.guid~=next.entry.guid,"folded row identity was replaced")
    main:Hide();assert(X.SelectPlayer(1));assert(status.fullText:find(c.BuffRadarNextButton.entry.name,1,true))
    local selected=X.selectedGuid;c.__combat=true
    assert(not X.SelectPlayer(1) and X.selectedGuid==selected,"combat changed selection")
    c.__combat=false
    X.selectedGuid=nil;X.Refresh();assert(not status:IsShown(),"clear retained selected recipient")
    f.db.viewMode="people";X.Refresh();assert(X.SelectPlayer(1));assert(not status:IsShown(),"people view kept folded feedback")
    f.db.viewMode="buffs";X.Refresh();assert(status:IsShown())
    local unit=c.BuffRadarNextButton.entry.unit
    if unit~="player" then f.units[unit]=nil;X.Refresh();assert(not status:IsShown(),"departed selected recipient remained") end
    X.ClearKeybindCasts();X.RefreshSelectedStatus();assert(not status:IsShown(),"empty next cast retained selection")
  end)

end
