-- Text nodes are routed before shaping. The active face is selected by
-- attributes captured when TeX built each node, not by the callback's scope.
local M={}
local forced=luatexbase.attributes.IMPEForced
local style=luatexbase.attributes.IMPEStyle
local glyph,mathnode=node.id("glyph"),node.id("math")
local resources,order,ranges,instances={},{},{},{}
local current,intervals
local ranks={[0]={0},{1,0},{2,0},{3,2,1,0},{4,0},{5,4,1,0},{6,4,2,0},{7,6,5,3,4,2,1,0}}
local tags={Arabic="arab",Hebrew="hebr",Devanagari="deva",Mongolian="mong",
  Tibetan="tibt",Thai="thai",Syriac="syrc",Hangul="hang",Bengali="beng",
  Tamil="taml",Greek="grek",Cyrillic="cyrl",Latin="latn",Khmer="khmr"}
function M.register(name,profile,script,class,special,scope,priority,planes)
  current={name=name,profile=profile,script=tags[script],cjk=class=="cjk",
           global=scope=="global",priority=priority,faces={},planes={}}
  for path,file in planes:gmatch("Path%s*=%s*{([^}]+)}%s*%]%s*{([^}]+)}") do
    current.planes[#current.planes+1]=path..file
  end
  if not resources[name] then order[#order+1]=name end
  resources[name]=current
  if special=="egyptian" or special=="khitan_small" then
    M[special]=M[special] or current
  end
end
function M.face(index,path) current.faces[index]=path end
function M.range(lo,hi,name,priority)
  ranges[#ranges+1]={lo=lo,hi=hi,name=name,priority=priority}
  intervals=nil
end
local function lookup(cp)
  if not intervals then
    local points={}
    for _,r in ipairs(ranges) do
      points[#points+1]=r.lo
      points[#points+1]=r.hi+1
    end
    table.sort(points)
    intervals={}
    local last
    for _,x in ipairs(points) do
      if x~=last then
        local best
        for _,r in ipairs(ranges) do
          if x>=r.lo and x<=r.hi and (not best or r.priority>best.priority) then best=r end
        end
        intervals[#intervals+1]={x,best and best.name}
        last=x
      end
    end
  end
  local lo,hi=1,#intervals
  while lo<=hi do
    local mid=(lo+hi)//2
    if intervals[mid][1]<=cp then lo=mid+1 else hi=mid-1 end
  end
  return hi>0 and resources[intervals[hi][2]] or nil
end
local function instance(path,size,script)
  local source=path:match("%.%w+$") and ("["..path.."]") or ("name:"..path)
  local spec=source..":mode=harf;script="..(script or "dflt")..";"
  local key=spec..size
  local id=instances[key]
  if not id then
    local f=luaotfload.define_font(spec,size)
    assert(f,"Cannot resolve IMPE font "..path)
    id=type(f)=="number" and f or font.define(f)
    instances[key]=id
  end
  return id
end
local function cjk(c)
  return c>=0x2e80 and c<=0x9fff or c>=0xac00 and c<=0xd7ff
      or c>=0xf900 and c<=0xfaff or c>=0xff01 and c<=0xffef
      or c>=0x20000 and c<=0x3347f or c>=0x1100 and c<=0x11ff
      or c==0x201c or c==0x201d or c==0x2018 or c==0x2019 or c==0x3007
end
local function choose(r,size,s,c,allow)
  local first
  local function try(path,script)
    local id=instance(path,size,script)
    first=first or id
    if not allow or font.getfont(id).characters[c] then return id end
  end
  local function candidate(f)
    for _,i in ipairs(ranks[s]) do
      if f.faces[i] then
        local id=try(f.faces[i],f.script)
        if id then return id end
      end
    end
    for _,path in ipairs(f.planes) do
      local id=try(path)
      if id then return id end
    end
  end
  local id=candidate(r)
  if id then return id end
  if allow then
    for same=1,0,-1 do
      for priority=2,1,-1 do
        for _,name in ipairs(order) do
          local f=resources[name]
          if f~=r and f.global and f.cjk and f.priority==priority and
             (f.profile==r.profile)==(same==1) then
            id=candidate(f)
            if id then return id end
          end
        end
      end
    end
  end
  return first
end
local opening,closing={},{}
for _,c in utf8.codes("「『《〈【（〔“‘") do opening[c]=true end
for _,c in utf8.codes("」』》〉】）〕”’。，、；：！？") do closing[c]=true end
local function spacing(head,n,prev,cp,size)
  local a,b=cjk(prev),cjk(cp)
  if not a and not b then
    if prev~=0x0f0b or cp<0xf40 or cp>0xfbc then return head end
  elseif opening[prev] or closing[cp] or cp==0x302e or cp==0x302f or
    cp>=0x1100 and cp<=0x11ff then return head end
  local g=node.new("glue")
  g.width=a~=b and size//4 or 0
  g.stretch=size//10
  g.shrink=g.width//2
  return node.insert_before(head,n,g)
end
local function special(c)
  if M.egyptian and c>=0x13000 and c<=0x143ff then return M.egyptian end
  if M.khitan_small and (c>=0x18b00 and c<=0x18cff or c==0x16fe4) then return M.khitan_small end
end
local function route(head,group,direction)
  local n,prev,rtl=head
  local function finish()
    if rtl then
      local d=node.new("dir")
      d.dir="-TRT"
      head=node.insert_after(head,rtl,d)
      rtl=nil
    end
  end
  while n do
    local nextnode=n.next
    if n.id==glyph then
      local cp=n.char
      local size=font.getfont(n.font).size
      local lock=node.has_attribute(n,forced)
      local r=not lock and special(cp)
      if r or lock==2 or lock==3 then
        finish()
        local egypt=lock==2 or r and r==M.egyptian
        local id=r and instance(r.faces[0],size) or n.font
        M.renderer=M.renderer or dofile(kpse.find_file("core/lua/impe-render.lua","tex"))
        head,nextnode=M.renderer.replace(head,n,id,egypt,forced,lock,special,r)
        prev=nil
      else
        local face=not lock and (lookup(cp) or cjk(cp) and resources[M.primary])
        if face then
          n.font=choose(face,size,node.has_attribute(n,style) or 0,cp,cjk(cp) and face.cjk)
        end
        if prev then head=spacing(head,n,prev,cp,size) end
        if not lock and cp>=0x590 and cp<=0x8ff and direction~=1 then
          if not rtl then
            local d=node.new("dir")
            d.dir="+TRT"
            head=node.insert_before(head,n,d)
          end
          rtl=n
        else finish() end
        prev=cp
      end
    else
      if n.id~=node.id("glue") then finish() end
      prev=nil
      if n.id==mathnode and n.subtype==0 then
        local stop=node.end_of_math(n)
        if stop then nextnode=stop.next end
      end
    end
    n=nextnode
  end
  finish()
  return head
end
luatexbase.add_to_callback("pre_shaping_filter",route,"impe.route")
return M
