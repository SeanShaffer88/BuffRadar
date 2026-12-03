-- Restricted-data UX: hidden-data note, checklist line, milestone note and
-- the camp-aura coverage guarantee, through the actual loaded addon modules.
return function(step,fresh,_,_,forever)
  local noteKey='The game is hiding buff data from addons (it does this in PvP matches and boss fights). BuffRadar pauses and the title shows (data hidden) until data is readable again.'
  step('restricted: first unreadable aura explains itself in chat exactly once',function()
    if not forever then return end
    local f=fresh({enabled={FORTITUDE=true}},true)
    f.O.AuraList=function(unit)if unit=='player'then return {{}}end;return nil end
    local n=#f.messages
    local ddbg,a,b=f.X.ReadBuff('player',1,false,false)
    f.X.ReadBuff('player',1,false,false)
    local seen=0
    for i=n+1,#f.messages do if f.messages[i]and f.messages[i]:find(noteKey,1,true)then seen=seen+1 end end
    assert(seen==1,'hidden-data note printed '..seen..' times on the first unreadable aura')
    f.X.ReadBuff('player',2,false,false)
    seen=0
    for i=n+1,#f.messages do if f.messages[i]and f.messages[i]:find(noteKey,1,true)then seen=seen+1 end end
    assert(seen==1,'hidden-data note repeated on a later read')
  end)
  step('restricted: checklist line labels the stale list with your own buffs and obeys its setting',function()
    if not forever then return end
    local f=fresh({enabled={FORTITUDE=true},restrictChecklist=true},true)
    f.X.hid=f.client.GetTime()
    f.X.Refresh()
    local rt=f.client.BuffRadarFrame.restrictText
    assert(rt:IsShown() and rt:GetText():find('Power Word: Fortitude',1,true),'checklist line missing or unnamed while data is hidden')
    f.db.restrictChecklist=false;f.X.Refresh()
    assert(not rt:IsShown(),'checklist line ignored its setting')
    f.O.Aura=nil;f.X.hid=0;f.db.restrictChecklist=true;f.X.Refresh()
    assert(not rt:IsShown(),'checklist line stayed after readable data returned')
  end)
  step('restricted: milestone note fires only on its chosen multiple and the command tunes it',function()
    if not forever then return end
    local f=fresh({milestone=2},true)
    f.db.castsTotal=1;local n=#f.messages;f.X.MaybeMilestone()
    assert(#f.messages==n,'milestone fired between multiples')
    f.db.castsTotal=2;f.X.MaybeMilestone()
    assert(#f.messages==n+1 and f.messages[#f.messages]:find('2',1,true),'milestone missed its multiple')
    f.slash('milestone off');assert(f.db.milestone==0,'milestone off left the setting on')
    f.slash('milestone on');assert(f.db.milestone==50,'milestone on did not default to 50')
    f.slash('milestone 7');assert(f.db.milestone==7,'milestone <n> rejected a valid count')
    f.slash('checklist on');assert(f.db.restrictChecklist==true,'checklist command refused on')
    f.slash('checklist off');assert(f.db.restrictChecklist==false,'checklist command refused off')
  end)
  step('restricted: camp-style auras never count as class buff coverage',function()
    if not forever then return end
    local f=fresh({enabled={FORTITUDE=true,DIVINE_SPIRIT=false,INNER_FIRE=false,SHADOWGUARD=false}},true)
    f.units.party1={'Alia','WARRIOR'}
    local function Why(unit)
      local lines={}
      f.X.ExplainPlayer({unit=unit,full=unit..'-Realm',short=unit,group=true,guid=f.O.UnitGUID(unit)},
        function(line)lines[#lines+1]=line end,true,true)
      return table.concat(lines,'\n')
    end
    f.X.Refresh()
    local before=Why('party1')
    assert(before:find('Power Word: Fortitude',1,true),'baseline diagnosis lost the class buff')
    f.O.Aura=function(unit,name)if unit=='party1'and name=='Well Rested' then return {expirationTime=0}end;return nil end
    f.X.Refresh()
    assert(Why('party1')==before,'camp-style aura changed the class buff diagnosis')
  end)
end
