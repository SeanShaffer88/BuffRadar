-- Regression coverage for the 1.29.3 audit fixes.
return function(step, fresh, _, _, forever)
  step('audit 1.29.3: filling settings preserves accepted precision and records no edit',function()
    local f=fresh({dbVersion=31,bgAlpha=.934,idleFade=33.4},true)
    local X,c,db=f.X,f.client,f.db
    local body=assert(X.Export());local imported=fresh({dbVersion=31},true)
    assert(imported.X.Import(body),'valid fractional export was refused')
    local snapshot=assert(X.ProfileSnapshot());local history=#X.Preferences.History()
    local reads=0;f.O.AuraList=function()reads=reads+1;return {}end
    X.OpenConfig(true)
    local cfg=c.BuffRadarConfig
    for _,page in ipairs({'look','sound','buffs','beh','data','readiness'})do
      if cfg.tabBtns[page] then cfg.tabBtns[page]:Click()end
      X.RefreshConfig()
    end
    imported.X.OpenConfig(true)
    assert(db.bgAlpha==.934 and db.idleFade==33.4,'opening settings rounded valid saved preferences')
    assert(imported.db.bgAlpha==.934 and imported.db.idleFade==33.4,'opening settings rounded valid imported preferences')
    assert(X.ProfileSnapshot()==snapshot and #X.Preferences.History()==history,'paint changed profile/history')
    assert(reads==0,'filling settings triggered an aura scan')
    local original=cfg.slider.SetValue
    cfg.syncingSliders='outer'
    cfg.slider.SetValue=function()error('injected refresh failure')end
    assert(not pcall(X.RefreshConfig) and cfg.syncingSliders=='outer','failed refresh lost its prior guard')
    cfg.slider.SetValue=original;cfg.syncingSliders=nil;X.RefreshConfig()
    assert(cfg.syncingSliders==nil,'refresh left its guard active')
    cfg.slider:SetValue(35)
    assert(db.bgAlpha==.35 and #X.Preferences.History()==history+1,'real slider input or undo capture stopped working')
  end)

  step('audit 1.29.3: group threshold range and native-style clamping preserve slash values',function()
    if not forever then return end
    local f=fresh({},true);local X,c,db=f.X,f.client,f.db
    f.slash('groupcast 30');assert(db.groupCastMin==30,'real slash did not accept 30')
    local create=c.CreateFrame
    c.CreateFrame=function(kind,...)
      local frame=create(kind,...)
      if kind=='Slider' then
        local set=frame.SetValue
        frame.SetMinMaxValues=function(self,lo,hi)self.auditLow,self.auditHigh=lo,hi end
        frame.GetMinMaxValues=function(self)return self.auditLow,self.auditHigh end
        frame.SetValue=function(self,value)return set(self,math.max(self.auditLow or -math.huge,math.min(self.auditHigh or math.huge,value)))end
      end
      return frame
    end
    X.OpenConfig(true);local cfg=c.BuffRadarConfig
    assert(cfg.gcSlider.auditLow==2 and cfg.gcSlider.auditHigh==40,'group threshold slider disagrees with schema')
    assert(db.groupCastMin==30,'native-style clamp rewrote a slash value on open')
    cfg.gcSlider:SetValue(40);assert(db.groupCastMin==40,'slider maximum unavailable')
    cfg.gcSlider:SetValue(2);assert(db.groupCastMin==2,'slider minimum unavailable')
  end)

  step('audit 1.29.3: Lite charge watches do no optional work and resume when disabled',function()
    if not forever then return end
    local f=fresh({dbVersion=31,liteMode=true},false);local c,X=f.client,f.X;local reads=0
    c.C_UnitAuras.GetPlayerAuraBySpellID=function(id)
      reads=reads+1;if id==588 then return {name='Inner Fire',applications=1,spellId=588}end
    end
    local before=#f.messages
    X.Readiness.OnAuraUpdate();for _=1,20 do f.event('UNIT_AURA','player')end
    assert(reads==0 and #f.messages==before,'Lite mode read charge auras or warned')
    assert(X.SetPreference('liteMode',false,'ui'));f.advance(.11)
    X.Readiness.OnAuraUpdate();assert(reads>0,'disabling Lite did not restore charge watch')
    local expected=string.format(X.L['Low charges: %s (%d remaining).'],'Inner Fire',1)
    local warned=false;for i=before+1,#f.messages do if f.messages[i]:find(expected,1,true)then warned=true end end
    assert(warned,'normal charge warning stopped working')
  end)

  step('audit 1.29.3: profile preset and aura refusals never report a successful future-save write',function()
    local f=fresh({dbVersion=31,scale=1},true);local X,c=f.X,f.client
    local original=c.BuffRadarDB
    original.profiles.Named=assert(X.ProfileSnapshot());original.dbVersion=900;original.scale=1.7
    assert(X.Settings.Load(true)=='future');local live=X.GetDB();assert(live~=original)
    local ok,why=X.LoadProfile('Named');assert(ok==false and why,'LoadProfile ignored the protected writer refusal')
    local before=#f.messages;f.slash('profile load Named');f.slash('preset solo')
    local preset,presetWhy=X.ApplyPreset('solo');assert(preset==false and presetWhy,'ApplyPreset ignored the protected writer refusal')
    local aura,auraWhy=X.Readiness.SetAura(12345);assert(aura==false and auraWhy,'SetAura ignored the protected writer refusal')
    assert(live.scale==1.7 and live.readinessAura==0 and original.scale==1.7 and original.dbVersion==900,'future save/live state changed')
    for i=before+1,#f.messages do
      assert(not f.messages[i]:find(string.format(X.L['Profile loaded: %s'],'Named'),1,true),'native slash claimed profile success')
      assert(not f.messages[i]:find(string.format(X.L['Preset applied: %s (window and behavior only; buff toggles kept).'],'solo'),1,true),'native slash claimed preset success')
    end
    local current=fresh({dbVersion=31},true)
    current.db.profiles.Same=assert(current.X.ProfileSnapshot())
    assert(current.X.LoadProfile('Same'),'unchanged valid profile was mistaken for refusal')
    assert(current.X.ApplyPreset('solo'),'ordinary preset stopped working')
    assert(current.X.Readiness.SetAura(12345) and current.db.readinessAura==12345,'ordinary aura write stopped working')
  end)

  step('audit 1.29.3: unsafe exits reset visit bookkeeping without emitting or queuing alerts',function()
    if not forever then return end
    for _,reason in ipairs({'dead','combat','lite'})do
      local f=fresh({dbVersion=31,liteMode=false,consumables=true,enterFlash=true},false)
      local c,X=f.client,f.X;local context='dungeon';X.Context=function()return context end
      X.ObserveConsumables=function()local out={};for _,def in ipairs(X.CONS_DEFS)do out[def.key]=false end;return out end
      local function count()
        local n=0;local prefix=X.L['Readiness alert: %s']:match('^(.-)%%s')
        for _,message in ipairs(f.messages)do if message:find(prefix,1,true)then n=n+1 end end;return n
      end
      X.Readiness.Check('entry');assert(count()==1,'first entry did not alert')
      context='solo'
      if reason=='dead' then f.O.UnitIsDeadOrGhost=function()return true end
      elseif reason=='combat' then c.__combat=true else f.db.liteMode=true end
      X.Readiness.Check('entry');assert(count()==1,'unsafe exit emitted an alert')
      f.O.UnitIsDeadOrGhost=function()return false end;c.__combat=false;f.db.liteMode=false
      context='dungeon';X.Readiness.Check('entry');assert(count()==2,'unsafe exit left the prior visit latched: '..reason)
      context='unknown';X.Readiness.Check('entry');context='dungeon';X.Readiness.Check('entry')
      assert(count()==2,'unknown context invented a new visit')
      context='solo';X.Readiness.Check('entry');context='dungeon';f.db.enterFlash=false;X.Readiness.Check('entry')
      assert(count()==2,'disabled entry reminders emitted')
      f.db.enterFlash=true;X.Readiness.Check('entry');assert(count()==2,'enabling entry alerts queued the old visit')
      context='solo';X.Readiness.Check('entry')
      if reason=='dead' then f.O.UnitIsDeadOrGhost=function()return true end
      elseif reason=='combat' then c.__combat=true else f.db.liteMode=true end
      context='dungeon';X.Readiness.Check('entry')
      f.O.UnitIsDeadOrGhost=function()return false end;c.__combat=false;f.db.liteMode=false
      X.Readiness.Check('entry');assert(count()==2,'safe resume queued an unsafe entry: '..reason)
      X.Readiness.Check('ready');assert(count()==3,'ready-check reminders changed')
    end
  end)

  step('pet chat: mute personal reminders without changing other checks or pet rows', function()
    if not forever then return end
    local f=fresh({pets=true},false)
    local X,c,db=f.X,f.client,f.db
    local oldExists=c.UnitExists
    local pet, mood=false, 1
    c.UnitExists=function(unit) if unit=='pet' then return pet end;return oldExists(unit) end
    c.C_PetInfo={GetPetHappiness=function()return mood end}
    X.UnitClassToken=function()return 'HUNTER' end
    f.O.UnitIsDeadOrGhost=function()return false end
    local function mentions(text, since)
      for i=since+1,#f.messages do
        if f.messages[i]:find(text,1,true) then return true end
      end
      return false
    end
    assert(db.petChat==true,'existing users must keep the default')
    local before=#f.messages
    f.event('UNIT_PET','player')
    assert(mentions(X.L['Active pet'],before),'default reminder missing')
    f.slash('petchat off')
    assert(db.petChat==false and db.pets==true,'chat and group rows share a setting')
    local persisted=fresh({petChat=db.petChat,pets=db.pets},false)
    assert(persisted.db.petChat==false and persisted.db.pets==true,'reload lost the choice')
    db.consumables=false;db.weaponWatch=true
    X.WeaponCoatingState=function()return 'missing' end
    before=#f.messages
    f.event('UNIT_PET','player')
    pet=true;f.event('UNIT_HAPPINESS','pet')
    X.Readiness.Check('ready')
    assert(not mentions(X.L['Active pet'],before) and not mentions(X.L['Pet happiness'],before),
      'muted pet reminder printed')
    assert(mentions(X.L['Temporary weapon coating'],before),'other readiness reminders were muted')
    local personal=assert(X.Readiness.Personal())
    local active, happiness=false,false
    for _,row in ipairs(personal.personal)do
      if row.text==X.L['Active pet'] then active=true end
      if row.text==X.L['Pet happiness'] then happiness=true end
    end
    assert(active and happiness,'personal readiness display changed')
    X.OpenConfig(true)
    local cfg=c.BuffRadarConfig
    local widget=assert(cfg.petChatCheck)
    assert(cfg.settingsLayout.rows[widget].page=='alerts','not shown in Alerts')
    assert(not widget:GetChecked(),'setting does not reflect chat choice')
    cfg.tabBtns.alerts:Click()
    widget:SetChecked(true)
    widget:GetScript('OnClick')(widget)
    assert(db.petChat==true and db.pets==true,'checkbox did not re-enable pet chat')
    before=#f.messages
    X.Readiness.Check('pet')
    assert(mentions(X.L['Pet happiness'],before),'pet happiness reminder did not resume')
    X.UnitClassToken=function()return 'WARLOCK' end
    pet=false;before=#f.messages
    X.Readiness.Check('pet')
    assert(mentions(X.L['Active pet'],before),'Warlock reminder did not resume')
  end)
end
