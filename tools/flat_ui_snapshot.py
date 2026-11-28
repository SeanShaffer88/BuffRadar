"""Project actual addon frame calls in the existing offline Lua host into HTML.

Run with the repository's verified Python/Lupa Lua 5.1 environment. This is a
read-only source consumer; it does not run WoW or load remote images/fonts.
"""
import argparse
import hashlib
import html
import json
import math
import sys
from pathlib import Path

# Isolated Python (-I) omits the script directory. Resolve the owned sibling
# harness directly; never depend on the invoking directory or PYTHONPATH.
sys.path.insert(0, str(Path(__file__).resolve().parent))
from coordination51 import Client, forever_sources


VIEWPORT = (1100, 900)


INSTRUMENT = r'''function(env,viewportWidth,viewportHeight)
  local objects={}
  local function instrument(o,parent,layer,font,sublevel)
    if not o or rawget(o,"projectionID") then return o end
    o.projectionID=#objects+1; objects[#objects+1]=o
    o.projectionParent=parent; o.projectionLayer=layer; o.projectionFont=font;o.projectionSublevel=sublevel
    o.projectionPoints={}
    -- Native SetSize replaces both dimensions, including prior SetHeight calls.
    local size=o.SetSize
    o.SetSize=function(self,width,height)
      self.width,self.height=width,height
      return size(self,width,height)
    end
    -- Declared approximate font metrics let source layouts reserve wrapped rows.
    -- This is a fixture model, not a measurement of the game's fonts.
    if o.kind=="FontString" then
      o.GetStringWidth=function(self)
        local text=tostring(self.text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        return #text:gsub("[\128-\191]","")*6
      end
      o.GetStringHeight=function(self)
        return math.max(1,math.ceil(self:GetStringWidth()/(self.width or 10000)))*14
      end
    end
    local point=o.SetPoint
    o.SetPoint=function(self,p,a,b,c,d)
      local relative,rp,x,y
      if type(a)=="number" or a==nil then relative=self.projectionParent;rp=p;x=a or 0;y=b or 0
      elseif type(a)=="string" then relative=env[a];rp=b or p;x=c or 0;y=d or 0
      else relative=a;rp=type(b)=="string" and b or p;x=type(b)=="number" and b or c or 0;y=type(b)=="number" and c or d or 0 end
      self.projectionPoints[#self.projectionPoints+1]={p,relative and relative.projectionID or 0,rp,x,y}
      return point(self,p,a,b,c,d)
    end
    local clear=o.ClearAllPoints
    o.ClearAllPoints=function(self) self.projectionPoints={};self.projectionAll=nil;clear(self) end
    o.SetAllPoints=function(self,target) self.projectionAll=(target or self.projectionParent).projectionID end
    o.SetParent=function(self,target) self.parent=target;self.projectionParent=target end
    local drawLayer=o.SetDrawLayer
    o.SetDrawLayer=function(self,layer,sublevel)
      self.projectionLayer=layer;self.projectionSublevel=sublevel;return drawLayer(self,layer,sublevel)
    end
    for _,method in ipairs({"SetBackdropColor","SetColorTexture","SetVertexColor","SetTexture","SetFont","SetJustifyH","SetWordWrap","SetDefaultText","SetValueText"})do
      local old=o[method]
      o[method]=function(self,...) self["projection"..method]={...};return old(self,...) end
    end
    for _,method in ipairs({"CreateTexture","CreateMaskTexture","CreateFontString"})do
      local old=o[method]
      o[method]=function(self,name,draw,template,sublevel) local child=old(self,name,draw,template,sublevel);return instrument(child,self,draw,template,sublevel) end
    end
    return o
  end
  instrument(env.UIParent,nil)
  -- Explicit fake-host viewport: these methods must describe one surface.
  env.UIParent.GetWidth=function()return viewportWidth end
  env.UIParent.GetHeight=function()return viewportHeight end
  env.UIParent.GetSize=function()return viewportWidth,viewportHeight end
  env.UIParent:SetSize(viewportWidth,viewportHeight)
  local create=env.CreateFrame
  env.CreateFrame=function(kind,name,parent,template)
    local f=create(kind,name,parent,template);instrument(f,parent)
    if kind=="DropdownButton" then
      -- Explicit mock native chrome: 12 left + 32 arrow/right units.
      -- The model exposes the text region; it is not a captured client template.
      f.Text=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
      f.Text:SetPoint("LEFT",f,"LEFT",12,0);f.Text:SetPoint("RIGHT",f,"RIGHT",-32,0)
      f.Text.GetWidth=function()return math.max(0,(f.width or (f.size and f.size[1]) or 120)-44)end
      local default=f.SetDefaultText
      f.SetDefaultText=function(self,text)default(self,text);self.Text:SetText(text)end
    end
    if type(f.CloseButton)=="table" then instrument(f.CloseButton,f) end
    return f
  end
  return function()
    local result={}
    for _,o in ipairs(objects)do
      local p=o.projectionParent
      local item={id=o.projectionID,parent=p and p.projectionID or 0,name=o.frameName,kind=o.kind,
        layer=o.projectionLayer,sublevel=o.projectionSublevel,frameLevel=o.frameLevel,strata=o.strata,
        font=o.projectionFont,points=o.projectionPoints,all=o.projectionAll,
        width=o.width or (o.size and o.size[1]),height=o.height or (o.size and o.size[2]) or
          (o.kind=="FontString" and o:GetStringHeight() or nil),
        shown=o.shown~=false,text=tostring(((type(o.text)=="string" or type(o.text)=="number") and o.text~="" and o.text) or
          (o.projectionSetDefaultText and o.projectionSetDefaultText[1]) or
          (o.projectionSetValueText and o.projectionSetValueText[1]) or ""),alpha=o.alpha,checked=o.checked,
        color=o.color,vertex=o.projectionSetVertexColor or o.vcolor,border=o.borderColor,role=o.uiStyleRole,
        background=o.projectionSetBackdropColor,texture=o.projectionSetTexture,
        fill=o.projectionSetColorTexture,customFont=o.projectionSetFont,
        justify=o.projectionSetJustifyH,wrap=o.projectionSetWordWrap,disabled=o.disabled}
      result[#result+1]=item
      if o.kind=="DropdownButton" and type(o.Text)=="table" then
        item.text="";item.nativeTextRegion=o.Text.projectionID
      end
    end
    return result
  end
end'''


