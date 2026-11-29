-- Independent native pause switches consume core location evidence only.
return function(step,fresh)
  step("town settings: independent controls search undo and refusal keep live values",function()
    local f=fresh({},true);local X,c=f.X,f.client
    X.OpenConfig(true);local cfg=c.BuffRadarConfig
    assert(cfg.townCheck,"town pause control missing")
    cfg.tabBtns.behavior:Click()
    assert(f.db.pauseInCities and not f.db.pauseInTowns,"pause defaults changed")
    local usage=X.Preferences.Usage().transactions
    cfg.townCheck:SetChecked(true);cfg.townCheck:Click()
    assert(f.db.pauseInTowns and f.db.pauseInCities,"town switch changed city switch")
    assert(X.Preferences.Usage().transactions==usage+1,"UI toggle did not make one undo record")
    assert(X.Preferences.History()[1].source=="ui","town switch discarded UI source")
    assert(X.Preferences.Undo());X.RefreshConfig();assert(not f.db.pauseInTowns and not cfg.townCheck:GetChecked())
    cfg.cityCheck:SetChecked(false);cfg.cityCheck:Click()
    assert(not f.db.pauseInCities and not f.db.pauseInTowns)
    for _,query in ipairs({"town","settlement","Razor Hill","Booty Bay","/br towns","capital","/br cities"})do assert(#X.CfgSearch(query)>0,"missing pause search: "..query)end
    c.__combat=true;cfg.townCheck:SetChecked(true);cfg.townCheck:Click()
    assert(not f.db.pauseInTowns and not cfg.townCheck:GetChecked(),"combat refusal left false checkbox state")
    c.__combat=false;c.__over.UnitIsDeadOrGhost=function()return true end
    cfg.cityCheck:SetChecked(true);cfg.cityCheck:Click();assert(not f.db.pauseInCities and not cfg.cityCheck:GetChecked())
    c.__over.UnitIsDeadOrGhost=function()return false end
    local saveState=X.Settings.SaveState;X.Settings.SaveState=function()return "future"end
    cfg.townCheck:SetChecked(true);cfg.townCheck:Click()
    assert(not f.db.pauseInTowns and not cfg.townCheck:GetChecked(),"future refusal changed pause setting or visual value")
    X.Settings.SaveState=saveState
    assert(cfg.settingsLayout.rows[cfg.bgCheck].top~=cfg.settingsLayout.rows[cfg.townCheck].top,"town checkbox overlaps existing pause row")
    local row=cfg.settingsLayout.rows[cfg.wipeCheck];assert(row.top+row.height<=cfg.settingsLayout.pages.behavior.height,"Behavior watches moved beyond scroll content")
  end)
  step("town settings: controller navigation narration and localized labels stay usable",function()
    for _,locale in ipairs({"enUS","deDE","esES","frFR","ruRU","zhCN"})do
      local f=fresh({},true,function(c)c.GetLocale=function()return locale end end)
      local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig;cfg.tabBtns.behavior:Click()
      assert(cfg.townCheck and cfg.townCheck.label:GetText()==X.L["Pause in towns"])
      f.slash("config navigate")
      for _=1,#cfg.navControls+2 do if cfg.navOutline.points[1][2]==cfg.settingsLayout.rows[cfg.townCheck].frame then break end;cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,"PADDDOWN")end
      assert(cfg.navOutline.points[1][2]==cfg.settingsLayout.rows[cfg.townCheck].frame,"controller could not reach town pause")
      cfg.navInput.scripts.OnGamePadButtonDown(cfg.navInput,"PAD1")
      assert(f.db.pauseInTowns and f.db.pauseInCities)
      cfg.navInput.scripts.OnKeyDown(cfg.navInput,"F1")
      assert(cfg.navStatus:GetText():find(X.L["Pause in towns"],1,true),"narration status lost town label")
      local lines={};c.GameTooltip.AddLine=function(_,text)lines[#lines+1]=text end
      X.LocationContext=function()return {kind="town",subzone="Razor Hill",evidence="town_name"}end
      cfg.townCheck.scripts.OnEnter(cfg.townCheck)
      local tooltip=table.concat(lines,"\n")
      assert(tooltip:find(string.format(X.L["Current Location: %s — %s"],"Razor Hill",X.L["Town"]),1,true),"tooltip bypassed canonical location context")
    end
  end)
end
