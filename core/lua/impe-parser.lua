-- Adapted from XSR 1.6 (Sikai Yang, MIT). See XSR-LICENSE.txt.
local M = {}
local V,H,O,SB,SE = 0x13430,0x13431,0x13436,0x13437,0x13438
local OPEN,CLOSE,WALL,ENDW = 0x1343C,0x1343D,0x1343E,0x1343F
local slots = {[0x13432]="ts",[0x13433]="bs",[0x13434]="te",[0x13435]="be",
         [0x13439]="m",[0x1343A]="t",[0x1343B]="b"}
local endpoints = {}
for k,list in pairs{
  rect={0x13258,0x13259,0x1325A}, rectend={0x1325B,0x1325C,0x1325D,0x13282},
  plain={0x13379,0x1342F}, plainend={0x1337A,0x1337B},
  wall={0x13286,0x13288}, wallend={0x13287,0x13289}
} do for _,cp in ipairs(list) do endpoints[cp]=k end end
local brackets = {}
for _,cp in utf8.codes("[]{}⸢⸣⟨⟩⟦⟧") do brackets[cp]=true end
local function sign(c)
  return c>=0x13000 and c<=0x1342F or c>=0x13460 and c<=0x143FF
end
local function operator(c) return c==V or c==H or c==O or slots[c] end
local function group(kind,t)
  if #t==1 then return t[1] end
  return {kind=kind,children=t}
end
local function overlay(t)
  if #t==1 then return t[1] end
  local first=table.remove(t,1)
  return {kind="overlay",children={{kind="horizontal",children={first}},
                                   {kind="vertical",children=t}}}
