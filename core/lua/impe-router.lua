-- Text nodes are routed before shaping. The active face is selected by
-- attributes captured when TeX built each node, not by the callback's scope.
local access=dofile(kpse.find_file("core/lua/impe-font-access.lua","tex"))
local M={revision=0}
local forced=luatexbase.attributes.IMPEForced
local style=luatexbase.attributes.IMPEStyle
local glyph,mathnode=node.id("glyph"),node.id("math")
local resources,order,ranges,instances={},{},{},{}
local current,intervals
local bindings={}
local sans=luatexbase.attributes.IMPESans
function M.binding(name)
  local r=resources[name]
  return r and r.binding or 1
end
local ranks={[0]={0},{1,0},{2,0},{3,2,1,0},{4,0},{5,4,1,0},{6,4,2,0},{7,6,5,3,4,2,1,0}}
local tags={Arabic="arab",Hebrew="hebr",Devanagari="deva",Mongolian="mong",
  Tibetan="tibt",Thai="thai",Syriac="syrc",Hangul="hang",Bengali="beng",
  Tamil="taml",Greek="grek",Cyrillic="cyrl",Latin="latn",Khmer="khmr"}
function M.register(name,profile,script,class,special,scope,priority,planes,wenjin,mode)
  M.revision=M.revision+1
  current={mode=mode,special=special,wenjin=wenjin,name=name,profile=profile,script=tags[script],cjk=class=="cjk",
           global=scope=="global",priority=priority,faces={},planes={}}
  for path,file in planes:gmatch("Path%s*=%s*{([^}]+)}%s*%]%s*{([^}]+)}") do
    current.planes[#current.planes+1]=path..file
  end
  if current.global then
    local old=resources[name]
    if old and old.global and old.priority<priority then
      for i,key in ipairs(order) do
        if key==name then table.remove(order,i) break end
      end
    end
    if not old or not old.global or old.priority<priority then order[#order+1]=name end
  end
  if current.cjk then
    current.binding=#bindings+4
    bindings[#bindings+1]=current
  end
  resources[name]=current
  if current.global then M.activate_special(name) end
end
function M.activate_special(name)
  local current=resources[name]
  local special=current and current.special
  if special=="egyptian" or special=="khitan_small" then
    M[special]=M[special] or current
  end
end
function M.face(index,root,path)
  current.faces[index]={root=root,file=path}
  if index==1 or index==3 then
    current.kai=current.kai or {}
    current.kai[index]=path:find("LXGWWenKaiTC-",1,true)~=nil
  end
  if index==0 and path:match("ShangguSerif%-Regular%.ttf$") and
      (current.profile=="chinese" or current.profile=="han") then
    current.shanggu=true
  end
end
function M.range(lo,hi,name,priority)
  ranges[#ranges+1]={lo=lo,hi=hi,name=name,priority=priority}
  intervals=nil
end
local function lookup(cp)
  if #ranges==0 then return end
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
        local chain={}
        for priority=2,1,-1 do
          for _,r in ipairs(ranges) do
            if r.priority==priority and x>=r.lo and x<=r.hi then chain[#chain+1]=r.name end
          end
        end
        intervals[#intervals+1]=chain
        chain.start=x
        last=x
      end
    end
  end
  local lo,hi=1,#intervals
  while lo<=hi do
    local mid=(lo+hi)//2
    if intervals[mid].start<=cp then lo=mid+1 else hi=mid-1 end
  end
  if hi>0 then return resources[intervals[hi][1]],intervals[hi] end
end
-- Cache by the actual luaotfload request and scaled size. File and family
-- selectors are distinct even when their spelling happens to match.
local fontExtensions={ttf=true,otf=true,ttc=true,otc=true,pfb=true,woff=true,woff2=true}
local function instance(path,size,script)
  local ext=path:match("%.(%w+)$")
  local source=(ext and fontExtensions[ext:lower()]) and ("["..path.."]") or ("name:"..path)
  local spec=source..":mode=harf;script="..(script or "dflt")..";"
  local bySize=instances[spec]
  if not bySize then bySize={} instances[spec]=bySize end
  local cached=bySize[size]
  if cached then
    if cached>0 then return cached end
    if cached==-M.revision then return false end
  end
  assert(luaotfload and type(luaotfload.define_font)=="function",
    "IMPE requires luaotfload.define_font for routed fonts")
  local f=luaotfload.define_font(spec,size)
  if not f then bySize[size]=-M.revision return false end
  local id=type(f)=="number" and f or font.define(f)
  bySize[size]=id
  return id
end

local sources={}
local function resolve(face)
  if face.path and face.resolved==M.revision then return face.path end
  local root,file=face.root,face.file
  local byFile=sources[root]
  if not byFile then byFile={} sources[root]=byFile end
  local path=byFile[file]
  if not path then
    -- A catalog miss falls through to luaotfload (TeX tree, OS files
    -- and family names). Never discard the directory of a direct file.
    path=file
    if root~="" then
      local f=io.open(root..file,"rb")
      if f then f:close() path=root..file end
    end
    if root=="" or path~=file then byFile[file]=path end
  end
  face.resolved=M.revision
  face.path=path
  return path
end

local function load_face(r,i,size)
  local face=r.faces[i]
  local path=resolve(face)
  local id=instance(path,size,r.script)
  if id then return id,path end
  face.failed=face.failed or {}
  if face.failed[size]==M.revision then return end
  face.failed[size]=M.revision
  local renderer=r.special=="egyptian" or r.special=="khitan_small"
  local message=string.format("[IMPE-FONT-MISSING] %s face %d: %s%s (also tried installed %s)",
    r.name,i,face.root,face.file,face.file)
  if r.shanggu and r.kai and r.kai[i] then
    message=message..". Trying reduced upright Chinese text"
  elseif renderer or r.mode=="strict" then
    tex.error(message,{"Check the catalog root and the requested font."})
    return
  elseif r.shanggu then
    texio.write_nl("term and log","IMPE Warning: Install Full or configure Shanggu")
  end
  texio.write_nl("term and log","IMPE Warning: "..message)
end
local function cjk(c)
  return c>=0x2e80 and c<=0x9fff or c>=0xac00 and c<=0xd7ff
      or c>=0xf900 and c<=0xfaff or c>=0xff01 and c<=0xffef
      or c>=0x20000 and c<=0x3347f or c>=0x1100 and c<=0x11ff
      or c==0x201c or c==0x201d or c==0x2018 or c==0x2019 or c==0x3007
end
-- A HarfBuzz character table may be shared by unified and compatibility
-- ideographs. luaotfload finalizes the nominal and GID slots, but LuaTeX
-- may write the original codepoint slot instead. Refresh only those aliases
-- after shaping has selected ToUnicode and marked ambiguous runs ActualText.
local aliases={}
local last_cjk_id,last_cjk_font
local function remember_alias(id,cp)
  if last_cjk_id~=id then last_cjk_id,last_cjk_font=id,font.getfont(id) end
  local f=last_cjk_font
  local ch=f.characters[cp]
  if ch and access.alias(f,ch,cp) then
    local used=aliases[id]
    if not used then used={} aliases[id]=used end
    used[cp]=true
  end
end
luatexbase.add_to_callback("finish_pdffile",function()
  -- Sizes of one face can share a single PDF resource. Update the
  -- resource owner's slots using its own metrics, never another size's.
  for id,chars in pairs(aliases) do
    local owner=pdf.getfontname(id)
    local f=owner and owner>0 and font.getfont(owner)
    if f then
      local update={}
      for cp in pairs(chars) do
        local ch=f.characters[cp]
        if ch and access.used(f,ch) then update[cp]=ch end
      end
      if next(update) then font.addcharacters(owner,{characters=update}) end
    end
  end
end,"impe.cjk.aliases")
local warned,warningCount={},0
-- Only explicit declarations may cross a regional boundary via their
-- own planes. Shared Han code points are not a fallback relationship.
local function region(profile)
  if profile=="han" then return "chinese" end
  if profile=="chinese" or profile=="japanese" or profile=="korean" then return profile end
end
local function wenjin_path(r,c)
  local plane=c//65536
  if plane~=0 and plane~=2 and plane~=3 then return end
  if r.wj_revision~=M.revision then
    r.wj_revision,r.wj,r.wj_failed,r.misses=M.revision,{},nil,nil
  end
  if r.wj[plane]==nil then
    local name="WenJinMinchoP"..plane.."-Regular.ttf"
    local path=r.wenjin..name
    local f=io.open(path,"rb")
    if f then f:close() else path=kpse.find_file(name,"truetype fonts") end
    r.wj[plane]=path or false
    if not path then
      texio.write_nl("term and log","IMPE Warning: install "..name.." in wenjin/ or use Full")
    end
  end
  return r.wj[plane]
end
local function choose(r,size,s,c,allow,chain)
  -- Direct hit for a previously selected face at the same size.
  -- No per-character cache and no extra entry for fallback misses.
  local last=r.last
  if last and last.revision==M.revision and last.size==size and last.style==s and
    (not allow or last.coverage[c]) then return last.id end
  local first,failed
  local function try(path,id)
    if not id then failed=true return end
    if not first then
      first=id
      r.last={revision=M.revision,size=size,style=s,id=id,coverage=font.getfont(id).characters}
    end
    if not allow or font.getfont(id).characters[c] then
      if (first~=id or failed) and warningCount<4096 then
        local key=table.concat({r.name,r.profile,s,c,path},"|")
        if not warned[key] then
          warned[key]=true
          warningCount=warningCount+1
          texio.write_nl("term and log",string.format(
            "IMPE Warning: Glyph fallback for U+%04X (%s, %s)",c,r.profile,r.name))
          texio.write_nl("term and log","  Using "..path)
          if warningCount==4096 then
            texio.write_nl("term and log","IMPE: further fallback warnings suppressed")
          end
        end
      end
      return id
    end
  end
  local function candidate(f)
    for _,i in ipairs(ranks[s]) do
      if f.faces[i] then
        local loaded,path=load_face(f,i,size)
        local id=try(path,loaded)
        if id then return id end
      end
    end
    for _,path in ipairs(f.planes) do
      local loaded=instance(path,size)
      if not loaded then tex.error("[IMPE-FONT-MISSING] fallback "..path) end
      local id=try(path,loaded)
      if id then return id end
    end
  end
  local id=candidate(r)
  if id then return id end
  if chain then
    for i=2,#chain do
      local f=resources[chain[i]]
      if f and f~=r and f.global then
        id=candidate(f)
        if id then return id end
      end
    end
  end
  if allow and r.cjk then
    for same=1,0,-1 do
      for priority=2,1,-1 do
        for _,name in ipairs(order) do
          local f=resources[name]
          if f~=r and f.global and f.cjk and f.priority==priority and
             (not region(r.profile) or region(f.profile)==region(r.profile)) and
             (f.profile==r.profile)==(same==1) then
            id=candidate(f)
            if id then return id end
          end
        end
      end
    end
  end
  if allow and r.shanggu then
    local path=wenjin_path(r,c)
    if not path then return first end
    local loaded=instance(path,size)
    if not loaded then
      r.wj_failed=r.wj_failed or {}
      local key=path.."@"..size
      if not r.wj_failed[key] then
        r.wj_failed[key]=true
        texio.write_nl("term and log",("IMPE Warning: cannot load WenJin %s at %dsp. Check the font file."):format(path,size))
      end
      return first
    end
    id=try(path,loaded)
    if id then return id end
    if not r.misses then r.misses={} end
    if not r.misses[c] then
      r.misses[c]=true
      texio.write_nl("term and log",string.format(
        "IMPE Warning: missing U+%04X in Shanggu and WenJin. Configure a Chinese font.",c))
    end
  elseif allow and r.profile=="tangut" and c>=0x3000 and c<=0x303f then
    -- Tangut punctuation has its own existing TeX Live fallback.
    local path=kpse.find_file("HaranoAjiMincho-Regular.otf","opentype fonts")
    if path then id=try(path,instance(path,size)); if id then return id end end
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
  -- Adjacent full-width Chinese punctuation shares the blank side
  -- bearings. Leave opening and closing line-break restrictions intact.
  if closing[prev] and opening[cp] then
    g.width=-(size*3//8)
    g.shrink=size//8
  end
  return node.insert_before(head,n,g)
end
local function special(c)
  if M.egyptian and c>=0x13000 and c<=0x143ff then return M.egyptian end
  if M.khitan_small and (c>=0x18b00 and c<=0x18cff or c==0x16fe4) then return M.khitan_small end
end
-- Reuse the generated, sorted Unicode 18 ranges without a scalar table.
local classes
function M.direction(cp)
  if cp<128 and cp>=65 and cp<=122 and (cp<=90 or cp>=97) then return "L" end
  if not classes then
    classes={}
    local path=assert(kpse.find_file("catalog/fonts/impe-unicode-bidi.generated.tex","tex"))
    for line in io.lines(path) do
      local a,b,k=line:match('range:nnn%s*{"(%x+)}%s*{"(%x+)}%s*{(%w+)}')
      if a then classes[#classes+1]={tonumber(a,16),tonumber(b,16),k} end
    end
  end
  local lo,hi=1,#classes
  while lo<=hi do
    local mid=(lo+hi)//2
    local r=classes[mid]
    if cp<r[1] then hi=mid-1 elseif cp>r[2] then lo=mid+1 else return r[3] end
  end
  return "L"
end
-- Apply TeX Live Thai patterns before shaping, without visible hyphens.
-- Each weight describes the boundary before the corresponding scalar.
local thaiPatterns
local function thai(c) return c and c>=0xe01 and c<=0xe4e end
local function thaiBreaks(start)
  if not thaiPatterns then
    local path=assert(kpse.find_file("hyph-th.pat.txt","tex"),
                      "Install TeX Live hyphen-thai for Thai line breaking")
    thaiPatterns={}
    for pattern in io.lines(path) do
      local branch,weights,pos=thaiPatterns,{},0
      for _,c in utf8.codes(pattern:gsub("%s+$","")) do
        if c>=48 and c<=57 then weights[pos]=c-48
        else
          branch[c]=branch[c] or {}
          branch=branch[c]
          pos=pos+1
        end
      end
      branch.weights=weights
    end
  end
  local chars,nodes,weights={46},{},{}
  local n=start
  while n and n.id==glyph and thai(n.char) do
    chars[#chars+1]=n.char
    nodes[#chars]=n
    n=n.next
  end
  chars[#chars+1]=46
  for i=1,#chars do
    local branch=thaiPatterns
    for j=i,#chars do
      branch=branch[chars[j]]
      if not branch then break end
      if branch.weights then
        for offset,w in pairs(branch.weights) do
          weights[i+offset]=math.max(weights[i+offset] or 0,w)
        end
      end
    end
  end
  local breaks={}
  for i=4,#chars-3 do
    if (weights[i] or 0)%2==1 then breaks[node.direct.todirect(nodes[i])]=true end
  end
  return breaks
end
local manual=luatexbase.attributes.IMPEDirection
local linkStart,linkEnd=node.subtype("pdf_start_link"),node.subtype("pdf_end_link")
local paired={[40]=41,[91]=93,[123]=125}
local emphasis=luatexbase.attributes.IMPEEmphasis
local reduced_scale=0.95
local function kai_style(r,s)
  if not r or not r.shanggu or (s~=1 and s~=3) then return false end
  return not r.faces[s] or r.kai[s]
end

-- Construct this map only when the first Kai run is encountered. One
-- pass per unshaped list. Group by binding, NFSS style and TeX scope.
-- Math and forced script runs neither join the coverage set nor change
-- their fonts. Nested boxes and separate paragraphs are separate lists.
local function check_runs(n)
  local runs={}
  while n do
    if n.id==mathnode and n.subtype==0 then
      n=node.end_of_math(n) or n
    elseif n.id==glyph and cjk(n.char) and not node.has_attribute(n,forced) then
      local s=node.has_attribute(n,style)
      local r=lookup(n.char) or resources[M.primary]
      if kai_style(r,s) then
        local k=node.has_attribute(n,emphasis) or 0
        local byface=runs[r] or {}
        runs[r]=byface
        local scopes=byface[s] or {}
        byface[s]=scopes
        local run=scopes[k]
        if not run then
          local id=r.faces[s] and load_face(r,s,font.getfont(n.font).size)
          run={missing=not id}
          scopes[k]=run
          if id then
            run.coverage=font.getfont(id).characters
          end
        end
        if not run.missing then
          local nextcp=n.next and n.next.id==glyph and n.next.char
          -- A base alone is not proof of support for its IVS.
          run.missing=not run.coverage[n.char] or
            (nextcp and (nextcp>=0xe0100 and nextcp<=0xe01ef or nextcp>=0xfe00 and nextcp<=0xfe0f))
        end
      end
    end
    n=n.next
  end
  return runs
end

local function route(head,group,direction)
  local baseRTL=direction==1 or direction=="TRT"
  local opposite=baseRTL and "TLT" or "TRT"
  local n,prev,last,breaks=head
  local fontid,size,closeBracket,runs
  local function finish()
    if last then
      local d=node.new("dir")
      d.dir="-"..opposite
      head=node.insert_after(head,last,d)
      last,closeBracket=nil,nil
    end
  end
  while n do
    local nextnode=n.next
    if n.id==glyph then
      local cp=n.char
      if fontid~=n.font then fontid=n.font size=font.getfont(fontid).size end
      local lock=node.has_attribute(n,forced)
      local r=not lock and special(cp)
      -- Keep the selector in the base glyph's HarfBuzz cluster. A glue
      -- node here would detach the IVS and print a missing glyph at a break.
      if prev and cjk(prev) and (cp>=0xfe00 and cp<=0xfe0f or
          cp>=0xe0100 and cp<=0xe01ef) then
        n.font=n.prev.font
      elseif r or lock==2 or lock==3 then
        finish()
        local egypt=lock==2 or r and r==M.egyptian
        local id=r and load_face(r,0,size) or n.font
        M.renderer=M.renderer or dofile(kpse.find_file("core/lua/impe-render.lua","tex"))
        head,nextnode=M.renderer.replace(head,n,id,egypt,forced,lock,special,r)
        prev=nil
      else
        local face,chain
        if not lock then
          face,chain=lookup(cp)
          if not face and cjk(cp) then face=resources[M.primary] end
        end
        if lock and lock>=4 and cjk(cp) and not font.getfont(n.font).characters[cp] then
          face=bindings[lock-3]
        end
        if face then
          local coordinate=node.has_attribute(n,style) or 0
          if lock and node.has_attribute(n,sans)==1 then coordinate=coordinate|4 end
          local actual=size
          if (coordinate==1 or coordinate==3) and not lock and kai_style(face,coordinate) and cjk(cp) then
            runs=runs or check_runs(n)
            local run=runs[face][coordinate][node.has_attribute(n,emphasis) or 0]
            if run.missing then
              actual=math.floor(size*reduced_scale+0.5)
              coordinate=coordinate-1
            end
          end
          local selected=choose(face,actual,coordinate,cp,cjk(cp) and face.cjk or chain and #chain>1,chain)
          if selected then
            n.font=selected
          elseif face.exhausted~=M.revision then
            face.exhausted=M.revision
            texio.write_nl("term and log",string.format(
              "IMPE Warning: no usable face for %s at U+%04X, retaining font %d (%s)",
              face.name,cp,n.font,font.getfont(n.font).filename or "unknown"))
          end
        end
        if cjk(cp) then remember_alias(n.font,cp) end
        if thai(cp) then
          if not thai(prev) then breaks=thaiBreaks(n) end
          if breaks and breaks[node.direct.todirect(n)] then
            local g=node.new("glue")
            g.stretch=size//10
            head=node.insert_before(head,n,g)
          end
        else breaks=nil end
        if prev then head=spacing(head,n,prev,cp,size) end
        if node.has_attribute(n,manual) then finish()
        elseif baseRTL or last or cp>=0x590 and not cjk(cp) then
          local cls=M.direction(cp)
          if baseRTL and paired[cp] and nextnode and nextnode.id==glyph then
            local inner=M.direction(nextnode.char)
            if inner=="L" or inner=="EN" or inner=="AN" then
              cls,closeBracket="L",paired[cp]
            end
          elseif closeBracket==cp then cls,closeBracket="L",nil end
          local right=cls=="R" or cls=="AL"
          if right and not baseRTL or baseRTL and (cls=="L" or cls=="EN" or cls=="AN") then
            if not last then
              local d=node.new("dir")
              d.dir="+"..opposite
              head=node.insert_before(head,n,d)
            end
            last=n
          elseif cls=="L" or right or cls=="EN" or cls=="AN" then finish()
          elseif baseRTL and last and cp==46 then finish()
          elseif last and cls=="NSM" then last=n end
        end
        prev=cp
      end
    else
      -- A nested box has its own direction. Keep it inside an outer
      -- opposite-direction run only when that run resumes afterwards.
      if n.id==node.id("whatsit") and (n.subtype==linkStart or n.subtype==linkEnd) then
        if last and n.subtype==linkEnd then last=n end
      elseif n.id~=node.id("glue") and n.id~=node.id("hlist")
          and n.id~=node.id("disc") and n.id~=node.id("kern") then finish() end
      prev=nil
      if n.id==mathnode and n.subtype==0 then
        local stop=node.end_of_math(n)
        if stop then
          nextnode=stop.next
          if nextnode and nextnode.id==glyph and cjk(nextnode.char) then
            head=spacing(head,nextnode,0,nextnode.char,font.getfont(nextnode.font).size)
          end
        end
      end
    end
    n=nextnode
  end
  finish()
  return head
end
luatexbase.add_to_callback("pre_shaping_filter",route,"impe.route")
M.route=route
return M
