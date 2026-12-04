-- BuffRadar: bounded, explicit cosmetics for addon-owned widgets only.
-- Copyright (C) 2026 Malikor. GPLv3 or later.
local _,ns=...
local X=ns.X
local S={}
X.UIStyle=S
S.Tokens={border=1,rowHeight=24,compactHeight=16,headerHeight=24}
local registered=setmetatable({},{__mode='k'})
local roles={panel=true,section=true,button=true,check=true,edit=true,slider=true,navigation=true,close=true,row=true}
local fonts={title='GameFontHighlight',body='GameFontHighlight',help='GameFontDisableSmall'}
-- Native settings skin (1.27.0): widgets inside the settings root keep the
-- game's own chrome and palette instead of the flat theme. The main window
-- is never inside that root, so its themed flat look is unchanged.
local nativeFonts={title='GameFontNormalLarge',body='GameFontNormal',help='GameFontDisableSmall'}
local nativeBg={0.03,0.04,0.07}
local nativeEdge={0.55,0.42,0.18}
local nativeTones={gold={1,0.82,0},white={1,1,1},muted={0.62,0.62,0.62}}
local nativeRoot=nil
function S.SetNativeRoot(frame) nativeRoot=frame end
local function IsNative(widget,data)
  if data and data.native~=nil then return data.native end
  if not nativeRoot then return false end
  local node,guard=widget,0
  while node and guard<24 do
    if node==nativeRoot then return true end
    node=node.GetParent and node:GetParent()or nil
    guard=guard+1
  end
  return false
end
local neutral={0.04,0.05,0.09}
local accent={0.35,0.55,0.8}
local backdrop={bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',
  tile=false,edgeSize=1,insets={left=1,right=1,top=1,bottom=1}}
local texture='Interface\\Buttons\\WHITE8X8'
-- Styled themes (1.29.0): the game's own frame edges and fonts.
local function Edge(file,size,inset)
  return{bgFile=texture,edgeFile=file,tile=false,edgeSize=size,insets={left=inset,right=inset,top=inset,bottom=inset}}
end
local edgeKinds={line=backdrop,tooltip=Edge('Interface\\Tooltips\\UI-Tooltip-Border',14,3),
  dialog=Edge('Interface\\DialogFrame\\UI-DialogBox-Border',18,4),gold=Edge('Interface\\DialogFrame\\UI-DialogBox-Gold-Border',18,4)}
local themeFonts={narrow='Fonts\\ARIALN.TTF',story='Fonts\\MORPHEUS.TTF',runic='Fonts\\SKURRI.TTF'}
local function Theme() return X.EffectiveTheme and X.EffectiveTheme()or nil end
-- A styled theme's font on a font string; restores the original otherwise.
function S.ThemeFont(fs)
  if not fs or not fs.SetFont then return end
  if fs.brBaseFont==nil then
    local path,size,flags
    if fs.GetFont then path,size,flags=fs:GetFont()end
    fs.brBaseFont,fs.brBaseSize,fs.brBaseFlags=path or false,size,flags
  end
  local t=Theme();local want=t and themeFonts[t.font]
  local size=fs.brBaseSize or 12
  if want then
    -- Set every time: the font object can be reapplied between paints.
    fs:SetFont(want,size,fs.brBaseFlags or'');fs.brFont=want
  elseif fs.brFont then
    if fs.brBaseFont then fs:SetFont(fs.brBaseFont,size,fs.brBaseFlags or'')end
    fs.brFont=nil
  end
end
local function Safe()
  return not InCombatLockdown() and not (X.PlayerSuspended and X.PlayerSuspended())
    and not X.combatLatch
end
local function Options(data,options)
  if not options then return end
  if options.themeText=='title'or options.themeText=='muted'then data.themeText=options.themeText end
  for _,key in ipairs({'selected','disabled','border','palette','native'})do
    if type(options[key])=='boolean'then data[key]=options[key]end
  end
  if fonts[options.font]then data.font=options.font end
  if nativeTones[options.tone]then data.tone=options.tone end
  if type(options.alpha)=='number'and options.alpha>=0 and options.alpha<=1 then data.alpha=options.alpha end