def plain(value):
    if hasattr(value, "items"):
        pairs = list(value.items())
        if pairs and all(isinstance(k, int) for k, _ in pairs):
            return [plain(v) for _, v in sorted(pairs)]
        return {str(k): plain(v) for k, v in pairs}
    return value


def make_client(root, locale="enUS", setup_hook=None):
    sources = forever_sources(root / "BuffRadar/BuffRadar.lua")
    exporter = []

    def setup(client):
        client.env.GetLocale = lambda: locale
        exporter.append(client.lua.eval(INSTRUMENT)(client.env, *VIEWPORT))
        assert client.env.UIParent.GetWidth() == VIEWPORT[0]
        assert client.env.UIParent.GetHeight() == VIEWPORT[1]
        assert client.env.UIParent.GetSize() == VIEWPORT
        if setup_hook:
            setup_hook(client)

    client = Client((root / "tools/wowstub.lua").read_text(encoding="utf-8"), sources,
                    "Alia", "Player-1-0001", setup=setup)
    client.api.start()
    client.api.configure("Bren", "Player-1-0002", True, "Alia", 1000, True)
    client.api.buffers(True, True)
    db = client.env.BuffRadarDB
    db.simpleMode, db.includeSelf, db.width = False, False, 360
    db.showPortraits, db.showStrip, db.showCounter, db.showNext = True, True, True, True
    client.api.refresh()
    return client, exporter[0]


ANCHOR = {"TOPLEFT": (0, 0), "TOP": (.5, 0), "TOPRIGHT": (1, 0),
          "LEFT": (0, .5), "CENTER": (.5, .5), "RIGHT": (1, .5),
          "BOTTOMLEFT": (0, 1), "BOTTOM": (.5, 1), "BOTTOMRIGHT": (1, 1)}
DRAW_LAYERS = {"BACKGROUND": 1, "BORDER": 2, "ARTWORK": 3, "OVERLAY": 4, "HIGHLIGHT": 5}
STRATA = {name: index for index, name in enumerate(("BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP"))}


def stacking(objects):
    """Frame strata/levels precede region draw layers; creation order breaks ties."""
    by_id = {o["id"]: o for o in objects}
    cache, visiting = {}, set()

    def resolve(o):
        ident = o["id"]
        if ident in cache:
            return cache[ident]
        if ident in visiting:
            return (0, 0)
        visiting.add(ident)
        parent = by_id.get(o.get("parent"))
        strata, level = resolve(parent) if parent else (0, -1)
        region = o.get("kind") in ("Texture", "MaskTexture", "FontString")
        strata = STRATA.get(o.get("strata"), strata)
        level = o.get("frameLevel", level if region else level + 1)
        level = max(0, min(1000, int(level)))
        visiting.remove(ident)
        cache[ident] = (strata, level)
        return cache[ident]

    result = {}
    for o in objects:
        strata, level = resolve(o)
        layer = DRAW_LAYERS.get(o.get("layer"), 4 if o.get("kind") == "FontString" else 0)
        sublevel = max(-8, min(7, int(o.get("sublevel") or 0)))
        result[o["id"]] = strata * 2000000 + level * 1000 + layer * 20 + sublevel + 8
    return result


