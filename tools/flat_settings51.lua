-- Flat settings preserve native interaction models and shared palette semantics.
return function(step,fresh,_,_,forever)
  step("flat settings: six sidebar routes preserve content width and interaction identities",function()
    local f=fresh({},true);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
    assert(cfg.template~="ButtonFrameTemplate" and not cfg.nativeTabs,"settings kept native bottom-tab chrome")
    assert(cfg.size[1]==776 and cfg.size[2]==700,"sidebar compressed or changed original content shell")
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
    assert(cfg:GetScale()*776<=800 and cfg:GetScale()*700<=600,"flat settings do not fit small viewport")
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
  step("native settings skin: settings root paints native while the main window stays flat",function()
    local f=fresh({},true);local X,c=f.X,f.client;X.OpenConfig(true);local cfg=c.BuffRadarConfig
    X.UIStyle.Refresh()
    assert(cfg.uiStyleState.nativePaint,"settings root did not paint with the native skin")
    assert(cfg.titleCheck.uiStyleState.nativePaint,"settings checkbox did not paint with the native skin")
    local labelColor=cfg.titleCheck.label.color
    assert(labelColor and labelColor[1]==1 and labelColor[2]==0.82 and labelColor[3]==0,"settings row label is not gold")
    local titleColor=cfg.pageTitle.color
    assert(titleColor and titleColor[1]==1 and titleColor[2]==1 and titleColor[3]==1,"page title is not white")
    local layout=cfg.settingsLayout;local heading=layout.pages.look.sections[1].heading
    assert(heading.color and heading.color[1]==1 and heading.color[2]==1 and heading.color[3]==1,"section heading is not white")
    local selectedBg=cfg.tabBtns.look.uiStyleState.background
    assert(selectedBg and selectedBg[1]==0.52 and selectedBg[2]==0.38,"selected page row lost its gold highlight")
    -- 1.27.1: the sidebar is a plain list — no red template fill on nav rows.
    assert(cfg.tabBtns.look.uiStyleState.navTexturesCleared and cfg.tabBtns.look.normalTexture=="","page tab kept its red template fill")
    local sectionBtn=layout.pages.look.sections[1].button
    assert(sectionBtn.uiStyleState.navTexturesCleared and sectionBtn.normalTexture=="","section button kept its red template fill")
    local idleBg=cfg.tabBtns.alerts.uiStyleState.background
    assert(idleBg and idleBg[1]<0.1 and idleBg[2]<0.1,"unselected page row is not dark")
    -- 1.27.1: scroll-driven selection keeps the gold fill on the section row.
    assert(layout:Jump("look","size"))
    local sizeBtn=layout.pages.look.sections[2].button
    assert(sizeBtn.uiStyleState.selected and sizeBtn.uiStyleState.background[1]==0.52,"scrolled-to section lost its gold fill")
    assert(not sectionBtn.uiStyleState.selected,"previous section kept a stale selection")
    local sliderRow
    for _,row in ipairs(layout.pages.look.rows)do if row.value then sliderRow=row;break end end
    assert(sliderRow and sliderRow.value.color and sliderRow.value.color[2]==0.82,"slider value is not gold")
    -- 1.27.1: the value sits at the right end of the slider's own line.
    local valuePoint=sliderRow.value.points[1]
    local sliderPoint=sliderRow.widget.points[1]
    assert(valuePoint and sliderPoint and valuePoint[2]==sliderRow.frame and sliderPoint[2]==sliderRow.frame
      and valuePoint[4]>=sliderPoint[4]+sliderRow.widget.width+4
      and valuePoint[4]<=sliderPoint[4]+sliderRow.widget.width+16
      and valuePoint[4]+sliderRow.value.width<=sliderRow.frame.width-12
      and math.abs(valuePoint[5]-sliderPoint[5])<=4,
      "slider value is not adjacent to the right end of its line within the row")
    -- 1.27.1: slider thumbs are sized, and the scrollbar is wider with a tall gold thumb.
    local thumb=sliderRow.widget:GetThumbTexture()
    assert(thumb and thumb.size and thumb.size[1]==16 and thumb.size[2]==16,"content slider thumb is not sized")
    local scrollSlider=layout.pages.look.slider
    assert(scrollSlider.width==16,"settings scrollbar is not widened")
    local scrollThumb=scrollSlider:GetThumbTexture()
    assert(scrollThumb and scrollThumb.size and scrollThumb.size[1]==14 and scrollThumb.size[2]==36,"scrollbar thumb is not a tall bar")
    -- 1.27.1: the color swatch wears the gold-brown border, not the white one.
    assert(cfg.swatch.borderColor and cfg.swatch.borderColor[1]==0.55 and cfg.swatch.borderColor[2]==0.42 and cfg.swatch.borderColor[3]==0.18,"swatch border is not gold-brown")
    assert(not c.BuffRadarFrame.uiStyleState.nativePaint,"main window was pulled into the native skin")
    X.OpenThemePreview();assert(cfg.themePreviewPanel.sample.uiStyleState.native==false,"theme sample swatch lost its theme color opt-out")
    assert(cfg.closeBottomBtn,"bottom-right Close button missing")
    cfg:Show();cfg.closeBottomBtn:Click();assert(not cfg:IsShown(),"bottom-right Close button did not hide settings")
  end)

end
