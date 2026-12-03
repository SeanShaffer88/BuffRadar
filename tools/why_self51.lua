-- Actual Why diagnostics; no queue or casting policy is changed by this fix.
return function(step,fresh,_,_,forever)
  local hint='Self-buff tracking is off for shared buffs. Enable Buff myself first in Buffs > Self & Order, or use /br self. Self-only buffs are still checked.'
  local none='No missing enabled self-only buffs were found.'
  local function New(saved,locale)
    saved=saved or {};saved.enabled={FORTITUDE=true,DIVINE_SPIRIT=true,INNER_FIRE=true,SHADOWGUARD=false}
    return fresh(saved,true,function(c)
      if locale then c.GetLocale=function()return locale end end
      c.IsPlayerSpell=function(id)return id==1243 or id==14752 or id==588 end
    end)
  end
  local function Explain(f,unit)
    unit=unit or 'player';local c,X=f.client,f.X;local name=f.units[unit][1]
    local lines={};X.ExplainPlayer({unit=unit,full=name..'-Realm',short=name,group=true,guid=f.O.UnitGUID(unit)},function(line)lines[#lines+1]=line end,true,true)
    return table.concat(lines,'\n'),lines
  end
  local function PresentSelfOnly(f)
    f.O.Aura=function(unit,name)if unit=='player'and name=='Inner Fire'then return {expirationTime=0}end;return nil end
    f.X.Refresh()
  end
  step('Why self: shared tracking off is explicit and never claims all buffs checked',function()
    for _,locale in ipairs({'enUS','deDE','frFR','esES','ruRU','zhCN'})do
      local f=New({includeSelf=false},locale);PresentSelfOnly(f)
      local before=f.X.Export();local usage=f.X.Preferences.Usage().transactions
      local count=f.X.Core.EntryCount();local button=f.client.BuffRadarNextButton
      local unit,spell,macro=button:GetAttribute('unit'),button:GetAttribute('spell'),button:GetAttribute('macrotext')
      local scan,blessing,realm=f.X.scanUnit,f.X.blessingScanUnit,f.X.Ignore.realm
      local packets=f.client.__addonSent and #f.client.__addonSent or 0
      local text,lines=Explain(f);local contexts=0
      for _,line in ipairs(lines)do if line==f.X.L[hint]then contexts=contexts+1 end end
      assert(contexts==1,'Why omitted or duplicated shared-self-off remedy')
      local caption=f.X.L['Buff myself first (all buffs that suit me)']
      local boundary=caption:find(' (',1,true)or caption:find('（',1,true)
      local label=boundary and caption:sub(1,boundary-1)or caption
      assert(f.X.L[hint]:find(label,1,true) and f.X.L[hint]:find(f.X.L['Buffs'],1,true)
        and f.X.L[hint]:find(f.X.L['Self & Order'],1,true),'localized remedy does not name its existing controls')
      assert(not text:find(string.format(f.X.L['%s already has every buff you can give them.'],'Me'),1,true),'Why falsely claimed every buff was checked')
      if forever then assert(text:find(f.X.L[none],1,true),'Why omitted scoped self-only result')end
      assert(f.X.Export()==before and f.X.Preferences.Usage().transactions==usage,'Why changed saved settings')
      assert(f.X.Core.EntryCount()==count and button:GetAttribute('unit')==unit and button:GetAttribute('spell')==spell and button:GetAttribute('macrotext')==macro,'Why changed queue or armed target')
      assert(f.X.scanUnit==scan and f.X.blessingScanUnit==blessing and f.X.Ignore.realm==realm,'Why did not restore diagnostic cache markers')
      assert((f.client.__addonSent and #f.client.__addonSent or 0)==packets,'Why sent network traffic')
    end
  end)
  step('Why self: missing self-only unknown and cooldown reasons remain authoritative',function()
    if not forever then return end
    local f=New({includeSelf=false});f.X.Refresh()
    local text=Explain(f)
    assert(text:find(f.X.L[hint],1,true) and text:find('Inner Fire',1,true),'missing self-only buff lost its explanation')
    assert(not text:find(f.X.L[none],1,true),'missing self-only buff was called covered')
    f.O.Aura=function(unit,name)if unit=='player'and name=='Inner Fire'then error('declared aura refusal')end;return nil end
    f.O.AuraList=function()error('declared index refusal')end
    text=Explain(f)
    assert(text:find(string.format(f.X.L['%s: buff information is unavailable.'],'Me'),1,true) and not text:find(f.X.L[none],1,true),'unknown self-only aura was called covered')
    f.O.Aura=function()return nil end;f.O.AuraList=nil
    f.client.GetSpellCooldown=function(name)if name=='Inner Fire'then return f.client.GetTime(),60,1 end;return 0,0,1 end
    text=Explain(f)
    assert(text:find(string.format(f.X.L['%s needs %s, but those spells are on cooldown.'],'Me','Inner Fire'),1,true),'cooldown self-only explanation was masked')
  end)
  step('Why self: alias still diagnoses player when name APIs are unreadable',function()
    local f=New({includeSelf=false});PresentSelfOnly(f)
    f.O.UnitFullName=function(unit)if unit=='player'then return nil end end
    f.O.UnitName=function(unit)if unit=='player'then return nil end end
    local before=#f.messages
    f.slash('why me')
    local output=table.concat(f.messages,'\n',before+1)
    assert(output:find(f.X.L[hint],1,true),'self alias did not reach self-buff diagnosis')
    assert(not output:find('no readable player matches',1,true),'self alias still required readable player name')
    assert(output:find(f.X.L['Self'],1,true),'self alias did not label the player it checked')
    if forever then assert(output:find(f.X.L[none],1,true),'self alias did not explain the current self-only state')end
    f.slash('why self')
    assert(not f.messages[#f.messages]:find('no readable player matches',1,true),'self alias variant required a name')
  end)
  step('Why self: ignore session and invalid recipient retain rejection precedence',function()
    local f=New({includeSelf=false});PresentSelfOnly(f)
    f.X.Ignore.Add('Me-Realm');local text=Explain(f)
    assert(not text:find(f.X.L[hint],1,true) and text:find(string.format(f.X.L['%s is on your ignore list, so they are never listed. /br unignore %s undoes it.'],'Me','Me'),1,true),'permanent ignore lost precedence')
    local key=f.X.Ignore.Key('Me-Realm')
    f.X.Ignore.Remove('Me-Realm');f.X.session[key]=true;text=Explain(f)
    assert(not text:find(f.X.L[hint],1,true) and text:find(string.format(f.X.L['%s is ignored for this session only (Shift+right-click on a row). It clears when you reload.'],'Me'),1,true),'session ignore lost precedence')
    f.X.session[key]=nil;f.O.UnitIsDeadOrGhost=function(unit)return unit=='player'end
    text=Explain(f);assert(not text:find(f.X.L[hint],1,true) and text:find(string.format(f.X.L["%s can't be buffed right now (dead, offline, in combat, charmed or in another phase), so they are not listed."],'Me'),1,true),'invalid recipient gained self-tracking context')
  end)
  step('Why self: enabled self and other players keep existing coverage wording',function()
    local f=New({includeSelf=true});f.O.Aura=function()return {expirationTime=0}end;f.X.Refresh()
    local text=Explain(f)
    assert(not text:find(f.X.L[hint],1,true) and text:find(string.format(f.X.L['%s already has every buff you can give them.'],'Me'),1,true),'enabled-self coverage wording changed')
    f.db.includeSelf=false;text=Explain(f,'party1')
    assert(not text:find(f.X.L[hint],1,true) and text:find(string.format(f.X.L['%s already has every buff you can give them.'],'Alia'),1,true),'ally coverage wording changed')
    if forever then
      f.units.party1={'Alia','PRIEST'};f.X.SetAssignmentEnabled(true);f.X.SetAssignment('PRIEST','ALL',false)
      text=Explain(f,'party1')
      assert(not text:find(f.X.L[hint],1,true) and text:find(f.X.L[': no enabled buffs apply under the selected class or role assignment.'],1,true),'class None ally reason changed')
      f.db.includeSelf=true;text=Explain(f)
      assert(text:find(string.format(f.X.L['%s already has every buff you can give them.'],'Me'),1,true),'class None stopped bypassing self')
    end
  end)
end
