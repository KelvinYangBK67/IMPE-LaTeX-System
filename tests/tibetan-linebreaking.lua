-- These short probes use simple syllables whose glyph codes survive
-- shaping. Compare literal marks too, including consecutive single shads.
local glyph,glue,penalty=node.id("glyph"),node.id("glue"),node.id("penalty")
local function text(head,reference)
  local chars={}
  local guards=0
  for n in node.traverse(head) do
    if n.id==glyph then
      chars[#chars+1]=utf8.char(n.char)
    elseif n.id==glue and (n.subtype==13 or n.subtype==14) then
      chars[#chars+1]=" "
      if reference then
        assert(n.prev.id==penalty and n.prev.penalty==10000,"unprotected space")
        for _,field in ipairs{"width","stretch","shrink","stretch_order","shrink_order"} do
          assert(n[field]==reference[field],"changed space "..field)
        end
        guards=guards-1
      end
    elseif n.id==penalty and n.subtype==0 and n.penalty==10000 then
      guards=guards+1
    end
  end
  if reference then assert(guards==0,"unexpected no-break penalty") end
  return table.concat(chars)
end

local function check(first,second)
  local sample
  for g in node.traverse_id(glue,tex.box.SpaceSample.head) do
    if g.subtype==13 then sample=g end
  end
  assert(sample,"missing reference word space")
  local lines={}
  for line in node.traverse_id(node.id("hlist"),tex.box.Lines.head) do
    lines[#lines+1]=text(line.head,#lines==1 and sample or nil)
  end
  assert(#lines==2 and lines[1]==first and lines[2]==second,
    "expected "..first.." / "..second..", got "..table.concat(lines," / "))
end

local function paragraph()
  local count,marks=0,0
  for line in node.traverse_id(node.id("hlist"),tex.box.Lines.head) do
    -- HarfBuzz can assign non-Unicode glyph codes to Tibetan stacks.
    local first=true
    for n in node.traverse_id(glyph,line.head) do
      if n.char==0x0F0D then
        assert(not first,"line starts with shad")
        marks=marks+1
      end
      first=false
    end
    count=count+1
  end
  assert(count>=3 and marks==12,"incomplete Tibetan paragraph")
end

return {check=check,paragraph=paragraph}