end
local variants
function M.egyptian(text)
  local a,offset={},{}
  for pos,c in utf8.codes(text) do
    a[#a+1],offset[#offset+1]=c,pos
    assert(#a<=65536,"Egyptian run too long")
  end
  offset[#a+1]=#text+1
  local prefix=operator(a[1])
  local i,depth=1,0
  local function peek() return a[i] or -1 end
  local function take() i=i+1 return a[i-1] end
  local function check(ok,msg)
    if not ok then error(("Egyptian %s at character %d: %s"):format(
      prefix and "Polish" or "EHFC",i,msg),0) end
  end
  check(#a>0,"empty input")
  local function damage()
    if peek()>=0x13447 and peek()<=0x13455 then return take()-0x13446 end
    return 0
  end
  local expression
  local function sequence(stop)
    local parts={}
    while peek()>0 and peek()~=stop do parts[#parts+1]=expression() end
    check(peek()==stop,"missing closing control")
    take()
    return parts
  end
  local function enclosure(left,ld)
    local wall=take()==WALL
    local parts=sequence(wall and ENDW or CLOSE)
    local right,rd
    if endpoints[peek()] then right=take() rd=damage() end
    local l,r=endpoints[left],endpoints[right]
    if wall then
      check((not l or l=="wall") and (not r or r=="wallend"),"invalid wall endpoints")
    else
      check((not l or l=="plain" or l=="rect") and
            (not r or r=="plainend" or r=="rectend"),"invalid endpoints")
    end
    if #parts==0 then parts[1]={kind="blank",size={1,1}} end
    return {kind="enclosure",children=parts,endpoint_codepoints={left,right},
            ends={left~=nil,right~=nil},endpoint_damage={ld or 0,rd or 0},
            enclosure=wall and "walled" or (l=="rect" or r=="rectend") and "rectangle" or "cartouche"}
  end
  local function primary()
    local c=peek()
    if c==OPEN or c==WALL then return enclosure() end
    check(c>0,"missing operand")
    take()
    if c==SB then
      check(not prefix,"segment in prefix expression")
      local parts=sequence(SE)
      check(#parts>0,"empty segment")
      return group("run",parts)
    end
    if brackets[c] then return {kind="bracket",codepoint=c} end
    if c>=0x13441 and c<=0x13446 then
      local lost=c>=0x13443
      local continuous=lost and peek()==0xFE00
      if continuous then take() end
      return {kind=lost and "lost" or "blank",continuous=continuous,
              size=({{1,1},{.5,.5},{1,1},{.5,.5},{.5,1},{1,.5}})[c-0x13440]}
    end
    check(sign(c),("unexpected U+%04X"):format(c))
    local angle=0
    if peek()>=0xFE00 and peek()<=0xFE0F or peek()==0x13440 then
      variants=variants or dofile(kpse.find_file("core/lua/impe-variants.lua","tex"))
    end
    if peek()>=0xFE00 and peek()<=0xFE0F then
      angle=variants.rotations[c*16+take()-0xFE00]
      check(angle,"unregistered rotation")
    end
    local mirror=peek()==0x13440
    if mirror then take() check(not variants.no_mirror[c],"forbidden mirror") end
    local d=damage()
    if endpoints[c] and (peek()==OPEN or peek()==WALL) then
      check(angle==0 and not mirror,"modified endpoint")
      return enclosure(c,d)
    end
    return {kind="sign",codepoint=c,rotation=angle,mirror=mirror,damage=d}
  end
  local function insert(core,slot,child,nested)
    if core.kind=="sign" or nested and core.kind=="insertion" then
      core={kind="insertion",children={core},slots={}}
    end
    check(core.kind=="insertion","invalid insertion core")
    for _,s in ipairs(core.slots) do check(s~=slot,"duplicate slot") end
    core.slots[#core.slots+1]=slot
    core.children[#core.children+1]=child
    return core
  end
  local function insertion()
    local core=primary()
    local first=true
    while slots[peek()] do
      local slot=slots[take()]
      core=insert(core,slot,primary(),first)
      first=false
    end
    return core
  end
  local function layers()
    local t={insertion()}
    while peek()==O do take() t[#t+1]=insertion() end
    return overlay(t)
  end
  local function horizontal()
    local t={layers()}
    while true do
      local c=peek()
      if c==H then take()
      elseif not (brackets[c] or t[#t].kind=="bracket" and
          (sign(c) or c==SB or c==OPEN or c==WALL or c>=0x13441 and c<=0x13446)) then break end
      t[#t+1]=layers()
    end
    return group("horizontal",t)
  end
  local function parse()
    if prefix then
      if not operator(peek()) then return primary() end
      local op=take()
      local left=expression()
      local right=expression()
      if slots[op] then return insert(left,slots[op],right) end
      if op==O then return overlay({left,right}) end
      return group(op==H and "horizontal" or "vertical",{left,right})
    end
    local t={horizontal()}
    while peek()==V do take() t[#t+1]=horizontal() end
    return group("vertical",t)
  end
  expression=function()
    depth=depth+1
    check(depth<=96,"nesting limit")
    local result=parse()
    depth=depth-1
    return result
  end
  local root={kind="run",children={},spans={}}
  while i<=#a do
    local start=offset[i]
    root.children[#root.children+1]=expression()
    root.spans[#root.spans+1]=text:sub(start,offset[i]-1)
  end
  return root
end

function M.khitan(text)
  local clusters={}
  local chars,kind={}, "A"
  local function finish(sep)
    assert(#chars>0 and (kind=="A" or #chars>1),"empty Khitan cluster or terminal filler")
    local offset=kind=="B" and 1 or 0
    local positions={}
    for i=1,#chars do
      local j=i-1-offset
      positions[i]={row=i==1 and 0 or j//2+offset,
                    col=(j<0 or i==#chars and j%2==0) and 1 or 2*(j%2)}
    end
    clusters[#clusters+1]={kind=kind,characters=chars,positions=positions,separator=sep}
    chars,kind={}, "A"
  end
  for _,c in utf8.codes(text) do
    if c==32 or c==0x200B then finish(c)
    elseif c==0x16FE4 then
      assert(kind=="A" and #chars==1,"misplaced Khitan filler")
      kind="B"
    else
      assert(c>=0x18B00 and c<=0x18CDA or c==0x18CFF,"invalid Khitan sign")
      chars[#chars+1]=c
    end
  end
  finish()
  return clusters
end
return M
