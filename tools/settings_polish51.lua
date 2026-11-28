-- Geometry uses a declared approximate 12pt font model, not native WoW metrics.
return function(step,fresh)
  local function New(locale)
    return fresh({},true,function(c)
      c.GetLocale=function()return locale end
      local create=c.CreateFrame
      c.CreateFrame=function(...)
        local frame=create(...);local font=frame.CreateFontString
        frame.CreateFontString=function(...)
          local fs=font(...)
          fs.GetStringWidth=function(self)return #self:GetText():gsub('[\128-\191]','')*6 end
          fs.GetStringHeight=function(self)return math.ceil(self:GetStringWidth()/(self.width or 10000))*14 end
          return fs
        end
        local texture=frame.CreateTexture
        frame.CreateTexture=function(...)
          local t=texture(...);t.SetAllPoints=function(self,target)self.polishAllPoints=target end
          return t
        end
        frame.SetBackdrop=function(self,backdrop)self.polishBackdrop=backdrop end
        frame.SetBackdropColor=function(self,...)self.polishBackground={...}end
        frame.SetHitRectInsets=function(self,...)self.hitInsets={...}end
        return frame
      end
    end)
  end
  step('settings polish: shared toolbar stays above every page through refresh and search',function()
    for _,locale in ipairs({'enUS','deDE'})do
      local f=New(locale);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
      for _,page in ipairs({'look','alerts','buffs','behavior','data','readiness'})do
        cfg.tabBtns[page]:Click();X.RefreshConfig();X.CfgFilter('buff');X.CfgFilter('')
        local p=cfg.searchToggle.points[1]
        assert(p[1]=='TOPRIGHT' and p[2]==cfg and p[3]=='TOPRIGHT' and p[5]==-40,'Find overlaps page headings')
        assert(p[5]-cfg.searchToggle.size[2]>=cfg.panels[page].points[1][3]+8,'toolbar bottom crosses content top')
        assert(cfg.actionsToggle.points[1][2]==cfg.searchToggle,'Actions left the shared toolbar')
      end
      cfg.searchToggle:Click();assert(cfg.searchFooter:IsShown())
      cfg.searchToggle:Click();assert(not cfg.searchFooter:IsShown())
      X.SetPreference('simpleMode',true);assert(not cfg.searchToggle:IsShown() and not cfg.actionsToggle:IsShown())
      X.SetPreference('simpleMode',false);cfg.tabBtns.readiness:Click();assert(cfg.searchToggle:IsShown())
    end
  end)
  step('settings polish: actual panel paint is opaque and explicit opacity survives',function()
    local f=New('enUS');local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
    assert(cfg.polishBackground[4]==1 and cfg:GetAlpha()==1 and cfg.polishBackdrop.bgFile=='Interface\\Buttons\\WHITE8X8','settings root actually paints translucent')
    local parent=cfg:GetParent();while parent do assert(parent:GetAlpha()==1,'settings ancestor is translucent');parent=parent:GetParent()end
    local p=c.CreateFrame('Frame',nil,c.UIParent);p.SetBackdrop=false;X.UIStyle.Register(p,'panel')
    assert(p.uiStyleState.fill.vcolor[4]==1 and p.uiStyleState.fill.polishAllPoints==p,'fallback panel does not paint opaque full coverage')
    local fill=p.uiStyleState.fill;local count=#c.__frames;for _=1,10 do X.UIStyle.Refresh()end
    assert(p.uiStyleState.fill==fill and #c.__frames==count,'style refresh allocated extra surfaces')
    for _,alpha in ipairs({0,.37})do X.UIStyle.Apply(p,'panel',{alpha=alpha});assert(p.uiStyleState.fill.vcolor[4]==alpha)end
    f.db.bgAlpha=.37;X.ApplyAppearance();X.RefreshConfig()
    assert(c.BuffRadarFrame.polishBackground[4]==.37 and cfg.polishBackground[4]==1,'settings changed main opacity or followed it')
    local b=c.CreateFrame('Button',nil,c.UIParent);X.UIStyle.Register(b,'button');assert(b.polishBackground[4]==.97)
  end)
  step('settings polish: wrapped labels and Readiness form have separate measured bands',function()
    for _,locale in ipairs({'enUS','deDE'})do
      local f=New(locale);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
      for _,check in ipairs({cfg.pillCheck,cfg.findCheck,cfg.cityCheck,cfg.townCheck,cfg.consCheck,cfg.fastAuraCheck,cfg.syncCheck,cfg.requestsCheck,cfg.enterCheck,cfg.modClickCheck})do
        local label=check.label;assert(label.points[1][1]=='TOPLEFT','wrapped label still vertically centered')
        assert(label.width<=250 and check.hitInsets and check.hitInsets[3]==0,'wrapped label or hitbox escapes above its row')
      end
      local sortHint,coordination
      for _,fs in ipairs(c.__fontstrings)do
        if fs.text==X.L['role = tanks & leaders · distance = nearest · need = most missing']then sortHint=fs end
        if fs.text==X.L['Coordination']then coordination=fs end
      end
      assert(sortHint and coordination and sortHint.points[1][1]=='TOPLEFT','Sort help has no separate row')
      assert(sortHint.points[1][3]-sortHint:GetStringHeight()>=coordination.points[1][3]+4,'Sort help overlaps Coordination')
      local previous
      for _,check in ipairs({cfg.syncCheck,cfg.requestsCheck,cfg.digestCheck,cfg.queueCheck,cfg.buddyCheck,cfg.readyPostCheck,cfg.weaponCheck,cfg.enterCheck,cfg.clickThroughCheck,cfg.modClickCheck})do
        local y=check.points[1][3]
        if previous then assert(y<=previous-2,'coordination labels overlap their next hit target')end
        previous=y-math.max(24,check.label:GetStringHeight()+2)
      end
      assert(previous>=-502,'translated coordination controls exceed page content')
      assert(cfg.pullFlashCheck.points[1][3]<=cfg.fastAuraCheck.points[1][3]-math.max(24,cfg.fastAuraCheck.label:GetStringHeight()+2)-2,'Fast Aura wraps into the pull alert')
      local last=cfg.readiness.checks[#cfg.readiness.checks]
      local top=last.points[1][3];local bottom=top-math.max(24,last.label:GetStringHeight()+2)
      local encounter
      for _,fs in ipairs(c.__fontstrings)do if fs.text==X.L['Encounter ID (optional)']then encounter=fs end end
      assert(encounter and bottom>=encounter.points[1][3]+8,'controller alert overlaps Encounter ID form')
      for i=1,8 do f.db.debuffRules[i]={spellID=1000+i,unit='player',encounterID=0}end
      cfg.readiness.Update()
      for _,row in ipairs(cfg.readiness.rules)do assert(row.remove:IsShown(),'populated rule was hidden')end
      local lastRule=cfg.readiness.rules[8].remove
      local following=cfg.readiness.aura or cfg.readiness.memory
      assert(lastRule.points[1][3]-lastRule.size[2]>=following.points[1][3]+8,'eighth debuff row overlaps following controls')
    end
  end)
end
