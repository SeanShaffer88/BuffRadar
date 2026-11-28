-- Existing wowstub Hide/Show dispatches chained lifecycle hooks.
return function(step,fresh)
  local function New(saved)
    return fresh(saved,true,function(c)
      local create=c.CreateFrame
      c.CreateFrame=function(kind,name,...)
        local widget=create(kind,name,...)
        local ownFont=widget.CreateFontString
        widget.CreateFontString=function(self,...)local child=ownFont(self,...);child.parent=self;return child end
        if name=='BuffRadarNextButton' then
          widget.visualWrites=0
          for _,key in ipairs({'SetPoint','ClearAllPoints','SetSize','SetHeight','SetAlpha','EnableMouse'})do
            local method=widget[key]
            widget[key]=function(self,...)
              assert(not c.__combat,'combat changed secure button presentation')
              self.visualWrites=self.visualWrites+1;return method(self,...)
            end
          end
          local font,texture=widget.CreateFontString,widget.CreateTexture
          widget.ownedFonts,widget.ownedTextures={},{}
          widget.CreateFontString=function(self,...)
            local child=font(self,...);child.parent=self;self.ownedFonts[#self.ownedFonts+1]=child;return child
          end
          widget.CreateTexture=function(self,...)
            local child=texture(self,...);child.parent=self;self.ownedTextures[#self.ownedTextures+1]=child;return child
          end
        end
        return widget
      end
    end)
  end
  local function SimpleSurfaces(c,X)
    assert(not c.BuffRadarStrip1:GetParent():IsShown(),'combat resume restored strip in Simple Mode')
    for _,fs in ipairs(c.__fontstrings)do
      if fs.text==X.L['Find:']then assert(not fs:GetParent():IsShown(),'combat resume restored finder in Simple Mode')end
    end
    for _,widget in ipairs(c.__frames)do
      if widget.parent==c.BuffRadarFrame and widget.text=='?'then assert(not widget:IsShown(),'click-through restored nearby button in Simple Mode')end
    end
  end
  local function Parked(button)
    assert(button:IsShown() and button:GetAlpha()==0 and button.size[1]==1 and button.size[2]==1
      and button.mouseEnabled==false,'hidden window retained floating blue presentation')
    for _,child in ipairs(button.ownedFonts)do assert(not child:IsShown(),'hidden button label remains visible')end
    for _,child in ipairs(button.ownedTextures)do assert(not child:IsShown(),'hidden button texture remains visible')end
  end
  step('mode transitions: real Hide/Show parks blue presentation and preserves hidden binding',function()
    local f=New({simpleMode=true,showTitle=false,showStrip=true,findBox=true,includeSelf=false});local X,c=f.X,f.client
    X.Refresh();local frame,button=c.BuffRadarFrame,c.BuffRadarNextButton
    assert(frame:IsShown() and button:GetAlpha()==1 and button.entry and button:GetAttribute('type'))
    local before,pre,post={},button.scripts.PreClick,button.scripts.PostClick
    for key,value in pairs(button.attrs)do before[key]=value end
    local hidden=0;frame:HookScript('OnHide',function()hidden=hidden+1 end)
    frame:Hide();assert(hidden==1,'actual Hide did not dispatch OnHide');Parked(button)
    for key,value in pairs(before)do assert(button:GetAttribute(key)==value,'visual hiding changed native action')end
    assert(button:GetParent()==c.UIParent and button.scripts.PreClick==pre and button.scripts.PostClick==post)
    frame:Show();assert(button:GetAlpha()==1 and button.height==26,'actual Show failed to restore same-mode blue presentation')
    f.slash('hide');f.advance(.25,true);Parked(button)
    local intent=0;local begin=X.BeginCastClick
    X.BeginCastClick=function(...)intent=intent+1;return begin(...)end
    local casts=f.db.castsTotal
    button.scripts.PreClick(button,'LeftButton',false)
    assert(intent==1 and button:GetAttribute('type'),'hidden native key lost guarded click intent')
    button.scripts.PostClick(button,'LeftButton',false)
    assert(f.db.castsTotal==casts,'mock binding intent fabricated a cast')
    X.SetPreference('simpleMode',false);f.advance(.25,true);Parked(button)
    X.SetPreference('simpleMode',true);f.advance(.25,true);Parked(button)
    f.slash('show');f.advance(.25,true);assert(button:GetAlpha()==1)
    f.db.hidden=true;c.__combat=true;f.event('PLAYER_REGEN_DISABLED')
    local writes=button.visualWrites;frame:Hide();assert(button.visualWrites==writes,'unsafe Hide performed presentation writes')
    c.__combat=false;f.event('PLAYER_REGEN_ENABLED');f.advance(.25,true);X.Refresh();Parked(button);SimpleSurfaces(c,X)
    X.ApplyClickThrough();SimpleSurfaces(c,X)
    assert(button:GetParent()==c.UIParent and button.scripts.PreClick==pre)
    f.O.UnitIsDeadOrGhost=function()return true end;f.event('PLAYER_DEAD')
    f.O.UnitIsDeadOrGhost=function()return false end;f.event('PLAYER_ALIVE');f.advance(.25,true);X.Refresh()
    -- Simulated native visibility-driver restoration; production never hides this receiver.
    button:Hide();button:Show();Parked(button)
    f.slash('show');f.advance(.25,true);assert(button:GetAlpha()==1)
    f.O.Aura=function()return {expirationTime=0}end;X.Refresh()
    assert(X.Core.EntryCount()==0 and not button.entry,'empty transition retained armed target')
  end)
  step('mode transitions: full restoration obeys saved title strip finder and locked controls',function()
    for _,title in ipairs({false,true})do for _,strip in ipairs({false,true})do
      local f=New({simpleMode=true,showTitle=title,showStrip=strip,findBox=title,compact=strip,
        locked=not strip,clickThrough=title,showCounter=not strip,includeSelf=false})
      local X,c=f.X,f.client;X.Refresh();local frame=c.BuffRadarFrame;local bar=c.BuffRadarStrip1:GetParent()
      local heading
      for _,fs in ipairs(c.__fontstrings)do if type(fs.text)=='string' and fs.text:find('BuffRadar',1,true) and fs.points and fs.points[1][1]=='TOPLEFT' and fs.points[1][2]==9 then heading=fs end end
      assert(heading,'main title fixture missing')
      local count=#c.__frames
      for _=1,3 do
        X.SetPreference('simpleMode',false);f.advance(.25,true)
        assert(heading:IsShown()==title,'full restoration forced saved-off title visible')
        assert(bar:IsShown()==strip,'full restoration ignored saved strip')
        assert(bar.points[1][5]==(title and -24 or 0),'strip does not clear title header')
        assert(f.db.showTitle==title and f.db.showStrip==strip and f.db.locked==not strip)
        X.SetPreference('simpleMode',true);f.advance(.25,true)
      end
      assert(#c.__frames==count,'mode loop allocated frames')
    end end
    local f=New({simpleMode=true,hidden=true});f.X.Refresh();Parked(f.client.BuffRadarNextButton)
    f.slash('show');f.advance(.25,true);assert(f.client.BuffRadarNextButton:GetAlpha()==1,'hidden startup did not resume presentation')
  end)
end