end
local function ClearNavFill(widget,data)
  -- The native sidebar is a plain list, not a stack of red buttons: drop
  -- the template fill so the backdrop shows through (dark when idle, the
  -- gold fill when selected) and keep only a hover highlight.
  for _,key in ipairs({'Left','Middle','Right','NineSlice','Border','TitleBg'})do
    local region=widget[key];local regionKind=type(region);if (regionKind=='table'or regionKind=='userdata')and region.Hide then region:Hide()end
  end
  if widget.SetNormalTexture then widget:SetNormalTexture('')end
  if widget.SetPushedTexture then widget:SetPushedTexture('')end
  if widget.SetDisabledTexture then widget:SetDisabledTexture('')end
  if widget.SetHighlightTexture then widget:SetHighlightTexture(texture,'ADD')end
  data.navTexturesCleared=true
end
local function Surface(widget,data)
  -- FontStrings are supported without frame/backdrop or child-region operations.
  local kind=widget.GetObjectType and widget:GetObjectType()or widget.kind
  if kind=='FontString'then data.textOnly=true;return end
  if widget.SetBackdrop and data.role~='row'then
    widget:SetBackdrop(backdrop)
    data.nativeBackdrop=true
  elseif widget.CreateTexture then
    data.fill=widget:CreateTexture(nil,'BACKGROUND',nil,-8)
    data.fill:SetTexture(texture);data.fill:SetAllPoints(widget)
    data.edges={}
    for i=1,4 do local edge=widget:CreateTexture(nil,'BORDER');edge:SetTexture(texture);data.edges[i]=edge end
    data.edges[1]:SetPoint('TOPLEFT',widget,'TOPLEFT',0,0);data.edges[1]:SetPoint('TOPRIGHT',widget,'TOPRIGHT',0,0);data.edges[1]:SetHeight(1)
    data.edges[2]:SetPoint('BOTTOMLEFT',widget,'BOTTOMLEFT',0,0);data.edges[2]:SetPoint('BOTTOMRIGHT',widget,'BOTTOMRIGHT',0,0);data.edges[2]:SetHeight(1)
    data.edges[3]:SetPoint('TOPLEFT',widget,'TOPLEFT',0,0);data.edges[3]:SetPoint('BOTTOMLEFT',widget,'BOTTOMLEFT',0,0);data.edges[3]:SetWidth(1)
    data.edges[4]:SetPoint('TOPRIGHT',widget,'TOPRIGHT',0,0);data.edges[4]:SetPoint('BOTTOMRIGHT',widget,'BOTTOMRIGHT',0,0);data.edges[4]:SetWidth(1)
  end
  if data.nativePaint and data.role=='navigation'then
    ClearNavFill(widget,data)
  elseif not data.nativePaint and(data.role=='button'or data.role=='navigation'or data.role=='close'or data.role=='check')then
    for _,key in ipairs({'Left','Middle','Right','NineSlice','Border','TitleBg'})do
      local region=widget[key];local regionKind=type(region);if (regionKind=='table'or regionKind=='userdata')and region.Hide then region:Hide()end
    end
    if widget.SetNormalTexture then widget:SetNormalTexture('')end
    if widget.SetDisabledTexture then widget:SetDisabledTexture('')end
    if widget.SetHighlightTexture then widget:SetHighlightTexture(texture,'ADD')end
    if widget.SetPushedTexture then widget:SetPushedTexture(texture)end
    if data.role=='check'and widget.SetCheckedTexture then widget:SetCheckedTexture(texture)end
    if data.role=='close'and widget.SetText then widget:SetText('×')end
  elseif data.role=='panel'then
    for _,key in ipairs({'NineSlice','Bg','TitleBg','TopTileStreaks','Inset'})do
      local region=widget[key];local regionKind=type(region);if (regionKind=='table'or regionKind=='userdata')and region.Hide then region:Hide()end
    end
  end
