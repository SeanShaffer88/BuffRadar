return function(step,fresh,TestClient,LoadClient)
  local function New(saved,location)
    location=location or {zone='Durotar',subzone='Razor Hill'}
    local f=fresh(saved or {},true,function(c)
      c.GetRealZoneText=function()return location.zone end
      c.GetSubZoneText=function()return location.subzone end
      c.GetMinimapZoneText=function()return location.minimap end
      c.IsInInstance=function()return location.inside or false,location.instance or 'none'end
      c.C_Map={GetBestMapForUnit=function()return location.map end,GetMapInfo=function(id)return {parentMapID=location.parent or id}end}
      c.debugprofilestop=function()location.profile=(location.profile or 0)+1;return location.profile end
    end)
    f.location=location;return f
  end
  step('town pause: independent city/town switches use exact current settlements',function()
    for _,place in ipairs({{'Durotar','Razor Hill','town'},{'Stranglethorn Vale','Booty Bay','town'},
      {'Durotar','Razor Hill Barracks','town'},{'Orgrimmar','Valley of Strength','city'},
      {'Stormwind City','Trade District','city'},{'Thunder Bluff','Lower Rise','city'}})do
      local f=New({}, {zone=place[1],subzone=place[2]})
      assert(f.X.LocationContext,'location model missing')
      for _,cities in ipairs({false,true})do for _,towns in ipairs({false,true})do
        f.db.pauseInCities,f.db.pauseInTowns=cities,towns;f.X.Refresh()
        local context=f.X.DiagnosticContext();local paused=place[3]=='city' and cities or place[3]=='town' and towns
        assert(f.X.LocationContext().kind==place[3],'wrong settlement '..place[2])
        assert(context.policy==(paused and place[3]or'none'),'options crossed policy '..place[2])
        assert((f.client.BuffRadarNextButton:GetAttribute('type')==nil)==paused,'pause did not disarm '..place[2])
      end end
    end
    local f=New({pauseInCities=false,pauseInTowns=true},{zone='Durotar',subzone='Wild Shore'})
    f.client.IsResting=function()return true end;f.X.Refresh()
    assert(f.X.LocationContext().kind=='other' and f.api.GetSummary().actionable>0,'rest/wilderness inferred town')
  end)
  step('town pause: localized area names unknown transitions instances and map cycles stay bounded',function()
    local f=New({pauseInTowns=true},{zone='Durotar',subzone='Razor Hill'})
    f.client.GetAreaInfo=function(id)return id==362 and 'RazorLocalized' or nil end
    f.location.subzone='RazorLocalized'
    assert(f.X.LocationContext().kind=='town' and f.X.LocationContext().evidence=='town_area_name')
    f.location.subzone='Wild Shore';f.location.zone='Stranglethorn Vale';f.X.Refresh()
    assert(f.X.LocationContext().kind=='other' and f.api.GetSummary().actionable>0,'previous town leaked')
    f.location.inside=true;f.location.instance='party';f.location.subzone='Booty Bay';f.X.Refresh()
    assert(f.X.LocationContext().kind=='instance' and f.X.DiagnosticContext().policy=='none','instance used outdoor town')
    f.location.inside=false;f.location.zone=nil;f.location.subzone=nil;f.location.map=900;f.location.parent=900
    assert(f.X.LocationContext().kind=='unknown','unreadable location/cycle claimed town')
    local protected={};f.client.canaccessvalue=function(v)return v~=protected end
    f.location.zone=protected;f.location.subzone=protected;f.location.minimap=protected
    assert(f.X.LocationContext().kind=='unknown','protected text classified')
    f.client.GetRealZoneText=function()error('restricted')end;f.client.GetSubZoneText=function()error('restricted')end
    f.client.GetMinimapZoneText=function()error('restricted')end;f.client.C_Map.GetMapInfo=function()error('restricted')end
    assert(f.X.LocationContext().kind=='unknown','throwing APIs classified')
    f.client.GetRealZoneText=function()return ''end;f.client.GetSubZoneText=function()return ''end;f.client.GetMinimapZoneText=function()return ''end
    assert(f.X.LocationContext().kind=='unknown','empty loading text claimed outdoor evidence')
    f.client.C_Map=setmetatable({},{__index=function()error('restricted map API')end})
    assert(f.X.LocationContext().kind=='unknown','hostile map namespace escaped guards')
    f.client.IsInInstance=function()error('restricted instance state')end
    assert(f.X.LocationContext().kind=='unknown','unreadable instance state claimed outdoor evidence')
  end)
  step('town pause: schema migration preferences profiles undo and future guard',function()
    local f=New({dbVersion=27,pauseInCities=false,rankCap={FORTITUDE=1}})
    assert(f.db.dbVersion==34 and f.db.pauseInTowns==false and f.db.pauseInCities==false and f.db.rankCap.FORTITUDE==1)
    local history=f.X.Preferences.Usage().transactions
    f.slash('towns on');assert(f.db.pauseInTowns and f.X.Preferences.Usage().transactions==history+1)
    assert(f.X.Preferences.Undo() and not f.db.pauseInTowns)
    assert(f.X.SetPreference('pauseInTowns',true,'ui'))
    local profile=f.X.ProfileSnapshot();assert(profile:find('pauseInTowns=1',1,true))
    local old=profile:gsub(';pauseInTowns=1','');local patch=assert(f.X.ParseProfile(old))
    assert(patch.pauseInTowns==nil,'old profile reset town choice')
    local partial=assert(f.X.ProfileSections.Filter(assert(f.X.ParseProfile(profile)),{buffrules=true}))
    assert(partial.pauseInTowns==true,'town option omitted buff rules scope')
    local future=New({dbVersion=999,pauseInTowns=false});future.slash('towns on')
    assert(not future.X.GetDB().pauseInTowns,'future save accepted town preference')
  end)
  step('town pause: zone events disarm macro and resume fresh recipients safely',function()
    local f=New({pauseInTowns=false,pauseInCities=false})
    f.advance(.25,true);f.advance(.25,true);f.client.SlashCmdList.BUFFRADAR('macro')
    assert(f.client.BuffRadarNextButton:GetAttribute('type'))
    local scans=f.X.timings.scan.n
    f.slash('towns on');f.slash('towns on');f.advance(.25,true)
    assert(f.X.timings.scan.n-scans<=1,'town toggles caused multiple immediate scans')
    assert(not f.client.BuffRadarNextButton:GetAttribute('type') and f.X.DiagnosticContext().policy=='town')
    assert(f.client.__macros[1] and f.client.__macros[1].body=='# BuffRadar\n/stopmacro [combat][@player,dead]','town pause did not park owned macro')
    local report=f.X.Support.Report();assert(report:find('pause.policy=town',1,true) and not report:find('Razor Hill',1,true),'support omitted town or leaked location text')
    local pausedScans=f.X.timings.scan.n;f.advance(90,true);f.advance(.25,true)
    assert(f.X.timings.scan.n==pausedScans,'paused town retained deadline scan chain')
    local departed=f.O.UnitGUID('party1');f.units.party1={'NewAlia','PALADIN'}
    f.location.subzone='Durotar';f.event('ZONE_CHANGED');f.advance(.25,true)
    assert(f.client.BuffRadarNextButton:GetAttribute('type'),'leaving did not resume queue')
    local entry=f.client.BuffRadarNextButton.entry
    assert(entry.guid==f.O.UnitGUID(entry.unit),'resume armed a stale token GUID')
    for _,row in ipairs(f.api.GetStatus().targets)do assert(row.guid~=departed,'resume retained departed recipient')end
    f.event('PLAYER_REGEN_DISABLED');local writes=0
    local b=f.client.BuffRadarNextButton;local set=b.SetAttribute;b.SetAttribute=function(...)writes=writes+1;return set(...)end
    f.location.subzone='Booty Bay';f.event('ZONE_CHANGED');f.advance(.25,true)
    assert(writes==0,'location change wrote protected attributes during combat')
    f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true)
    assert(not b:GetAttribute('type') and f.X.DiagnosticContext().policy=='town','resume ignored fresh town')
    f.event('PLAYER_DEAD');f.location.subzone='Wilderness';f.event('ZONE_CHANGED');f.advance(.25,true)
    assert(not b:GetAttribute('type'),'dead location transition armed casting')
    f.event('PLAYER_ALIVE');f.advance(.25,true);assert(b:GetAttribute('type'),'revival did not read fresh wilderness')
  end)
end
