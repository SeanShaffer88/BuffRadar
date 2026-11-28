-- Audit regressions execute the actual modules through isolated fake clients.
return function(step, fresh, _, _, forever)
  local function covered(f, expiry)
    f.client.GetSpellCooldown=function() return 0,0,1 end
    if f.client.C_Spell then f.client.C_Spell.GetSpellCooldown=function() return {startTime=0,duration=0,isEnabled=true} end end
    f.O.Aura=function(_, spell)
      if spell=="Power Word: Fortitude" then return {expirationTime=expiry} end
      if spell==f.mana then return {expirationTime=0} end
    end
    f.X.Refresh(); f.advance(0.25,true); f.advance(0.25,true); f.X.Refresh()
  end
  step("audit deadlines: quiet aura crosses forecast then rebuff without events",function()
    local f=fresh({forecastSeconds=35,rebuff=30,scanThrottle=false},true)
    if not f.client.C_Timer then return end
    covered(f,180)
    assert(f.api.GetSummary().actionable==0,"initially covered")
    f.advance(45,true);f.advance(0.25,true)
    assert(f.api.GetSummary().expiring==3,"quiet forecast boundary ignored")
    f.advance(5,true);f.advance(0.25,true)
    assert(f.api.GetSummary().actionable>0,"quiet rebuff boundary ignored")
  end)
  step("audit deadlines: solo long aura honors per buff threshold",function()
    local f=fresh({forecastSeconds=0,rebuff=30,rebuffPer={FORTITUDE=60}},false)
    if not f.client.C_Timer then return end
    covered(f,800)
    f.advance(640,true);f.advance(0.25,true)
    assert(f.api.GetSummary().actionable>0,"long solo per buff boundary ignored")
  end)
  step("audit hardware: missing cleanup or timer never starts output",function()
    for _,missing in ipairs({'timer','vibration','led','color'}) do
      local f=fresh({gamepadAlert=true},false)
      local starts=0
      f.client.C_GamePad={IsEnabled=function()return true end,SetVibration=function()starts=starts+1 end,
        StopVibration=function()end,SetLedColor=function()starts=starts+1 end,ClearLedColor=function()end}
      f.client.CreateColor=function()return {} end
      if missing=='timer' then f.client.C_Timer=nil
      elseif missing=='vibration' then f.client.C_GamePad.StopVibration=nil;f.client.C_GamePad.SetLedColor=nil
      elseif missing=='led' then f.client.C_GamePad.ClearLedColor=nil;f.client.C_GamePad.SetVibration=nil
      else f.client.CreateColor=function()error('color unavailable')end;f.client.C_GamePad.SetVibration=nil end
      assert(pcall(f.X.GamepadAlert),'hardware guard raised')
      assert(starts==0,'output started without cleanup prerequisites')
    end
  end)
  step("audit deadlines: longest equivalent prevents early rebuff and expires cleanly",function()
    if not forever then return end -- Retail Fortitude has no group-equivalent family.
    local f=fresh({forecastSeconds=35,rebuff=30},true)
    covered(f,500)
    f.O.Aura=function(_,spell)
      if spell=="Power Word: Fortitude" then return {expirationTime=180} end
      if spell=="Prayer of Fortitude" then return {expirationTime=500} end
      if spell==f.mana then return {expirationTime=0} end
    end
    f.X.Refresh();f.advance(55,true);f.advance(0.25,true)
    assert(f.api.GetSummary().actionable==0,"short equivalent scheduled loss of longer coverage")
    f.advance(345,true);f.advance(0.25,true)
    assert(f.api.GetSummary().expiring==0,"expired forecast remained after final boundary")
    local scans=f.X.timings.scan.n
    for _=1,10 do f.advance(0.25,true) end
    assert(f.X.timings.scan.n==scans,"expired aura caused timer storm")
  end)
  step("audit deadlines: retry suppression ends on a quiet client",function()
    local f=fresh({rebuff=30},true)
    covered(f,0)
    f.O.Aura=function(_,spell) if spell==f.mana then return {expirationTime=0} end end
    for _,unit in ipairs({'player','party1','party2'}) do f.X.failedTargets[f.O.UnitGUID(unit)]=f.client.GetTime()+5 end
    f.X.Refresh();assert(f.api.GetSummary().actionable==0,"failed recipients not suppressed")
    f.advance(5.25,true);f.advance(0.25,true)
    assert(f.api.GetSummary().actionable>0,"failed recipients never became eligible")
  end)
  step("audit deadlines: permanent and unknown durations create no continuing wakeups",function()
    for _,expiry in ipairs({0,-1}) do
      local f=fresh({forecastSeconds=35,rebuff=30},true)
      covered(f,expiry==0 and 0 or nil)
      local scans=f.X.timings.scan.n
      for _=1,20 do f.advance(1.5,true) end
      assert(f.X.timings.scan.n==scans,"uncertain/permanent duration kept scanning")
    end
  end)
  step("audit deadlines: earlier replacement works with After alone",function()
    local f=fresh({rebuff=30,forecastSeconds=0},false)
    f.client.C_Timer.NewTicker=nil;f.client.__ticker=nil
    local after=f.client.C_Timer.After
    local pending,peak,calls=0,0,0
    f.client.C_Timer.After=function(delay,callback)
      if delay>0.25 then
        pending=pending+1;peak=math.max(peak,pending);calls=calls+1
        return after(delay,function()pending=pending-1;callback()end)
      end
      return after(delay,callback)
    end
    covered(f,800)
    local scans=f.X.timings.scan.n
    for _=1,5 do f.advance(1,false) end
    assert(f.X.timings.scan.n==scans and calls<=5 and peak==1,"After-only maintenance scanned or multiplied callbacks")
    f.O.Aura=function(_,spell) if spell=="Power Word: Fortitude" then return {expirationTime=f.client.GetTime()+32} end
      if spell==f.mana then return {expirationTime=0} end end
    f.X.Refresh()
    for _=1,20 do f.X.Core.QueueRefresh() end
    f.advance(0.25,false)
    local expiry=f.client.GetTime()+32
    f.O.Aura=function(_,spell) if spell=="Power Word: Fortitude" then return {expirationTime=expiry} end
      if spell==f.mana then return {expirationTime=0} end end
    for _=1,5 do f.advance(1,false) end
    f.advance(0.25,false)
    assert(f.api.GetSummary().actionable>0,"earlier After-only replacement slept until old deadline")
    assert(peak==1,"event burst spawned parallel physical deadline callbacks")
  end)
  step("audit deadlines: suspended callbacks do not scan and resume rebuilds",function()
    for _,event in ipairs({'PLAYER_REGEN_DISABLED','PLAYER_DEAD'}) do
      local f=fresh({forecastSeconds=35,rebuff=30},true)
      covered(f,180);f.event(event)
      local scans=f.X.timings.scan.n
      f.advance(90,true);f.advance(0.25,true)
      assert(f.X.timings.scan.n==scans,"suspended deadline scanned")
      if event=='PLAYER_DEAD' then f.O.UnitIsDeadOrGhost=function()return false end end
      f.event(event=='PLAYER_DEAD' and 'PLAYER_ALIVE' or 'PLAYER_REGEN_ENABLED')
      f.advance(0.25,true)
      assert(f.api.GetSummary().actionable>0,"resume did not rebuild expired queue")
    end
  end)
  step("audit deadlines: cancellable timers ignore stale and early callbacks",function()
    local f=fresh({forecastSeconds=0,rebuff=30},false)
    local timers={}
    f.client.C_Timer.NewTimer=function(delay,callback)
      local timer={delay=delay,callback=callback};function timer:Cancel()self.cancelled=true end
      timers[#timers+1]=timer;return timer
    end
    covered(f,800)
    local stale=timers[#timers]
    f.X.Refresh();assert(stale.cancelled,"replaced native timer was not cancelled")
    local scans=f.X.timings.scan.n
    stale.callback();assert(f.X.timings.scan.n==scans,"cancelled callback refreshed")
    local early=timers[#timers];early.callback()
    assert(f.X.timings.scan.n==scans and #timers>1,"early timer scanned instead of rearming")
    f.event('PLAYER_REGEN_DISABLED');timers[#timers].callback()
    assert(f.X.timings.scan.n==scans,"cancelled combat timer refreshed")
  end)
  step("audit hardware: throwing scheduling rolls back newly started output",function()
    local f=fresh({gamepadAlert=true},false)
    local started,stopped,lit,cleared=0,0,0,0
    f.client.C_GamePad={IsEnabled=function()return true end,
      SetVibration=function()started=started+1 end,StopVibration=function()stopped=stopped+1 end,
      SetLedColor=function()lit=lit+1 end,ClearLedColor=function()cleared=cleared+1 end}
    f.client.CreateColor=function()return {} end
    f.client.C_Timer.After=function()error('timer unavailable')end
    assert(pcall(f.X.GamepadAlert),'throwing scheduling aborted refresh')
    assert(started==1 and stopped==1 and lit==1 and cleared==1,'new output was left active')
    f.advance(3,false)
    f.client.C_GamePad.SetVibration=function()error('hardware unavailable')end
    f.client.C_GamePad.SetLedColor=function()error('hardware unavailable')end
    assert(pcall(f.X.GamepadAlert),'throwing hardware aborted refresh')
  end)

  step("audit deadlines: preparation end reconstructs forecast policy",function()
    local f=fresh({forecastSeconds=35,rebuff=0},true)
    covered(f,300)
    f.X.pull={endsAt=250};f.X.Refresh()
    assert(f.api.GetSummary().expiring==0,"outside preparation horizon")
    f.advance(150,true);f.advance(0.25,true)
    assert(f.api.GetSummary().expiring==0,"preparation end forecasted too early")
    f.advance(15,true);f.advance(0.25,true)
    assert(f.api.GetSummary().expiring==3,"preparation end did not reconstruct forecast deadline")
    f.advance(20,true);f.advance(0.25,true)
    assert(f.api.GetSummary().state=='critical',"critical threshold never woke")
  end)

  step("audit deadlines: faults cancel future work without diagnostic timer side effects",function()
    local f=fresh({rebuff=30,forecastSeconds=35},true)
    covered(f,180)
    f.X.RefreshFault('test fault')
    local scans=f.X.timings.scan.n
    f.advance(90,true);f.advance(0.25,true)
    assert(f.X.timings.scan.n==scans,"fault retained obsolete deadline")
    -- A fresh successful scan reconstructs all deadlines after a fault.
    f.X.Refresh();assert(f.api.GetSummary().actionable>0,"fault recovery lost queue")
  end)

end