def geometry(objects, root_id):
    """Bounded anchor solver; no guessed position becomes native-render evidence."""
    by_id = {o["id"]: o for o in objects}
    cache, visiting, warnings = {}, set(), set()

    def solve(ident):
        if ident in cache:
            return cache[ident]
        if ident in visiting:
            warnings.add("anchor cycle")
            return (0, 0, 100, 20)
        o = by_id.get(ident)
        if not o:
            return (0, 0, *VIEWPORT)
        visiting.add(ident)
        width = o.get("width")
        height = o.get("height")
        if ident == 1:
            box = (0, 0, *VIEWPORT)
        elif o.get("all"):
            box = solve(o["all"])
        else:
            text = strip_markup(o.get("text", ""))
            width = width if isinstance(width, (int, float)) else min(600, max(14, len(text) * 6.2))
            height = height if isinstance(height, (int, float)) else 18
            points = o.get("points") or []
            if isinstance(points, dict):
                points = []
            coords = []
            for point in points[-8:]:
                if len(point) != 5:
                    continue
                p, relative, rp, dx, dy = point
                rx, ry, rw, rh = solve(relative or o.get("parent", 1))
                ax, ay = ANCHOR.get(p, (.5, .5))
                bx, by = ANCHOR.get(rp, (.5, .5))
                coords.append((ax, ay, rx + bx * rw + float(dx), ry + by * rh - float(dy)))
            if len(coords) >= 2:
                first = coords[0]
                for second in coords[1:]:
                    if first[0] != second[0]:
                        width = (second[2] - first[2]) / (second[0] - first[0])
                    if first[1] != second[1]:
                        height = (second[3] - first[3]) / (second[1] - first[1])
            width, height = max(1, min(1600, width)), max(1, min(1200, height))
            if coords:
                a, b, x, y = coords[0]
                box = (x - a * width, y - b * height, width, height)
            else:
                x, y, _, _ = solve(o.get("parent", 1))
                box = (x, y, width, height)
        visiting.remove(ident)
        assert all(math.isfinite(v) and abs(v) < 100000 for v in box)
        cache[ident] = box
        return box

    solve(root_id)
    for o in objects:
        solve(o["id"])
    return cache, sorted(warnings)


def strip_markup(text):
    import re
    text = re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", text)
    text = re.sub(r"\|T.*?\|t|\|A.*?\|a", "[icon]", text)
    return text


def rgba(values, default="transparent"):
    if not isinstance(values, list) or len(values) < 3:
        return default
    return "rgba(%d,%d,%d,%.3f)" % (*[round(max(0, min(1, v)) * 255) for v in values[:3]], values[3] if len(values) > 3 else 1)


def project(objects, root_id, extra_roots=()):
    by_id = {o["id"]: o for o in objects}
    boxes, warnings = geometry(objects, root_id)
    z_indexes = stacking(objects)
    rx, ry, rw, rh = boxes[root_id]

    def visible(o):
        visited = set()
        while o:
            if o["id"] in visited or not o.get("shown", True) or o.get("alpha") == 0:
                return False
            visited.add(o["id"])
            if o["id"] == root_id or o["id"] in extra_roots:
                return True
            o = by_id.get(o.get("parent"))
        return False

    items = []
    for o in objects:
        if not visible(o):
            continue
        x, y, w, h = boxes[o["id"]]
        role, kind = o.get("role"), o.get("kind")
        text = strip_markup(o.get("text", ""))
        bg = rgba(o.get("fill") or o.get("background"))
        border = rgba(o.get("border"))
        color = rgba(o.get("color"), "#d8dde2")
        if not text and bg == "transparent" and border == "transparent" and not role and kind != "Texture":
            continue
        # Image assets are intentionally local labeled placeholders, never fetched.
        texture = o.get("texture")
        flat_texture = isinstance(texture, list) and texture and "WHITE8X8" in str(texture[0])
        if flat_texture:
            bg = rgba(o.get("vertex"), "#ffffff")
        placeholder = kind == "Texture" and texture and not flat_texture and bg == "transparent"
        if placeholder:
            bg = "#25313a"
            text = "◇" if w < 40 else "[icon]"
        custom = o.get("customFont")
        size = custom[1] if isinstance(custom, list) and len(custom) > 1 else 12
        if not custom and "Large" in (o.get("font") or ""):
            size = 16
        align = "center" if kind in ("Button", "CheckButton") else "left"
        if o.get("justify"):
            align = o["justify"][0].lower()
        if o.get("checked"):
            text = "✓ " + text
        style = f"left:{x-rx:.2f}px;top:{y-ry:.2f}px;width:{w:.2f}px;height:{h:.2f}px;background:{bg};border-color:{border};color:{color};font-size:{size}px;text-align:{align};z-index:{z_indexes[o['id']]};"
        if o.get("disabled"):
            style += "opacity:.5;"
        label = html.escape(f'{o["id"]} {o.get("name") or kind} {role or ""}')
        items.append(f'<div class="widget {html.escape(kind or "")} {html.escape(role or "")}" style="{style}" title="{label}">{html.escape(text)}</div>')
    return f'<div class="projection" style="width:{rw}px;height:{rh}px">' + "".join(items) + "</div>", warnings


