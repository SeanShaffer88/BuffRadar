-- Flat settings preserve native interaction models and shared palette semantics.
return function(step,fresh,_,_,forever)
  step("flat settings: six sidebar routes preserve content width and interaction identities",function()
    local f=fresh({},true);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
    assert(cfg.template~="ButtonFrameTemplate" and not cfg.nativeTabs,"settings kept native bottom-tab chrome")
    assert(cfg.size[1]==776 and cfg.size[2]==610,"sidebar compressed or changed original content shell")
    for _,key in ipairs({"look","alerts","buffs","behavior","data","readiness"})do
      local button=cfg.tabBtns[key];assert(button and button.navigation.role=="tab")
      button:Click();assert(cfg.curTab==key and cfg.panels[key]:IsShown())
      assert(button.points[1][2]==cfg and button.points[1][4]==12 and button.size[1]==152,"page was not in sidebar")
      local state=cfg.settingsLayout.pages[key];assert(state.content==cfg.panels[key] and state.viewport.scrollChild==state.content and state.content.size[1]==548,"content detached from native viewport")
      assert(button.uiStyleRole=="navigation" and cfg.uiStyleRole=="panel")
      X.UIStyle.Refresh();assert(button.uiStyleState.selected,"palette refresh lost selected sidebar state")
    end
    local configCount=#c.__frames;X.OpenConfig(true);assert(#c.__frames==configCount)
    X.SetPreference("simpleMode",true);assert(cfg.tabBtns.look:IsShown() and not cfg.tabBtns.buffs:IsShown())
    assert(cfg.simpleModeBtn:IsShown());X.SetPreference("simpleMode",false)
    assert(cfg.tabBtns.buffs:IsShown() and not f.db.simpleMode)
    c.UIParent.GetSize=function()return 800,600 end;f.db.cfgScale=2;X.RefreshConfig()
    assert(cfg:GetScale()*776<=800 and cfg:GetScale()*610<=600,"flat settings do not fit small viewport")
  end)
  step("flat settings: nested owned panels share chrome without breaking routes or theme cancel",function()
    local f=fresh({},true);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
    assert(cfg.uiStyleRole=="panel" and cfg.titleCheck.uiStyleRole=="check" and cfg.slider.uiStyleRole=="slider")
    assert(cfg.panels.look and cfg.pageTitle)
    f.slash("config navigate");assert(cfg.navInput:HasFocus())
    X.OpenThemePreview();local preview=cfg.themePreviewPanel
    assert(preview.uiStyleRole=="panel");local saved=f.db.theme
    local sampleColor,swatchColor
    preview.sample.SetBackdropColor=function(_,r,g,b) sampleColor={r,g,b} end
    cfg.swatch.SetBackdropColor=function(_,r,g,b) swatchColor={r,g,b} end
    assert(X.PreviewTheme(preview.owner,"crimson"));X.RefreshThemePreview();X.RefreshConfig();X.UIStyle.Refresh()
    local candidate=X.ThemeCandidate("crimson")
    assert(sampleColor[1]==candidate.bg[1] and sampleColor[2]==candidate.bg[2],"style registry overwrote candidate preview colors")
    assert(swatchColor[1]==candidate.bg[1] and swatchColor[2]==candidate.bg[2],"style registry overwrote background swatch")
    preview.cancel:Click();assert(f.db.theme==saved and cfg.navInput:HasFocus())
    if forever then
      assert(X.OpenRankCapSettings());assert(cfg.rankPanel.uiStyleRole=="panel")
      cfg.navInput.scripts.OnEscapePressed(cfg.navInput);assert(not cfg.rankPanel:IsShown() and cfg.curTab=="buffs")
      X.OpenAssignments();assert(cfg.assignmentPanel.uiStyleRole=="panel")
    end
    X.Daily.Open();assert(X.Daily.Frame().uiStyleRole=="panel")
    X.ShowExport("example",false);assert(X.exportFrame.uiStyleRole=="panel")
    X.Support.Open();assert(c.BuffRadarFirstCast.uiStyleRole=="panel")
    local count=#c.__frames;local db,history=f.db,X.Preferences.Usage().transactions
    for _=1,20 do X.UIStyle.Refresh() end
    assert(#c.__frames==count and X.GetDB()==db and X.Preferences.Usage().transactions==history,"style refresh rebuilt dialogs or changed preferences")
  end)
  step("flat settings: every locale retains sidebar labels and independent owned panels",function()
    for _,locale in ipairs({"deDE","esES","frFR","ruRU","zhCN"})do
      local f=fresh({},true,function(c)c.GetLocale=function()return locale end end)
      local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
      assert(cfg.tabBtns.data:GetText()==X.L["Ignore & Stats"] and cfg.tabBtns.data.size[1]==152)
      cfg.tabBtns.behavior:Click();X.UIStyle.Refresh()
      assert(cfg.tabBtns.behavior.uiStyleState.selected and not cfg.tabBtns.look.uiStyleState.selected)
      assert(cfg.townCheck.uiStyleRole=="check" and cfg.cityCheck.uiStyleRole=="check")
      X.Views.ShowMatrix();assert(X.Views.GetMatrixFrame().uiStyleRole=="panel")
      X.Views.ToggleSelf();assert(X.Views.GetSelfFrame().uiStyleRole=="panel")
      assert(X.Supplies.Show());assert(c.BuffRadarSupplies.uiStyleRole=="panel")
      X.OpenWizard();assert(X.wizardFrame.uiStyleRole=="panel")
      if forever then
        X.OpenNearbyDiagnostics();assert(c.BuffRadarNearbyDiagnostics.uiStyleRole=="panel")
        X.ReadyViewCommand("show");X.StartReadyCheck();assert(c.BuffRadarReadyCheck.uiStyleRole=="panel")
      end
    end
  end)

end
