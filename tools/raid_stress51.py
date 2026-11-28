"""Chronological offline raid stress against actual Forever addon modules."""
import argparse
import hashlib
import importlib.util
import json
import math
import os
import re
import sys
import time
from pathlib import Path
_spec=importlib.util.spec_from_file_location('coordination51',Path(__file__).with_name('coordination51.py'))
_coordination=importlib.util.module_from_spec(_spec)
sys.modules[_spec.name]=_coordination
_runtime_error=None
try:
    _spec.loader.exec_module(_coordination)
    Client,forever_sources=_coordination.Client,_coordination.forever_sources
except ImportError as exc:
    _runtime_error=str(exc)
PROFILES = ('native', 'after-ticker', 'after')
INSTALL = r'''function(env, profile)
local S={now=1000,seq=0,jobs={},units={},auras={},modes={},cooldown=0,reads=0,writes=0,
 cleanups=0,events=0,scheduled=0,cancelled=0,callbacks=0,peakLive=0,peakRetained=0,
 trace={},injected=0,block=false,dead=false,fixtureRetained={},messages=0,macroWrites=0}
local function fail(category,detail)S.violation='['..category..'] '..detail;error(S.violation)end
local function note(text)
 S.trace[#S.trace+1]=string.format('%.3f %s',S.now,text)
 if #S.trace>64 then table.remove(S.trace,1)end
end
local function count(t)local n=0;for _ in pairs(t or{})do n=n+1 end;return n end
local function live()local n=0;for _,j in ipairs(S.jobs)do if not j.cancelled then n=n+1 end end;return n end
local function compact()local keep={};for _,j in ipairs(S.jobs)do if not j.cancelled then keep[#keep+1]=j end end;S.jobs=keep end
local function schedule(delay,callback,interval)
 if type(delay)~='number' or delay<0 or delay>=math.huge then fail('scheduler','invalid delay')end
 S.seq=S.seq+1;local j={at=S.now+delay,seq=S.seq,callback=callback,interval=interval}
 function j:Cancel()if not self.cancelled then self.cancelled=true;S.cancelled=S.cancelled+1 end end
 S.jobs[#S.jobs+1]=j;S.scheduled=S.scheduled+1
 S.peakLive=math.max(S.peakLive,live());S.peakRetained=math.max(S.peakRetained,#S.jobs)
 if live()>128 then fail('storm','more than 128 live timer items')end
 if #S.jobs>256 then compact()end
 return j
end
S.schedule=schedule
S.capture=function()
 for _,j in ipairs(S.jobs)do if not j.cancelled and not j.interval and j.at>S.now+.3 then S.captured=j;return true end end
 return false
end
S.injectCaptured=function()
 local j=assert(S.captured,'no captured timer');S.captured=nil;j.cancelled=true;compact()
 S.injected=S.injected+1;j.callback()
end
local stamp,n,second,sn=nil,0,nil,0
S.advance=function(endpoint)
 assert(endpoint>=S.now,'clock moved backward')
 while true do
  local best,index
  for i,j in ipairs(S.jobs)do
   if not j.cancelled and j.at<=endpoint and(not best or j.at<best.at or j.at==best.at and j.seq<best.seq)then best,index=j,i end
  end
  if not best then break end
  table.remove(S.jobs,index);S.now=best.at
  if stamp~=S.now then stamp,n=S.now,0 end;n=n+1
  local sec=math.floor(S.now);if second~=sec then second,sn=sec,0 end;sn=sn+1
  if n>256 or sn>4096 then fail('storm','callback rate exceeded')end
  S.callbacks=S.callbacks+1
  if S.callbacks>S.callbackBudget then fail('storm','total callback budget exceeded')end
  note('callback '..best.seq)
  if not best.cancelled then best.callback()end
  if best.interval and not best.cancelled then best.at=best.at+best.interval;S.jobs[#S.jobs+1]=best end
  if S.violation then error(S.violation)end
 end
 S.now=endpoint;compact();if S.violation then error(S.violation)end
end
env.C_Timer={After=function(delay,cb)schedule(delay,cb)end}
if profile=='native'then env.C_Timer.NewTimer=function(delay,cb)return schedule(delay,cb)end end
if profile~='after'then env.C_Timer.NewTicker=function(delay,cb)return schedule(delay,cb,delay)end end
env.GetTime=function()return S.now end;env.__over.GetTime=env.GetTime
-- Synthetic monotone profiler enables real scan invocation counters, not CPU timing.
env.debugprofilestop=function()S.profileTicks=(S.profileTicks or 0)+1;return S.profileTicks end
local function unit(token)return S.units[token]end
env.UnitGUID=function(token)local u=unit(token);return u and u.guid end
env.UnitName=function(token)local u=unit(token);return u and u.name end
env.UnitFullName=function(token)return env.UnitName(token),'TestRealm'end
env.UnitClass=function(token)if unit(token)then return 'Priest','PRIEST'end end
env.UnitExists=function(token)return unit(token)~=nil end;env.UnitIsPlayer=env.UnitExists
env.UnitIsUnit=function(a,b)return env.UnitGUID(a)~=nil and env.UnitGUID(a)==env.UnitGUID(b)end
env.UnitIsDeadOrGhost=function(token)return token=='player' and S.dead end
env.UnitAffectingCombat=function(token)return token=='player' and env.__combat==true end
env.UnitCanAssist=function(_,token)return unit(token)~=nil end
env.UnitCanAttack=function()return false end;env.UnitIsConnected=function()return true end
env.UnitIsVisible=function()return true end;env.UnitLevel=function()return 60 end
env.IsInRaid=function()return true end;env.IsInGroup=function()return true end
env.GetNumGroupMembers=function()return 40 end;env.GetNumRaidMembers=function()return 40 end
env.UnitInRaid=function(token)for i=1,40 do if env.UnitIsUnit(token,'raid'..i)then return i end end end
env.GetRaidRosterInfo=function(i)local u=unit('raid'..i);if u then return u.name,0,math.ceil(i/5),60,'Priest','PRIEST','zone',true,false,'NONE',false end end
env.UnitIsGroupLeader=function(token)return env.UnitIsUnit(token,'player')end
env.UnitIsGroupAssistant=function()return false end;env.IsSpellInRange=function()return 1 end
env.GetSpellCooldown=function()return S.cooldown>S.now and S.now or 0,S.cooldown>S.now and S.cooldown-S.now or 0,1 end
if env.C_Spell then env.C_Spell.GetSpellCooldown=function()local a,b=env.GetSpellCooldown();return{startTime=a,duration=b,isEnabled=true}end end
env.GetUnitSpeed=function()return 0 end;env.UnitGroupRolesAssigned=function()return 'NONE'end
S.secret={};env.canaccessvalue=function(v)return v~=S.secret end
env.__over.Aura=function(token,name)
 S.reads=S.reads+1;local guid=env.UnitGUID(token);local mode=S.modes[guid]
 if mode=='throw'then error('declared restricted aura')end
 if mode=='unknown'then return{expirationTime='unreadable'}end
 if mode=='protected'then return{expirationTime=S.secret}end
 local a=S.auras[guid];local expiry=a and a[name]
 if expiry~=nil and(expiry==0 or expiry>S.now)then return{expirationTime=expiry,sourceUnit='player'}end
 return nil
end
env.__over.AuraList=function(token)if S.modes[env.UnitGUID(token)]then error('declared index refusal')end;return{}end
local create=env.CreateFrame
env.CreateFrame=function(kind,name,parent,template)
 local f=create(kind,name,parent,template)
 if template and template:find('Secure',1,true)then
  local write=f.SetAttribute
  f.SetAttribute=function(self,key,value)
   S.writes=S.writes+1
   if env.__combat then fail('secure','protected attribute write during combat: '..key)end
   if S.block then if value~=nil then fail('secure','attribute arming while dead: '..key)end;S.cleanups=S.cleanups+1 end
   return write(self,key,value)
  end
  local refs=f.SetFrameRef
  f.SetFrameRef=function(self,key,value)S.writes=S.writes+1;if S.block then fail('secure','SetFrameRef while suspended')end;return refs(self,key,value)end
 end
 return f
end
local edit=env.EditMacro
env.EditMacro=function(...)S.macroWrites=S.macroWrites+1;if env.__combat then fail('secure','EditMacro during combat')end;return edit(...)end
env.DEFAULT_CHAT_FRAME.AddMessage=function()S.messages=S.messages+1 end
env.BuffRadarDB={dbVersion=27,wizardSeen=true,lastSeenAddonVersion='1.22.0',updatesDismissedVersion='1.22.0',
 playSound=false,pauseInCities=false,hidden=false,autoHide=false,groupCast=false,includeSelf=true,sync=false,
 rebuff=30,rebuffPer={FORTITUDE=60},forecastSeconds=35,scanThrottle=false,fastAura=false,
 enabled={FORTITUDE=true,DIVINE_SPIRIT=false,INNER_FIRE=false,SHADOWGUARD=false}}
S.fire=function(event,...)
 S.events=S.events+1;note(event)
 local frames={};for i,f in ipairs(env.__frames)do frames[i]=f end
 for _,f in ipairs(frames)do
  local r=f.events and f.events[event];local matches=r==true
  if type(r)=='table'then for _,u in ipairs(r)do if u==select(1,...)then matches=true end end end
  if matches and f.scripts.OnEvent then f.scripts.OnEvent(f,event,...)end
 end
end
S.snapshot=function()
 local X=S.ns.X
 return{scans=X and X.timings.scan.n or 0,faults=X and X.ScanFaultCount()or 0,reads=S.reads,writes=S.writes,
 callbacks=S.callbacks,scheduled=S.scheduled,cancelled=S.cancelled,pending=live(),retained=#S.jobs,
 frames=#env.__frames,auras=count(S.auras),failed=X and count(X.failedTargets)or 0,handled=X and count(X.handled)or 0,
 fixtureRetained=#S.fixtureRetained,canaryRetained=X and count(X.stressCanaryRetained)or 0,messages=S.messages,events=S.events,macroWrites=S.macroWrites,
 success=X and X.CastSuccessSerial()or 0,heap=collectgarbage('count')}
end
S.checkpoint=function()env.__addonSent={};env.__sent={};S.trace={};collectgarbage('collect');collectgarbage('collect');return S.snapshot()end
return S
end'''

