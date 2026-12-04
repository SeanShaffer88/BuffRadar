-- Profile compatibility regressions: strings written before 1.29.0 stay loadable.
return function(step,fresh)
  local NEW={"showCount","showRoleTabs","showRowIcons","showNextLine","showSetupTip",
    "showButtons","showRowTags","showRowBoxes","soundOffer"}
  -- Drop every field whose key is one of the 1.29.0 additions.
  local function Strip(text)
    local version,payload=text:match("^(BR[12]);(.+)$")
    local drop={};for _,key in ipairs(NEW)do drop[key]=true end
    local kept={}
    for field in (payload..";"):gmatch("(.-);")do
      local key=field:match("^([^=]+)=")
      if not drop[key] then kept[#kept+1]=field end
    end
    local out=version..";"..table.concat(kept,";")
    for _,key in ipairs(NEW)do assert(not out:find(";"..key.."=",1,true),"strip left "..key)end
    return out
  end
  local function Flip(db)
    for _,key in ipairs(NEW)do assert(type(db[key])=="boolean",key);db[key]=not db[key] end
    local now={};for _,key in ipairs(NEW)do now[key]=db[key] end;return now
  end
  local function Same(db,now)
    for _,key in ipairs(NEW)do assert(db[key]==now[key],"old profile changed "..key)end
  end
  step('profiles: pre-1.29 BR2 profile loads and keeps the new view choices',function()
    local f=fresh({},true)
    local full=assert(f.X.ProfileSnapshot())
    for _,key in ipairs(NEW)do assert(full:find(";"..key.."=",1,true),"snapshot omits "..key)end
    local old=Strip(full)
    local patch=assert(f.X.ParseProfile(old),"pre-1.29 BR2 profile rejected as damaged")
    for _,key in ipairs(NEW)do assert(patch[key]==nil,"old profile patched "..key)end
    local now=Flip(f.db)
    f.db.profiles.Old=old
    local ok,why=f.X.LoadProfile("Old")
    assert(ok and why==nil,"LoadProfile: "..tostring(why))
    Same(f.db,now)
  end)
  step('profiles: complete pre-1.29 BR1 export imports and keeps the new view choices',function()
    local f=fresh({},true)
    local full=assert(f.X.Export())
    assert(full:match("^BR1;complete=1;") and full:find(";endExport=1$"))
    local old=Strip(full)
    local patch=assert(f.X.ParseSettingsImport(old),"pre-1.29 BR1 export rejected")
    for _,key in ipairs(NEW)do assert(patch[key]==nil,"old export patched "..key)end
    local now=Flip(f.db)
    local ok,why=f.X.Import(old)
    assert(ok,"Import: "..tostring(why))
    Same(f.db,now)
  end)
  step('profiles: alerts-only section import carries soundOffer',function()
    local f=fresh({},true)
    assert(f.X.ProfileSections.Registry().alerts.soundOffer,"alerts section omits soundOffer")
    f.db.soundOffer=false
    local patch=assert(f.X.ParseProfile(assert(f.X.ProfileSnapshot())))
    local partial=assert(f.X.ProfileSections.Filter(patch,{alerts=true}))
    assert(partial.soundOffer==false,"alerts import dropped soundOffer")
    assert(partial.showCount==nil,"alerts import leaked appearance")
  end)
end