end
local function Label(widget,data,light)
  if data.role=='row'then return end -- class, raid and semantic row text stay canonical
  if data.nativePaint and data.role=='close'then return end -- the native X keeps its own art
  local fontKey=data.font or(data.role=='section'and'title'or'body')
  local font=(data.nativePaint and nativeFonts or fonts)[fontKey]
  local r,g,b=light,light,light
  if data.nativePaint then
    if data.isDisabled then r,g,b=.48,.48,.48
    elseif data.role=='navigation'and data.selected then r,g,b=.06,.05,.01
    else
      local tone=nativeTones[data.tone or(fontKey=='title'and'white'or fontKey=='help'and'muted'or'gold')]
      r,g,b=tone[1],tone[2],tone[3]
    end
  end
  local t=data.themeText and not data.nativePaint and Theme()
  local tint=t and t[data.themeText]
  if tint then r,g,b=tint[1],tint[2],tint[3]end
  if data.textOnly then
    if widget.SetFontObject then widget:SetFontObject(_G[font]or font)end
    -- The live client keeps a SetFont through SetFontObject, so the theme
    -- font is put back (or the original restored) on every paint.
    if data.themeText then S.ThemeFont(widget)end
    if widget.SetTextColor then widget:SetTextColor(r,g,b)end
  else
    if widget.SetNormalFontObject then widget:SetNormalFontObject(_G[font]or font)end
    if widget.SetHighlightFontObject then widget:SetHighlightFontObject(_G[font]or font)end
    local label=widget.label or(widget.GetFontString and widget:GetFontString())
    if label and label.SetTextColor then label:SetTextColor(r,g,b)end
  end
end
local function Luminance(r,g,b)
  local function channel(v) return v<=.04045 and v/12.92 or((v+.055)/1.055)^2.4 end
  return .2126*channel(r)+.7152*channel(g)+.0722*channel(b)
end
local function Contrast(r,g,b,br,bg,bb)
  local a,z=Luminance(r,g,b),Luminance(br,bg,bb)
  return(math.max(a,z)+.05)/(math.min(a,z)+.05)