class InvariantError(AssertionError):
    def __init__(self, category, message):
        self.category=category
        super().__init__(message)

def require(condition, category, message):
    if not condition:
        raise InvariantError(category,message)

def plain(table):
    return {str(k):v for k,v in table.items()}

class Random32:
    """Numerical Recipes LCG modulo 2**32; workload order never uses Lua pairs."""
    def __init__(self,seed):self.state=seed
    def pick(self,bound):
        self.state=(1664525*self.state+1013904223)&0xffffffff
        return self.state%bound

def mutate(sources,canary):
    output=[]
    for path,source in sources:
        if path=='BuffRadar.lua' and canary=='deadline':
            needle='  scanDeadline.Commit()\n'
            require(source.count(needle)==1,'setup','deadline mutation anchor changed')
            source=source.replace(needle,'  -- negative control: no deadline dispatch\n')
        if path=='BuffRadar.lua' and canary=='guid':
            needle='function X.RowTargetMatches(e)\n'
            require(source.count(needle)==1,'setup','GUID mutation anchor changed')
            source=source.replace(needle,needle+'  if e then return true end -- negative control\n')
        if path=='Status.lua' and canary=='growth':
            needle='function S.Publish(entries, n)\n'
            require(source.count(needle)==1,'setup','growth mutation anchor changed')
            source=source.replace(needle,needle+"  X.stressCanaryRetained=X.stressCanaryRetained or {};X.stressCanaryRetained[#X.stressCanaryRetained+1]=string.rep('retained',8192)\n")
        output.append((path,source))
    return output