def generate(root, output):
    global VIEWPORT
    output.mkdir(parents=True, exist_ok=True)
    sources = forever_sources(root / "BuffRadar/BuffRadar.lua")
    assert any(path.endswith("UIStyle.lua") for path, _ in sources), "UIStyle must be in actual Forever TOC"
    identity = {path: hashlib.sha256(source.encode("utf-8")).hexdigest() for path, source in sources}
    scenes = []
    client, export = make_client(root)

    def capture(name, root_frame, locale="enUS", getter=export):
        objects = plain(getter())
        assert len(objects) < 20000, "projection object budget exceeded"
        root_id = root_frame.projectionID
        projection, warnings = project(objects, root_id)
        scenes.append({"name": name, "locale": locale, "root": root_id, "objects": objects, "warnings": warnings, "html": projection})

    capture("Main window — party fixture", client.env.BuffRadarFrame)
    client.ns.X.OpenConfig(True)
    cfg = client.env.BuffRadarConfig
    pages = ("look", "alerts", "buffs", "behavior", "data", "readiness")
    for page in pages:
        cfg.tabBtns[page].Click(cfg.tabBtns[page])
        assert cfg.curTab == page and cfg.panels[page].IsShown(cfg.panels[page])
        capture("Settings — " + page, cfg)
    assert client.ns.X.OpenRankCapSettings(), "rank modal did not open"
    capture("Spell Ranks modal", cfg)
    german, german_export = make_client(root, "deDE")
    german.ns.X.OpenConfig(True)
    gcfg = german.env.BuffRadarConfig
    for page in ("look", "behavior", "readiness"):
        gcfg.tabBtns[page].Click(gcfg.tabBtns[page])
        capture("German — " + page, gcfg, "deDE", german_export)
    cfg.tabBtns.look.Click(cfg.tabBtns.look)
    cfg.searchToggle.Click(cfg.searchToggle)
    capture("Settings — search open", cfg)
    cfg.searchToggle.Click(cfg.searchToggle)
    capture("Settings — search closed", cfg)
    client.ns.X.SetPreference("simpleMode", True)
    capture("Settings — Simple Mode", cfg)
    client.ns.X.SetPreference("simpleMode", False)
    original_viewport = VIEWPORT
    VIEWPORT = (800, 600)
    small, small_export = make_client(root)
    small.ns.X.GetDB().cfgScale = 2
    small.ns.X.OpenConfig(True)
    small.ns.X.RefreshConfig()
    capture("Settings — 800x600 auto-fit", small.env.BuffRadarConfig, getter=small_export)
    scenes[-1]["evidence"] = {"viewport": list(VIEWPORT), "requestedScale": 2,
                              "actualScale": small.env.BuffRadarConfig.GetScale(small.env.BuffRadarConfig)}
    VIEWPORT = original_viewport
    cfg.Hide(cfg)
    client.env.__combat = True
    client.api.fire("PLAYER_REGEN_DISABLED")
    capture("Main window — combat", client.env.BuffRadarFrame)
    client.env.__combat = False
    client.api.fire("PLAYER_REGEN_ENABLED")
    client.api.configure(None, None, False, "Alia", 1000, False)
    # Confirm all requested auras present, including self-only Inner Fire. Merely
    # disabling the two party buffs does not establish an empty actual queue.
    client.env.__over.Aura = client.lua.eval("function() return {expirationTime=0} end")
    client.api.refresh()
    client.ns.X.Refresh()
    assert client.ns.X.Core.EntryCount() == 0, "empty fixture retains actual queue entries"
    assert client.env.BuffRadarNextButton.entry is None, "empty fixture retains next-cast entry"
    capture("Main window — empty", client.env.BuffRadarFrame)
    scenes[-1]["evidence"] = {"coreEntryCount": 0, "nextButtonEntry": None,
                              "auraFixture": "Every named requested aura confirmed present with permanent expiration"}
    assert len(scenes) == 17 and len(set(s["name"] for s in scenes)) == 17
    final_identity = {path: hashlib.sha256(source.encode("utf-8")).hexdigest()
                      for path, source in forever_sources(root / "BuffRadar/BuffRadar.lua")}
    assert final_identity == identity, "addon sources changed during export; rerun on settled inputs"
    metadata = {"label": "MOCK HOST PROJECTION — NOT NATIVE WOW RENDERING", "sourceSHA256": identity,
                "viewport": {"width": VIEWPORT[0], "height": VIEWPORT[1],
                             "contract": "Preload UIParent.GetWidth/GetHeight/GetSize and projection root agree; this is explicit fake-host fixture state."},
                "fixture": "Four party members; actual scanner and ordinary settings routes in existing coordination51.Client/wowstub host",
                "limits": ["Existing wowstub getters use simplified geometry and font metrics; recorded setters are projected by a bounded anchor solver.",
                           "Explicit strata/frame levels and region draw layers/sublevels are captured; omitted frame levels inherit approximate parent depth. Built-in template regions, clipping, font shaping and game texture rendering remain approximate or absent.",
                           "Icons are labeled placeholders; no game media, remote assets, scan policies or runtime dependencies are added.",
                           "Native secure state drivers are not executed by this host; frozen combat mock rows do not establish castability or in-game combat safety.",
                           "These images verify source-driven mock properties, not native screen-fit, input, taint or accessibility."],
                "scenes": [{k: v for k, v in s.items() if k != "html"} for s in scenes]}
    (output / "snapshot.json").write_text(json.dumps(metadata, ensure_ascii=False, indent=2), encoding="utf-8")
    css = """body{margin:24px;background:#101317;color:#e1e5e9;font:14px Arial,sans-serif}h1{font-size:20px}h2{font-size:16px;margin:30px 0 12px}p,li{max-width:1050px;color:#aeb8c1;line-height:1.5}.projection{position:relative;background:#171b20;overflow:hidden;border:1px solid #424951}.widget{position:absolute;box-sizing:border-box;border:1px solid transparent;white-space:pre-wrap;overflow:hidden;line-height:1.25;pointer-events:none}.Texture{font-size:10px!important;text-align:center!important}.Button,.CheckButton{display:flex;align-items:center;justify-content:center}.FontString{border:0}section{padding-bottom:15px}code{color:#b5d3d1}"""
    intro = '<h1>MOCK HOST PROJECTION — NOT NATIVE WOW RENDERING</h1><p>Actual addon source, Forever TOC, existing Lua 5.1 fake host. Captured frame setters/text/colors are projected below. This is offline review evidence.</p><ul>' + "".join("<li>" + html.escape(v) + "</li>" for v in metadata["limits"]) + "</ul>"
    body = "".join('<section><h2>' + html.escape(s["name"]) + '</h2>' + s["html"] + '</section>' for s in scenes)
    (output / "index.html").write_text('<!doctype html><html lang="en"><meta charset="utf-8"><title>BuffRadar source-driven mock projections</title><style>' + css + '</style>' + intro + body + '</html>', encoding="utf-8")
    for index, scene in enumerate(scenes, 1):
        scene_path = output / ("scene-%02d.html" % index)
        scene_path.write_text('<!doctype html><html lang="en"><meta charset="utf-8"><title>' + html.escape(scene["name"]) + '</title><style>' + css + '</style><h1>MOCK HOST PROJECTION — NOT NATIVE WOW RENDERING</h1><p>Actual addon setters in offline Lua 5.1 host; approximate fonts/geometry, placeholder icons. No native input, taint or screen-fit claims.</p><h2>' + html.escape(scene["name"]) + '</h2>' + scene["html"] + '</html>', encoding="utf-8")
    print(json.dumps({"scenes": len(scenes), "sourceFiles": len(identity), "output": str(output.resolve()), "warnings": {s["name"]: s["warnings"] for s in scenes if s["warnings"]}}))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=Path("work/flat-ui/visuals"))
    args = parser.parse_args()
    generate(Path(__file__).resolve().parent.parent, args.output)
