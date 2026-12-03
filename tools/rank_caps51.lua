-- Read-only rank evidence and effective caps use actual loaded addon modules.
return function(step,fresh,TestClient,LoadClient,forever)
  step('rank core: model is cached fresh bounded ordinary evidence without writes',function()
    local c=TestClient();local X=LoadClient(c)
    assert(X.RankCapSettingsModel,'rank model missing')
    local before=X.RankCapSettingsModel()
    assert(not before.available and before.reason==(forever and 'not_ready' or 'unsupported') and #before.buffs==0)
    local f=fresh({rankCap={FORTITUDE=17,OTHER_CLASS=4}},true)
    local model=f.X.RankCapSettingsModel()
    if not forever then assert(not model.available and model.reason=='unsupported');return end
    assert(model.available and not model.reason and #model.buffs>0 and #model.buffs<=64)
    local row
    for _,b in ipairs(model.buffs)do if b.key=='FORTITUDE'then row=b end;assert(b.key~='BLESSINGS' and not b.key:find('CUSTOM',1,true))end
    assert(row and row.savedCap==17 and row.highestKnown==2 and row.rankEvidenceComplete)
    assert(#row.learnedRanks==2 and row.learnedRanks[1]==1 and row.learnedRanks[2]==2)
    local db,history=f.db,f.X.Preferences.Usage().transactions
    f.client.GetSpellBookItemName=function()error('model scanned spellbook')end
    f.client.GetSpellLevelLearned=function()error('model warmed level cache')end
    row.learnedRanks[1]=20;row.name='changed';row.savedCap=1;model.buffs[1]=nil
    local nextModel=f.X.RankCapSettingsModel();local found
    for _,b in ipairs(nextModel.buffs)do if b.key=='FORTITUDE'then found=b end end
    assert(found.learnedRanks[1]==1 and found.savedCap==17 and found.name=='Power Word: Fortitude')
    assert(db.rankCap.OTHER_CLASS==4 and db.rankCap.FORTITUDE==17 and f.X.Preferences.Usage().transactions==history)
  end)
  step('rank core: incomplete rank text never invents a learned choice and refresh updates evidence',function()
    if not forever then return end
    local f=fresh({},false,function(c)
      local old=c.GetSpellBookItemName
      c.GetSpellBookItemName=function(i,bank)local name,rank=old(i,bank);if name=='Power Word: Fortitude'then return name,'' end;return name,rank end
    end)
    local function fort()for _,b in ipairs(f.X.RankCapSettingsModel().buffs)do if b.key=='FORTITUDE'then return b end end end
    local b=assert(fort());assert(not b.rankEvidenceComplete and #b.learnedRanks==0 and b.highestKnown==nil)
    f.client.GetSpellBookItemName=function(i)if i==1 then return 'Power Word: Fortitude','Rank 3' end end
    f.client.GetSpellTabInfo=function()return 'Holy',nil,0,1 end
    f.X.Core.BuildBuffList();b=assert(fort());assert(b.highestKnown==3 and #b.learnedRanks==1 and b.rankEvidenceComplete)
  end)
  step('rank core: caps apply in every ordinary cast mode and lower level still wins',function()
    if not forever then return end
    local f=fresh({enabled={FORTITUDE=true,DIVINE_SPIRIT=false,INNER_FIRE=false,SHADOWGUARD=false}},false,function(c)
      c.C_Spell=c.C_Spell or {};c.C_Spell.GetSpellLevelLearned=function(id)return id==1244 and 24 or 1 end
    end)
    f.slash('rank FORTITUDE 1')
    for _,mode in ipairs({'target','id','rank','macro'})do
      f.db.castMethod=mode;f.X.Refresh();local b=f.client.BuffRadarNextButton
      local text=b:GetAttribute('macrotext') or b.bSpellText or ''
      assert(b.entry and text:find('Power Word: Fortitude(Rank 1)',1,true),mode..' ignored actual cap: '..text)
    end
    f.slash('rank FORTITUDE 2');f.O.UnitLevel=function()return 12 end
    f.db.castMethod='target';f.X.Refresh();assert(f.client.BuffRadarNextButton.bActionID==1243,'cap bypassed target-level fallback')
    f.O.UnitLevel=function()return 60 end;f.slash('rank FORTITUDE max');f.X.Refresh()
    assert(f.db.rankCap.FORTITUDE==nil and f.client.BuffRadarNextButton.bActionID==1244)
  end)
  step('rank core: every known blessing has independent effective single spell cap',function()
    if not forever then return end
    local book={{'Blessing of Might','Rank 1',19740},{'Blessing of Might','Rank 2',19834},
      {'Blessing of Wisdom','Rank 1',19742},{'Blessing of Wisdom','Rank 2',19850},
      {'Blessing of Kings','Rank 1',20217},{'Greater Blessing of Might','Rank 1',25782},
      {'Greater Blessing of Might','Rank 2',25916}}
    local f=fresh({},false,function(c,units)
      units.player={'Me','PALADIN'}
      c.GetSpellBookItemName=function(i)local b=book[i];if b then return b[1],b[2]end end
      c.GetSpellBookItemInfo=function(i)local b=book[i];if b then return 'SPELL',b[3]end end
      c.GetSpellTabInfo=function()return 'Holy',nil,0,#book end
      c.IsPlayerSpell=function(id)for _,b in ipairs(book)do if b[3]==id then return true end end;return false end
    end)
    local all={};for _,b in ipairs(f.X.RankCapSettingsModel().buffs)do all[b.key]=b end
    assert(all.BLESS_MIGHT and all.BLESS_WISDOM and all.BLESS_KINGS and not all.BLESSINGS)
    assert(f.X.BlessingPreference('PALADIN')=='DEFAULT','fixture did not retain Kings default')
    for _,family in ipairs({'MIGHT','WISDOM','KINGS'})do
      f.slash('rank BLESS_'..family..' 1')
      assert(f.db.rankCap['BLESS_'..family]==1,'CLI rejected learned non-default family '..family)
      assert(f.X.RankCapFor(all['BLESS_'..family].name)==1,'normal blessing cap ineffective')
      assert(f.X.SetBlessingPreference('PALADIN',family));f.X.Refresh()
      local b=f.client.BuffRadarNextButton
      assert(b.entry and f.X.PickRank(all['BLESS_'..family].name,'player').rank==1,'offered blessing ignored cap '..family)
      if family~='KINGS'then assert(b.bSpellText:find('(Rank 1)',1,true),'multi-rank blessing binding ignored cap')end
    end
    assert(f.X.RankCapFor('Greater Blessing of Might')==nil and f.X.PickRank('Greater Blessing of Might','player').rank==2,'single cap changed greater rank scale')
  end)
  step('rank core: settings slash forwards and rejected preference never prints success',function()
    if not forever then return end
    local f=fresh({},false);local opened=0
    f.X.OpenRankCapSettings=function()opened=opened+1 end
    f.slash('rank settings');assert(opened==1)
    local set=f.X.SetPreference;f.X.SetPreference=function()return false,'future'end
    local n=#f.messages;f.slash('rank FORTITUDE 1');f.X.SetPreference=set
    for i=n+1,#f.messages do assert(not f.messages[i]:find('capped at Rank',1,true),'refused edit printed success')end
    assert(f.db.rankCap.FORTITUDE==nil)
    assert(f.X.SetPreference('rankCap.FORTITUDE',1,'ui'))
    assert(f.X.Preferences.History()[1].source=='ui','preference wrapper discarded UI source')
    for _,bad in ipairs({'0','21','1.5','wrong'})do f.slash('rank FORTITUDE '..bad);assert(f.db.rankCap.FORTITUDE==1)end
    f.event('PLAYER_DEAD');f.slash('rank FORTITUDE 2');assert(f.db.rankCap.FORTITUDE==1,'dead player changed cap')
    f.event('PLAYER_ALIVE');f.event('PLAYER_REGEN_DISABLED');f.slash('rank FORTITUDE 2');assert(f.db.rankCap.FORTITUDE==1,'combat edge changed cap')
    f.event('PLAYER_REGEN_ENABLED')
    local future=fresh({dbVersion=999,rankCap={FORTITUDE=4}},false)
    future.slash('rank FORTITUDE 1');assert(future.X.GetDB().rankCap.FORTITUDE==4,'future-schema cap changed')
  end)
  step('rank core: saved cap and enabled tick survive learning a higher rank and still untick',function()
    if not forever then return end
    local f=fresh({enabled={FORTITUDE=true}},true,function(c)
      c.GetSpellBookItemName=function(i)if i==1 then return 'Power Word: Fortitude','Rank 1' end end
      c.GetSpellBookItemInfo=function(i)if i==1 then return 'SPELL',1243 end end
      c.GetSpellTabInfo=function()return 'Holy',nil,0,1 end
    end)
    f.slash('rank FORTITUDE 1');assert(f.db.rankCap.FORTITUDE==1,'cap refused while only rank 1 was learned')
    local f2=fresh({enabled={FORTITUDE=true},rankCap={FORTITUDE=1}},true)
    local row
    for _,b in ipairs(f2.X.RankCapSettingsModel().buffs)do if b.key=='FORTITUDE'then row=b end end
    assert(row and row.savedCap==1 and row.highestKnown==2,'saved cap or rank evidence lost after learning rank 2')
    f2.slash('rank FORTITUDE max');assert(f2.db.rankCap.FORTITUDE==nil,'capped spell could not be cleared after rank churn')
    assert(f2.X.SetPreference('enabled.FORTITUDE',false)and f2.db.enabled.FORTITUDE==false,'enabled tick could not be cleared after rank churn')
  end)
end
