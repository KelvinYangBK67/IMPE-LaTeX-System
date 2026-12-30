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
-- Local font calls bypass lookup. Keep the Sanskrit policy on their
-- scoped attribute even if the same physical face is also used for Hindi.
local sanskritLock,firstCJK=4,5
local sans=luatexbase.attributes.IMPESans
function M.binding(name)
  local r=resources[name]
  return r and r.binding or 1
end
local ranks={[0]={0},{1,0},{2,0},{3,2,1,0},{4,0},{5,4,1,0},{6,4,2,0},{7,6,5,3,4,2,1,0}}
function M.register(name,profile,class,special,scope,priority,planes,wenjin,mode,source)
  M.revision=M.revision+1
  current={mode=mode,special=special,wenjin=wenjin,name=name,profile=profile,cjk=class=="cjk",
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
  if profile=="devanagari" and source=="sanskrit" then
    current.sanskrit=true
    current.binding=sanskritLock
  elseif current.cjk then
    current.binding=#bindings+firstCJK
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
-- Match luaotfload's HarfBuzz GSUB/GPOS capability checks. A single
-- candidate is also fontspec's fallback when no table advertises it.
function M.plain_options(path,script,language)
  if script=="" or not path:lower():match("%.[ot]tf$") then return end
  local hb=luaotfload.harfbuzz
  if script:find(",") or language:find(",") then
    local face=hb.Face.new(path,0)
    if not face or face:get_glyph_count()==0 then return end
    local tables={hb.Tag.new("GSUB"),hb.Tag.new("GPOS")}
    local function pick(list,lang)
      for value in list:gmatch("[^,]+") do
        for _,layout in ipairs(tables) do
          local found,index=face:ot_layout_find_script(layout,hb.Tag.new(lang or value))
          if found and (not lang or face:ot_layout_find_language(layout,index,hb.Tag.new(value))) then
            return value
          end
        end
      end
      return list:match("^[^,]+")
    end
    script=pick(script)
    language=pick(language,script)
  end
  return "script="..script..";language="..(language and language~="" and language or "dflt")..";"
end
function M.face(index,root,path,selector)
  current.faces[index]={root=root,file=path,selector=selector~="" and selector or nil}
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
        local chain,seen={},{}
        for priority=2,1,-1 do
          for _,r in ipairs(ranges) do
            if r.priority==priority and x>=r.lo and x<=r.hi and not seen[r.name] then
              chain[#chain+1]=r.name
              seen[r.name]=true
            end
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
  if hi>0 and intervals[hi][1] then return resources[intervals[hi][1]],intervals[hi] end
end
-- Cache by the actual luaotfload request and scaled size. File and family
-- selectors are distinct even when their spelling happens to match.
local fontExtensions={ttf=true,otf=true,ttc=true,otc=true,pfb=true,woff=true,woff2=true}
local function instance(path,size,selector)
  local ext=path:match("%.(%w+)$")
  local source=(ext and fontExtensions[ext:lower()]) and ("["..path.."]") or ("name:"..path)
  local spec=selector and selector..":"..source or source..":mode=harf;script=dflt;"
  local bySize=instances[spec]
  if not bySize then bySize={} instances[spec]=bySize end
  local cached=bySize[size]
  if cached then
    if cached>0 then return cached end
    if cached==-M.revision then return false end
  end
  assert(luaotfload and type(luaotfload.define_font)=="function",
    "IMPE requires luaotfload.define_font for routed fonts")
  local f
  if selector and not bySize.options then
    -- Token identity is independent of verbatim catcodes. The selector
    -- captures source, style and all options; NFSS shares equivalent fonts.
    local previous=M.request
    M.request={size=size}
    tex.runtoks(function() tex.sprint(token.create(selector)) end)
    f=M.request.id
    bySize.options=M.request.options
    M.request=previous
  end
  if not selector or bySize.options then
    f=luaotfload.define_font(bySize.options and source..":mode=harf;"..bySize.options or spec,size)
  end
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
  local id=instance(path,size,face.selector)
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
end
-- These units share Han line layout, never its default face or Kai runs.
-- Khitan signs are only a preview for adjacent punctuation and math.
-- The renderer determines the actual boundaries.
local function independent(n,c)
  if c<0x16fe0 or c>0x1b2fb then return false end
  if c>=0x18b00 and c<=0x18cda or c==0x18cff then
    local lock=node.has_attribute(n,forced)
    return lock==3 or not lock and M.khitan_small~=nil
  end
  return c<=0x16fe1 or c>=0x17000 and c<=0x18aff
      or c>=0x18d00 and c<=0x18d20 or c>=0x18d80 and c<=0x18df2
      or c>=0x1b170
end
-- Shared punctuation takes its script from the adjacent text. Never
-- extend the global CJK ranges into Latin quotations or apostrophes.
local shared={}
for _,c in utf8.codes("—…⸺“”‘’–─") do shared[c]=true end
-- Return the spacing class and whether the face is independent of CJK.
local function east_asian(n,prev,prevwide)
  local c=n.char
  if cjk(c) then return true end
  if c>=0x16fe0 and independent(n,c) then return true,true end
  if not shared[c] then return false end
  if prev and (prevwide or shared[prev]) then return prevwide end
  local after=n.next
  while after and after.id==glyph and shared[after.char] do after=after.next end
  if after and after.id==glyph then return cjk(after.char) or independent(after,after.char) end
  -- With no adjacent text, only a conventional pair or a missing
  -- double dash / box rule needs the available CJK face.
  if prev or not M.primary and (node.has_attribute(n,forced) or 0)<firstCJK then return false end
  if c==0x2500 or c==0x2e3a then
    return not font.getfont(n.font).characters[c]
  end
  return (c==0x2014 or c==0x2026) and after~=n.next and n.next.char==c
end
-- Keep the original scalars for HarfBuzz and PDF extraction. Apply
-- full-width alternates to this run only. Latin locl can replace a
-- centered CJK ellipsis with a narrow, baseline-aligned one.
local function punctuation_features(n)
  local props=node.getproperty(n)
  if not props then props={} node.setproperty(n,props) end
  props.glyph_features=props.glyph_features or {}
  if n.char==0x2026 then
    props.glyph_features.locl=false
  else
    props.glyph_features.fwid=true
  end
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
-- Local bindings keep regional fallback. Global overlap is handled by lookup.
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
  local shanggu
  local function candidate(f)
    if f.shanggu then shanggu=f end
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
  -- Each interval already orders explicit choices before class defaults.
  if chain then
    for i=2,#chain do
      local f=resources[chain[i]]
      if f and f~=r and f.global then
        id=candidate(f)
        if id then return id end
      end
    end
  end
  if allow and r.cjk and not chain then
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
  if allow and shanggu then
    local r=shanggu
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
local joins={[0x200d]=true,[0x2060]=true,[0xfeff]=true}
-- lua-uni-algos already ships with luaotfload. Query grapheme boundaries
-- only on leaving an independent unit, including in the Kai coverage scan.
local grapheme
local function continuation(base,cp)
  if cp<0x300 then return false end
  if joins[cp] then return true end
  grapheme=grapheme or require("lua-uni-graphemes").read_codepoint
  local _,state=grapheme(base)
  return not grapheme(cp,state)
end
local function spacing(head,n,prev,cp,size,a,b)
  if a and b and prev==cp and (cp==0x2014 or cp==0x2026 or cp==0x2500) then
    -- Keep ccmp/contextual forms together and box-drawing rules adjoining.
    -- Even zero-width stretchable glue creates a break opportunity.
    return head
  end
  if not a and not b then
    if prev~=0x0f0b or cp<0xf40 or cp>0xfbc then return head end
  elseif opening[prev] or closing[cp] or cp==0x16fe0 or cp==0x16fe1 or
    joins[prev] and (a or cp>=0x16fe0 and cp<=0x1b2fb) or
    cp==0x302e or cp==0x302f or
    cp>=0x1100 and cp<=0x11ff then return head end
  local g=node.new("glue")
  g.width=a~=b and size//4 or 0
  if M.marks then M.marks.spacing(g,n) end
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
-- TeX pattern weights apply before a scalar, with '.' at both ends.
-- The two scripts share only the trie and matching algorithm.
local function patterns(path,accept)
  local root={}
  for pattern in io.lines(path) do
    local branch,weights,pos=root,{},0
    for _,c in utf8.codes(pattern:gsub("%s+$","")) do
      if c>=48 and c<=57 then weights[pos]=c-48
      elseif accept and c~=46 and not accept(c) then
        branch=nil
        break
      else
        branch[c]=branch[c] or {}
        branch=branch[c]
        pos=pos+1
      end
    end
    if branch and pos>0 then branch.weights=weights end
  end
  return root
end
local function match(root,chars,last,weights)
  chars[last+1]=46
  for i=1,last+1 do
    local branch=root
    for j=i,last+1 do
      branch=branch[chars[j]]
      if not branch then break end
      if branch.weights then
        for offset,w in pairs(branch.weights) do
          weights[i+offset]=math.max(weights[i+offset] or 0,w)
        end
      end
    end
  end
end
local thaiPatterns
local function thai(c) return c and c>=0xe01 and c<=0xe4e end
local function thaiBreaks(start)
  if not thaiPatterns then
    local path=assert(kpse.find_file("hyph-th.pat.txt","tex"),
                      "Install TeX Live hyphen-thai for Thai line breaking")
    thaiPatterns=patterns(path)
  end
  local chars,nodes={46},{}
  local n=start
  while n and n.id==glyph and thai(n.char) do
    chars[#chars+1]=n.char
    nodes[#chars]=n
    n=n.next
  end
  local weights,breaks={},{}
  match(thaiPatterns,chars,#chars,weights)
  for i=4,#chars-3 do
    if (weights[i] or 0)%2==1 then breaks[node.direct.todirect(nodes[i])]=true end
  end
  return breaks
end

local saPatterns
local par,disc=node.id("local_par"),node.id("disc")
-- A legal right side starts with an independent vowel or consonant.
-- Never start at a sign, including nukta, dependent vowels or Vedic marks.
local function base(c)
  return c>=0x904 and c<=0x939 or c>=0x958 and c<=0x961
      or c>=0x972 and c<=0x97f
end
local function devanagari(c)
  return c>=0x900 and c<=0x94f or c>=0x951 and c<=0x963
      or c>=0x972 and c<=0x97f or c>=0xa8e0 and c<=0xa8f1
      or c==0xa8ff or c>=0x1cd0 and c<=0x1cd2
      or c>=0x1cd4 and c<=0x1ce8 or c==0x1ced
      or c==0x1cf4 or c>=0x1cf7 and c<=0x1cf9
      or c==0x200c or c==0x200d
end
local function automatic(n)
  return n and n.id==disc and n.subtype>=3
end
-- A language with its own Devanagari patterns also owns the decision
-- *not* to break a word (exceptions, explicit minima). Inspect once per
-- language used by Sanskrit text. Do not change the engine's language.
local native={}
local function nativeBreaks(id)
  if native[id]==nil then
    local data=lang.patterns(lang.new(id))
    -- UTF-8 prefixes for U+0900..U+097F.
    native[id]=id==token.create("l@nohyphenation").mode
        or data and data:find("\224[\164\165]")~=nil or false
  end
  return native[id]
end
local function sanskritBreaks(head,run)
  local chars,nodes=run.chars,run.nodes
  local last=run.last
  -- Respect words already hyphenated by the engine or a language package.
  if last<5 or automatic(nodes[2].prev) or automatic(nodes[last].next)
      or nativeBreaks(run.lang) or tex.hyphenpenalty>=10000 then return head end
  if saPatterns==nil then
    local path=kpse.find_file("hyph-sa.pat.txt","tex")
    saPatterns=path and patterns(path,devanagari) or false
    if not saPatterns then
      texio.write_nl("term and log","IMPE Warning: hyph-sa.pat.txt missing. "
        .."Install TeX Live hyphen-sanskrit for Sanskrit line breaking.")
    end
  end
  if not saPatterns then return head end
  local weights=run.weights
  for i=1,last+2 do weights[i]=nil end
  match(saPatterns,chars,last,weights)
  -- Codet 0.6 uses left/right minima 1/3 in characters, not syllables.
  -- Keep a virama link through intervening marks and join controls.
  local linked,final,dead=false,nil,false
  for i=2,last do
    local c=chars[i]
    if base(c) then
      if not linked then final=i end
      linked,dead=false,false
    elseif c==0x94d or c==0x200c or c==0x200d or c==0x93d then
      linked=true
      if c==0x94d then dead=true end
    end
    if final~=i then weights[i]=nil end
  end
  -- The file has exceptions for some final consonant groups. Also guard
  -- longer dead clusters and groups with intervening nukta or accents.
  if dead and final then weights[final]=nil end
  for i=3,last-2 do
    if (weights[i] or 0)%2==1 then
      -- HarfBuzz shapes through an empty discretionary and can populate
      -- its replacement list when a break requires contextual reshaping.
      local d=node.new("disc",3)
      d.penalty=75
      d.attr=nodes[i].attr
      head=node.insert_before(head,nodes[i],d)
    end
  end
  return head
end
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
local function check_runs(n,prev,prevwide)
  local runs,separate={}
  while n do
    if n.id==mathnode and n.subtype==0 then
      n=node.end_of_math(n) or n
    end
    if n.id==glyph then
      local wide,other=east_asian(n,prev,prevwide)
      if not (separate and not other and continuation(prev,n.char)) then
        prev,prevwide,separate=n.char,wide,other
      end
    else
      prev,separate=nil,nil
    end
    if prev and prevwide and not separate and not node.has_attribute(n,forced) then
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

M.bidi_controls={
  [0x061C]=true, [0x200E]=true, [0x200F]=true,
  [0x202A]=true, [0x202B]=true, [0x202C]=true, [0x202D]=true, [0x202E]=true,
  [0x2066]=true, [0x2067]=true, [0x2068]=true, [0x2069]=true
}
local verbatim=luatexbase.attributes.IMPEVerbatim
local kern=node.id("kern")
local glue,penalty=node.id("glue"),node.id("penalty")
local dir,whatsit=node.id("dir"),node.id("whatsit")
-- Danda and selected Tibetan marks also bind across a word space.
local keep_before={
  [0x0964]=true, [0x0965]=true,
  [0x0F0D]=true, [0x0F0E]=true, [0x0F0F]=true,
  [0x0F10]=true, [0x0F11]=true, [0x0F14]=true
}
local function keep_with_previous(head,n)
  -- Look past direction and formatting nodes at the start of a local run.
  local g=n.prev
  while g and (g.id==dir or g.id==whatsit or g.id==kern and g.kern==0
      or g.id==glyph and M.bidi_controls[g.char]) do
    g=g.prev
  end
  -- Only spaceskip and xspaceskip. TeX breaks at the glue itself, so
  -- guard its left edge and leave existing penalties (including ~) alone.
  if g and g.id==glue and (g.subtype==13 or g.subtype==14)
      and g.prev and g.prev.id~=penalty then
    local p=node.new("penalty")
    p.penalty=10000
    return node.insert_before(head,g,p)
  end
  return head
end
local function decimal_digit(n)
  return n and n.id==glyph and n.char>=48 and n.char<=57
end
local vertical,manchu
function M.register_vertical(selector,flow)
  vertical=vertical or dofile(kpse.find_file("core/lua/impe-vertical.lua","tex"))
  current.vertical=selector
  current.reverse=flow=="rtl"
end
local function route(head)
  if vertical and not M.words then head=vertical(head,M,lookup,choose) end
  local n,prev,breaks=head
  local fontid,size,runs,prevwide,previousUnit,sa,buffer
  local paragraph=head and head.id==par
  while n do
    local nextnode=n.next
    local binding,joiner
    -- LaTeX's no-ligature kern before a verbatim comma separates
    -- the two numbers before UAX #9 rule W4 can see their separator.
    -- Preserve the barrier for literal punctuation such as two commas.
    if n.id==kern and n.kern==0 and nextnode and nextnode.id==glyph
        and nextnode.char==44 and node.has_attribute(nextnode,verbatim)
        and decimal_digit(n.prev) and decimal_digit(nextnode.next) then
      head=node.remove(head,n,true)
    elseif n.id==glyph and M.bidi_controls[n.char] then
      -- Preserve logical controls for unibidi, without routing them or
      -- treating them as visible neighbors for inter-script spacing.
    elseif n.id==glyph then
      local cp=n.char
      local wide,separate=east_asian(n,prev,prevwide)
      local cjkFace=wide and not separate
      if fontid~=n.font then fontid=n.font size=font.getfont(fontid).size end
      local lock=node.has_attribute(n,forced)
      local r=not lock and special(cp)
      -- Keep the selector in the base glyph's HarfBuzz cluster. A glue
      -- node here would detach the IVS and print a missing glyph at a break.
      if prev and prev>=0x1800 and prev<=0x18af and not lock and
          (cp==0x200c or cp==0x200d or cp>=0x180b and cp<=0x180f) and
          not node.has_attribute(n.prev,forced) then
        n.font=n.prev.font
      elseif prev and prevwide and (cp>=0xfe00 and cp<=0xfe0f or
          cp>=0xe0100 and cp<=0xe01ef) then
        if n.prev.id==glyph then n.font=n.prev.font end
      elseif r or lock==2 or lock==3 then
        local egypt=lock==2 or r and r==M.egyptian
        local id=r and load_face(r,0,size) or n.font
        M.renderer=M.renderer or dofile(kpse.find_file("core/lua/impe-render.lua","tex"))
        local unit
        head,nextnode,unit=M.renderer.replace(head,n,id,egypt,forced,lock,special,r)
        if egypt then
          prev=nil
        else
          while unit~=nextnode do
            if prev then head=spacing(head,unit,prev,cp,size,prevwide,true) end
            prev,prevwide,previousUnit=cp,true,true
            unit=unit.next
          end
        end
      elseif prev and previousUnit and not separate and continuation(prev,cp) then
        -- Keep the base as spacing context through all trailing marks.
        if joins[cp] then prev=cp end
        if n.prev.id==glyph and not lock and
            (joins[cp] or cp==0x200c or font.getfont(n.prev.font).characters[cp]) then
          n.font=n.prev.font
        end
      else
        local face,chain
        if not lock then
          face,chain=lookup(cp)
          if not face and cjkFace then face=resources[M.primary] end
        end
        if lock and lock>=firstCJK and cjkFace and not font.getfont(n.font).characters[cp] then
          face=bindings[lock-firstCJK+1]
        end
        if face then
          local coordinate=node.has_attribute(n,style) or 0
          if lock and node.has_attribute(n,sans)==1 then coordinate=coordinate|4 end
          local actual=size
          if (coordinate==1 or coordinate==3) and not lock and kai_style(face,coordinate) and cjkFace then
            runs=runs or check_runs(n,prev,prevwide)
            local run=runs[face][coordinate][node.has_attribute(n,emphasis) or 0]
            if run.missing then
              actual=math.floor(size*reduced_scale+0.5)
              coordinate=coordinate-1
            end
          end
          local selected=choose(face,actual,coordinate,cp,cjkFace and face.cjk or chain and #chain>1,chain)
          if selected then
            n.font=selected
          elseif face.exhausted~=M.revision then
            face.exhausted=M.revision
            texio.write_nl("term and log",string.format(
              "IMPE Warning: no usable face for %s at U+%04X, retaining font %d (%s)",
              face.name,cp,n.font,font.getfont(n.font).filename or "unknown"))
          end
        end
        if cjkFace then
          if shared[cp] and cp~=0x2500 and cp~=0x2013 then punctuation_features(n) end
          remember_alias(n.font,cp)
        elseif cp==0x1873 and n.prev and n.prev.id==glyph and n.prev.char==0x180e
            and not node.has_attribute(n,verbatim) then
          -- Both horizontal runs and vertical word boxes now have their real font.
          manchu=manchu or dofile(kpse.find_file("core/lua/impe-manchu.lua","tex"))
          manchu(n,forced)
        end
        if sa and (cp==0x200c or cp==0x200d) and not lock then
          -- Common controls have no script route. Match through them
          -- without changing the existing font or the input sequence.
          binding,joiner=sa.binding,true
        elseif paragraph and cp>=0x900 and (lock==sanskritLock or face and face.sanskrit)
            and devanagari(cp) and not node.has_attribute(n,verbatim) then
          binding=lock or face
        end
        if thai(cp) then
          if not thai(prev) then breaks=thaiBreaks(n) end
          if breaks and breaks[node.direct.todirect(n)] then
            local g=node.new("glue")
            g.stretch=size//10
            head=node.insert_before(head,n,g)
          end
        else breaks=nil end
        if keep_before[cp] then
          head=keep_with_previous(head,n)
        elseif prev then
          head=spacing(head,n,prev,cp,size,prevwide,wide)
        end
        prev,prevwide,previousUnit=cp,wide,separate
      end
    else
      prev=nil
      if n.id==mathnode and n.subtype==0 then
        local stop=node.end_of_math(n)
        if stop then
          nextnode=stop.next
          if nextnode and nextnode.id==glyph and east_asian(nextnode) then
            head=spacing(head,nextnode,0,nextnode.char,font.getfont(nextnode.font).size,false,true)
          end
        end
      end
    end
    -- Collect only resolved, contiguous paragraph glyphs. Do not reroute
    -- lookahead nodes or introduce breaks inside an hbox or math list.
    if sa and (binding~=sa.binding or n.lang~=sa.lang or not joiner and n.font~=sa.font) then
      head=sanskritBreaks(head,sa)
      sa=nil
    end
    if binding and not sa and saPatterns~=false and base(n.char) then
      -- Reuse scratch space across the paragraph. Never retain glyph
      -- references or an unbounded vocabulary across callbacks.
      buffer=buffer or {chars={46},nodes={},weights={}}
      sa=buffer
      sa.binding,sa.font,sa.lang,sa.last=binding,n.font,n.lang,1
    end
    if sa then
      local i=sa.last+1
      sa.chars[i],sa.nodes[i],sa.last=n.char,n,i
    end
    n=nextnode
  end
  if sa then head=sanskritBreaks(head,sa) end
  return head
end
luatexbase.add_to_callback("pre_shaping_filter",route,"impe.route")
M.route=route
return M
