return function(step,fresh,TestClient,LoadClient)
  -- Arm the next button, then enter combat the way the client does: lockdown
  -- and the edge event, with the secure snippets clearing the attributes
  -- behind the addon's display cache.
  local function Armed(saved)
    local f=fresh(saved or {},true)
    f.advance(.25,true);f.advance(.25,true)
    local b=f.client.BuffRadarNextButton
    assert(b:GetAttribute('type') and b:GetAttribute('unit'),'safe client did not arm the next button')
    f.client.__combat=true;f.event('PLAYER_REGEN_DISABLED')
    b.attrs.type,b.attrs.unit=nil,nil
    return f,b
  end
  step('audit core: combat latch releases on the UI tick when the combat flag lags the event',function()
    local f,b=Armed()
    if type(f.client.__ticker)~='function' then return end  -- no UI tick on this client
    f.client.__combat=false
    f.O.UnitAffectingCombat=function(u)return u=='player' end
    f.event('PLAYER_REGEN_ENABLED')
    assert(f.X.combatLatch,'latch released while the client still reported combat')
    f.O.UnitAffectingCombat=nil
    f.advance(1.5,true);f.advance(.25,true);f.advance(.25,true)
    assert(not f.X.combatLatch,'UI tick never released the lagging combat latch')
    assert(b:GetAttribute('type') and b:GetAttribute('unit'),'next button stayed disarmed after the latch released')
  end)
  step('audit core: dying in combat re-arms click buttons after revival',function()
    local f,b=Armed()
    f.O.UnitIsDeadOrGhost=function(u)return u=='player' end
    f.event('PLAYER_DEAD')
    f.client.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true)
    assert(not b:GetAttribute('type'),'dead player armed the next button')
    f.O.UnitIsDeadOrGhost=function()return false end
    f.event('PLAYER_ALIVE');f.advance(.25,true);f.advance(.25,true)
    assert(b:GetAttribute('type') and b:GetAttribute('unit'),'revival kept the cleared secure attributes')
  end)
  step('audit core: interaction distance is never probed in combat',function()
    local f=fresh({simpleMode=false,performanceMode=false},true)
    local c,X=f.client,f.X
    local calls=0
    c.IsSpellInRange=function()return nil end
    if c.C_Spell then c.C_Spell.IsSpellInRange=function()return nil end end
    f.O.UnitInRange=function()return nil,false end
    c.CheckInteractDistance=function()calls=calls+1;return 1 end
    f.advance(.25,true)
    c.__combat=true;f.event('PLAYER_REGEN_DISABLED');calls=0
    local out={}
    X.FilterInRange('party1',{f.mana},out,false)
    X.FilterInRange('party1',{f.mana},out,false,true)
    X.GroupSpellInRange(f.mana,'party1',false)
    if X.ApiCheck then X.ApiCheck(true) end
    f.advance(1.5,true)
    assert(calls==0,'CheckInteractDistance ran in combat '..calls..' time(s)')
    c.__combat=false;f.event('PLAYER_REGEN_ENABLED')
    X.FilterInRange('party1',{f.mana},out,false)
    assert(calls>0,'out-of-combat fallback no longer consults interaction distance')
  end)
end