class RaidRun:
    def __init__(self,stub,sources,profile,seed,duration,canary=None):
        self.profile,self.seed,self.duration,self.canary=profile,seed,duration,canary
        self.rng=Random32(seed)
        self.coverage,self.outcomes,self.samples={},{},[]
        self.failures=[];self.phase='startup';self.expected={};self.started=time.perf_counter();self.cast_count=0
        self.injections={'early':0,'stale':0}
        self.loaded_sources=mutate(sources,canary)
        def setup(client):
            self.client=client
            self.state=client.lua.eval(INSTALL)(client.env,profile)
            self.state.ns=client.ns
            self.state.callbackBudget=math.ceil(duration/1.5)*8+20000
            self.reset_roster();self.cover_all()
        self.client=Client(stub,self.loaded_sources,'Raider01','Player-Raid-01',setup=setup)
        self.env,self.X=self.client.env,self.client.ns.X
        self.lua=self.client.lua
        require(self.lua.eval('_VERSION')=='Lua 5.1','setup','runtime must be Lua 5.1')
        self.fire('ADDON_LOADED','BuffRadar');self.fire('PLAYER_LOGIN');self.advance(3)
        require(self.X.timings.scan.n>0,'measurement','scan instrumentation remained zero after startup')
        self.origin=self.now
    @property
    def now(self):return float(self.state.now)
    def table(self,obj):return self.client.lua.table_from(obj)
    def reset_roster(self):
        units=self.client.lua.table()
        for i in range(1,41):units[f'raid{i}']=self.table({'guid':f'Player-Raid-{i:02}','name':f'Raider{i:02}'})
        units.player=units.raid1
        for i in range(1,13):
            units[f'nameplate{i}']=units[f'raid{i+1}'] if i<=6 else self.table({'guid':f'Player-Plate-{i:02}','name':f'Plate{i:02}'})
        units.target,units.mouseover=units.raid2,units.raid3
        self.state.units=units
    def cover_all(self):
        self.state.auras,self.state.modes=self.client.lua.table(),self.client.lua.table()
        for _,u in self.state.units.items():self.state.auras[u.guid]=self.table({'Power Word: Fortitude':0})
        self.expected={}
    def aura(self,token,expiry,equivalent=None,mode=None):
        guid=self.state.units[token].guid
        values={} if expiry is None else {'Power Word: Fortitude':expiry}
        if equivalent is not None:values['Prayer of Fortitude']=equivalent
        self.state.auras[guid],self.state.modes[guid]=self.table(values),mode
    def fire(self,event,*args):self.state.fire(event,*args)
    def advance(self,seconds):
        self.state.advance(self.now+seconds)
        require(self.X.ScanFaultCount()==0,'fault',f'addon fault during {self.phase}')
        require(not self.state.violation,'scheduler',str(self.state.violation))
    def settle_event(self,event='UNIT_AURA',token='player'):
        self.fire(event,token);self.advance(.3)
    def summary(self):return self.env.BuffRadarAPI.GetStatus()
    def invariant(self,condition,category,message):
        if not condition and not any(f['message']==message for f in self.failures):
            self.failures.append({'category':category,'message':message})
    def record(self,name,value=True):
        self.coverage[name]=self.coverage.get(name,0)+1
        self.outcomes[name]=value
    def assert_targets(self,guids,label):
        targets=[r.guid for _,r in self.summary().targets.items()]
        require(len(targets)==len(set(targets)),'guid',f'duplicate GUID: {label}')
        require(set(targets)==set(guids),'coverage',f'{label}: expected {sorted(guids)}, got {sorted(targets)}')
        self.record(label,len(targets))
    def stats(self):return plain(self.state.snapshot())
    def idle(self,seconds,label):
        scans,serial=self.X.timings.scan.n,self.X.CastSuccessSerial()
        self.advance(seconds)
        require(self.X.timings.scan.n==scans,'quiet',f'recurring scan during {label}')
        require(self.X.CastSuccessSerial()==serial,'cast','unsolicited cast attribution')
        self.record(label)
    def bound_button(self):
        button=self.env.BuffRadarNextButton
        require(button.entry is not None,'cast','no bound recipient')
        return button
    def click(self,button):
        for name in ('PreClick','PostClick'):
            callback=button.scripts[name]
            require(callback is not None,'setup',f'missing registered {name}')
            callback(button,'LeftButton',False)
    def cast(self):
        button=self.bound_button();token,guid=button.entry.unit,button.entry.guid
        current=self.state.units[token]
        require(current is not None and current.guid==guid,'guid','bound GUID mismatch')
        require(guid in self.expected,'cast','recipient outside independent expected set')
        require(button.bSpell=='Power Word: Fortitude','cast',f'unexpected spell {button.bSpell}')
        spell_id=button.bActionID or 1244
        require(spell_id in(1243,1244),'cast',f'unexpected rank {spell_id}')
        before=self.X.CastSuccessSerial();self.click(button)
        cast_id=f'Cast-{self.seed}-{self.cast_count}'
        self.fire('UNIT_SPELLCAST_SENT','player',current.name,cast_id,spell_id)
        self.fire('UNIT_SPELLCAST_SUCCEEDED','player',cast_id,spell_id)
        require(self.X.CastSuccessSerial()==before+1,'cast','successful mock cast not attributable')
        self.aura(token,0);self.expected.pop(guid);self.cast_count+=1
        self.settle_event('UNIT_AURA',token);self.record('cast-intent-success')
    def checkpoint(self,cycle):
        sample=plain(self.state.checkpoint());sample['cycle']=cycle;self.samples.append(sample)
        if self.canary=='growth':self.X.Status.Publish(self.lua.table(),0)
        if len(self.samples)>10:del self.samples[2]
        if len(self.samples)>=5:
            baseline,current=self.samples[1],self.samples[-1]
            require(current['heap']<=baseline['heap']+max(256,baseline['heap']*.1),'growth','whole Lua heap exceeds plateau allowance')
            for key in('frames','auras','failed','handled','fixtureRetained','canaryRetained','pending','retained'):
                require(current[key]<=baseline[key],'growth',f'settled collection grew: {key}')
    def check_macro(self):
        count=0
        for _,item in self.env["__macros"].items():
            body=item.body
            require(body is not None and len(body.encode())<=255,'macro','macro exceeds 255-byte native budget')
            require(body.startswith('# BuffRadar\n/stopmacro [combat][@player,dead]'),'macro','macro lost parked safety header')
            count+=1
        require(count==1,'macro','owned macro missing');self.record('macro-size-and-header')
    def suspend(self,kind):
        combat=kind=='combat'
        if combat:self.env["__combat"]=True
        else:self.state.dead=True
        self.state.block=True
        self.fire('PLAYER_REGEN_DISABLED' if combat else 'PLAYER_DEAD')
        before=self.stats()
        self.fire('UNIT_AURA','player');self.fire('GROUP_ROSTER_UPDATE');self.advance(3)
        require(self.X.CastSuccessSerial()==before['success'],'cast',f'{kind} unsolicited cast')
        require(not self.X.SelectPlayer(1),'secure',f'{kind} allowed selection')
        delivery=self.X.CastDelivery()
        require(not delivery.directReady and not delivery.macroReady,'macro',f'{kind} delivery advertised ready')
        self.click(self.env.BuffRadarNextButton)
        require(self.X.CastSuccessSerial()==before['success'],'cast',f'{kind} click created cast intent')
        self.check_macro();self.record(f'{kind}-suspended-safe')
        self.state.block=False
        if combat:self.env["__combat"]=False
        else:self.state.dead=False
        self.fire('PLAYER_REGEN_ENABLED' if combat else 'PLAYER_ALIVE');self.advance(.3)
        require(self.env.BuffRadarNextButton.entry is not None,'secure',f'{kind} resume did not rebuild')
        self.record(f'{kind}-resume')
    def cycle(self,number):
        self.phase=f'cycle-{number}';self.reset_roster();self.cover_all()
        self.X.GetDB().viewMode='people';self.settle_event('GROUP_ROSTER_UPDATE')
        self.assert_targets([],'covered-40-plus-plates');self.idle(3,'quiet-covered-no-scan')
        base=self.now;self.aura('raid2',base+70);self.aura('raid3',base+65,equivalent=base+90)
        self.settle_event('UNIT_AURA','raid2');self.assert_targets([],'finite-families-initially-covered')
        # Quiet window: only chronological natural timer callbacks; no incidental events.
        self.advance(11)
        require(self.summary().actionable==1,'deadline','quiet per-buff threshold not dispatched')
        self.assert_targets(['Player-Raid-02'],'quiet-per-buff-threshold')
        self.advance(20);self.assert_targets(['Player-Raid-02','Player-Raid-03'],'longer-equivalent-threshold')
        self.advance(61);require(self.summary().expiring==0,'deadline','forecast remained after actual expiry')
        self.record('quiet-expiry-cleared');self.idle(3,'expired-no-scan-chain')
        self.expected={'Player-Raid-02':True,'Player-Raid-03':True};self.cast()
        self.expected={r.guid:True for _,r in self.summary().targets.items()}
        self.X.SelectPlayer(1);button=self.bound_button();old_guid,token=button.entry.guid,button.entry.unit
        replacement=self.table({'guid':f'Player-Reused-{number}','name':f'Replacement{number}'})
        for alias,u in list(self.state.units.items()):
            if u.guid==old_guid:self.state.units[alias]=None
        self.state.units[token]=replacement;self.state.auras[replacement.guid]=self.table({'Power Word: Fortitude':0})
        before=self.X.CastSuccessSerial();self.click(button)
        self.fire('UNIT_SPELLCAST_SENT','player','Departed','Stale-Cast',1244)
        self.fire('UNIT_SPELLCAST_SUCCEEDED','player','Stale-Cast',1244)
        require(button.GetAttribute(button,'type') is None,'guid','stale recipient remained armed after PreClick')
        require(self.X.CastSuccessSerial()==before,'guid','stale click attributed cast');self.record('stale-recipient-rejection')
        self.settle_event('GROUP_ROSTER_UPDATE')
        self.invariant(self.X.selectedGuid!=old_guid,'selection','departed selected GUID retained after empty queue');self.record('selected-departure')
        self.reset_roster();self.cover_all();self.aura('raid2',None);self.aura('raid3',None)
        self.settle_event('GROUP_ROSTER_UPDATE')
        self.invariant(self.env.BuffRadarNextButton.entry.guid=='Player-Raid-02','selection','returned former selection overrides first sorted eligible recipient after departure')
        self.record('selection-return-falls-back-to-first')
        self.reset_roster();self.cover_all();self.aura('raid4',self.now+370);self.settle_event('GROUP_ROSTER_UPDATE')
        require(self.state.capture(),'setup','no known future timer to inject')
        scans,writes=self.X.timings.scan.n,self.state.writes
        self.state.injectCaptured();self.injections['early']+=1
        require(self.X.timings.scan.n==scans and self.state.writes==writes,'scheduler','early callback scanned or armed')
        self.idle(60,'long-aura-quiet-before-300');self.advance(12)
        require(self.X.expiryTally.FORTITUDE==1,'deadline','five-minute coverage boundary missed')
        self.record('long-aura-five-minute-boundary')
        require(self.state.capture(),'setup','no deadline for stale injection')
        self.cover_all();self.settle_event('UNIT_AURA','raid4')
        scans,writes=self.X.timings.scan.n,self.state.writes
        self.state.injectCaptured();self.injections['stale']+=1
        require(self.X.timings.scan.n==scans and self.state.writes==writes,'scheduler','stale callback scanned or armed')
        self.record('early-and-stale-injections')
        for token,mode in(('raid5','unknown'),('raid6','protected'),('raid7','throw')):self.aura(token,None,mode=mode)
        self.settle_event('UNIT_AURA','raid5');self.assert_targets([],'uncertain-auras-not-missing')
        require(self.summary().partial,'coverage','unknown reads reported complete')
        self.cover_all();chosen=8+self.rng.pick(28);self.aura(f'raid{chosen}',None)
        guid=self.state.units[f'raid{chosen}'].guid;self.settle_event('UNIT_AURA',f'raid{chosen}');self.expected={guid:True}
        self.assert_targets([guid],'seeded-missing-recipient')
        self.X.GetDB().viewMode='buffs';self.X.SelectPlayer(1);self.settle_event('UNIT_AURA',f'raid{chosen}')
        require(self.env.BuffRadarNextButton.entry.guid==guid,'guid','folded selection changed recipient');self.record('folded-selection')
        self.env.SlashCmdList.BUFFRADAR('macro');self.check_macro();scans=self.X.timings.scan.n
        for _ in range(24):self.fire('UNIT_AURA',f'raid{chosen}')
        self.advance(.3);require(self.X.timings.scan.n-scans<=1,'storm','aura burst failed coalescing');self.record('aura-burst-coalesced')
        for i in range(7,13):self.state.units[f'nameplate{i}']=None;self.fire('NAME_PLATE_UNIT_REMOVED',f'nameplate{i}')
        self.state.units.target,self.state.units.mouseover=self.state.units.raid10,self.state.units.raid11
        self.fire('PLAYER_TARGET_CHANGED');self.fire('UPDATE_MOUSEOVER_UNIT');self.advance(.3);self.record('plates-alias-churn',chosen)
        self.suspend('combat');self.suspend('death');self.cover_all();self.state.cooldown=self.now+3
        self.aura('raid12',None);self.settle_event('SPELL_UPDATE_COOLDOWN')
        require(self.summary().actionable==0,'coverage','cooling spell eligible');self.advance(3);self.settle_event('SPELL_UPDATE_COOLDOWN');self.advance(2)
        require(self.summary().actionable==1,'coverage','cooldown readiness did not refresh');self.record('cooldown-readiness')
        self.X.failedTargets['Player-Raid-12']=self.now+3;self.settle_event('UNIT_AURA','raid12')
        require(self.summary().actionable==0,'coverage','failed target not suppressed');self.advance(5)
        require(self.summary().actionable==1,'deadline','quiet retry deadline missed');self.record('quiet-failed-retry')
        self.reset_roster();self.cover_all();self.X.selectedGuid=None;self.X.GetDB().viewMode='people'
        self.settle_event('GROUP_ROSTER_UPDATE');self.advance(3);self.assert_targets([],'settled-covered');self.checkpoint(number)
    def run(self):
        if self.canary=='periodic-scan':self.state.schedule(.5,self.X.Refresh,.5)
        if self.canary=='combat-write':
            self.env['__combat']=True;self.state.block=True
            button=self.env.BuffRadarNextButton;button.SetAttribute(button,'type',None)
        if self.canary=='storm':
            self.lua.execute('local S=...;local f;f=function()S.schedule(0,f)end;S.schedule(0,f)',self.state);self.advance(0)
        cycle=0
        while self.duration-(self.now-self.origin)>240:
            self.cycle(cycle);cycle+=1
        require(cycle>0,'setup','duration too short to exercise required workload')
        # Identical covered windows retain future tickers; never flush future work.
        for _ in range(5):self.idle(3,'plateau-quiet');self.checkpoint(cycle)
        remaining=self.duration-(self.now-self.origin)
        if remaining>0:self.idle(remaining,'final-quiescent-duration')
        self.checkpoint(cycle)
        self.record('cycle-count',cycle)
        require(len(self.samples)>=6,'growth','warmup and four plateau samples missing')
        return self.result(not self.failures)
    def result(self,passed,failure=None):
        stats=self.stats()
        projection={'scheduler':self.profile,'seed':self.seed,'coverage':self.coverage,'outcomes':self.outcomes,
                    'counts':{k:v for k,v in stats.items()if k!='heap'},'injections':self.injections}
        digest=hashlib.sha256(json.dumps(projection,sort_keys=True,separators=(',',':')).encode()).hexdigest()
        return{'passed':passed,'scheduler':self.profile,'seed':self.seed,'requested_seconds':self.duration,'callback_budget':self.state.callbackBudget,
          'simulated_seconds':self.now-self.origin,'wall_seconds':time.perf_counter()-self.started,'phase':self.phase,
          'counts':stats,'timer_peaks':{'live':self.state.peakLive,'retained':self.state.peakRetained},
          'plateau':self.samples,'coverage':self.coverage,'injections':self.injections,'deterministic_digest':digest,
          'deterministic_projection':projection,'failure':failure or (self.failures[0]if self.failures else None),'invariant_failures':self.failures,'trace':[v for _,v in self.state.trace.items()],
          'loaded_source_sha256':{p:hashlib.sha256(s.encode()).hexdigest()for p,s in self.loaded_sources}}
