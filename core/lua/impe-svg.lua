-- Restricted SVG glyph reader. XSR 1.6 subset, MIT, see XSR-LICENSE.txt.
-- Construct PDF only from validated finite numbers and fixed operators.
local function num(x)
  assert(x and math.abs(x)<=1e9,"invalid SVG number")
  return ("%.9f"):format(x)
end
local function emit(out,op,...)
  assert(#out<100000,"SVG operator limit")
  local t={...}
  if op=="q" then
    out.saved[#out.saved+1]=out.ctm
  elseif op=="Q" then
    out.ctm=table.remove(out.saved)
  elseif op=="cm" then
    local a,b,c,d,e,f=table.unpack(out.ctm)
    local x,y,z,w,u,v=...
    out.ctm={a*x+c*y,b*x+d*y,a*z+c*w,b*z+d*w,a*u+c*v+e,b*u+d*v+f}
    for _,component in ipairs(out.ctm) do
      assert(math.abs(component)<=1e9,"excessive SVG transform")
    end
  end
  for i,v in ipairs(t) do t[i]=num(v) end
  t[#t+1]=op
  out[#out+1]=table.concat(t," ")
end
local function tokens(s)
  local t,i={},1
  while i<=#s do
    local j=s:match("^[%s,]+()",i)
    if j then i=j
    else
      local token=s:match("^[%a]",i) or s:match("^[+-]?%d+%.?%d*",i)
                or s:match("^[+-]?%.%d+",i)
      if token and not token:match("^%a") then
        local exponent=s:match("^[Ee][+-]?%d+",i+#token)
        if exponent then token=token..exponent end
        assert(#token<=64 and math.abs(tonumber(token))<=1e9,"invalid SVG number")
      end
      assert(token and #t<50000,"invalid or excessive SVG data")
      i=i+#token
      t[#t+1]=tonumber(token) or token
    end
  end
  return t
end
local function path(out,s)
  local t=tokens(s)
  local x,y,x0,y0,i,cmd=0,0,0,0,1
  local function value(base)
    local v=t[i]
    assert(type(v)=="number","missing SVG coordinate")
    i=i+1
    return cmd:match("%l") and v+base or v
  end
  assert(t[1]=="M" or t[1]=="m","expected SVG moveto")
  while i<=#t do
    if type(t[i])=="string" then cmd=t[i] i=i+1 end
    local op=assert(cmd,"missing path command"):upper()
    if op=="Z" then
      x,y,cmd=x0,y0,nil
      emit(out,"h")
    elseif op=="H" or op=="V" then
      if op=="H" then x=value(x) else y=value(y) end
      emit(out,"l",x,y)
    elseif op=="M" or op=="L" then
      x,y=value(x),value(y)
      emit(out,op:lower(),x,y)
      if op=="M" then x0,y0,cmd=x,y,cmd=="M" and "L" or "l" end
    elseif op=="Q" or op=="C" then
      local a,b,c,d=value(x),value(y),value(x),value(y)
      local u,v
      if op=="Q" then
        u,v=c,d
        a,b,c,d=(x+2*a)/3,(y+2*b)/3,(c+2*a)/3,(d+2*b)/3
      else u,v=value(x),value(y) end
      emit(out,"c",a,b,c,d,u,v)
      x,y=u,v
    else error("unsupported SVG path operator") end
  end
end
local function transform(out,s)
  local pos=1
  while pos<=#s do
    local name,args,nextpos=s:match("^%s*(%a+)%s*%(([^()]*)%)%s*,?()",pos)
    assert(name,"invalid SVG transform")
    pos=nextpos
    local v=tokens(args)
    local n=#v
    if name=="matrix" and n==6 then emit(out,"cm",table.unpack(v))
    elseif name=="scale" and (n==1 or n==2) then emit(out,"cm",v[1],0,0,v[n],0,0)
    elseif name=="translate" and (n==1 or n==2) then emit(out,"cm",1,0,0,1,v[1],v[2] or 0)
    elseif name=="rotate" and (n==1 or n==3) then
      local a=math.rad(v[1])
      local c,b,x,y=math.cos(a),math.sin(a),v[2] or 0,v[3] or 0
      emit(out,"cm",c,b,-b,c,x-c*x+b*y,y-b*x-c*y)
    else error("unsupported SVG transform") end
  end
end
local paint={black=true,["#000"]=true,["#000000"]=true,none=true}
local common={fill=true,stroke=true,["stroke-width"]=true,transform=true}
local root={width=true,height=true,viewBox=true,version=true,role=true,["aria-label"]=true,xmlns=true}
local function read(data)
  assert(#data<=2000000 and utf8.len(data),"invalid SVG size or encoding")
  data=data:gsub("^\239\187\191",""):gsub("^%s*<%?xml%s+[^<>]*%?>",""):gsub("<!%-%-.-%-%->","")
  assert(not data:find("<[!?]"),"unsafe declaration")
  local stack,out={},{saved={},ctm={1,0,0,1,0,0}}
  local ratio,pos,count=nil,1,0
  local function close(tag)
    local top=table.remove(stack)
    assert(top and top.name==tag,"mismatched SVG close")
    if not top.meta then emit(out,"Q") end
  end
  while pos<=#data do
    local a,b,ending,tag,attrs,empty=data:find("<(/?)([%a]+)([^<>]-)(/?)>",pos)
    local parent=stack[#stack]
    local text=data:sub(pos,(a or #data+1)-1)
    assert(not text:find("[<>]") and (parent and parent.meta or not text:find("%S")),"unexpected SVG text")
    if not a then break end
    pos=b+1
    if ending=="/" then
      assert(empty=="" and not attrs:find("%S"))
      close(tag)
    else
      count=count+1
      assert(count<=4096 and #stack<=64,"SVG complexity limit")
      local meta=tag=="title" or tag=="desc"
      if parent then
        assert(not parent.meta and (meta or parent.name~="path" and (tag=="path" or tag=="g")),"unsafe SVG element")
      else assert(not ratio and tag=="svg","invalid SVG root") end
      local at,j={},1
      while j<=#attrs and attrs:find("%S",j) do
        local key,quote,v,k=attrs:match("^%s+([%w%-]+)%s*=%s*(['\"])(.-)%2()",j)
        assert(key and not at[key] and (key=="id" or not meta and
          (common[key] or tag=="path" and key=="d" or tag=="svg" and root[key])),"unsafe SVG attribute")
        at[key],j=v,k
      end
      local t={name=tag,meta=meta}
      stack[#stack+1]=t
      if not meta then
        emit(out,"q")
        if not parent then
          assert(not at.xmlns or at.xmlns=="http://www.w3.org/2000/svg")
          local function dimension(s)
            if s then
              local v=tonumber((s:gsub("px%s*$","")))
              assert(v and v>0 and v<=1e9)
              return v
            end
          end
          local x,y,w,h=0,0,dimension(at.width),dimension(at.height)
          if at.viewBox then
            local view=tokens(at.viewBox)
            assert(#view==4)
            x,y,w,h=table.unpack(view)
          end
          assert(w and h and w>0 and h>0)
          ratio=w/h
          emit(out,"cm",1/h,0,0,-1/h,-x/h,1+y/h)
        end
        t.fill=at.fill or parent and parent.fill or "black"
        t.stroke=at.stroke or parent and parent.stroke or "none"
        t.width=tonumber(at["stroke-width"] or parent and parent.width or 1)
        assert(paint[t.fill] and paint[t.stroke] and t.width and t.width>=0,"unsupported SVG paint")
        transform(out,at.transform or "")
        if tag=="path" then
          emit(out,"w",t.width)
          path(out,assert(at.d))
          emit(out,t.fill=="none" and (t.stroke=="none" and "n" or "S") or
                   (t.stroke=="none" and "f" or "B"))
        end
      end
      if empty=="/" then close(tag) end
    end
  end
  assert(ratio and #stack==0,"incomplete SVG")
  return ratio,table.concat(out,"\n")
end
return read
