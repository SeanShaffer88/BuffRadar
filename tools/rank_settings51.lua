-- Spell-rank settings integration through the actual native Config module.
return function(step,fresh,_,_,forever)
  step("rank settings: launcher slash search and bounded modal save undo reset",function()
    local f=fresh({},true);local X,c=f.X,f.client
    assert(type(X.OpenRankCapSettings)=="function","rank panel opener missing")
    if not forever then assert(not X.OpenRankCapSettings());return end
    local model={available=true,buffs={}}
    for i=1,8 do model.buffs[i]={key=i==1 and "FORTITUDE" or "BLESS_MIGHT",name="Spell "..i,
      learnedRanks={1,3},highestKnown=3,rankEvidenceComplete=true} end
    model.buffs[2].key="DIVINE_SPIRIT"
    local original=X.RankCapSettingsModel
    X.RankCapSettingsModel=function()
      for _,buff in ipairs(model.buffs) do buff.savedCap=f.db.rankCap[buff.key] end
      return model
    end
    assert(X.OpenRankCapSettings());local cfg=c.BuffRadarConfig;local p=assert(cfg.rankPanel)
    assert(p:IsShown() and #p.rows==5 and cfg.curTab=="buffs")
    assert(#X.CfgSearch("spell rank")>0 and #X.CfgSearch("cheaper")>0)
    local function choose(row,at)
      local options={};row.choice.menuGen(row.choice,{CreateRadio=function(_,text,selected,callback,value)
        options[#options+1]={text=text,callback=callback,value=value,selected=selected}
      end})
      local option=assert(options[at]);option.callback(option.value);return options
    end
    local options=choose(p.rows[1],2)
    assert(#options==3 and f.db.rankCap.FORTITUDE==1,"menu offered unobserved ranks or failed save")
    assert(p.rows[1].choice.navigation.value():find("Rank 1",1,true))
    p.undo:Click();assert(not f.db.rankCap.FORTITUDE,"rank edit undo failed")
    X.SetPreference("rankCap.FORTITUDE",2);X.RefreshConfig()
    assert(p.rows[1].choice.rankLabel==string.format(X.L["Saved Limit: Rank %d"],2),"unlearned saved cap erased or presented as learned")
    assert(f.db.rankCap.FORTITUDE==2);choose(p.rows[1],1);assert(not f.db.rankCap.FORTITUDE)
    local stale=choose(p.rows[1],1)[2];p.next:Click()
    stale.callback(stale.value);assert(not f.db.rankCap.FORTITUDE,"recycled dropdown callback edited departed buff")
    assert(not p.rows[4].choice:IsShown() and not p.rows[4].key)
    X.SetPreference("rankCap.FORTITUDE",1);X.SetPreference("rankCap.ARCANE_INTELLECT",4)
    p.reset:Click();assert(not next(f.db.rankCap),"reset left other-class caps")
    p.undo:Click();assert(f.db.rankCap.FORTITUDE==1 and f.db.rankCap.ARCANE_INTELLECT==4,"reset was not one undo transaction")
    p.closeButton:Click();assert(not p:IsShown() and cfg.curTab=="buffs")
    p.reset:GetScript("OnClick")();assert(f.db.rankCap.ARCANE_INTELLECT==4,"hidden reset callback changed caps")
    f.slash("rank settings");assert(p:IsShown())
    X.RankCapSettingsModel=original
  end)
  step("rank settings: current admission combat death future and incomplete evidence",function()
    if not forever then return end
    local f=fresh({},true);local X,c=f.X,f.client
    local model={available=true,buffs={{key="FORTITUDE",name=string.rep("Long Spell ",30),learnedRanks={},highestKnown=nil,rankEvidenceComplete=false}}}
    X.RankCapSettingsModel=function() return model end
    assert(X.OpenRankCapSettings());local p=c.BuffRadarConfig.rankPanel;local row=p.rows[1]
    local options={};row.choice.menuGen(row.choice,{CreateRadio=function(_,text,selected,callback,value) options[#options+1]={callback=callback,value=value} end})
    assert(#options==1 and row.detail:GetText()==X.L["Learned rank information is incomplete. Highest Known remains available."])
    c.__combat=true;options[1].callback(options[1].value)
    assert(not next(f.db.rankCap));p.scripts.OnEvent(p,"PLAYER_REGEN_DISABLED");assert(not p:IsShown())
    c.__combat=false;c.__over.UnitIsDeadOrGhost=function() return true end
    assert(not X.OpenRankCapSettings())
    c.__over.UnitIsDeadOrGhost=function() return false end
    assert(X.OpenRankCapSettings());local old=X.Settings.SaveState;X.Settings.SaveState=function()return "future"end
    p.reset:Click();assert(not next(f.db.rankCap));X.Settings.SaveState=old
    model.buffs={};X.RefreshConfig();assert(not p.rows[1].key and not p.rows[1].choice:IsShown())
    assert(p.empty:IsShown())
  end)
  step("rank settings: actual observed choice changes offered spell and profile restores UI",function()
    if not forever then return end
    local f=fresh({includeSelf=false,enabled={FORTITUDE=true,DIVINE_SPIRIT=false,INNER_FIRE=false,SHADOWGUARD=false}},true,function(client)
      client.C_Spell=client.C_Spell or {};client.C_Spell.GetSpellLevelLearned=function(id)return id==1244 and 24 or 1 end
    end)
    local X,c=f.X,f.client
    assert(X.OpenRankCapSettings());local p=c.BuffRadarConfig.rankPanel
    local row
    for _,item in ipairs(p.rows) do if item.key=="FORTITUDE" then row=item end end
    assert(row and row.buff.highestKnown==2)
    local function apply(at)
      local options={};row.choice.menuGen(row.choice,{CreateRadio=function(_,label,selected,callback,value)options[#options+1]={callback,value}end})
      options[at][1](options[at][2]);f.advance(.2);X.Refresh()
    end
    apply(2);assert(f.db.rankCap.FORTITUDE==1 and c.BuffRadarNextButton.bActionID==1243,"UI rank choice did not change actual offered rank")
    assert(X.SaveProfile("Rank_UI"));apply(1)
    assert(not f.db.rankCap.FORTITUDE and c.BuffRadarNextButton.bActionID==1244,"Highest Known did not restore actual offered rank: cap="..tostring(f.db.rankCap.FORTITUDE).." id="..tostring(c.BuffRadarNextButton.bActionID).." unit="..tostring(c.BuffRadarNextButton.entry and c.BuffRadarNextButton.entry.unit))
    assert(X.LoadProfile("Rank_UI"));X.RefreshConfig()
    assert(f.db.rankCap.FORTITUDE==1 and row.choice.rankLabel==string.format(X.L["Rank %d"],1),"profile load did not refresh rank panel")
    f.slash("config navigate");local cfg=c.BuffRadarConfig
    assert(cfg.navInput:HasFocus())
    for _=1,16 do if cfg.navOutline.points[1][2]==row.choice then break end;cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,"PADDDOWN") end
    assert(cfg.navOutline.points[1][2]==row.choice,"controller could not reach rank choice")
    cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,"PADDRIGHT");assert(f.db.rankCap.FORTITUDE==2)
    cfg.navInput.scripts.OnKeyDown(cfg.navInput,"F1")
    assert(cfg.navStatus:GetText():find(row.buff.name,1,true),"narration status lost buff name")
    cfg.navInput.scripts.OnEscapePressed(cfg.navInput)
    assert(not p:IsShown() and cfg.navInput:HasFocus() and cfg.curTab=="buffs","Escape failed modal focus return")
    assert(X.OpenRankCapSettings());p.scripts.OnKeyDown(p,"ESCAPE");p.closeButton:Click()
    local count=#c.__frames;X.OpenRankCapSettings();X.OpenRankCapSettings();assert(#c.__frames==count,"reopen created more rank controls")
  end)
  step("rank settings: old-client choice fallback and simple-mode refusal",function()
    if not forever then return end
    local f=fresh({},true,function(c)c.__rejectTemplate=function(_,_,_,template)return template=="WowStyle1DropdownTemplate"end end)
    f.client.__rejectTemplate=function(_,_,template)return template=="WowStyle1DropdownTemplate"end
    assert(f.X.OpenRankCapSettings());local p=f.client.BuffRadarConfig.rankPanel
    assert(not p.rows[1].choice.menuGen);local key=p.rows[1].key
    p.rows[1].choice:Click();assert(f.db.rankCap[key])
    p.closeButton:Click();f.X.SetPreference("simpleMode",true)
    local n=#f.messages;f.X.RefreshRankCapSettings();assert(#f.messages==n,"availability query printed to chat")
    assert(not f.X.OpenRankCapSettings() and f.db.simpleMode,"rank panel changed Simple Mode")
  end)

  step("rank settings: current learned admission and translated labels",function()
    if not forever then return end
    for _,locale in ipairs({"deDE","esES","frFR","ruRU","zhCN"}) do
      local f=fresh({},true,function(c)c.GetLocale=function()return locale end end)
      local X,c=f.X,f.client
      local model={available=true,buffs={{key="FORTITUDE",name="Power Word: Fortitude",learnedRanks={1},highestKnown=1,rankEvidenceComplete=true}}}
      X.RankCapSettingsModel=function()return model end
      assert(X.OpenRankCapSettings());local cfg=c.BuffRadarConfig;local p=cfg.rankPanel;local row=p.rows[1]
      assert(cfg.rankButton:GetText()==X.L["Spell Ranks…"] and cfg.rankButton:GetText()~="Spell Ranks…","rank launcher untranslated: "..locale)
      assert(row.choice.rankLabel==X.L["Highest Known"] and row.detail:GetText()==string.format(X.L["Currently learned: Rank %d"],1))
      local callback
      row.choice.menuGen(row.choice,{CreateRadio=function(_,label,selected,fn,value)if value==1 then callback=fn end end})
      assert(callback);model.buffs[1].learnedRanks={};callback(1)
      assert(not f.db.rankCap.FORTITUDE,"stale learned rank admission accepted")
      p.closeButton:Click()
    end
  end)

end
