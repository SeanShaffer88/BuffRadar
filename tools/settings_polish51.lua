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
        assert(p[1]=='TOPRIGHT' and p[2]==cfg and p[3]=='TOPRIGHT' and p[5]-cfg.searchToggle.size[2]>cfg.settingsLayout.pages[page].viewport.points[1][5],'Find overlaps page headings')
        assert(p[5]-cfg.searchToggle.size[2]>=cfg.settingsLayout.pages[page].viewport.points[1][5]+8,'toolbar bottom crosses content top')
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
        local row=assert(cfg.settingsLayout.rows[check])
        local lp,cp=label.points[1],check.points[1]
        local inset=assert(check.hitInsets)
        assert(lp[2]==row.frame and cp[2]==row.frame and lp[5]==cp[5]
          and cp[4]+check.size[1]+8<=lp[4] and lp[4]+label.width<=row.frame.width-12
          and label.width>0 and label:GetStringHeight()+8<=row.height,
          'wrapped label escapes its own checkbox row')
        local hitLeft=cp[4]+inset[1]
        local hitRight=cp[4]+check.size[1]-inset[2]
        local hitTop=-cp[5]+inset[3]
        local hitBottom=-cp[5]+check.size[2]-inset[4]
        assert(hitLeft==cp[4] and hitRight==lp[4]+label.width
          and hitRight<=row.frame.width-12 and inset[3]==0 and hitTop == -cp[5]
          and inset[4]==-math.max(0,row.labelHeight-24) and hitBottom<=row.height
          and hitBottom>=-lp[5]+label:GetStringHeight()
          and (not row.help:IsShown() or hitBottom<=-row.help.points[1][5]),
          'checkbox hitbox fails label coverage or escapes its own row')
      end
      local layout=cfg.settingsLayout
      for _,page in ipairs({'look','alerts','buffs','behavior','data','readiness'})do
        local state=layout.pages[page]
        local previous=0
        for _,section in ipairs(state.sections)do
          for _,row in ipairs(state.rows)do if row.section==section.id and row.primary:IsShown()then
            assert(row.top>=previous,'wrapped settings rows overlap')
            assert(row.focusHeight>=math.max(row.kind=='text'and 14 or 24,row.label and row.label:GetStringHeight()or 0)+16,'wrapped label exceeds focus band')
            previous=row.top+row.height
          end end
        end
        assert(previous<=state.height,'translated controls exceed scroll content')
      end
      local fast=layout.rows[cfg.fastAuraCheck];local pull=layout.rows[cfg.pullFlashCheck]
      assert(fast.top+fast.height<=pull.top or pull.top+pull.height<=fast.top,'Fast Aura wraps into pull alert')
      for i=1,8 do f.db.debuffRules[i]={spellID=1000+i,unit='player',encounterID=0}end
      cfg.readiness.Update();X.RefreshConfig()
      for _,row in ipairs(cfg.readiness.rules)do assert(row.remove:IsShown(),'populated rule was hidden')end
      local lastRule=cfg.readiness.rules[8].remove
      local following=cfg.readiness.aura or cfg.readiness.memory
      local a,b=layout.rows[lastRule],layout.rows[following]
      assert(a.top+a.height<=b.top or b.top+b.height<=a.top,'eighth debuff row overlaps following controls')
    end
  end)
end
