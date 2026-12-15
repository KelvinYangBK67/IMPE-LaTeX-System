-- PDF path equivalents of XSR 1.6 drawing.py (MIT).
return function(b,unit)
  local ops={}
  local function emit(fmt,...) ops[#ops+1]=fmt:format(...) end
  local function move(x,y) emit("%.6f %.6f m",x,y) end
  local function line(x,y) emit("%.6f %.6f l",x,y) end
  local function curve(...) emit("%.6f %.6f %.6f %.6f %.6f %.6f c",...) end
  local function shade(x,y,w,h)
    emit("q .008 w .5 G %.6f %.6f %.6f %.6f re W n",x,y,w,h)
    for i=-math.ceil(h/.075),math.ceil(w/.075) do
      local a=x+i*.075-(x+b.h-y)%.075
      move(a,y) line(a+h,y+h)
    end
    emit("S Q")
  end
  local function damage(mask,offset,w)
    for i=0,3 do
      if ((mask or 0)&(1<<i))~=0 then
        shade(offset+(i//2)*w/2,(1-i%2)*b.h/2,w/2,b.h/2)
      end
    end
  end
  emit("q %.7f 0 0 %.7f 0 0 cm .022 w",unit,unit)
  local t=.011
  if b.frame or b.bracket then
    local w,h=b.railWidth or b.w-.04,b.railWidth and b.h or b.h-.04
    emit("q 1 0 0 1 %.6f %.6f cm",b.railX or .02,b.railWidth and 0 or .02)
    if b.bracket then
      local cp=b.bracket
      local a,z=t,w-t
      if cp==93 or cp==125 or cp==0x27e9 or cp==0x27e7 or cp==0x2e23 then a,z=z,a end
      if cp==0x27e8 or cp==0x27e9 then
        move(z,t) line(a,h/2) line(z,h-t)
      elseif cp==123 or cp==125 then
        move(z,t) curve(a,t,z,h*.4,a,h/2) curve(z,h*.6,a,h-t,z,h-t)
      else
        local half=cp==0x2e22 or cp==0x2e23
        move(z,h-t) line(a,h-t) line(a,half and h/2 or t)
        if not half then line(z,t) end
        if cp==0x27e6 or cp==0x27e7 then move(w/2,t) line(w/2,h-t) end
      end
    elseif b.frame=="cartouche" then
      local r=h/2-t
      local k,l,u=r*.5522847498,t+r,w-t-r
      move(l,t) line(u,t) move(l,h-t) line(u,h-t)
      if b.ends[1] then
        move(l,t) curve(l-k,t,t,l-k,t,l) curve(t,l+k,l-k,h-t,l,h-t)
      end
      if b.ends[2] then
        move(u,t) curve(u+k,t,w-t,l-k,w-t,l) curve(w-t,l+k,u+k,h-t,u,h-t)
        move(w-t,t) line(w-t,h-t)
      end
    else
      for _,sign in ipairs{1,-1} do
        local y=sign==1 and t or h-t
        move(t,y)
        if b.frame=="walled" then
          local count=math.max(2,math.ceil(w/.14))
          for i=0,count-1 do
            local x,z=t+(w-2*t)*(i+.25)/count,t+(w-2*t)*(i+.75)/count
            line(x,y) line(x,y+sign*.04) line(z,y+sign*.04) line(z,y)
          end
        end
        line(w-t,y)
      end
      if b.ends[1] then move(t,t) line(t,h-t) end
      if b.ends[2] then move(w-t,t) line(w-t,h-t) end
    end
    emit("S Q")
    if b.side then
      damage(b.endDamage[1],0,b.side)
      damage(b.endDamage[2],b.w-b.side,b.side)
    end
  end
  if b.shade then shade(0,0,b.w,b.h) end
  damage(b.damage,0,b.w)
  emit("Q")
  return table.concat(ops," ")
end