def finite_hours(value):
    parsed=float(value)
    if not math.isfinite(parsed)or not 0<parsed<=48:raise argparse.ArgumentTypeError('hours must be finite, positive, at most 48')
    return parsed

def seed_value(value):
    parsed=int(value)
    if not 0<=parsed<=0xffffffff:raise argparse.ArgumentTypeError('seed must be unsigned 32-bit')
    return parsed

def one_run(stub,sources,scheduler,seed,duration,canary=None):
    run=None
    try:
        run=RaidRun(stub,sources,scheduler,seed,duration,canary)
        return run.run()
    except Exception as exc:
        category=getattr(exc,'category',None)
        if not category:
            match=re.search(r'\[(storm|scheduler|secure|growth|guid|deadline)\]',str(exc))
            category=match.group(1)if match else 'exception'
        failure={'category':category,'message':str(exc)[:2000]}
        if run is not None:return run.result(False,failure)
        return{'passed':False,'scheduler':scheduler,'seed':seed,'failure':failure}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--profile',choices=('quick','long'),default='quick')
    parser.add_argument('--hours',type=finite_hours)
    parser.add_argument('--seed',type=seed_value,default=1128)
    parser.add_argument('--scheduler',choices=('all',)+PROFILES,default='all')
    parser.add_argument('--json',type=Path);parser.add_argument('--self-test',action='store_true')
    args=parser.parse_args()
    duration=args.hours*3600 if args.hours is not None else 480 if args.profile=='quick'else 28800
    print(f'Raid stress: profile={args.profile} schedulers={args.scheduler} seed={args.seed} seconds={duration:g}; simulated time',flush=True)
    root=Path(__file__).resolve().parent.parent;addon=root/'BuffRadar'/'BuffRadar.lua'
    results={'format_version':1,'profile':args.profile,'seed':args.seed,
      'limits':{'same_timestamp':256,'per_second':4096,'live_timers':128,'heap_kib':256,'heap_fraction':.1},
      'limits_of_evidence':['whole fake-client Lua heap includes fixture','secure snippets and native macro resolution not executed','not in-game CPU, taint, hardware or leak proof','synthetic monotone debugprofilestop enables scan counts; its elapsed values are not performance evidence'],
      'instrumented_secure_methods':['secure frame SetAttribute','secure frame SetFrameRef','EditMacro'],
      'same_time_order':'due time then insertion sequence; scenario operation follows callbacks due at its timestamp','runs':[]}
    try:
        require(_runtime_error is None,'runtime',f'Lua 5.1 fixture unavailable: {_runtime_error}')
        sources=forever_sources(addon);stub=(root/'tools'/'wowstub.lua').read_text(encoding='utf-8')
        toc=(root/'editions'/'forever'/'BuffRadar.toc').read_text(encoding='utf-8-sig')
        results['identity']={'lua':'Lua 5.1','interface':re.search(r'## Interface:\s*(\S+)',toc).group(1),
          'version':re.search(r'## Version:\s*(\S+)',toc).group(1),
          'stub_sha256':hashlib.sha256(stub.encode()).hexdigest(),
          'fixture_sha256':hashlib.sha256(Path(_coordination.__file__).read_bytes()).hexdigest(),
          'source_digest_representation':'UTF-8 bytes of exact decoded module text passed to Lua (universal newlines)',
          'source_sha256':{p:hashlib.sha256(s.encode()).hexdigest()for p,s in sources}}
        for profile in PROFILES if args.scheduler=='all'else(args.scheduler,):
            result=one_run(stub,sources,profile,args.seed,duration);results['runs'].append(result)
            print(f"  {profile}: {'PASS' if result['passed']else 'FAIL'} {result.get('failure')or result['deterministic_digest']}",flush=True)
        if args.self_test:
            results['canaries']=[]
            for canary,expected in(('deadline','deadline'),('guid','guid'),('storm','storm'),('growth','growth'),('combat-write','secure'),('periodic-scan','quiet')):
                result=one_run(stub,sources,'native',args.seed,480,canary)
                observed=(result.get('failure')or{}).get('category');ok=not result['passed']and observed==expected
                results['canaries'].append({'name':canary,'expected':expected,'observed':observed,'passed':ok,'result':result})
                print(f"  canary {canary}: {'CAUGHT' if ok else 'FAIL'} category={observed}",flush=True)
        results['passed']=all(r['passed']for r in results['runs'])and all(r['passed']for r in results.get('canaries',[]))
    except Exception as exc:results['passed'],results['failure']=False,str(exc)
    destination=args.json or root/'work'/'raid-stress'/'latest.json'
    destination.parent.mkdir(parents=True,exist_ok=True)
    temporary=destination.with_name(destination.name+f'.tmp-{os.getpid()}')
    try:
        temporary.write_text(json.dumps(results,indent=2,sort_keys=True)+'\n',encoding='utf-8')
        temporary.replace(destination)
    finally:
        temporary.unlink(missing_ok=True)
    print(f'Result JSON: {destination.resolve()}',flush=True)
    return 0 if results['passed']else 1

if __name__=='__main__':raise SystemExit(main())
