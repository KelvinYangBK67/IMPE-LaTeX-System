local glyph,glue,hlist=node.id("glyph"),node.id("glue"),node.id("hlist")
local original=font.current()
local em=font.getfont(original).size
local function face(n,part)
  assert(font.getfont(n.font).filename:find(part,1,true),part)
end
-- Use the real router before shaping, including scalars outside the local
-- fonts' coverage. Never ship these synthetic glyphs to the PDF backend.
local function probe(text,expected)
  local head,last
  for _,c in utf8.codes(text) do
    local n=node.new("glyph")
    n.char,n.font=c,original
    if last then last.next,n.prev=n,last else head=n end
    last=n
  end
  head=impe.route(head)
  local pattern={}
  for n in node.traverse(head) do
    local symbol
    if n.id==glyph then
      symbol="x"
      local c=n.char
      if c>=0x17000 and c<=0x18aff or c>=0x18d00 and c<=0x18df2 or c==0x16fe0 then
        face(n,"Tangut")
      elseif c==0x16fe1 or c>=0x1b170 and c<=0x1b2fb then
        assert(n.font==original,"unbound Nushu took a CJK face")
      elseif c==0x2026 or c==0x2014 or c==0x201c then
        face(n,"Shanggu")
      end
    elseif n.id==glue then
      assert(n.stretch==em//10 and n.stretch_order==0 and n.shrink_order==0)
      if n.width==0 and n.shrink==0 then symbol="|"
      elseif n.width==em//4 and n.shrink==em//8 then symbol="+"
      elseif n.width==-(em*3//8) and n.shrink==em//8 then symbol="-" end
    elseif n.id==hlist then symbol="B" end
    pattern[#pattern+1]=assert(symbol,"unexpected "..node.type(n.id))
  end
  assert(table.concat(pattern)==expected,text.." got "..table.concat(pattern))
  node.flush_list(head)
end
local u=utf8.char
for _,c in ipairs{0x17000,0x187ff,0x18800,0x18aff,0x18d00,0x18d20,
                  0x18d80,0x18df2,0x1b170,0x1b2fb} do
  local s=u(c)
  probe("漢"..s..s.."字","x|x|x|x")
  probe("A"..s.."3","x+x+x")
  probe("“"..s.."……"..s.."——"..s.."。「"..s.."」","xx|xx|x|xx|xx-xxx")
  for _,mark in ipairs{0xfe00,0xe0100,0x301,0x20dd,0x200c} do
    probe(s..u(mark)..s,"xx|x")
  end
  probe(s..u(0x200d)..s..u(0x2060)..s,"xxxxx")
end
for _,c in ipairs{0x16fe2,0x18d21,0x18d7f,0x18df3,0x18e00,0x1b16f,0x1b2fc} do
  probe("A"..u(c).."B","xxx")
end
probe("𗀀𖿠𗀁"..u(0x1b170,0x16fe1,0x1b171),"xx|x|xx|x")
local block="𘬁𖿤𘬂𘬃"
probe("漢"..block..u(0x200b)..block.."𗀀","x|B|B|x")
probe("“"..block.."」"..block.."。","xBx|Bx")
probe("A"..block.."7","x+B+x")
probe(u(0x1b170)..block..u(0x1b171),"x|B|x")

local M={}
local reference
function M.math(name)
  local pattern={}
  for n in node.traverse(tex.box.Sample.head) do
    if n.id==glue then
      pattern[#pattern+1]=table.concat({n.width,n.stretch,n.shrink},"/")
    elseif n.id==node.id("math") then pattern[#pattern+1]="m"
    elseif n.id==glyph or n.id==hlist then pattern[#pattern+1]="x"
    elseif n.id==node.id("penalty") then error("unexpected math penalty") end
  end
  local result=table.concat(pattern)
  if name=="han" then reference=result end
  assert(result==reference,name.." "..result.." vs "..reference)
end
function M.space()
  local n=tex.box.Sample.head
  assert(n.id==hlist and n.next.id==glue and n.next.subtype==13 and n.next.width>0)
  assert(n.next.next.id==hlist and not n.next.next.next)
end
function M.lines()
  local count=0
  for line in node.traverse_id(hlist,tex.box.Lines.head) do
    count=count+1
    local first,last
    for g in node.traverse_id(glyph,line.head) do
      first,last=first or g.char,g.char
    end
    assert(last~=0x300c and first~=0x300d and first~=0xff0c and first~=0x3002)
  end
  assert(count>1,"unbroken paragraph")
end
function M.blocks(expected)
  local count=0
  for line in node.traverse_id(hlist,tex.box.Lines.head) do
    for box in node.traverse_id(hlist,line.head) do
      local signs={}
      for row in node.traverse_id(hlist,box.head) do
        for g in node.traverse_id(glyph,row.head) do
          face(g,"Khitan")
          signs[#signs+1]=u(g.char)
        end
      end
      assert(table.concat(signs)=="𘬁𘬂𘬃" and box.width==2*em)
      count=count+1
    end
  end
  assert(count==expected)
end
return M
