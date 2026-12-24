-- Decorations are attached to the shipped copy, after all paragraph,
-- box, discretionary and bidi decisions. No persistent node references.
local M={}
local attr=node.has_attribute
local atomic=luatexbase.attributes["impe@atom"]
local id,em={},{}
for i=1,3 do
  id[i]=luatexbase.new_attribute("impe.mark."..i)
  em[i]=luatexbase.new_attribute("impe.mark.size."..i)
end
local serial=0
function M.start(k,size)
  if tex.getattribute(id[k])<0 then
    serial=serial+1
    tex.setattribute(id[k],serial)
    tex.setattribute(em[k],size)
  end
end

-- Renderer boxes replace the original character nodes before shaping.
function M.atom(source,box)
  node.set_attribute(box,atomic,1)
  for k=1,3 do
    local v=attr(source,id[k])
    if v then
      node.set_attribute(box,id[k],v)
      node.set_attribute(box,em[k],attr(source,em[k]))
    end
  end
end
local auto=luatexbase.new_attribute("impe.mark.spacing")
function M.spacing(g,right)
  if attr(right,id[1]) or attr(right,id[2]) then node.set_attribute(g,auto,1) end
end

-- All distances in em, positive depths below the baseline.
local stroke,depth,amplitude,period=.04,.25,.06,.5
local radius,dotdepth,clearance=.08,.28,.06
local inset=.06
local bp=65536*72.27/72
local function path(run,w)
  local x=0
  local s,y=run.size/bp,-run.depth/bp
  if run.kind==3 then
    local r=s*radius
    local a=.55228475*r
    local c=x+w/2
    return ("%.5f %.5f m "..string.rep("%.5f %.5f %.5f %.5f %.5f %.5f c ",4).."f"):format(
      c+r,y,c+r,y+a,c+a,y+r,c,y+r,c-a,y+r,c-r,y+a,c-r,y,
      c-r,y-a,c-a,y-r,c,y-r,c+a,y-r,c+r,y-a,c+r,y)
  end
  local t={("%.5f w 0 J [] 0 d %.5f %.5f m"):format(stroke*s,x,y)}
  if run.kind==1 then
    t[2]=("%.5f %.5f l"):format(x+w,y)
  else
    local count=math.max(1,math.floor(w/(period*s)+.5))
    local d=w/count/4
    local a=amplitude*math.min(s,w/period)
    local slope=a*math.pi/6
    for i=1,2*count do
      -- Cubic Hermite interpolation at the zeros and extrema.
      t[#t+1]=("%.5f %.5f %.5f %.5f %.5f %.5f c %.5f %.5f %.5f %.5f %.5f %.5f c"):format(
        x+d/3,y+slope,x+2*d/3,y+a,x+d,y+a,
        x+4*d/3,y+a,x+5*d/3,y+slope,x+2*d,y)
      x,a,slope=x+2*d,-a,-slope
    end
  end
  return table.concat(t," ").." S"
end

local glyph,hlist,vlist=node.id("glyph"),node.id("hlist"),node.id("vlist")
local glue,kern,dir=node.id("glue"),node.id("kern"),node.id("dir")
local disc,rule,whatsit=node.id("disc"),node.id("rule"),node.id("whatsit")
local color,mathnode=node.subtype("pdf_colorstack"),node.id("math")

-- Keep a source node for each painted span so literals inherit the
-- current graphics state, even in a box, link or reversed direction.
local function paint(r)
  local left,right=r.x+r.inset,r.stop-r.outset
  if left>=right then return end
  local data=path(r,(right-left)/bp)
  for i,u in ipairs(r.parts) do
    local x=left-u.origin
    local clip=""
    if #r.parts>1 then
      local l=i==1 and left or u.x
      local h=r.parts[i+1] and r.parts[i+1].x or right
      clip=("%.5f %.5f %.5f %.5f re W n "):format((l-left)/bp,
        (-r.depth-r.size)/bp,(h-l)/bp,2*r.size/bp)
    end
    local lit=node.new("whatsit","pdf_literal")
    lit.mode=0
    lit.data=("q 1 0 0 1 %.5f 0 cm "):format(x/bp)..clip..data.." Q"
    if u.disc then
      u.disc.replace=node.insert_before(u.disc.replace,u.node,lit)
    else
      u.box.head=node.insert_before(u.box.head,u.node,lit)
    end
  end
end

