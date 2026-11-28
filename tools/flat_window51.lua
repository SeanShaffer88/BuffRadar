-- Shared skin primitives and main secure window regressions.
return function(step,fresh)
  local function New(saved)
    local metric={profile=0,reads=0,timers=0}
    local f=fresh(saved or{},true,function(c)
      c.debugprofilestop=function()metric.profile=metric.profile+1;return metric.profile end
      c.__over.Aura=function()metric.reads=metric.reads+1;return nil end
      local after=c.C_Timer.After
      c.C_Timer.After=function(...)metric.timers=metric.timers+1;return after(...)end
      local create=c.CreateFrame
      c.CreateFrame=function(...)
        local widget=create(...)
        widget.SetBackdrop=function(self,value)self.observedBackdrop=value end
        widget.SetBackdropColor=function(self,...)self.observedBackground={...}end
        widget.SetBackdropBorderColor=function(self,...)self.observedBorder={...}end
        widget.SetNormalFontObject=function(self,value)self.observedFont=value end
        local createTexture=widget.CreateTexture
        widget.CreateTexture=function(self,...)
          local region=createTexture(self,...)
          region.SetTexture=function(texture,value)texture.observedTexture=value end
          return region
        end
        return widget
      end
    end)
    f.flatMetric=metric;return f
  end
  step('flat window: explicit shared roles are idempotent and palette driven',function()
    local f=New();local X,c=f.X,f.client
    assert(X.UIStyle and X.UIStyle.Register and X.UIStyle.Apply and X.UIStyle.Refresh,'shared flat style missing')
    local p=c.CreateFrame('Button',nil,c.UIParent)
    local clicked=0;p:SetScript('OnClick',function()clicked=clicked+1 end)
    assert(X.UIStyle.Register(p,'navigation',{selected=true}))
    local state=p.uiStyleState
    assert(p.observedBackdrop and p.observedBackdrop.edgeSize==1 and p.observedBackdrop.edgeFile=='Interface\\Buttons\\WHITE8X8','native flat backdrop was not painted')
    assert(p.observedBackground and p.observedBackground[4]==.97 and p.observedFont=='GameFontHighlight','opaque readable control surface/font missing')
    assert(p.uiStyleRole=='navigation' and state)
    for _=1,10 do assert(X.UIStyle.Register(p,'navigation',{selected=true}) and p.uiStyleState==state)end
    p:Click();assert(clicked==1,'styling replaced OnClick')
    assert(X.UIStyle.Apply(p,'navigation',{selected=true}));X.UIStyle.Refresh()
    assert(p.uiStyleState.selected,'refresh discarded current navigation state')
    local before=X.Export();local history=X.Preferences.Usage().transactions
    X.UIStyle.Refresh();assert(X.Export()==before and X.Preferences.Usage().transactions==history,'style mutated preferences')
    local owner=assert(X.BeginThemePreview());assert(X.PreviewTheme(owner,'forest'))
    assert(state.accent[1]==X.ThemeBorder()[1] and state.accent[2]==X.ThemeBorder()[2],'preview palette not bridged')
    assert(X.CancelThemePreview(owner));assert(state.accent[2]==X.ThemeBorder()[2] and state.selected,'cancel lost palette or selection')
    local fallback=c.CreateFrame('Frame',nil,c.UIParent);fallback.SetBackdrop=false
    assert(X.UIStyle.Register(fallback,'panel'));local paint=fallback.uiStyleState
    assert(paint.fill.observedTexture=='Interface\\Buttons\\WHITE8X8' and paint.fill.vcolor and #paint.edges==4,'missing actual fallback texture paint')
    local fill=paint.fill;X.UIStyle.Refresh();assert(paint.fill==fill,'fallback allocated a second surface')
    local label=p:CreateFontString(nil,'OVERLAY','GameFontNormal')
    assert(X.UIStyle.Register(label,'section',{font='title'}),'fontstring role unsupported')
    assert(label.color and label.color[1]>.8,'FontString foreground was not actually painted')
    local check=c.CreateFrame('CheckButton',nil,c.UIParent);local mark=check:CreateTexture(nil,'ARTWORK')
    check.label=check:CreateFontString(nil,'OVERLAY','GameFontNormal')
    check.SetCheckedTexture=function(self,path)self.observedCheckTexture=path end
    check.GetCheckedTexture=function()return mark end
    assert(X.UIStyle.Register(check,'check')and check.observedCheckTexture=='Interface\\Buttons\\WHITE8X8'and mark.vcolor and mark.size[1]==10,'checkbox native mark was not actually styled')
    check:Disable();X.UIStyle.Refresh();assert(check.label.color[1]==.48,'disabled label lost visible state')
  end)
  step('flat window: pooled main rows and pill use flat surfaces without cast mutation',function()
    local f=New({includeSelf=false,showCounter=false,showTitle=false});local X,c=f.X,f.client
    X.Refresh();local row=c.BuffRadarRow1;local button=c.BuffRadarNextButton
    assert(c.BuffRadarFrame.uiStyleRole=='panel' and row.uiStyleRole=='row' and c.BuffRadarPill.uiStyleRole=='panel')
    local state=row.uiStyleState;local entry,action,spell,unit=button.entry,button:GetAttribute('type'),button:GetAttribute('spell'),button:GetAttribute('unit')
    local scans,serial,reads,timers=X.timings.scan.n,X.CastSuccessSerial(),f.flatMetric.reads,f.flatMetric.timers
    assert(scans>0,'scan counter instrumentation invalid')
    for _=1,20 do X.UIStyle.Refresh() end
    assert(row.uiStyleState==state and button.entry==entry and button:GetAttribute('type')==action and button:GetAttribute('spell')==spell and button:GetAttribute('unit')==unit,'paint changed cast plan')
    assert(X.timings.scan.n==scans and X.CastSuccessSerial()==serial and f.flatMetric.reads==reads and f.flatMetric.timers==timers,'style initiated scan, aura read, timer or cast')
    X.SelectPlayer(1);X.UIStyle.Refresh()
    for i=1,15 do local r=c['BuffRadarRow'..i];if r:IsShown() and r.entry then assert(r.uiStyleState.selected==(r.entry.guid==X.selectedGuid),'row selection decoration diverged')end end
    for _,width in ipairs({180,400})do
      f.db.width=width;X.ApplyGeometry();X.ApplyRowLayout();X.Refresh()
      assert(c.BuffRadarFrame.uiStyleState and c.BuffRadarRow1.size==nil,'flat skin rewrote main row geometry contract')
    end
  end)
  step('flat window: protected appearance defers until safe and previews remain transient',function()
    local f=New();local X,c=f.X,f.client;local frame=c.BuffRadarFrame
    local state=frame.uiStyleState;assert(state,'main style missing')
    local before=state.revision
    c.__combat=true;f.event('PLAYER_REGEN_DISABLED')
    assert(not X.UIStyle.Apply(frame,'panel') and state.revision==before,'combat painted a protected surface')
    X.ApplyAppearance();X.UIStyle.Refresh();assert(state.revision==before,'combat refresh painted')
    c.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true)
    assert(not frame.uiStyleState.pending,'postcombat style did not settle')
  end)
  step('flat window: actual host paint preserves colors and opacity with readable selection',function()
    local f=New({theme='custom',bgColor={1,1,1},bgAlpha=0});local X,c=f.X,f.client
    X.ApplyAppearance();local main=c.BuffRadarFrame
    assert(main.observedBackground[1]==1 and main.observedBackground[2]==1 and main.observedBackground[4]==0,'main custom RGB/opacity was replaced')
    local panel=c.CreateFrame('Frame',nil,c.UIParent);assert(X.UIStyle.Register(panel,'panel'))
    assert(panel.observedBackground[4]==.97,'main opacity leaked into settings surface')
    local nav=c.CreateFrame('Button',nil,panel);assert(X.UIStyle.Register(nav,'button'));assert(X.UIStyle.Register(nav,'navigation',{selected=true}))
    for _,theme in ipairs(X.ThemeOrder())do
      if theme~=X.AUTO_THEME_ID then X.ApplyTheme(theme);X.UIStyle.Refresh();assert(nav.uiStyleState.indicatorContrast>=3,'selection lost contrast '..theme);assert(nav.uiStyleState.marker:IsShown(),'selected navigation lost non-color marker')end
    end
    local old=c.__rejectTemplate
    c.__rejectTemplate=function(_,_,template)return template=='UIPanelCloseButton'end
    local close=X.PanelWidget('Button',nil,panel,'UIPanelCloseButton');local clicks=0
    close:SetScript('OnClick',function()clicks=clicks+1 end);close:Click()
    assert(close.size[1]==22 and close.size[2]==22 and clicks==1,'template fallback close lost hitbox or handler')
    c.__rejectTemplate=old
  end)
  step('flat window: actual next cast status reserves height and collapses only at short viewport',function()
    local f=New({includeSelf=true,showStrip=false,showCounter=false,scale=1.5});local X,c=f.X,f.client
    X.Refresh();local main=c.BuffRadarFrame;local status=assert(main.nextStatus)
    local entry=c.BuffRadarNextButton.entry
    assert(status:IsShown() and status.fullText:find(entry.name,1,true) and status.fullText:find(c.BuffRadarNextButton.bSpellText,1,true),'next text did not use actual secure entry')
    c.UIParent.GetHeight=function()return 160 end;f.event('DISPLAY_SIZE_CHANGED');f.advance(.25,true)
    assert(main.height*f.db.scale<=160 and not status:IsShown() and status.fullText,'tiny viewport hid mandatory chrome or lost next tooltip data')
    local old,lines=c.GameTooltip,{}
    c.GameTooltip={SetOwner=function()end,AddLine=function(_,line)lines[#lines+1]=line end,Show=function()end}
    if main.nextPreview then
      assert(X.classic,'Retail unexpectedly created the Forever footer preview')
      f.db.locked,f.db.clickThrough=true,true;X.ApplyClickThrough()
      assert(main.nextPreview.mouseEnabled==false and status.fullText,'disabled footer hover lost actual next status')
      f.db.clickThrough=false;X.ApplyClickThrough()
      main.nextPreview.scripts.OnEnter(main.nextPreview)
      assert(lines[1]==status.fullText,'collapsed next status absent from Forever footer tooltip')
    else
      assert(not X.classic and status.fullText,'missing supported footer preview or actual next status')
    end
    c.GameTooltip=old
    c.UIParent.GetHeight=function()return 900 end;f.event('DISPLAY_SIZE_CHANGED');f.advance(.25,true)
    assert(status:IsShown(),'roomy viewport did not restore next line')
    c.GameTooltip={SetOwner=function()end,SetText=function(_,line)lines[1]=line end,Show=function()end}
    status.scripts.OnEnter(status);c.GameTooltip=old
    assert(lines[1]==status.fullText,'visible actual next status tooltip missing in this edition')
    f.O.Aura=function()return{expirationTime=0}end;X.Refresh()
    assert(not status:IsShown() and main.coverageText.points[1][5]==19,'coverage retained next offset without a cast')
  end)

end
