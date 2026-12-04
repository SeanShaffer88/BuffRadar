-- Combat-lockdown audit: protected main-window writes and slash input bounds.
return function(step,fresh)
  local function Points(frame)
    local out={}
    for i,p in ipairs(frame.points or {})do out[i]=table.concat({tostring(p[1]),tostring(p[3]),tostring(p[4]),tostring(p[5])},',')end
    return table.concat(out,';')
  end
  step('audit window: /br growup in combat leaves the protected frame and setting alone',function()
    local f=fresh({},true);local c,X,db=f.client,f.X,f.db;local frame=c.BuffRadarFrame
    assert(frame,'main frame missing');X.Refresh()
    local before,grow,point=Points(frame),db.growUp,db.point
    c.__combat=true;f.event('PLAYER_REGEN_DISABLED')
    f.slash('growup')
    assert(Points(frame)==before,'growup moved the protected frame in combat')
    assert(db.growUp==grow,'growup toggled in combat')
    assert(db.point==point,'growup rewrote the saved point in combat')
    assert(X.ApplyAnchor()==false and Points(frame)==before,'ApplyAnchor wrote anchors in combat')
    c.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true)
    f.slash('growup')
    assert(db.growUp==not grow,'growup did not toggle after combat')
    assert(frame.points[1] and frame.points[1][1]==(db.growUp and 'BOTTOMLEFT' or 'TOPLEFT'),'growup did not re-anchor after combat')
  end)
  step('audit window: pill click in combat does not show the protected frame',function()
    local f=fresh({pill=true},true);local c=f.client;local frame,pill=c.BuffRadarFrame,c.BuffRadarPill
    assert(frame and pill and pill.scripts.OnClick,'pill fixture missing')
    frame:Hide();pill:Show()
    c.__combat=true;f.event('PLAYER_REGEN_DISABLED')
    pill.scripts.OnClick(pill,'LeftButton')
    assert(not frame:IsShown(),'pill click showed the protected frame in combat')
    c.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true)
    frame:Hide();pill:Show();pill.scripts.OnClick(pill,'LeftButton')
    assert(frame:IsShown(),'pill click no longer opens the window out of combat')
  end)
  step('audit window: /br rebuff rejects infinite and out-of-range seconds',function()
    local f=fresh({rebuff=30},true);local db=f.db
    db.rebuffPer.FORTITUDE=nil
    for _,arg in ipairs({'1e999','inf','-1','3601','nan','2.5'})do
      f.slash('rebuff '..arg);assert(db.rebuff==30,'rebuff accepted '..arg..' -> '..tostring(db.rebuff))
    end
    f.slash('rebuff 3600');assert(db.rebuff==3600,'rebuff rejected the 3600 maximum')
    f.slash('rebuff 0');assert(db.rebuff==0,'rebuff rejected zero')
    f.slash('rebuff FORTITUDE 99999');assert(db.rebuffPer.FORTITUDE==nil,'per-buff rebuff accepted 99999')
    f.slash('rebuff FORTITUDE 3601');assert(db.rebuffPer.FORTITUDE==nil,'per-buff rebuff accepted 3601')
    f.slash('rebuff FORTITUDE 120');assert(db.rebuffPer.FORTITUDE==120,'per-buff rebuff rejected 120')
  end)
end