-- UnicodeData also supplies First/Last ranges (Han extensions, Hangul).
-- Build compact sorted intervals only when a dot is actually requested.
local letters
local function eligible(n)
  local p=node.getproperty(n)
  local info=p and p.glyph_info
  if info=="" then return false end
  local cp=info and utf8.codepoint(info) or n.char
  if not letters then
    letters={}
    for line in io.lines(assert(kpse.find_file("UnicodeData.txt","tex"))) do
      local code,name=line:match("^(%x+);([^;]+);[LN]")
      if code then
        local c=tonumber(code,16)
        local last=letters[#letters]
        if last and (last[2]+1==c or name:find(", Last>")) then
          last[2]=c
        else
          letters[#letters+1]={c,c}
        end
      end
    end
  end
  local l,h=1,#letters
  while l<=h do
    local mid=(l+h)//2
    local range=letters[mid]
    if cp<range[1] then h=mid-1
    elseif cp>range[2] then l=mid+1
    else return true end
  end
  return false
end

-- Construct visual order without modifying the engine's direction nodes.
-- Spaces separate distinct marks, but are included inside a single run.
local visit
local function collect(box,n,rtl,state,discnode)
  local list={rtl=rtl}
  while n do
    local t=n.id
    local nextnode=n.next
    if t==dir then
      if n.dir:sub(1,1)=="-" then return list,nextnode end
      local sub
      sub,nextnode=collect(box,nextnode,n.dir=="+TRT",state,discnode)
      list[#list+1]=sub
    elseif t==disc then
      if n.replace then list[#list+1]=collect(box,n.replace,rtl,state,n) end
    elseif t==whatsit then
      if n.subtype==color then state.color=state.color+1 end
    elseif t==glyph or t==hlist and attr(n,atomic) then
      local w=n.width
      local a,b,c=attr(n,id[1]),attr(n,id[2]),attr(n,id[3])
      if a or b or c then
        state.marked=true
        local u={a,b,c,node=n,width=w,box=box,disc=discnode,color=state.color,rtl=rtl}
        local p=t==glyph and node.getproperty(n)
        local prev=list[#list]
        if p and p.glyph_info=="" and prev and prev.node then
          prev.width=prev.width+w
        else
          list[#list+1]=u
        end
      elseif w>0 then
        list[#list+1]=false
      end
    elseif t==glue or t==kern then
      local w=t==glue and node.effective_glue(n,box) or n.kern
      if w~=0 then
        local explicit=t==glue and not attr(n,auto) or t==kern and n.subtype==1
        list[#list+1]={gap=w,explicit=explicit}
      end
    elseif t==hlist and n.shift==0 and (attr(n,id[1]) or attr(n,id[2])) then
      -- A normal inline text box shares the baseline. Its children still
      -- supply individual dot positions and their own glue settings.
      list[#list+1]=collect(n,n.head,n.dir=="TRT",state)
    elseif t==hlist or t==vlist or t==rule then
      if t==hlist or t==vlist then visit(n) end
      if n.width~=0 then list[#list+1]=false end
    elseif t==mathnode and n.surround~=0 then
      list[#list+1]={gap=n.surround,explicit=true}
    end
    n=nextnode
  end
  return list
end

local function separate(a,b)
  local total=a.size+b.size
  local extra=math.max(0,inset*total-(b.x-a.stop))
  a.outset=extra*a.size/total
  b.inset=extra*b.size/total
end

local function layout(list)
  local runs,active={{},{},{}},{}
  local x,space=0,false
  local function consume(items)
    local rev=items.rtl
    for i=1,#items do
      local u=items[rev and #items-i+1 or i]
      if not u then
        active={}
      elseif u.gap then
        x=x+u.gap
        space=space or u.explicit
      elseif not u.node then
        consume(u)
      else
        u.x=x
        x=x+u.width
        u.origin=u.rtl and x or u.x
        for k=1,3 do
          local old=active[k]
          if not u[k] or k==3 and (u.width<=0 or u.node.id==glyph and not eligible(u.node)) then
            active[k]=nil
          elseif k<3 and old and old.id==u[k] then
            old.stop=x
            if old.parts[#old.parts].color~=u.color then
              old.parts[#old.parts+1]=u
            end
          else
            local size=attr(u.node,em[k])
            local r={kind=k,id=u[k],size=size,x=u.x,stop=x,parts={u},
              inset=0,outset=0,depth=size*(k==3 and dotdepth or depth)}
            if k<3 and old and not space then separate(old,r) end
            active[k]=r
            table.insert(runs[k],r)
          end
        end
        -- Tall stacked signs can descend far below the ordinary baseline.
        -- Reserve that clearance for the entire line fragment, never per glyph.
        if u.node.id==hlist and u.node.depth>0 then
          for k,r in pairs(active) do
            local edge=k==3 and radius or stroke/2+(k==2 and amplitude or 0)
            r.depth=math.max(r.depth,u.node.depth+(edge+clearance)*r.size)
          end
        end
        local a,b,c=active[1],active[2],active[3]
        if a and b and b.last~=a then
          b.inner=b.inner or {}
          table.insert(b.inner,a)
          b.last=a
        end
        if c and (b or a) then c.inner={b or a} end
        space=false
      end
    end
  end
  consume(list)
  -- Resolve whole runs inside out, independent of TeX nesting order.
  for k,layer in ipairs(runs) do
    for _,r in ipairs(layer) do
      if r.inner then
        for _,inner in ipairs(r.inner) do
          local edge=stroke/2+(inner.kind==2 and amplitude or 0)
          local near=k==2 and stroke/2+amplitude or radius
          r.depth=math.max(r.depth,inner.depth+(edge+clearance)*inner.size+near*r.size)
        end
      end
      local limit=(r.stop-r.x)/3
      r.inset,r.outset=math.min(limit,r.inset),math.min(limit,r.outset)
      paint(r)
    end
  end
end

visit=function(box)
  if box.id==vlist then
    for n in node.traverse(box.head) do
      if n.id==hlist or n.id==vlist then visit(n) end
    end
  else
    local state={color=0}
    local list=collect(box,box.head,box.dir=="TRT",state)
    if state.marked then layout(list) end
  end
  return box
end
luatexbase.add_to_callback("pre_shipout_filter",visit,"impe.marks")
return M