end
local function Paint(widget,data)
  if not Safe()then data.pending=true;return false end
  data.nativePaint=IsNative(widget,data)
  if not data.created then Surface(widget,data);data.created=true end
  -- PanelWidget paints template buttons once as "button" at creation; when
  -- the caller then registers the widget as "navigation", Surface has
  -- already run, so clear the template fill here where the role is current.
  if data.nativePaint and data.role=='navigation'and not data.navTexturesCleared then ClearNavFill(widget,data)end
  local bg=X.ThemeBackground and X.ThemeBackground()or neutral
  local edge=X.ThemeBorder and X.ThemeBorder()or accent
  if data.nativePaint and not data.palette then bg,edge=nativeBg,nativeEdge end
  local selected=data.selected
  if data.role=='row'then selected=widget.selection and widget.selection:IsShown()or false end
  local disabled=data.disabled==true or(widget.IsEnabled and widget:IsEnabled()==false)
  local scale=(data.role=='row'and .52)or(data.role=='section'and .72)or 1
  local r,g,b=math.min(.18,bg[1]*scale+.025),math.min(.18,bg[2]*scale+.025),math.min(.20,bg[3]*scale+.025)
  if data.palette then r,g,b=bg[1],bg[2],bg[3]end
  if data.nativePaint and data.role=='navigation'and selected then r,g,b=.52,.38,.09 end
  local ar,ag,ab=edge[1],edge[2],edge[3]
  for i=0,10 do
    local t=i/10;local target=Luminance(r,g,b)>.4 and 0 or 1
    ar,ag,ab=edge[1]+(target-edge[1])*t,edge[2]+(target-edge[2])*t,edge[3]+(target-edge[3])*t
    if Contrast(ar,ag,ab,r,g,b)>=3 then break end
  end
  local er,eg,eb=.22,.24,.28
  if selected then er,eg,eb=ar,ag,ab end
  if data.palette then er,eg,eb=edge[1],edge[2],edge[3]end
  if data.palette then r,g,b=bg[1],bg[2],bg[3]end
  if data.nativePaint and data.role=='slider'and not data.palette then er,eg,eb=nativeEdge[1],nativeEdge[2],nativeEdge[3]end
  local theme=not data.nativePaint and Theme()
  if data.role=='row'and theme and theme.row then
    r,g,b=theme.row[1],theme.row[2],theme.row[3]
    if not selected then er,eg,eb=theme.rowEdge[1],theme.rowEdge[2],theme.rowEdge[3]end
  end
  if data.nativeBackdrop and data.role=='panel'and data.palette and not data.nativePaint then
    local kind=theme and edgeKinds[theme.edge]and theme.edge or'line'
    if data.edgeKind~=kind then
      if widget.SetBackdrop then widget:SetBackdrop(edgeKinds[kind])end
      data.edgeKind=kind
    end
  end
  local alpha=data.alpha or(data.role=='panel'and 1 or .97)
  local border=data.border~=false
  data.background=data.background or{};data.accent=data.accent or{}
  data.background[1],data.background[2],data.background[3],data.background[4]=r,g,b,alpha
  data.accent[1],data.accent[2],data.accent[3]=edge[1],edge[2],edge[3]
  data.paintAccent=data.paintAccent or{}
  data.paintAccent[1],data.paintAccent[2],data.paintAccent[3]=ar,ag,ab
  data.indicatorContrast=Contrast(ar,ag,ab,r,g,b)
  data.selected=selected==true;data.isDisabled=disabled==true
  if data.role=='navigation'and not data.marker and widget.CreateTexture then
    data.marker=widget:CreateTexture(nil,'ARTWORK');data.marker:SetTexture(texture)
    data.marker:SetPoint('TOPLEFT',widget,'TOPLEFT',1,-2);data.marker:SetPoint('BOTTOMLEFT',widget,'BOTTOMLEFT',1,2);data.marker:SetWidth(3)
  end
  if data.marker then data.marker:SetVertexColor(ar,ag,ab,1);data.marker:SetShown(data.selected)end
  if data.nativeBackdrop then
    if widget.SetBackdropColor then widget:SetBackdropColor(r,g,b,alpha)end
    if widget.SetBackdropBorderColor then widget:SetBackdropBorderColor(er,eg,eb,border and 1 or 0)end
  elseif data.fill then
    data.fill:SetVertexColor(r,g,b,alpha)
    for _,line in ipairs(data.edges)do line:SetVertexColor(er,eg,eb,border and 1 or 0)end
  end
  if widget.selection and widget.selection.SetVertexColor then widget.selection:SetVertexColor(ar,ag,ab,.16)end
  if data.nativePaint and data.role=='slider'then
    local thumb=widget.GetThumbTexture and widget:GetThumbTexture()
    if thumb and thumb.SetVertexColor then thumb:SetVertexColor(.85,.65,.25,1)end
    if thumb and thumb.SetSize then
      -- An unsized thumb renders as a tiny diamond at the track's top edge;
      -- give it the native slider's proportions (tall bar on the scrollbar).
      if widget.GetOrientation and widget:GetOrientation()=='VERTICAL' then thumb:SetSize(14,36)
      else thumb:SetSize(16,16)end
    end
  end
  if data.nativePaint and data.role=='navigation'then
    local hover=widget.GetHighlightTexture and widget:GetHighlightTexture()
    if hover and hover.SetVertexColor then hover:SetVertexColor(ar,ag,ab,.18)end
  end
  if not data.nativePaint and(data.role=='button'or data.role=='navigation'or data.role=='close'or data.role=='check')then
    local hover=widget.GetHighlightTexture and widget:GetHighlightTexture()
    if hover and hover.SetVertexColor then hover:SetVertexColor(ar,ag,ab,.15)end
    local pushed=widget.GetPushedTexture and widget:GetPushedTexture()
    if pushed and pushed.SetVertexColor then pushed:SetVertexColor(ar,ag,ab,.27)end
    local checked=widget.GetCheckedTexture and widget:GetCheckedTexture()
    if checked and checked.SetVertexColor then
      checked:SetVertexColor(ar,ag,ab,1)
      if checked.ClearAllPoints then checked:ClearAllPoints();checked:SetPoint('CENTER',widget,'CENTER',0,0);checked:SetSize(10,10)end
    end
  end
  local light=disabled and .48 or(data.font=='help'and .68 or .92)
  if data.palette and .2126*r+.7152*g+.0722*b>.5 then light=disabled and .38 or .12 end
  Label(widget,data,light)
  data.revision=(data.revision or 0)+1;data.pending=nil
  return true
end
function S.Apply(widget,role,options)
  if not widget or not roles[role]then return false end
  local data=widget.uiStyleState
  if not data then data={role=role};widget.uiStyleState=data end
  data.role=role
  widget.uiStyleRole=role;Options(data,options)
  return Paint(widget,data)
end
function S.Register(widget,role,options)
  if not widget or not roles[role]then return false end
  registered[widget]=true
  return S.Apply(widget,role,options)
end
function S.Refresh()
  for widget in pairs(registered)do local data=widget.uiStyleState;if data then Paint(widget,data)end end
end
