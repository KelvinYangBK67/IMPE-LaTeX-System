-- Layout in em units, top-left origin. Based on XSR 1.6 (MIT).
local access=dofile(kpse.find_file("core/lua/impe-font-access.lua","tex"))
local parser=dofile(kpse.find_file("core/lua/impe-parser.lua","tex"))
local function actual(text)
  local hex={"FEFF"}
  for _,c in utf8.codes(text) do
    if c>65535 then
      c=c-65536
      hex[#hex+1]=("%04X"):format(0xd800+(c>>10))
      c=0xdc00+(c&1023)
    end
    hex[#hex+1]=("%04X"):format(c)
  end
  return "/Span << /ActualText <"..table.concat(hex).."> >> BDC"
end
local function literal(data)
  local n=node.new("whatsit","pdf_literal")
  n.mode=0
  n.data=data
  return n
end
local function metric(f,cp)
  local c=assert(f.characters[cp],("Missing sign U+%X"):format(cp))
  local advance=c.width/f.size
  local ext=access.extents(f,cp)
  if ext then
    local u=f.units_per_em
    return {cp=cp,advance=advance,w=ext.width/u,h=-ext.height/u,
            left=ext.x_bearing/u,top=ext.y_bearing/u}
  end
  return {cp=cp,advance=advance,w=advance,h=((c.height or 0)+(c.depth or 0))/f.size,
          left=0,top=(c.height or 0)/f.size}
end
local ink
local function outlines()
  ink=ink or dofile(kpse.find_file("core/lua/impe-ink.lua","tex"))
  return ink
end
local function stack(f,cluster)
  local b={children={}}
  local w,h,cols=1,1,1
  for i,cp in ipairs(cluster.characters) do
    local child=metric(f,cp)
    b.children[i]=child
    w,h=math.max(w,child.w,child.advance),math.max(h,child.h)
    if cluster.positions[i].col~=1 then cols=2 end
  end
  for i,child in ipairs(b.children) do
    local p=cluster.positions[i]
    child.x=(cols==1 and w/2 or (p.col+1)*w/2)-child.w/2
    child.y=p.row*h+(h-child.h)/2
    b.h=(p.row+1)*h
  end
  b.w=w*cols
  return b
end
local function layout(f,t)
  if t.kind=="bracket" then return {bracket=t.codepoint,w=.22,h=1} end
  if t.codepoint then
    local b=metric(f,t.codepoint)
    b.angle,b.mirror,b.damage=t.rotation,t.mirror,t.damage
    if (b.angle or 0)~=0 then outlines().rotate(f,b)
    elseif b.mirror then b.left=-b.left-b.w end
    return b
  end
  if t.size then return {w=t.size[1],h=t.size[2],shade=t.kind=="lost",continuous=t.continuous} end
  local b={children={},w=0,h=0}
  local vertical=t.kind=="vertical"
  local overlay=t.kind=="overlay"
  for i,n in ipairs(t.children) do
    local child=layout(f,n)
    -- HarfBuzz uses integer design-unit bounding boxes. For insertion
    -- decisions use the flattened curves, including fractional extrema.
    if t.kind=="insertion" and child.cp then outlines().rotate(f,child) end
    b.children[i]=child
    local gap=i==1 and 0 or .04*((child.continuous and 0 or 1)
      +(b.children[i-1].continuous and 0 or 1))
    if overlay then
      child.scale=math.min(1,1/math.max(child.w,child.h))
      b.w=math.max(b.w,child.w*child.scale)
      b.h=math.max(b.h,child.h*child.scale)
    elseif t.kind=="insertion" and i>1 then
      local slot=t.slots[i-1]
      child.x,child.y,child.scale=outlines().insert(f,b,child,slot)
      child.inserted=true
    elseif vertical then
      child.y=b.h+gap
      b.w,b.h=math.max(b.w,child.w),child.y+child.h
    else
      child.x=b.w+gap
      b.w,b.h=child.x+child.w,math.max(b.h,child.h)
    end
  end
  for _,c in ipairs(b.children) do
    if c.continuous then
      if vertical then c.w=b.w else c.h=b.h end
    end
    c.x=c.x or (b.w-c.w*(c.scale or 1))/2
    c.y=c.y or (b.h-c.h*(c.scale or 1))/2
  end
  if t.kind=="enclosure" then
    b.frame,b.ends,b.endDamage=t.enclosure,t.ends,t.endpoint_damage
    b.h=b.h+.32
    local pad=b.frame=="cartouche" and b.h/2+.04 or .16
    local standard={cartouche={0x13379,0x1337a},rectangle={0x13258,0x1325b},
                    walled={0x13286,0x13287}}
    local caps=t.endpoint_codepoints
    local expected=standard[b.frame]
    if caps[1] and caps[1]~=expected[1] or caps[2] and caps[2]~=expected[2] then
      local widths={.04,.04}
      local parts={}
      for i=1,2 do
        if caps[i] then
          local cap=metric(f,caps[i])
          cap.scale,cap.damage,cap.y=b.h/cap.h,b.endDamage[i],0
          widths[i],parts[i]=cap.w*cap.scale,cap
        end
      end
      b.railX,b.railWidth=widths[1]-.011,b.w+.342
      b.ends,b.endDamage={false,false},{0,0}
      b.w=b.w+widths[1]+widths[2]+.32
      for _,c in ipairs(b.children) do c.x,c.y=c.x+widths[1]+.16,c.y+.16 end
      for i=1,2 do
        if parts[i] then
          parts[i].x=i==1 and 0 or b.w-widths[i]
          b.children[#b.children+1]=parts[i]
        end
      end
    else
      b.side=pad
      b.w=b.w+2*pad
      for _,c in ipairs(b.children) do c.x,c.y=c.x+pad,c.y+.16 end
    end
  end
  return b
end
local function append(a,b)
  a.next,b.prev=b,a
  return b
end
local decorations
local function box(id,tree,text,egypt,height)
  local em=font.getfont(id).size
  local function sp(x) return math.floor(x*em+.5) end
  local head=node.new("kern")
  local tail,marked=head,false
  local function draw(b,x,y,s)
    local function place(n,dx,dy)
      local k=node.new("kern")
      k.kern=sp(dx)
      append(k,n)
      local row=node.new("hlist")
      row.dir="TLT"
      row.head,row.shift=k,sp(dy)
      tail=append(tail,row)
    end
    if b.cp then
      local g=node.new("glyph")
      g.font,g.char=id,b.cp
      local angle=math.rad(b.angle or 0)
      local a,c=math.cos(angle)*s,math.sin(angle)*s
      local m=b.mirror and -1 or 1
      local save=node.new("whatsit","pdf_save")
      local matrix=node.new("whatsit","pdf_setmatrix")
      matrix.data=("%.7f %.7f %.7f %.7f"):format(m*a,-c,m*c,a)
      append(save,matrix)
      -- Keep each marked span inside its transformation. Poppler loses
      -- replacements spanning independent saved graphics states. Only the
      -- first visible glyph carries the cluster, including its controls.
      local begin=literal(actual(marked and "" or text))
      marked=true
      local stop=literal("EMC")
      begin.mode,stop.mode=1,1
      append(matrix,begin)
      append(begin,g)
      append(g,stop)
      local back=node.new("kern")
      back.kern=-g.width
      append(stop,back)
      append(back,node.new("whatsit","pdf_restore"))
      place(save,x-s*b.left,y+s*b.top)
    end
    if b.frame or b.bracket or b.shade or (b.damage or 0)>0 then
      decorations=decorations or dofile(kpse.find_file("core/lua/impe-decorations.lua","tex"))
      place(literal(decorations(b,em/65781.76*s)),x,y+b.h*s)
    end
    for _,c in ipairs(b.children or {}) do
      draw(c,x+c.x*s,y+c.y*s,s*(c.scale or 1))
    end
  end
  local scale=egypt and math.min(1,1/tree.h) or 1
  local pad=egypt and .04 or 0
  local h=height+2*pad
  local ascent=egypt and h or h/2+.5
  draw(tree,pad,(height-tree.h*scale)/2+pad-ascent,scale)
  if not marked then
    local start=literal(actual(text))
    append(start,head)
    head=start
    append(tail,literal("EMC"))
  end
  local result=node.new("hlist")
  result.dir="TLT"
  result.head,result.width,result.height,result.depth=head,sp(tree.w*scale+2*pad),sp(ascent),sp(h-ascent)
  return result
end
local cache,count={},0
local function replace(head,n,id,egypt,attr,lock,special,r)
  local chars={}
  local p=n
  while p and p.id==node.id("glyph") and node.has_attribute(p,attr)==lock do
    if r and special(p.char)~=r and not (egypt and p.char>=0xfe00 and p.char<=0xfe0f)
      and not (not egypt and p.char==0x200b) then break end
    chars[#chars+1]=utf8.char(p.char)
    p=p.next
  end
  local text=table.concat(chars)
  local key=id..":"..text
  local items=cache[key]
  if not items then
    local f=font.getfont(id)
    items={height=0}
    if egypt then
      local root=parser.egyptian(text)
      for i,t in ipairs(root.children) do
        local b=layout(f,t)
        items[i]={b,root.spans[i]}
        items.height=math.max(items.height,math.min(1,b.h))
      end
    else
      local clusters=parser.khitan(text)
      local i=1
      for span in text:gsub(utf8.char(0x200b)," "):gmatch("[^ ]+") do
        local b=stack(f,clusters[i])
        local prefix=i>1 and utf8.char(clusters[i-1].separator) or ""
        items[i]={b,prefix..span}
        items.height=math.max(items.height,b.h)
        i=i+1
      end
    end
    if #chars<=128 then
      if count>=512 then cache,count={},0 end
      cache[key],count=items,count+1
    end
  end
  local source,first=n
  for i,item in ipairs(items) do
    -- Khitan boundaries receive breakable glue from the router instead.
    if egypt and i>1 then head=node.insert_before(head,n,node.new("penalty")) end
    local unit=box(id,item[1],item[2],egypt,egypt and items.height or item[1].h)
    first=first or unit
    if impe.marks then
      -- The ActualText of a noninitial Khitan block includes its
      -- preceding separator. Read marks from the first sign instead.
      impe.marks.atom(not egypt and i>1 and source.next or source,unit)
      for _=1,utf8.len(item[2]) do source=source.next end
    end
    head=node.insert_before(head,n,unit)
  end
  while n~=p do
    local old=n
    head,n=node.remove(head,n)
    node.free(old)
  end
  return head,p,first
end
return {replace=replace,stack=stack,layout=layout}
