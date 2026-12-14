-- Layout in em units, top-left origin. Based on XSR 1.6 (MIT).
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
  local d=(c.depth or 0)/f.size
  return {w=c.width/f.size,h=(c.height or 0)/f.size+d,depth=d,cp=cp}
end
local function stack(f,cluster)
  local b={children={}}
  local w,h,cols=1,1,1
  for i,cp in ipairs(cluster.characters) do
    local child=metric(f,cp)
    b.children[i]=child
    w,h=math.max(w,child.w),math.max(h,child.h)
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
  if t.codepoint then
    local b=metric(f,t.codepoint)
    b.angle,b.mirror,b.damage=t.rotation,t.mirror,t.damage
    return b
  end
  if t.size then return {w=t.size[1],h=t.size[2],shade=t.kind=="lost"} end
  local b={children={},w=0,h=0}
  local vertical=t.kind=="vertical"
  local overlay=t.kind=="overlay"
  for i,n in ipairs(t.children) do
    local child=layout(f,n)
    b.children[i]=child
    if overlay then
      child.scale=math.min(1,1/math.max(child.w,child.h))
      b.w=math.max(b.w,child.w*child.scale)
      b.h=math.max(b.h,child.h*child.scale)
    elseif t.kind=="insertion" and i>1 then
      local slot=t.slots[i-1]
      local s=.35*math.min(b.w/child.w,b.h/child.h)
      child.scale=s
      child.x=(b.w-child.w*s)*(slot:find("s") and 0 or slot:find("e") and 1 or .5)
      child.y=(b.h-child.h*s)*(slot:find("t") and 0 or slot:find("b") and 1 or .5)
    elseif vertical then
      child.y=b.h+(i==1 and 0 or .08)
      b.w,b.h=math.max(b.w,child.w),child.y+child.h
    else
      child.x=b.w+(i==1 and 0 or .08)
      b.w,b.h=child.x+child.w,math.max(b.h,child.h)
    end
  end
  for _,c in ipairs(b.children) do
    c.x=c.x or (b.w-c.w*(c.scale or 1))/2
    c.y=c.y or (b.h-c.h*(c.scale or 1))/2
  end
  if t.kind=="enclosure" then
    b.frame=t.enclosure
    b.h=b.h+.32
    local pad=b.frame=="cartouche" and b.h/2+.04 or .16
    b.w=b.w+2*pad
    for _,c in ipairs(b.children) do c.x,c.y=c.x+pad,c.y+.16 end
  end
  return b
end
local function append(a,b)
  a.next,b.prev=b,a
  return b
end
local function box(id,tree,text,egypt,height)
  local em=font.getfont(id).size
  local function sp(x) return math.floor(x*em+.5) end
  local head=literal(actual(text))
  local tail=head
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
      matrix.data=("%.7f %.7f %.7f %.7f"):format(m*a,m*c,-c,a)
      append(save,matrix)
      append(matrix,g)
      local back=node.new("kern")
      back.kern=-g.width
      append(g,back)
      append(back,node.new("whatsit","pdf_restore"))
      place(save,x+s*b.w/2-m*a*b.w/2+c*(b.h/2-b.depth),
        y+s*b.h/2+m*c*b.w/2+a*(b.h/2-b.depth))
    end
    if b.frame or b.shade or (b.damage or 0)>0 then
      local unit=em/65781.76*s
      local ops={("q %.6f 0 0 %.6f 0 0 cm"):format(unit,unit)}
      if b.frame then
        ops[#ops+1]=(".022 w 0 0 %.5f %.5f re S"):format(b.w,b.h)
      end
      for i=0,3 do
        if b.shade or ((b.damage or 0)&(1<<i))~=0 then
          ops[#ops+1]=(".65 g %.5f %.5f %.5f %.5f re f"):format(
            (i//2)*b.w/2,(1-i%2)*b.h/2,b.w/2,b.h/2)
        end
      end
      place(literal(table.concat(ops," ").." Q"),x,y+b.h*s)
    end
    for _,c in ipairs(b.children or {}) do
      draw(c,x+c.x*s,y+c.y*s,s*(c.scale or 1))
    end
  end
  local scale=egypt and math.min(1,1/tree.h) or 1
  local pad=egypt and .04 or 0
  local h=height+2*pad
  local ascent=h/2+.35
  draw(tree,pad,(height-tree.h*scale)/2+pad-ascent,scale)
  append(tail,literal("EMC"))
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
    if r and special(p.char)~=r and not (egypt and p.char>=0xfe00 and p.char<=0xfe0f) then break end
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
        items[i]={b,span}
        items.height=math.max(items.height,b.h)
        i=i+1
      end
    end
    if #chars<=128 then
      if count>=512 then cache,count={},0 end
      cache[key],count=items,count+1
    end
  end
  for i,item in ipairs(items) do
    if i>1 then head=node.insert_before(head,n,node.new("penalty")) end
    head=node.insert_before(head,n,box(id,item[1],item[2],egypt,items.height))
  end
  while n~=p do
    local old=n
    head,n=node.remove(head,n)
    node.free(old)
  end
  return head,p
end
return {replace=replace,stack=stack,layout=layout}
