-- Native dropdown text padding is a declared mock contract, not game font proof.
return function(step,fresh)
  local function New(locale,fallback,saved)
    return fresh(saved or {},true,function(c)
      c.GetLocale=function()return locale end
      if fallback then c.__rejectTemplate=function(_,_,template)return template=='WowStyle1DropdownTemplate'end end
      local create=c.CreateFrame
      c.CreateFrame=function(kind,name,parent,template)
        local widget=create(kind,name,parent,template);local font=widget.CreateFontString
        widget.CreateFontString=function(...)
          local text=font(...)
          text.GetStringWidth=function(self)return #self:GetText():gsub('[\128-\191]','')*7 end
          return text
        end
        if kind=='DropdownButton' then
          widget.Text=widget:CreateFontString(nil,'OVERLAY','GameFontHighlight')
          widget.Text.GetWidth=function()return (widget.width or 120)-44 end
          widget.SetDefaultText=function(self,text)self.Text:SetText(text)end
        end
        return widget
      end
    end)
  end
  step('UI followup: visible Simple Mode action and Next status have separate bands',function()
    for _,compact in ipairs({false,true})do
      for _,width in ipairs({180,400})do
        for _,chrome in ipairs({false,true})do
      local f=New('enUS',false,{simpleMode=true,compact=compact,width=width,showTitle=chrome,showStrip=chrome,showCounter=compact,includeSelf=false})
      local X,c=f.X,f.client;f.units.party1=nil;f.O.Aura=function(unit)if unit=='player'then return {expirationTime=0}end end;X.Refresh();assert(X.Core.EntryCount()==1,'footer fixture is not one recipient');local button=c.BuffRadarNextButton;local frame=c.BuffRadarFrame
      assert(button:GetParent()==c.UIParent and button:GetAlpha()==1 and button.height==26,'fixture omitted actual blue secure action')
      assert(frame.nextStatus.fullText and frame.nextStatus:IsShown(),'fixture omitted actual Next target status')
      assert(frame.nextStatus.points[1][5]>=button.points[1][5]+button.height+4,'blue action overlaps Next status')
      local pre,post=button.scripts.PreClick,button.scripts.PostClick
      local guid,unit,spell,macro=button.entry.guid,button:GetAttribute('unit'),button:GetAttribute('spell'),button:GetAttribute('macrotext')
      for _=1,3 do X.SetPreference('simpleMode',false);f.advance(.25,true);X.SetPreference('simpleMode',true);f.advance(.25,true)end
      assert(c.BuffRadarNextButton==button and button.scripts.PreClick==pre and button.scripts.PostClick==post,'mode toggle replaced secure action or hooks')
      assert(frame.nextStatus.points[1][5]>=button.points[1][5]+button.height+4,'mode toggle retained stale footer')
      assert(button.entry.guid==guid and button:GetAttribute('unit')==unit and button:GetAttribute('spell')==spell and button:GetAttribute('macrotext')==macro,'footer layout changed armed cast identity')
      local point=button.points[1];c.__combat=true;f.event('PLAYER_REGEN_DISABLED');X.ApplySimpleMode(true)
      assert(button.points[1]==point,'combat moved secure action')
      c.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true);X.Refresh()
      assert(frame.nextStatus.points[1][5]>=button.points[1][5]+button.height+4,'combat resume retained stale footer')
      f.db.showTitle=false;f.db.showStrip=false;f.db.showRoleTabs=false;X.ApplyRowLayout()
      c.UIParent.GetHeight=function()return 92 end;f.event('DISPLAY_SIZE_CHANGED');f.advance(.25,true);X.Refresh()
      assert(frame.height<=92 and button.points[1][5]>=0 and button.points[1][5]+button.height<=frame.height,'tiny viewport puts action outside window')
      if frame.nextStatus:IsShown()then assert(frame.nextStatus.points[1][5]>=button.points[1][5]+button.height+4)end
      local lines,owner,shown={},nil,false
      c.GameTooltip={SetOwner=function(_,widget)owner=widget;lines={}end,GetOwner=function()return owner end,
        ClearLines=function()lines={}end,IsShown=function()return shown end,
        AddLine=function(_,line)lines[#lines+1]=line end,Show=function()shown=true end,Hide=function()shown=false end}
      button.scripts.OnEnter(button);assert(lines[1]==frame.nextStatus.fullText,'tiny footer lost actual target tooltip')
      local oldLine=lines[1];f.units.party2[1]='Cora';X.Refresh()
      assert(shown and lines[1]==frame.nextStatus.fullText and lines[1]~=oldLine,'hovered blue tooltip retained old recipient')
      c.__combat=true;f.event('PLAYER_REGEN_DISABLED');assert(not shown,'combat retained blue target tooltip')
      c.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true);X.Refresh();button.scripts.OnEnter(button)
      f.O.UnitIsDeadOrGhost=function()return true end;f.event('PLAYER_DEAD');assert(not shown,'death retained blue target tooltip')
      f.O.UnitIsDeadOrGhost=function()return false end;f.event('PLAYER_ALIVE');f.advance(.25,true);X.Refresh();button.scripts.OnEnter(button)
      f.units.party2=nil;X.Refresh();assert(not shown,'empty queue retained blue target tooltip');assert(X.Core.EntryCount()==0 and not button.entry and not frame.nextStatus:IsShown(),'empty queue kept an armed action or stale status')
        end
      end
    end
  end)
  step('UI followup: localized minimap checkbox stays in its left column',function()
    for _,locale in ipairs({'enUS','deDE','frFR','esES','ruRU','zhCN'})do
      local f=New(locale);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
      local check=cfg.minimapCheck
      assert(check.label:GetText()==X.L['Minimap button'],'long minimap instruction crowds Idle Fade')
      local a,b=cfg.settingsLayout.rows[check],cfg.settingsLayout.rows[cfg.fadeSlider]
      assert(a.top+a.height<=b.top or b.top+b.height<=a.top,'minimap label overlaps Idle Fade row')
    end
  end)
  step('UI followup: native and fallback scales retain the complete custom value',function()
    for _,locale in ipairs({'enUS','deDE','frFR','esES','ruRU','zhCN'})do
      for _,fallback in ipairs({false,true})do
        local f=New(locale,fallback,{scale=1.23,cfgScale=1.23});local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
        for _,value in ipairs({.51,1.23,1.99,2})do
          f.db.scale=value;f.db.cfgScale=value;X.RefreshConfig()
        for _,control in ipairs({cfg.scaleDrop,cfg.cfgScaleDrop})do
          local percent=math.floor(value*100+.5)..'%'
          local expected=value==2 and percent or string.format(X.L['Custom (%s)'],percent)
          if fallback then
            assert(control:GetText()==expected,'fallback dropped custom scale distinction')
            assert(control.size[1]>=160,'fallback scale remains narrow')
          else
            assert(control.Text:GetText()==expected,'native text region lost custom value')
            assert(control.Text:GetStringWidth()<=control.Text:GetWidth(),'native scale text is clipped by arrow/padding')
            assert(control.width>=160 and control.width<=230,'native scale escaped bounded width')
          end
        end
        assert(f.db.scale==value and f.db.cfgScale==value,'scale picker changed custom settings')
        for _,control in ipairs({cfg.scaleDrop,cfg.cfgScaleDrop})do
          local row=cfg.settingsLayout.rows[control];local point=control.points[1]
          assert(point[1]=='TOPLEFT' and point[4]+(control.width or control.size[1])<=row.frame.width,'scale picker enters scroll gutter')
        end
        local a,b=cfg.settingsLayout.rows[cfg.pillCheck],cfg.settingsLayout.rows[cfg.themeBtn]
        assert(a.top+a.height<=b.top or b.top+b.height<=a.top,'theme button overlaps pill label')
        end
      end
    end
  end)
end
