-- Ink measurements for rotated signs and Egyptian insertions. The grid
-- is used for collision checks only. PDF output keeps the original font.
-- Adapted from XSR 1.6 ink.py (MIT, see XSR-LICENSE.txt).
local M={}
local cached=setmetatable({},{__mode="v"})
local function contours(f,b)
  local path=f.filename:gsub("^harfloaded:","")
  local data=cached[path]
  if not data then
    data=assert(fonts.handlers.otf.readers.loadshapes(path,f.subfont and f.subfont>0 and f.subfont or nil),
                "Cannot read Egyptian outlines")
    cached[path]=data
  end
  local gid=f.characters[b.cp].index or f.hb.shared.font:get_nominal_glyph(b.cp)
  local segments=assert(data.glyphs[gid] and data.glyphs[gid].segments,"Missing Egyptian outline")
  local theta=math.rad(b.angle or 0)
  local co,si=math.cos(theta)/data.units,math.sin(theta)/data.units
  local mirror=b.mirror and -1 or 1
  local function point(x,y) return mirror*(x*co+y*si),y*co-x*si end
  local edges={}
  local x,y,startX,startY
  local function line(u,v)
    edges[#edges+1]={x,y,u,v}
    x,y=u,v
  end
  local function close()
    if startX then line(startX,startY) end
  end
  local function curve(a,b,c,d,u,v,depth)
    local function dist(dx,dy) return math.sqrt(dx*dx+dy*dy) end
    local chord=dist(u-x,v-y)
    local excess=dist(a-x,b-y)+dist(c-a,d-b)+dist(u-c,v-d)-chord
    local distance=chord==0 and math.max(dist(a-x,b-y),dist(c-x,d-y))
      or math.max(math.abs((u-x)*(b-y)-(v-y)*(a-x)),
                  math.abs((u-x)*(d-y)-(v-y)*(c-x)))/chord
    if depth>=14 or excess<.0005 and distance<.0005 then return line(u,v) end
    local p,q,r,s=(x+a)/2,(y+b)/2,(c+u)/2,(d+v)/2
    local i,j,k,l=(p+(a+c)/2)/2,(q+(b+d)/2)/2,(r+(a+c)/2)/2,(s+(b+d)/2)/2
    curve(p,q,i,j,(i+k)/2,(j+l)/2,depth+1)
    curve(k,l,r,s,u,v,depth+1)
  end
  for _,seg in ipairs(segments) do
    local op=seg[#seg]
    local a,b=point(seg[1],seg[2])
    if op=="m" then close() x,y,startX,startY=a,b,a,b
    elseif op=="l" then line(a,b)
    elseif op=="q" then
      local u,v=point(seg[3],seg[4])
      curve((x+2*a)/3,(y+2*b)/3,(u+2*a)/3,(v+2*b)/3,u,v,0)
    elseif op=="c" then
      local c,d=point(seg[3],seg[4])
      local u,v=point(seg[5],seg[6])
      curve(a,b,c,d,u,v,0)
    else error("Unknown font outline segment") end
  end
  close()
  return edges
end

function M.rotate(f,b)
  local left,bottom,right,top=math.huge,math.huge,-math.huge,-math.huge
  for _,e in ipairs(contours(f,b)) do
    left,bottom=math.min(left,e[1]),math.min(bottom,e[2])
    right,top=math.max(right,e[1]),math.max(top,e[2])
  end
  b.left,b.top,b.w,b.h=left,top,right-left,top-bottom
end

local function mask(f,core,child)
  local unit=160/math.max(core.w,core.h)
  local w,h=math.ceil(core.w*unit)+1,math.ceil(core.h*unit)+1
  local grid={}
  for y=0,h do grid[y]={[0]=0} end
  for x=1,w do grid[0][x]=0 end
  local function mark(x,y)
    x,y=math.floor(x),math.floor(y)
    if x>=0 and x<w and y>=0 and y<h then grid[y+1][x+1]=1 end
  end
  local function paint(b,x,y,scale)
    if b==child then return end
    if b.inserted or b.frame or b.shade or b.bracket or (b.damage or 0)>0 then
      for j=math.floor(y),math.ceil(y+b.h*scale) do
        for i=math.floor(x),math.ceil(x+b.w*scale) do mark(i,j) end
      end
    elseif b.cp then
      local hits={}
      for _,e in ipairs(contours(f,b)) do
        local a,c=x+(e[1]-b.left)*scale,x+(e[3]-b.left)*scale
        local r,s=y+(b.top-e[2])*scale,y+(b.top-e[4])*scale
        local ix,iy,ex,ey=math.floor(a),math.floor(r),math.floor(c),math.floor(s)
        local dx,dy=math.abs(ex-ix),math.abs(ey-iy)
        local sx,sy=ex<ix and -1 or 1,ey<iy and -1 or 1
        local err=dx-dy
        while true do
          mark(ix,iy)
          if ix==ex and iy==ey then break end
          local twice=err*2
          if twice>=-dy then ix=ix+sx err=err-dy end
          if twice<=dx then iy=iy+sy err=err+dx end
        end
        for j=math.ceil(math.min(r,s)-.5),math.ceil(math.max(r,s)-.5)-1 do
          local row=hits[j] or {}
          row[#row+1]={a+(j+.5-r)*(c-a)/(s-r),s>r and 1 or -1}
          hits[j]=row
        end
      end
      for j,row in pairs(hits) do
        table.sort(row,function(a,b) return a[1]<b[1] end)
        local winding,first=0
        for _,hit in ipairs(row) do
          if winding==0 then first=hit[1] end
          winding=winding+hit[2]
          if winding==0 then
            for i=math.floor(first),math.ceil(hit[1]) do mark(i,j) end
          end
        end
      end
    else
      for _,c in ipairs(b.children) do
        if c~=child then paint(c,x+(c.x or 0)*scale,y+(c.y or 0)*scale,scale*(c.scale or 1)) end
      end
    end
  end
  paint(core,0,0,unit)
  for y=1,h do
    local sum=0
    for x=1,w do
      sum=sum+(grid[y][x] or 0)
      grid[y][x]=sum+(grid[y-1][x] or 0)
    end
  end
  local r=math.max(1,math.ceil(.012*unit))
  local function empty(x,y,rw,rh)
    local l,t=math.max(0,x-r),math.max(0,y-r)
    local u,v=math.min(w,x+rw+r),math.min(h,y+rh+r)
    return grid[v][u]-grid[t][u]-grid[v][l]+grid[t][l]==0
  end
  return w,h,unit,empty
end

local anchors={ts={0,0},bs={0,1},te={1,0},be={1,1},m={.5,.5},t={.5,0},b={.5,1}}
function M.insert(f,core,child,slot)
  local w,h,unit,empty=mask(f,core,child)
  local ax,ay=table.unpack(anchors[slot])
  local initial=math.min(1,core.h*.52/child.h,core.w*.58/child.w)
  for step=0,17 do
    local scale=initial*.9^step
    if child.h*scale<core.h*.10 then break end
    local rw,rh=math.ceil(child.w*scale*unit),math.ceil(child.h*scale*unit)
    local best,bx,by=math.huge
    for y=1,h-rh-2 do
      local dy=(y+rh/2)/(h-1)-ay
      if math.abs(dy)<=(ay==.5 and .20 or .55) then
        for x=1,w-rw-2 do
          local dx=(x+rw/2)/(w-1)-ax
          local d=dx*dx+dy*dy
          if math.abs(dx)<=(ax==.5 and .20 or .55) and
             (d<best or d==best and x<bx) and empty(x,y,rw,rh) then
            best,bx,by=d,x,y
          end
        end
      end
    end
    if bx then return bx/unit,by/unit,scale end
  end
  error("No collision-free insertion region for "..slot)
end
return M
