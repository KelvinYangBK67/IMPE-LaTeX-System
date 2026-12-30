-- Isolate loader outcomes that ordinary static fonts rarely produce.
kpse={find_file=function(name,kind)
  if kind=="tex" then return name end
  if name:find("P0") then return "fixture/"..name end
end}
luatexbase={attributes={IMPEStyle=1},add_to_callback=function() end}
node={id=function(k) return k end,subtype=function() end,
      has_attribute=function(n,k) if k==1 then return n.style end end}
local messages={}
texio={write_nl=function(_,s) messages[#messages+1]=s end}
tex={error=error}
local ready=false
local calls={}
local faces={[1]={size=1000},[2]={size=2000},[3]={characters={[65]={}}},
             [4]={characters={[0x4e00]={}}},[5]={characters={}}}
font={getfont=function(id) return faces[id] end}
luaotfload={define_font=function(spec,size)
  calls[#calls+1]={spec,size}
  if spec:find("probe") and (ready or size==2000) then return 3 end
  if spec:find("Shanggu") then return 4 end
  if spec:find("WenJin") and size==2000 then return 5 end
end}
local router=dofile("core/lua/impe-router.lua")
local function route(id,cp,style)
  local n={id="glyph",char=cp,font=id,style=style}
  router.route(n)
  return n.font
end
router.register("probe","latin","","","global",1,"","","soft")
router.face(0,"","probe.otf")
router.range(65,65,"probe",1)
assert(route(1,65)==1 and route(1,65)==1 and route(2,65)==3)
assert(#calls==2 and #messages==2 and messages[2]:find("retaining font"))
ready=true
router.register("probe","latin","","","global",1,"","","soft")
router.face(0,"","probe.otf")
assert(route(1,65)==3 and route(2,65)==3 and #calls==3)
router.register("han","chinese","cjk","","global",1,"","fixture/","strict")
router.face(0,"","ShangguSerif-Regular.ttf")
router.face(1,"","LXGWWenKaiTC-Regular.ttf")
router.primary="han"
assert(route(1,0x4e00,1)==4 and calls[#calls][2]==950)
assert(messages[#messages]:find("reduced upright"))
route(1,0x4e01)
assert(messages[#messages]:find("cannot load WenJin"))
local count=#messages
route(1,0x4e01)
assert(#messages==count)
route(2,0x4e01)
assert(messages[#messages]:find("missing U+4E01",1,true))
route(1,0x20000)
assert(messages[#messages]:find("install WenJinMinchoP2"))
-- A failed preferred face must not become a permanent fast-path choice.
local original=luaotfload.define_font
local available=false
faces[6]={characters={[0x4e00]={}}}
luaotfload.define_font=function(spec,size)
  if available and spec:find("Preferred",1,true) then return 6 end
  return original(spec,size)
end
router.register("override","chinese","cjk","","global",2,"","","soft")
router.face(0,"","Preferred.otf")
router.primary="override"
assert(route(1,0x4e00)==4 and messages[#messages]:find("Using Shanggu"))
available=true
router.register("later","latin","","","global",1,"","","soft")
assert(route(1,0x4e00)==6)
-- Local registration must neither capture a range nor activate a renderer.
router.register("private","egyptian","","egyptian","local",2,"","","soft")
assert(not router.egyptian)
router.activate_special("private")
assert(router.egyptian.name=="private")
-- First explicit face lacks B. Next eligible range beats the class default.
for i,name in ipairs{"default","first","second","later"} do
  faces[10+i]={characters={[65]={},[66]={}}}
  if name=="first" then faces[10+i].characters[66]=nil end
  local priority=i==1 and 1 or 2
  router.register(name,"latin","","","global",priority,"","","soft")
  router.face(0,"",name..".otf")
  router.range(65,66,name,priority)
end
luaotfload.define_font=function(spec)
  for i,name in ipairs{"default","first","second","later"} do
    if spec:find(name..".otf",1,true) then return 10+i end
  end
end
assert(route(1,65)==12 and route(1,66)==13 and route(1,65)==12)
local access=dofile("core/lua/impe-font-access.lua")
local f={hb={shared=false},characters={[65]={index=10}}}
assert(not access.alias(f,f.characters[65],65))
assert(messages[#messages]:find("ToUnicode"))
f.hb.shared={glyphs={}}
assert(not access.used(f,f.characters[65]))
assert(messages[#messages]:find("GID 10"))
assert(not access.extents(f,65) and messages[#messages]:find("approximate"))
local ok,err=pcall(access.shapes,f,"fixture")
assert(not ok and err:find("loadshapes"))
assert(not pcall(access.segments,f,{glyphs={}},65))
-- Ambiguous runs must not trigger a probe. An unavailable shaper keeps
-- the input intact and reports only once for this font instance.
local manchu=dofile("core/lua/impe-manchu.lua")
node.getproperty=function(n) return n.props end
faces[20]={name="unverified"}
local stem={id="glyph",char=0x185d,font=20}
local mvs={id="glyph",char=0x180e,font=20,prev=stem}
local suffix={id="glyph",char=0x1873,font=20,prev=mvs}
local before=#messages
for _,cp in ipairs{0x1820,0x180b,0x180f,0x200c,0x200d} do
  suffix.next={id="glyph",char=cp}
  manchu(suffix,1)
end
suffix.next=nil
stem.font=1
manchu(suffix,1)
stem.font=20
assert(#messages==before)
manchu(suffix,1)
manchu(suffix,1)
assert(mvs.char==0x180e and #messages==before+1 and messages[#messages]:find("Manchu MVS"))
local assets=dofile("core/lua/impe-assets.lua")
assets.count=4096
assets.register("limit","current.svg")
ok,err=pcall(assets.draw,"limit",1,0)
assert(not ok and err:find("4097") and err:find("current.svg"))
print("Font contracts passed")
